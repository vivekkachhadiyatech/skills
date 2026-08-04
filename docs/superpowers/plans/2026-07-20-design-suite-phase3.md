# Design Suite — Phase 3 (Method Plugins) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the five design-method plugins (design-research, ux-strategy, prototyping-testing, design-ops, designer-toolkit), wire the orchestrator to route to them, migrate the last KB doc out of `ui-ux-studio`, and delete the emptied plugin — completing the nine-stage coverage.

**Architecture:** Five self-contained plugins under `plugins/design/`, each with authored (first-party, distilled) knowledge + one or more skills + an eval. These are prose/method plugins with low external risk. `prototyping-testing` delegates contrast to `quality-gate`; `design-ops` delegates scored audits to `visual-critique` (cross-plugin skill calls, never file paths). The orchestrator's route table gains the five stages. `ux-strategy` absorbs the last v2 KB doc (`product-and-ux-strategy.md`); after that, `ui-ux-studio` is deleted.

**Tech Stack:** Claude Code plugin/skill format; markdown knowledge; cross-plugin skill calls + `dependencies`; no runtime app code.

## Global Constraints

- Branch `feat/design-suite-phase3` (already created). Commits: NO AI attribution (Rule 20).
- Spec: `docs/superpowers/specs/2026-07-19-design-suite-master-v2.md` (Phase 3 of its build order + the "methodological depth" gap #5).
- **Cross-plugin = skill calls, never file paths.** Reference other plugins as `/plugin:skill`; declare `dependencies` in plugin.json. NEVER `../../<other-plugin>/...`.
- **Sourcing policy (spec-locked):** distill + credit; NO vendored upstream files. **wonjyou/design-audit UNLICENSED — re-express its heuristic methodology from PRIMARY sources only** (Nielsen 1994 "10 Usability Heuristics"; Fitts 1954; Hick 1952). Owl-Listener (MIT) — distill structure/coverage; net-new methodological depth (runnable interview protocol, survey methodology, moderated usability test with SUS/SEQ, competitive-analysis procedure, worked experience-map/service-blueprint) is first-party.
- **Determinism:** `prototyping-testing`'s heuristic eval delegates contrast/a11y to `quality-gate:gate` (never self-attested). `design-ops`'s scored audit delegates to `visual-critique:critique`.
- **Evidence-grounding guardrail:** research/strategy skills must cite evidence or explicitly flag an inference as an assumption (never present a guess as a finding — Rule 1/12).
- Plugins: `plugins/design/{design-research,ux-strategy,prototyping-testing,design-ops,designer-toolkit}/`; register each in root `.claude-plugin/marketplace.json`. Thin-skill: frontmatter EXACTLY name+description; read `../knowledge/*.md`.
- Migrate `product-and-ux-strategy.md` (`git mv` from `ui-ux-studio/skills/knowledge/`) → `ux-strategy/skills/knowledge/`. After migration, delete the whole `plugins/design/ui-ux-studio/` directory (its build/review skills are absorbed into ui-design/visual-critique; nothing else references it) — Rule 18, but the plan authorizes it and it's already unregistered.
- A/B statistical testing + moderated-study logistics are OUT OF SCOPE (documented known gap in prototyping-testing).

---

### Task 1: `ux-strategy` plugin (scaffold + migrate KB + skills + eval)

**Files:**
- Create: `plugins/design/ux-strategy/.claude-plugin/plugin.json`, `NOTICE`, `README.md`
- Move: `plugins/design/ui-ux-studio/skills/knowledge/product-and-ux-strategy.md` → `plugins/design/ux-strategy/skills/knowledge/product-and-ux-strategy.md`
- Create: `plugins/design/ux-strategy/skills/knowledge/strategy-methods.md`
- Create: `plugins/design/ux-strategy/skills/ux-strategy/SKILL.md`
- Create: `plugins/design/ux-strategy/evals/strategy/EXPECTED.md`, `evals/README.md`
- Modify: `.claude-plugin/marketplace.json`

- [ ] **Step 1: plugin.json** (name `ux-strategy`, MIT, no cross-plugin deps, keywords design/ux/strategy/ia).
- [ ] **Step 2: NOTICE** — our v2 product-and-ux-strategy (MIT); Owl-Listener taxonomy distilled (MIT); julianoczkowski IA (Apache). No vendored files.
- [ ] **Step 3: README** ≤50 lines.
- [ ] **Step 4: git mv `product-and-ux-strategy.md`** into `ux-strategy/skills/knowledge/` (create dir; preserve history).
- [ ] **Step 5: `strategy-methods.md`** — net-new first-party methods: a `## Competitive analysis` procedure (feature/positioning/UX teardown steps + a comparison-matrix shape), `## Experience map` (a worked lanes×phases template), `## Service blueprint` (frontstage/backstage/support lines), `## Design principles` (how to author 3–5 testable principles), `## Information architecture` (sitemap + nav model + card-sort synthesis). Concrete steps, not vague. `## Sources` (first-party + Owl-Listener structure + julianoczkowski IA).
- [ ] **Step 6: `ux-strategy/SKILL.md`** — frontmatter `name: ux-strategy` + description (shape product direction: competitive analysis, principles, experience/service maps, IA). Body sections: `## Evidence-grounding gate` (cite evidence or flag as assumption), `## Route` (pick the method from `../knowledge/strategy-methods.md` + `product-and-ux-strategy.md`), `## Produce` (run the chosen method to a concrete artifact). Thin (reads knowledge).
- [ ] **Step 7: eval** — prompt "competitive analysis of 3 note-taking apps + a positioning recommendation" → EXPECTED asserts a comparison matrix + positioning rec + evidence-or-assumption labeling (no ungrounded claims).
- [ ] **Step 8: register in marketplace** — `{ "name": "ux-strategy", "source": "./plugins/design/ux-strategy", "description": "Product direction: competitive analysis, design principles, experience/service maps, IA." }`.
- [ ] **Step 9: Verify + Commit**

Run: `python3 -c "import json,os;p=json.load(open('plugins/design/ux-strategy/.claude-plugin/plugin.json'));assert p['name']=='ux-strategy';assert os.path.isfile('plugins/design/ux-strategy/skills/knowledge/product-and-ux-strategy.md');print('ok')"` → `ok`
Run: `grep -E '^## (Evidence-grounding gate|Route|Produce)' plugins/design/ux-strategy/skills/ux-strategy/SKILL.md | wc -l` → `3`
```bash
git add plugins/design/ux-strategy plugins/design/ui-ux-studio .claude-plugin/marketplace.json
git commit -m "feat: ux-strategy plugin (migrate product-and-ux-strategy, net-new strategy methods, eval)"
```

---

### Task 2: `design-research` plugin (scaffold + knowledge + skills + eval)

**Files:**
- Create: `plugins/design/design-research/.claude-plugin/plugin.json`, `NOTICE`, `README.md`
- Create: `plugins/design/design-research/skills/knowledge/research-methods.md`
- Create: `plugins/design/design-research/skills/discover/SKILL.md`
- Create: `plugins/design/design-research/evals/research/EXPECTED.md`, `evals/README.md`
- Modify: `.claude-plugin/marketplace.json`

- [ ] **Step 1–3: scaffold** (plugin.json name `design-research` MIT no deps; NOTICE — Owl-Listener distilled MIT + wonjyou heuristics RE-DERIVED from primary sources, never copied, UNLICENSED noted + Nielsen/Fitts/Hick cited; README ≤50 lines).
- [ ] **Step 4: `research-methods.md`** — net-new first-party depth:
  - `## Personas & empathy maps` (evidence-based persona template; empathy-map quadrants).
  - `## Journey maps & JTBD` (phases×lanes journey; jobs-to-be-done statement form).
  - `## Interviews` (a RUNNABLE semi-structured protocol: opening, warm-up, core open questions, laddering, close; do/don't — no leading questions).
  - `## Surveys` (question-type selection, sample-size rule-of-thumb, bias avoidance).
  - `## Usability testing & heuristics` (moderated test protocol with tasks + think-aloud + SUS/SEQ scoring; the 10 Nielsen heuristics RE-DERIVED from Nielsen 1994; Fitts's law + Hick's law stated from primary sources). `## Sources` (Nielsen 1994, Fitts 1954, Hick 1952 primary; Owl-Listener structure; first-party).
- [ ] **Step 5: `discover/SKILL.md`** — frontmatter `name: discover` + description (run design research: personas, journeys/JTBD, interviews, surveys, usability + heuristic eval). Body: `## Evidence-grounding gate` (cite evidence or flag assumption — no fabricated user quotes/data), `## Method` (pick from `../knowledge/research-methods.md`), `## Produce` (concrete artifact/protocol). Thin.
- [ ] **Step 6: eval** — prompt "write an interview protocol to learn why users abandon our onboarding" → EXPECTED asserts a runnable semi-structured protocol (open questions, no leading questions), and the evidence gate (no invented findings).
- [ ] **Step 7: register + Verify + Commit**

Run: `grep -qi 'nielsen\|fitts\|hick' plugins/design/design-research/skills/knowledge/research-methods.md && grep -qi 'leading question' plugins/design/design-research/skills/knowledge/research-methods.md && echo OK` → `OK`
```bash
git add plugins/design/design-research .claude-plugin/marketplace.json
git commit -m "feat: design-research plugin (first-party methods, heuristics re-derived from primary sources, eval)"
```

---

### Task 3: `prototyping-testing` plugin (scaffold + knowledge + skills + eval)

**Files:**
- Create: `plugins/design/prototyping-testing/.claude-plugin/plugin.json` (deps `["quality-gate"]`), `NOTICE`, `README.md`
- Create: `plugins/design/prototyping-testing/skills/knowledge/testing-methods.md`
- Create: `plugins/design/prototyping-testing/skills/{prototype,heuristic-eval,verify}/SKILL.md`
- Create: `plugins/design/prototyping-testing/evals/heuristic-eval/EXPECTED.md`, `evals/README.md`
- Modify: `.claude-plugin/marketplace.json`

- [ ] **Step 1–3: scaffold** (plugin.json name `prototyping-testing`, `dependencies: ["quality-gate"]`; NOTICE — Owl-Listener MIT + wonjyou heuristics RE-DERIVED from primary + Nielsen cited; README).
- [ ] **Step 4: `testing-methods.md`** — `## Prototyping fidelity ladder` (paper → wireframe → hi-fi → coded; when each), `## Heuristic evaluation` (Nielsen 10 re-derived + a severity scale: 0–4), `## Verification` (browser QA via chrome-devtools Lighthouse). Note A/B statistics + moderated-study logistics are OUT OF SCOPE. `## Sources` (Nielsen 1994 primary; first-party).
- [ ] **Step 5: skills** — `prototype/SKILL.md` (name: prototype; fidelity ladder → produce the right-fidelity prototype). `heuristic-eval/SKILL.md` (name: heuristic-eval; run Nielsen-10 eval with 0–4 severity; **DELEGATE contrast/a11y to `quality-gate:gate`** — never self-attest). `verify/SKILL.md` (name: verify; browser QA — Lighthouse via chrome-devtools; report a11y/perf findings deterministically).
- [ ] **Step 6: eval** — prompt "heuristic-eval this checkout page" → EXPECTED asserts Nielsen-10 findings with 0–4 severity AND contrast/a11y sourced from `quality-gate:gate` (not model-estimated); A/B is reported out-of-scope if asked.
- [ ] **Step 7: register + Verify + Commit**

Run: `python3 -c "import json;p=json.load(open('plugins/design/prototyping-testing/.claude-plugin/plugin.json'));assert p['dependencies']==['quality-gate'];print('ok')"` → `ok`
Run: `grep -q 'quality-gate:gate' plugins/design/prototyping-testing/skills/heuristic-eval/SKILL.md && echo OK` → `OK`
```bash
git add plugins/design/prototyping-testing .claude-plugin/marketplace.json
git commit -m "feat: prototyping-testing plugin (fidelity ladder, heuristic-eval delegating to quality-gate, verify)"
```

---

### Task 4: `design-ops` plugin (scaffold + knowledge + skills + eval)

**Files:**
- Create: `plugins/design/design-ops/.claude-plugin/plugin.json` (deps `["visual-critique"]`), `NOTICE`, `README.md`
- Create: `plugins/design/design-ops/skills/knowledge/ops-methods.md`
- Create: `plugins/design/design-ops/skills/{handoff,design-debt}/SKILL.md`
- Create: `plugins/design/design-ops/evals/handoff/EXPECTED.md`, `evals/README.md`
- Modify: `.claude-plugin/marketplace.json`

- [ ] **Step 1–3: scaffold** (plugin.json name `design-ops`, `dependencies: ["visual-critique"]`; NOTICE — Owl-Listener MIT + our v2 fail-loud/handoff patterns + interface-design deslop tells re-expressed; README).
- [ ] **Step 4: `ops-methods.md`** — `## Critique frameworks` (structured critique format), `## Handoff specs` (dev-ready handoff checklist: tokens, states, breakpoints, a11y), `## Design debt` (a debt-ledger convention: what/where/severity/fix), `## Drift detection` (compare against the project system.md / DESIGN.md; note design.md `diff` as the deterministic tool). `## Sources` (first-party + Owl-Listener + design.md).
- [ ] **Step 5: skills** — `handoff/SKILL.md` (name: handoff; produce a dev-ready handoff spec; a scored audit of the design is DELEGATED to `visual-critique:critique`). `design-debt/SKILL.md` (name: design-debt; harvest/track design debt into a ledger; drift vs system.md).
- [ ] **Step 6: eval** — prompt "produce a handoff spec for this component + audit it" → EXPECTED asserts a handoff checklist AND the audit is via `visual-critique:critique` (not self-scored).
- [ ] **Step 7: register + Verify + Commit**

Run: `python3 -c "import json;p=json.load(open('plugins/design/design-ops/.claude-plugin/plugin.json'));assert p['dependencies']==['visual-critique'];print('ok')"` → `ok`
Run: `grep -q 'visual-critique:critique' plugins/design/design-ops/skills/handoff/SKILL.md && echo OK` → `OK`
```bash
git add plugins/design/design-ops .claude-plugin/marketplace.json
git commit -m "feat: design-ops plugin (handoff specs, design-debt ledger, audit via visual-critique)"
```

---

### Task 5: `designer-toolkit` plugin (scaffold + knowledge + skills + eval)

**Files:**
- Create: `plugins/design/designer-toolkit/.claude-plugin/plugin.json`, `NOTICE`, `README.md`
- Create: `plugins/design/designer-toolkit/skills/knowledge/toolkit-methods.md`
- Create: `plugins/design/designer-toolkit/skills/toolkit/SKILL.md`
- Create: `plugins/design/designer-toolkit/evals/toolkit/EXPECTED.md`, `evals/README.md`
- Modify: `.claude-plugin/marketplace.json`

- [ ] **Step 1–3: scaffold** (plugin.json name `designer-toolkit` MIT no deps; NOTICE — frontend-design UX-writing Apache + jiji262 deck patterns MIT distilled + first-party; README).
- [ ] **Step 4: `toolkit-methods.md`** — `## Design rationale` (how to justify decisions: problem→option→tradeoff→choice), `## Presentations/decks` (a design-review deck structure), `## Case studies` (STAR-style narrative: context→role→process→outcome), `## UX writing` (microcopy rules: verbs, clarity, error messages, empty states — first-party + frontend-design distilled). `## Sources`.
- [ ] **Step 5: `toolkit/SKILL.md`** — frontmatter `name: toolkit` + description (design rationale, decks, case studies, UX writing). Body: `## Route` (pick the deliverable from `../knowledge/toolkit-methods.md`), `## Produce` (concrete artifact). Thin.
- [ ] **Step 6: eval** — prompt "write UX microcopy for a failed-payment error state" → EXPECTED asserts actionable, non-blaming error copy (says what happened + what to do next), per the UX-writing rules.
- [ ] **Step 7: register + Verify + Commit**

Run: `grep -E '^## (Design rationale|UX writing)' plugins/design/designer-toolkit/skills/knowledge/toolkit-methods.md | wc -l` → `>=2`
```bash
git add plugins/design/designer-toolkit .claude-plugin/marketplace.json
git commit -m "feat: designer-toolkit plugin (rationale, decks, case studies, UX writing)"
```

---

### Task 6: Wire orchestrator to the new stages + delete `ui-ux-studio`

**Files:**
- Modify: `plugins/design/orchestrator/skills/orchestrate/SKILL.md` (`## Classify + route` route table)
- Modify: `plugins/design/orchestrator/.claude-plugin/plugin.json` (dependencies)
- Delete: `plugins/design/ui-ux-studio/` (whole directory)

- [ ] **Step 1: extend the route table.** In `## Classify + route`, add routes: research/personas/journeys/interviews/usability → `/design-research:discover`; strategy/competitive-analysis/IA/principles → `/ux-strategy:ux-strategy`; prototype → `/prototyping-testing:prototype`; heuristic-eval → `/prototyping-testing:heuristic-eval`; motion → `/interaction-motion:motion`; handoff/design-debt → `/design-ops:handoff` / `/design-ops:design-debt`; rationale/deck/case-study/UX-writing → `/designer-toolkit:toolkit`. Update the "not-yet-installed stage" clause — only genuinely-absent stages (interactive-landing-page, media-asset) remain unavailable. Cross-plugin = skill calls.
- [ ] **Step 2: update orchestrator dependencies** — add the new plugins it routes to: `dependencies` becomes `["ui-design","visual-critique","design-systems","interaction-motion","design-research","ux-strategy","prototyping-testing","design-ops","designer-toolkit"]`.
- [ ] **Step 3: delete `ui-ux-studio`.** Confirm it holds nothing un-migrated (product-and-ux-strategy moved in Task 1; motion moved in Phase 2; ux-rubric/taste-rules/design-intelligence moved in Phase 1; the ui-ux-build/ui-ux-review skills are absorbed into ui-design/visual-critique). Then `git rm -r plugins/design/ui-ux-studio`. It is already unregistered from the marketplace (Phase 1), so no marketplace change for it.
- [ ] **Step 4: Verify + Commit**

Run: `python3 -c "import json;names=[p['name'] for p in json.load(open('.claude-plugin/marketplace.json'))['plugins']];assert 'ui-ux-studio' not in names;print('marketplace clean')"` → `marketplace clean`
Run: `ls plugins/design/ui-ux-studio 2>&1 | grep -q 'No such' && echo DELETED` → `DELETED`
Run: `grep -q 'design-research:discover' plugins/design/orchestrator/skills/orchestrate/SKILL.md && grep -q 'ux-strategy:ux-strategy' plugins/design/orchestrator/skills/orchestrate/SKILL.md && echo OK` → `OK`
Run: `python3 -c "import json;d=set(json.load(open('plugins/design/orchestrator/.claude-plugin/plugin.json'))['dependencies']);assert {'design-research','ux-strategy','prototyping-testing','design-ops','designer-toolkit'} <= d;print('deps ok')"` → `deps ok`
```bash
git add plugins/design/orchestrator plugins/design/ui-ux-studio
git commit -m "feat: route orchestrator to the method plugins; delete absorbed ui-ux-studio"
```

---

### Task 7: Docs — REFERENCES + HANDOFF + full marketplace sanity

**Files:**
- Modify: `REFERENCES.md`, `docs/HANDOFF.md`

- [ ] **Step 1: REFERENCES** — update "Used in" for Owl-Listener (→ the 5 method plugins), wonjyou (→ prototyping-testing/design-research, re-expressed), julianoczkowski (→ ux-strategy), frontend-design UX-writing (→ designer-toolkit), our product-and-ux-strategy (→ ux-strategy). Remove any ui-ux-studio "Used in" path (deleted). Keep accurate.
- [ ] **Step 2: HANDOFF** — State (Phase 3 built: 5 method plugins; orchestrator routes all 9 stages; ui-ux-studio DELETED; 12 marketplace plugins now — system-design-skills + 11 design), Verified (eval acceptances: ux-strategy competitive-analysis w/ evidence-grounding; design-research runnable interview protocol; prototyping-testing heuristic-eval delegates contrast to quality-gate; design-ops handoff audits via visual-critique; designer-toolkit actionable error copy; orchestrator routes to all method plugins), Next (Phase 4: interactive-landing-page (Lenis/GSAP) + optional media-asset — the last phase), Resume (branch, master spec, this plan, run evals).
- [ ] **Step 3: Verify + Commit**

Run: `python3 -c "import json,os;m=json.load(open('.claude-plugin/marketplace.json'));print('plugins:',len(m['plugins']));[print(p['name'],'OK' if os.path.isfile(p['source']+'/.claude-plugin/plugin.json') else 'MISSING') for p in m['plugins']]"` → all OK, 12 plugins
Run: `grep -qi 'design-research\|ux-strategy\|designer-toolkit' REFERENCES.md && echo OK` → `OK`
```bash
git add REFERENCES.md docs/HANDOFF.md
git commit -m "docs: document Phase 3 method plugins; update references ledger and handoff"
```

---

## Self-Review

**Spec coverage (Phase 3 of v2 master spec):**
- design-research (personas/journeys/interviews/usability/surveys; heuristics re-derived from primary; evidence-grounding) → Task 2. ✅
- ux-strategy (competitive analysis, principles, experience/service maps, IA; migrates product-and-ux-strategy) → Task 1. ✅
- prototyping-testing (fidelity ladder, heuristic-eval delegating contrast to quality-gate, verify; A/B out-of-scope) → Task 3. ✅
- design-ops (handoff specs, design-debt/drift, audit via visual-critique) → Task 4. ✅
- designer-toolkit (rationale, decks, case studies, UX writing) → Task 5. ✅
- Orchestrator routes to all 9 stages + ui-ux-studio deleted → Task 6. ✅
- Gap #5 methodological depth (runnable interview protocol, survey methodology, moderated usability w/ SUS/SEQ, competitive-analysis, experience-map/service-blueprint) → Tasks 1–3, first-party. ✅
- Sourcing (wonjyou re-derived from primary, no vendored files, evidence-grounding) → Global Constraints + Task 2/3 NOTICEs. ✅
- Determinism (heuristic-eval → quality-gate; design-ops audit → visual-critique) → Tasks 3, 4. ✅

**Placeholder scan:** No TBD/TODO. Bundled per-plugin tasks specify exact frontmatter + section lists + verify greps + eval assertions; cross-plugin references are `/plugin:skill` calls (never file paths); the delete is authorized + guarded by an emptiness confirmation.

**Type/name consistency:** plugin names (design-research/ux-strategy/prototyping-testing/design-ops/designer-toolkit), skill names (discover/ux-strategy/prototype/heuristic-eval/verify/handoff/design-debt/toolkit), cross-plugin calls (`quality-gate:gate`, `visual-critique:critique`, and the orchestrator's routes), and `dependencies` arrays match the calls each plugin makes. Orchestrator deps updated to include all routed plugins.

**Deletion note:** `ui-ux-studio` deletion (Task 6) is confirmed safe — every KB doc and capability was migrated/absorbed across Phases 1–3; it's already unregistered; git history preserves it.
