# Design Suite — Master Architecture Spec v2 (research-grounded)

**Date:** 2026-07-19
**Branch:** `feat/design-suite-replan`
**Status:** Architecture design → decomposes into phase plans
**Supersedes:** `2026-07-18-design-suite-master-design.md` (accreted draft)
**Grounded in:** `docs/research/2026-07-19-design-suite-deep-rd.md` (18 source deep-dives → 14-skill capability matrix → replan brief) and `docs/research/2026-07-18-design-skills-landscape.md`.

## Goal

A modular Claude Code marketplace suite under `plugins/design/` that spans the nine design
stages + orchestration, works with any UI input, blends a growing reference corpus into
UNIQUE designs, and produces premium interactive landing pages — with **determinism and the
reference corpus extracted into two shared, callable plugins** so nothing self-grades and the
corpus has one owner.

## Structure (locked by the repo restructure)

Repo is one marketplace (`.claude-plugin/marketplace.json`, `pluginRoot: ./plugins`). Suite
plugins live under `plugins/design/<plugin>/`, each self-contained (`skills/<name>/SKILL.md`
+ its own `knowledge/`). Cross-plugin needs use **skill calls** (`/plugin:skill` +
`dependencies`), never shared files (verified: cross-plugin file paths break at install;
cross-plugin skill invocation works). **Progressive disclosure everywhere** (Hallmark
pattern): thin `SKILL.md` that indexes → load-on-demand per-topic reference files, to keep
context lean at suite scale.

## The two architectural moves (the heart of v2)

1. **Extract determinism into a shared `quality-gate` plugin.** It is the ONLY home of
   deterministic checking. Every build/critique/motion/landing path CALLS it; none
   self-attests. Fixes the recurring v2 defect (both live builds overclaimed WCAG because the
   model graded its own colors).
2. **Extract the corpus + synthesis into a shared `design-references` plugin.** One owner for
   the growing corpus and the blend engine; consumers call its `retrieve`/`synthesize` skills.

Enforced **orchestrator contracts:** (a) a builder NEVER reads the scorecard/rubric — it CALLS
`visual-critique` to score; (b) contrast/a11y is ALWAYS computed by `quality-gate` (static
tokens via google-labs `design.md` lint; rendered DOM via chrome-devtools Lighthouse), never
by model self-attestation. A regression eval fails if any build emits a self-scored contrast
claim.

## Plugin set (12) — what each takes + core skills

Full source→take detail in the R&D doc §1. Summary:

| Plugin | Role | Draws from (license note) | Core skills |
|---|---|---|---|
| **quality-gate** ⚑shared | deterministic WCAG + lint + rendered-a11y | google-labs design.md CLI (Apache, depend-not-vendor) · higgsfield AI-tell greps · emil 10 motion standards as grep · chrome-devtools Lighthouse (env tool) | `gate` (tokens OR URL → lint+contrast+Lighthouse → binary pass/fail + concrete fixes) |
| **design-references** ⚑shared | growing corpus + combinatorial synthesis | our v2 corpus (74 + 18 deep) + `sync-design-refs.sh` (MIT, ours) · design.md entry schema (Apache) · style seeds: jiji262 10, julianoczkowski 8, Dammyjay93 6 | `corpus-sync`, `synthesize` (≥2 entries → per-axis assignment → provenance + anti-copy divergence gate) |
| **orchestrator** ⚑shared | routing + gating, owns NO design KB | v2 zero-assumption gate + adversarial loop (MIT) · gsap `llms.txt` trigger-index style · wonjyou intake (re-authored) · frontend-design re-derive-compare (Apache) | `route` (intent→dispatch); enforces the two contracts; emits binary ship + `/100` |
| **design-systems** | DESIGN.md artifact + token schema everything consumes | design.md (Apache) · VoltAgent framing (format-only) · v2 taste Color · Hallmark OKLCH 4-layer (MIT) · julianoczkowski (Apache) | `design-system` (emit DESIGN.md/project, 3-tier tokens, theming, a11y-as-tokens, decision-log); contrast→quality-gate |
| **ui-design** | build (from v2 ui-ux-build) | v2 taste-rules + design-intelligence (MIT) · Hallmark ruleset (MIT) · designer-skills numbers · frontend-design anti-default | `ui-design` (genre intent-gate: product vs marketing, swap not average) + `data-viz` (net-new); CALLS visual-critique + quality-gate, never self-grades |
| **interaction-motion** | motion judgment + library router | emil WHEN/WHY (MIT) · gsap-skills API · 199-biotech Motion.dev · v2 motion trunk | `motion` (should-this-animate gate → CSS/Motion/GSAP/Lenis router); hard reduced-motion; lint→quality-gate; Rule 17 re-verify APIs |
| **interactive-landing-page** | premium motion pages | higgsfield scroll-scrub+wow (MIT) · Lenis wiring (MIT) · gsap API · our ui-ux-pro-max presets | `landing-page` (intake→stack router→SSR-safe→blendable recipes→hard reduced-motion gate→browser-QA); scroll-world paid half stays out |
| **visual-critique** | multi-input audit (from v2 ui-ux-review) | v2 ui-ux-review wholesale (MIT) · wonjyou workflow (re-expressed, UNLICENSED) | `critique` (URL/img/Figma/source → 12-cat /100; a11y/contrast via quality-gate, judgment model-scored; adversarial 2nd pass) |
| **design-research** | research methods | Owl-Listener structure (MIT, distill) · v2 strategy intake · human-factors re-derived from primary sources | `personas-and-empathy`, `journey-and-jtbd`, `interviews-and-surveys`, `usability-and-heuristics`; `/discover`; evidence-grounding guardrail |
| **ux-strategy** | product direction | Owl-Listener taxonomy · v2 product-and-ux-strategy (MIT) · julianoczkowski IA (Apache) | `competitive-analysis`, `design-principles`, `experience-map`, `IA`, `service-blueprint` |
| **prototyping-testing** | validate | Owl-Listener shape · wonjyou heuristics (re-derived) · oso95 seam-QA · motion-dev Verify | `/prototype`, `/heuristic-eval` (Nielsen+Fitts+Hick from primary sources), `/verify` (Lighthouse); A/B stats scoped out |
| **design-ops + designer-toolkit** | handoff/critique/docs (thin pair) | design.md as handoff + `diff` drift (Apache) · our fail-loud pattern · frontend-design UX-writing (Apache) · jiji262 decks (MIT) | design-ops: handoff specs, debt ledger, drift (audit→visual-critique). toolkit: rationale, decks, case studies, UX writing |
| **media-asset** (OPTIONAL, paid) | AI image/video | oso95 caller-split (MIT) · Seedance prompt formula (MIT) | one provider behind ~20-line wrapper; hard spend gate; fail-loud + placeholders; nothing depends on it |

## Five gaps no source fills — we must invent (the moat)

1. **Combinatorial synthesis** — all sources single-select; none blend. We invent per-axis
   parent assignment (not averaging: color from A, layout from B, motion from C…), a
   blend-provenance manifest, and a deterministic anti-copy divergence gate. → `design-references`.
2. **Rendered-page deterministic contrast + the gate→score loop** — design.md checks only
   static tokens; nobody computes painted contrast on cascaded/opacity/gradient DOM or couples
   "gate failure caps the /100." We invent the DOM-contrast path (chrome-devtools Lighthouse/axe)
   + gate-score coupling. → `quality-gate` + `orchestrator`.
3. **True cross-plugin orchestration** — intent-route to N sibling plugins + compose + the
   build-CALLS-critique separation. → `orchestrator`.
4. **Real data-viz craft** — only chart-type tables exist anywhere. We author data-shape→chart
   mapping, encoding channels, colorblind-safe palettes, axis/scale discipline. → `ui-design`.
5. **Methodological depth** — no source ships a runnable interview protocol, survey
   methodology, moderated usability test (SUS/SEQ), competitive-analysis procedure, or worked
   experience-map/service-blueprint + an evidence-grounding guardrail. First-party authored. →
   research/strategy/prototyping plugins.

## Build order (by leverage/risk)

- **Phase 0 — Foundations** (pure leverage; everything depends on them): `quality-gate` →
  `design-references` (reuse v2 corpus + sync as-is, migrate entries to DESIGN.md schema) →
  `design-systems`.
- **Phase 1 — Core loop** (proves the decoupling): `visual-critique` (fix the self-grade bug
  first) → `ui-design` (wire to CALL critique+gate) → `orchestrator` (build-calls-critique
  contract; adversarial loop runs end-to-end).
- **Phase 2 — Differentiator + motion:** `design-references.synthesize` (the moat) →
  `interaction-motion`.
- **Phase 3 — Method plugins** (authored prose, low risk): `design-research`, `ux-strategy`,
  `prototyping-testing`, then `design-ops` + `designer-toolkit`.
- **Phase 4 — Premium/optional** (external risk, isolated): `interactive-landing-page`, then
  `media-asset` (optional, paid, last). — DONE

**Status: Phases 0–4 complete. Suite done (15 plugins).**

## Licensing (verified nuances — critical)

- MIT (distill + credit): our v2, Owl-Listener, emil, hallmark, scroll-world, Lenis,
  gsap-skills¹, motion-dev-skill¹, higgsfield¹, Seedance¹ (¹ = re-verify each before distilling).
- Apache-2.0 (distill/depend + retain NOTICE): google-labs design.md, julianoczkowski, Anthropic frontend-design.
- **wonjyou/design-audit — UNLICENSED**: re-express methodology from primary sources ONLY, never
  copy its text.
- **VoltAgent** — link-only few-shot (trademark/format), never vendor the brand DESIGN.md wholesale.
- **google-labs design.md is ALPHA** — distill the logic, depend on the CLI behind our own thin
  wrapper, pin a version; own the contract not their internals.

## Sourcing policy (locked)

- **Distill knowledge, don't vendor files.** Read upstream, transcribe the *concrete, testable*
  rules (exact gates, numbers, easings, token ranges — never vague summaries) into OUR coherent,
  in-schema KB; reconcile conflicts (Rule 7); credit in `NOTICE` + per-doc `## Sources` +
  `REFERENCES.md`. No upstream skill/KB files are copied into the repo.
- **Depend on tools/libs directly — do NOT distill them.** The deterministic contrast math =
  the `@google/design.md` CLI (wrapped, pinned); animation = the real GSAP/Motion/Lenis libs;
  rendered-a11y = chrome-devtools Lighthouse. This is lossless where fidelity matters most.
- **Fidelity guard:** each plugin ships an eval that fails if a distilled rule stops catching
  its defect (as v2 did) — so distilled ≈ original is verified, not assumed.
- **Hard exclusions:** wonjyou/design-audit UNLICENSED → re-express from primary sources only;
  VoltAgent brands → link-only few-shot, never vendored.

## Top risks (+ mitigations)

1. design.md alpha may shift under the foundation plugins → wrap + pin + own the contract.
2. Synthesis yields mashups not coherent blends; blend quality capped by entry depth (74 are
   shallow, ~18 deep) → gate synthesis on the deep entries first; add blend scoring only if manual review shows slippage.
3. Build-calls-critique regresses to self-grading (exactly the v2 bug) → enforce in orchestrator + a regression eval.
4. Re-deriving the unlicensed wonjyou law bank shallowly → re-derive from Nielsen 1994 / Fitts 1954 / Hick 1952 primary sources.
5. Cross-plugin call overhead / provenance drift → progressive disclosure + plan-file handoff + carry the provenance manifest through corpus→blend→build→critique.
6. Unverified motion recipes (Apple springs, GSAP/Motion API drift) → Rule 17 verify vs installed versions; label Apple springs unverified.

## Success criteria

- Orchestrator routes any design request through the right plugin(s) with the zero-assumption gate.
- Every plugin installable standalone (declares `dependencies`); full-suite install works.
- No build self-grades: contrast/a11y always from `quality-gate` (a regression eval enforces it).
- A build blends ≥2 references with named provenance and no single axis inherited unchanged.
- Any-input audit (URL/screenshot/source/Figma) → scored /100 with quality-gate-sourced contrast.
- A generated interactive landing page reproduces the Lenis/GSAP tier + passes the gate with reduced-motion.
- Add-a-reference = drop a `.design.md` into `design-references` → re-index; no skill-code change.

## Out of scope (YAGNI)

- The other four Owl-Listener collections (only design-practice's 9 stages).
- Statistical A/B testing + moderated-study logistics (prototyping-testing known gap).
- Multi-provider media, C2PA, caching (media-asset v1 = one provider).
- Rebuilding `ui-ux-pro-max` / `frontend-design`; wholesale-copying Owl-Listener or VoltAgent.
