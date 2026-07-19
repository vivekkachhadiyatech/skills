# Design Suite — Master Architecture Spec

**Date:** 2026-07-18
**Branch:** `feat/design-suite`
**Status:** Architecture design → decomposes into phase specs/plans
**Research basis:** `docs/research/2026-07-18-design-skills-landscape.md`

## Goal

A redesigned-from-scratch, modular **design suite**: one **orchestrator** that routes to
stage sub-skills by requirement, backed by a shared **knowledge core**, covering all nine
design-process stages, working with ANY UI input (URL / screenshot / source / Figma), and
able to produce premium interactive landing pages. Each stage is an individually
installable plugin; the orchestrator ties them together for end-to-end flow.

## Why redesign vs extend

Our shipped `ui-ux-studio` v2 leads the market on multi-input audit, a 74-brand reference
pack, scored review, and a zero-assumption gate — but covers only ~3 of nine stages and
lacks premium interactive-landing output. Owl-Listener/designer-skills (MIT, © 2026 MC
Dean) covers all nine stages as encoded-rules skills but doesn't audit any-input UI or
generate premium interactive pages. No market option does all three. This suite is the
consolidation: Owl-Listener's stage breadth + our v2's audit/reference/scoring edge + a
net-new interactive-landing-page capability, redesigned coherently rather than bolted
together.

## Verified reference structure (Rule 17, 2026-07-18)

Owl-Listener's **design-practice collection** = 97 skills / 30 commands / 9 plugins (the
"239/88/33" is across five collections; only design-practice is in scope). Folder layout:
one directory per plugin at repo root + `.claude-plugin/` + `scripts/`. The nine plugins
map 1:1 onto the nine target stages:

| Plugin | skills/cmds | Purpose (verbatim) |
|---|---|---|
| design-research | 12/4 | personas, empathy/journey maps, interviews, usability testing, card sorting, surveys |
| design-systems | 11/3 | tokens, components, accessibility, theming, motion, governance, localization |
| ux-strategy | 12/3 | competitive analysis, design principles, experience mapping, IA |
| ui-design | 14/4 | layout grids, color systems, typography, responsive, data viz |
| interaction-design | 16/3 | micro-animations, state machines, gestures, feedback, cognitive laws, forms |
| prototyping-testing | 8/4 | prototyping strategies, usability testing, heuristic evaluation, A/B |
| design-ops | 9/3 | critique frameworks, handoff specs, sprint planning, workflows, design debt |
| designer-toolkit | 7/3 | design rationale, presentations, case studies, UX writing, adoption |
| visual-critique | 7/2 | hierarchy, brand consistency, composition, typography, colour, affordance, density |

## Packaging (decided)

A **marketplace** of individually-installable plugins + a shared core + an orchestrator:

```
design-suite/                         ← marketplace root (.claude-plugin/marketplace.json lists all)
  design-core/                        ← PLUGIN: shared knowledge + the orchestrator skill
    .claude-plugin/plugin.json
    skills/
      design-orchestrator/SKILL.md    ← MAIN skill: zero-assumption gate → route to stage sub-skills
      knowledge/
        references-full.md  taste-rules.md  motion-and-animation.md
        design-intelligence.md  product-and-ux-strategy.md  ux-rubric.md (+ Scorecard)
        landing-craft.md            ← Lenis/GSAP/Barba/Swiper recipe (from unitedcarriers decode)
        SOURCES-COVERAGE.md         ← every distilled upstream file, MIT-credited, fail-loud
    scripts/sync-*                    ← regenerable KB (brands, upstream distills)
    NOTICE                            ← MIT notices: Owl-Listener, emil, VoltAgent, jiji262 (as used)

  design-research/        ← PLUGIN (installable alone)   design-research skills/cmds
  ux-strategy/            ← PLUGIN                        ux-strategy
  design-systems/         ← PLUGIN                        design-systems
  ui-design/              ← PLUGIN   (absorbs ui-ux-build: reference-grounded, anti-boring build)
  interaction-design/     ← PLUGIN                        interaction/motion (emil-grounded)
  prototyping-testing/    ← PLUGIN                        prototyping, heuristic eval, A/B
  design-ops/             ← PLUGIN                        critique frameworks, handoff, debt
  designer-toolkit/       ← PLUGIN                        rationale, decks, case studies, UX writing
  visual-critique/        ← PLUGIN   (absorbs ui-ux-review: multi-input audit + scored /100 review)
  interactive-landing-page/ ← PLUGIN  NET-NEW premium interactive landing builder
```

- **Dependency model:** every stage plugin depends on `design-core` (KB + shared rubric).
  Installing a stage plugin alone pulls `design-core`. Installing the full suite = all
  plugins. The orchestrator (in core) calls stage sub-skills by name; if a stage plugin
  isn't installed, it says so and degrades gracefully (Rule 12 — never silently skip).
- **Thin-skill pattern** throughout: SKILL.md orchestrates and reads `../knowledge/*.md`
  (in core) or the plugin's own knowledge slice. Substance lives in knowledge docs.
- **Fate of `ui-ux-studio` v2:** its capabilities are absorbed (ui-ux-build → `ui-design`,
  ui-ux-review → `visual-critique`, KB → `design-core/knowledge`). Decide at Phase 0
  whether to deprecate the old plugin or leave it in place; do not run both as the
  advertised path (Rule 7 — surface the conflict, pick one).

## The orchestrator (design-core/skills/design-orchestrator)

Entry skill. Contract:
1. **Zero-assumption gate** (carried over from v2, hard): when <100% confident of the
   request or a needed detail is missing, ASK (AskUserQuestion, batched, recommended
   defaults) and WAIT; emit nothing until answered; applies to every route.
2. **Classify intent** → which stage(s) apply (research / strategy / systems / ui /
   interaction / proto-test / ops / toolkit / critique / landing).
3. **Route** to the stage sub-skill(s), guided/skippable/confirm-between-steps
   (design-flow model). Single-stage asks route directly; end-to-end asks run the
   sequence research→strategy→systems→ui→interaction→proto-test with confirmations.
4. **Adversarial gate on build outputs:** any generated UI is scored by
   `visual-critique` (12-category /100, pass ≥90 & no category <70) and refined ≤2 rounds.
5. **Deliver** with the design brief, decisions, and scorecard.

## Coverage map (how each stage is sourced)

Every stage plugin's skills are sourced by distilling Owl-Listener's encoded rules for
that plugin (MIT, credited) + folding in our v2 assets + net-new where the market has gaps:

- **visual-critique** = Owl-Listener 7-critique + **our multi-input audit front door
  (URL/screenshot/source/Figma)** + **our scored /100 review** — the market-leading combo.
- **ui-design** = Owl-Listener ui rules + **our reference-pack grounding (74 brands)** +
  anti-boring guardrail + contrast self-check (all from v2).
- **interaction-design** = Owl-Listener interaction rules + **emil motion KB** (durations,
  easings, reduced-motion).
- **interactive-landing-page** (net-new) = the `landing-craft.md` recipe (Lenis smooth
  scroll + GSAP ScrollTrigger `.from`/stagger/clip-path + Barba transitions + Swiper),
  emil quant motion rules, production-framework output, required real-browser
  verification.
- **design-research / ux-strategy / design-systems / prototyping-testing / design-ops /
  designer-toolkit** = distilled from Owl-Listener (the stages we don't yet cover).

"Cover each and every thing" = every Owl-Listener design-practice skill has a
corresponding skill (or is deliberately merged) in the matching plugin, tracked in a
per-plugin coverage manifest so nothing is silently dropped (Rule 12).

## Knowledge core (single source of truth)

Reuse v2's KB verbatim where possible (references-full 74 brands, taste-rules, motion,
design-intelligence, product-and-ux-strategy, ux-rubric+Scorecard) + new `landing-craft.md`
+ distilled Owl-Listener stage knowledge. All regenerable via `scripts/sync-*`; a
`SOURCES-COVERAGE.md` classifies every upstream file with a MIT-attribution ledger and
fails loud on anything unclassified.

### The KB is a GROWING corpus (core differentiator)

The reference corpus is designed to grow over time and to be **blended**, not copied. This
is the suite's edge: the market is almost all single-source encoded-rules; we bet on a
large, extensible, multi-source reference corpus + combinatorial synthesis.

**Growing / extensible:**
- References live as drop-in entries under `design-core/knowledge/references/` (brand
  DESIGN.md-style docs today; more added over time — new brands, captured patterns, the
  user's own past designs, awwwards/landing captures).
- A documented **add-a-reference** path: drop an entry in → re-run `scripts/sync-refs` →
  the index + tags regenerate. Corpus grows without touching skill logic. More references
  = richer synthesis, no code change.
- Each reference carries a **tag header** (industry, product-type, style/vibe, mood, era,
  motion-intensity, density) so retrieval is filterable, not a linear read of the whole
  corpus.

**Combinatorial synthesis (how the agent produces UNIQUE designs):**
The `ui-design` / `interactive-landing-page` build flow does NOT clone one reference. It:
1. **Retrieve** — from the request (domain, vibe, goal), filter the corpus by tags to a
   relevant shortlist across ALL sources (not one brand), then let model judgment pick the
   top ~3–5 to draw from.
2. **Extract distinct ideas** — take the strongest, DIFFERENT idea from each: e.g. palette
   logic from one, layout rhythm/grid from a second, motion signature from a third, type
   pairing from a fourth.
3. **Synthesize a novel blend** — combine into one coherent, original design; run it
   through the anti-boring guardrail + contrast self-check.
4. **Trace + anti-copy** — the attestation names which references contributed which ideas
   (provenance), and REQUIRES ≥2 distinct sources blended. Reproducing a single source's
   look verbatim is a guardrail violation (it must be a blend, not a copy — also avoids
   passing off one brand's identity as the user's).

This makes output improve automatically as the corpus grows, and keeps every result unique
rather than "the Linear clone."

### Canonical format + deterministic tooling (google-labs-code/design.md, Apache-2.0)

Adopt the **official DESIGN.md format** (Google Labs) as the schema for the reference corpus,
the tokens the build emits, and the `system.md` persistence file: YAML front-matter tokens
(colors, typography, spacing, components) + `{path.to.token}` cross-references + the canonical
sections (Overview, Colors, Typography, Layout, Elevation, Shapes, Components, Do's/Don'ts).
This replaces v2's ad-hoc distilled entries with a real, validated schema — and lets the
suite consume the whole existing DESIGN.md ecosystem natively.

Use the `@google/design.md` CLI as **deterministic tool steps (Rule 5 — code answers, don't
make the model do what a tool does)**:
- **`lint`** — validates a design system's structure, broken token refs, AND **WCAG contrast
  ratios deterministically.** This becomes the contrast gate instead of model
  self-attestation. (Both v2 live builds OVERCLAIMED contrast because the model graded its
  own colors; a linter computing ratios does not lie — this closes that failure class.)
- **`export`** — DESIGN.md → Tailwind (JSON/CSS) or W3C DTCG tokens, feeding the build's
  real token layer.
- **`diff`** — compares two DESIGN.md versions for regressions; pairs with `system.md`
  persistence for drift detection in `design-ops`.

The suite depends on the `@google/design.md` npm CLI (Apache-2.0) where available; the build
still self-checks as a fallback when the CLI isn't installed, but the linter is the source of
truth for contrast when present.

## KB vs Skill — full classification of every shared reference (coverage)

Rule of thumb: **Skill = a behavior the agent performs** (build, review, research, critique,
persist) → a `SKILL.md`. **KB = knowledge the agent reads** (rules, references, rubrics,
recipes, philosophies, tokens) → a `knowledge/*.md`. Many upstreams contribute BOTH: we
distill their written knowledge into KB and mirror their procedure as a redesigned skill.
Every artifact discussed to date is accounted for below; a per-plugin coverage manifest
tracks the fine-grained skill-by-skill mapping and fails loud on anything unclassified.

| Source (all reviewed) | License | → KB (what we read) | → Skill (what we do) | Lands in |
|---|---|---|---|---|
| **Owl-Listener/designer-skills** (97 skills / 9 plugins) | MIT | distill each skill's encoded "what/when/never" rules into stage KB docs | redesign the skill *behaviors* as our stage skills (1:1 coverage, some merged) | all 9 stage plugins + their `knowledge/` |
| **our `ui-ux-studio` v2 — KB** (references-full 74 brands, taste-rules, motion, design-intelligence, product-and-ux-strategy, ux-rubric+Scorecard) | ours | reused verbatim | — | `design-core/knowledge/` |
| **our v2 — `ui-ux-build`** | ours | — | absorbed as the build skill | `ui-design/` |
| **our v2 — `ui-ux-review`** (multi-input audit + scored /100) | ours | Scorecard → KB | absorbed as the audit/review skill | `visual-critique/` |
| **emilkowalski/skills** — STANDARDS.md, AUDIT.md, PLAN-TEMPLATE.md, animation-vocabulary | MIT | motion rules/vocab/easings → `motion-and-animation.md` (already in v2) | review-animations / improve-animations *behaviors* | KB in core; behaviors in `interaction-design/` + `visual-critique/` |
| **emil apple-design** | MIT | principles → `design-intelligence.md` | — | `design-core/knowledge/` |
| **VoltAgent/awesome-claude-design** (74 brand DESIGN.md) | MIT | the reference corpus (grows over time) | — | `design-core/knowledge/references/` |
| **jiji262/claude-design-skill** — anti-slop rules, 10-philosophy pack | (verify) | anti-slop + philosophies → `taste-rules.md` / `design-intelligence.md` | — | `design-core/knowledge/` |
| **jiji262 — templates** (react-babel shell, timeline animation engine, device frames), verification.md | (verify) | template assets + verification checklist → KB the landing skill reads | — | `interactive-landing-page/knowledge/` |
| **jiji262 — WebSearch-first product facts** | (verify) | — | a *skill step*: fetch product facts before building (avoid stale/wrong facts) | orchestrator + build skills |
| **Anthropic frontend-design** — named AI-default looks to avoid | Anthropic | anti-default rules → `design-intelligence.md` / anti-boring guardrail | the two-pass self-critique *behavior* baked into the build skill | KB in core; behavior in `ui-design/` |
| **wonjyou/design-audit** — 6-category audit + ASK severity | (verify) | audit categories/severity → `ux-rubric.md` | multi-input critique *behavior* (we already exceed it) | KB in core; behavior in `visual-critique/` |
| **Dammyjay93/interface-design** — 6 directions + `system.md` persistence | (verify) | 6 encoded directions → `design-intelligence.md` | **token-persistence *behavior*: write/read a project `system.md` to prevent design drift across sessions** | KB in core; behavior a `design-core` or `design-ops` skill |
| **unitedcarriers.com decode** (Lenis/GSAP/Barba/Swiper recipe) | (our R&D) | recipe → `landing-craft.md` | reproduced by the landing skill | KB in core; behavior in `interactive-landing-page/` |
| **google-labs-code/design.md** — official DESIGN.md format spec + `@google/design.md` CLI (lint/diff/export/spec) | Apache-2.0 | adopt the DESIGN.md schema (YAML front-matter tokens + sections + `{path.to.token}` refs) as the **canonical format** for our reference corpus AND `system.md` persistence | **deterministic tool steps (Rule 5):** `lint` for WCAG-contrast + broken-ref validation, `export` → Tailwind/DTCG tokens, `diff` → drift/regression | format in `design-core/knowledge/`; CLI steps in build/`visual-critique`/`design-systems`/`design-ops` |
| **nutlope/hallmark** (Together AI, 13k★) — build/audit/redesign/extract-DNA, 20 themes, 57 slop-test gates + pre-emit self-critique | MIT | 57 slop gates → anti-boring guardrail (`taste-rules.md`); 20 themes → `design-intelligence.md`; slop gates → `visual-critique` audit dimensions | **extract-DNA** → the growing-corpus ingestion skill (capture a design you admire into a tagged DESIGN.md reference); redesign-with-different-fingerprint behavior | `design-core/knowledge` + `visual-critique/` + the add-a-reference path — HIGH priority (Phase 0/1) |
| **greensock/gsap-skills** (official GreenSock) — correct GSAP usage (core/timelines/ScrollTrigger/plugins/frameworks/perf) | verify | authoritative GSAP grounding → `motion-and-animation.md` + `landing-craft.md` | — | KB in `interaction-design/` + `interactive-landing-page/` |
| **199-biotechnologies/motion-dev-animations-skill** — Motion.dev (ex-Framer Motion): 120fps, spring, scroll, gestures | verify | Motion/Framer motion patterns → `motion-and-animation.md` | the Motion/Framer emit path (complements GSAP) | `interaction-design/` |
| **freshtechbro/claudedesignskills** — 3D/WebGL/animation (Three.js, GSAP, R3F, Framer, Babylon) | verify | 3D/WebGL patterns → interaction/landing KB | 3D/WebGL build skills | `interaction-design/` + `interactive-landing-page/` |
| **oso95/scroll-world** — scroll-scrubbed 3D camera-flight landing pages (video-scrubbing engine) | MIT | scroll-scrub recipe → `landing-craft.md` (advanced tier) | the WebGL/video-flight landing mode (beyond Lenis/GSAP DOM) | `interactive-landing-page/` (Phase 9) |
| **higgsfield-ai/skills** + **Seedance skills** — AI image/VIDEO generation (30+ models) | verify + **external paid API** | — | OPTIONAL asset-generation step (hero imagery, video backgrounds, motion graphics) — the backend scroll-world uses | `designer-toolkit/` + `interactive-landing-page/` (Phase 9, gated behind API availability — NOT core UI logic; YAGNI unless AI-generated media is wanted) |

**Explicitly-covered capabilities discussed (checklist):** multi-input audit ✓, scored /100
review ✓, zero-assumption gate ✓, growing corpus + combinatorial synthesis ✓, anti-slop /
anti-default rules (jiji262 + Anthropic) ✓, live WebSearch for product facts (jiji262) ✓,
`system.md` token persistence (Dammyjay93) ✓, motion KB + reduced-motion (emil) ✓,
interactive-landing craft (Lenis/GSAP) ✓, 9 stage plugins ✓, orchestrator + individual
installable plugins ✓, canonical DESIGN.md format + deterministic lint/export/diff CLI
(google-labs-code, Apache-2.0) ✓ — with lint as the deterministic WCAG-contrast gate. Anything an upstream file does that isn't listed here must be added to
the coverage manifest at its phase, not silently dropped (Rule 12).

## Licensing

Owl-Listener MIT (© 2026 MC Dean) — confirmed. emil MIT, VoltAgent MIT — confirmed.
google-labs-code/design.md **Apache-2.0** — confirmed (permissive; retain the Apache
NOTICE + attribution when adopting the format/CLI). Distill + credit (never wholesale-copy);
`NOTICE` + per-doc `## Sources`; the coverage manifest doubles as the attribution ledger.
Re-verify jiji262 / julianoczkowski / design-audit / Dammyjay93 licenses before distilling
any of their content (open item).

## Phasing (each phase = its own spec/plan/build)

- **Phase 0 — Foundation:** marketplace scaffold, `design-core` (KB migrated from v2 +
  landing-craft), the orchestrator skill + zero-assumption gate + routing, coverage-manifest
  tooling, decide v2 deprecation. Deliverable: orchestrator routes to the two absorbed
  skills (ui-design, visual-critique) end-to-end.
- **Phases 1–8 — Stage plugins:** one plugin per remaining stage, distilled from
  Owl-Listener + v2 assets, each with its coverage manifest and evals. Order by leverage:
  visual-critique, ui-design (absorb v2 first) → interaction-design → ux-strategy →
  design-systems → design-research → prototyping-testing → design-ops → designer-toolkit.
- **Phase 9 — interactive-landing-page:** the net-new premium builder + real-browser
  verification + the landing-craft recipe.

## Success criteria

- One orchestrator entry that routes any design request through the right stage(s) with
  the zero-assumption gate intact.
- Every stage plugin installable standalone (pulls `design-core`); full-suite install works.
- Any-input audit (URL/screenshot/source/Figma) → scored /100 fix list.
- A generated interactive landing page that reproduces the Lenis/GSAP craft tier and passes
  the adversarial ≥90 gate with reduced-motion support.
- Coverage manifest shows every Owl-Listener design-practice skill accounted for.
- **Growing-corpus + synthesis:** a new reference can be added via the documented path
  (drop-in → sync → indexed) with no skill-code change; a build blends ≥2 distinct sources
  with named provenance and never clones a single reference verbatim.

## Testing / verification (Rule 9)

- Per-stage eval fixtures (as in v2): defect fixtures for critique, token-reuse scan,
  zero-assumption gate, planning pipeline, landing-craft acceptance (Lenis/GSAP present +
  reduced-motion + ≥90 score).
- Coverage test: every upstream skill path classified in the manifest.

## Open items (resolve during phase design)

1. v2 deprecation vs coexistence — pick one before Phase 0 ships (Rule 7).
2. Orchestrator's cross-plugin skill discovery/call mechanism in the target harness
   (how one plugin's skill invokes another plugin's skill) — verify feasibility.
3. Production-framework target for interactive-landing-page (Next.js vs Vite+React vs
   framework-agnostic HTML+GSAP) — decide in Phase 9 design.
4. Licenses of the non-MIT-confirmed upstreams before distilling their content.
   Confirmed: Owl-Listener MIT, emil MIT, VoltAgent MIT, google-labs Apache-2.0,
   **nutlope/hallmark MIT, oso95/scroll-world MIT**. To verify: greensock/gsap-skills,
   199-biotechnologies/motion-dev-animations-skill, freshtechbro/claudedesignskills,
   higgsfield-ai/skills + Seedance skills, jiji262, julianoczkowski, design-audit,
   Dammyjay93.
5. **Media-asset generation (Higgsfield / Seedance)** needs external paid APIs and is
   NOT UI-design logic — decide whether AI-generated hero imagery/video is in scope for
   the landing tier, or left as an optional, availability-gated step (default: optional).
6. Corpus retrieval mechanism for synthesis: tag-filter + model judgment over markdown
   (no infra, recommended) vs an embedding/semantic index (scales to a large corpus but
   adds tooling). Start with tag-filter; revisit if the corpus outgrows a linear index.

## Out of scope (YAGNI)

- The other four Owl-Listener collections (only design-practice's 9 plugins are in scope).
- Rebuilding `ui-ux-pro-max` / `frontend-design`.
- A 1:1 copy of Owl-Listener — we distill and redesign, not vendor wholesale.
