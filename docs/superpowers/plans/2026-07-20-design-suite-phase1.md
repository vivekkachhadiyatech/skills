# Design Suite — Phase 1 (Core Build→Score Loop) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the core design loop on the Phase-0 foundations — `visual-critique` (multi-input audit + scored /100, contrast delegated to quality-gate), `ui-design` (combinatorial-synthesis build that CALLS retrieve + critique + gate and never self-grades), and `orchestrator` (zero-assumption routing + adversarial build→score→refine) — absorbing v2's two skills and unregistering the superseded `ui-ux-studio`.

**Architecture:** Three self-contained plugins under `plugins/design/`. The determinism contract is enforced by cross-plugin SKILL CALLS: `ui-design` calls `design-references:retrieve` for references, `visual-critique:critique` to score, and `quality-gate:gate` for contrast — it never reads a rubric or attests contrast. `visual-critique` owns the rubric but delegates contrast/a11y to `quality-gate`. `orchestrator` routes and runs the adversarial loop. v2 KB is migrated to owning plugins via git mv.

**Tech Stack:** Claude Code plugin/skill format; markdown knowledge; cross-plugin skill invocation (`/plugin:skill`) + `dependencies` in plugin.json; chrome-devtools MCP for URL input; no runtime app code.

## Global Constraints

- Branch `feat/design-suite-phase1` (already created). Commits: NO AI attribution (Rule 20).
- Spec: `docs/superpowers/specs/2026-07-19-design-suite-master-v2.md` (Phase 1 of its build order).
- **Determinism contract (hard):** a builder NEVER reads a scorecard/rubric and NEVER self-attests contrast. `ui-design` CALLS `visual-critique:critique` to score and `quality-gate:gate` for contrast. `visual-critique` computes contrast/a11y via `quality-gate:gate`, model-scores only judgment dimensions. A regression eval fails if any build emits a self-scored contrast claim.
- **Cross-plugin = skill calls, never file paths.** Reference other plugins as `/plugin:skill` and declare `dependencies` in plugin.json. NEVER reference `../../<other-plugin>/...` files (breaks at install).
- **Combinatorial synthesis (hard):** `ui-design` blends ≥2 distinct references (from `design-references:retrieve`) and names provenance; cloning one reference verbatim is a violation.
- **Sourcing policy:** distill (transcribe concrete rules) + credit; depend on tools/libs; no vendored upstream files. **wonjyou/design-audit is UNLICENSED — re-express methodology from primary sources only, never copy.**
- Plugins: `plugins/design/{visual-critique,ui-design,orchestrator}/`, each `.claude-plugin/plugin.json`; register in root `.claude-plugin/marketplace.json`. Thin-skill: frontmatter EXACTLY name+description; read `../knowledge/*.md`.
- v2 KB migration via `git mv` (preserve history): `ux-rubric.md`→visual-critique; `taste-rules.md`+`design-intelligence.md`→ui-design. `motion-and-animation.md` + `product-and-ux-strategy.md` STAY in ui-ux-studio (homes are Phase 2/3) — documented as a holding pen.

---

### Task 1: `visual-critique` scaffold + register + migrate ux-rubric

**Files:**
- Create: `plugins/design/visual-critique/.claude-plugin/plugin.json`, `NOTICE`, `README.md`
- Modify: `.claude-plugin/marketplace.json`
- Move: `plugins/design/ui-ux-studio/skills/knowledge/ux-rubric.md` → `plugins/design/visual-critique/skills/knowledge/ux-rubric.md`

- [ ] **Step 1: plugin.json**
```json
{
  "name": "visual-critique",
  "version": "0.1.0",
  "description": "Multi-input UI/UX audit for the design suite: review a live URL, screenshot, source, or Figma into a prioritized findings table and a 12-category /100 scorecard. Contrast and accessibility are computed by quality-gate (never self-attested); only judgment dimensions are model-scored. Owns the review rubric; called by ui-design and the orchestrator.",
  "author": { "name": "Pranav Dalal", "email": "Pdalal@officebeacon.com" },
  "keywords": ["design", "ux", "audit", "critique", "accessibility", "review"],
  "license": "MIT",
  "dependencies": ["quality-gate"]
}
```

- [ ] **Step 2: NOTICE** — our v2 ui-ux-review (MIT, ours); wonjyou/design-audit methodology re-expressed from primary sources (UNLICENSED — not copied); credit + note. No vendored files.

- [ ] **Step 3: README** ≤50 lines: what it does, the scored mode, contrast-via-quality-gate, `## Sources`.

- [ ] **Step 4: git mv ux-rubric.md** into `visual-critique/skills/knowledge/` (create dir; preserve history).

- [ ] **Step 5: register in marketplace** — add entry `{ "name": "visual-critique", "source": "./plugins/design/visual-critique", "description": "Multi-input UI audit → prioritized findings + 12-category /100; contrast via quality-gate." }` — do not modify existing entries.

- [ ] **Step 6: Verify + Commit**

Run: `python3 -c "import json,os;m=json.load(open('.claude-plugin/marketplace.json'));p=json.load(open('plugins/design/visual-critique/.claude-plugin/plugin.json'));assert p['name']=='visual-critique' and p['dependencies']==['quality-gate'];assert os.path.isfile('plugins/design/visual-critique/skills/knowledge/ux-rubric.md');print('ok')"`
Expected: `ok`
```bash
git add plugins/design/visual-critique plugins/design/ui-ux-studio .claude-plugin/marketplace.json
git commit -m "feat: scaffold visual-critique plugin, migrate ux-rubric, register"
```

---

### Task 2: `visual-critique` `critique` skill (absorb v2 review; contrast via quality-gate)

**Files:**
- Create: `plugins/design/visual-critique/skills/critique/SKILL.md`

**Interfaces:**
- Consumes: `../knowledge/ux-rubric.md` (+ its `## Scorecard`); CALLS `quality-gate:gate`.
- Produces: `visual-critique:critique` — multi-input audit + 12-cat /100; contrast from quality-gate.

- [ ] **Step 1: Port + rewire the v2 skill.** Read the shipped v2 review at `plugins/design/ui-ux-studio/skills/ui-ux-review/SKILL.md`; port its `## Input router` (URL→chrome-devtools; image→Read; code→Read/Grep/Glob; Figma→Figma MCP), `## Rubric`, `## Output` (findings table), `## Scored mode` (12-cat /100) into the new skill. Frontmatter verbatim:
```yaml
---
name: critique
description: "Use to review, audit, or critique a given UI/UX — live URL/localhost, screenshot, source, or Figma — for a prioritized findings table and/or a 12-category /100 score. Contrast and accessibility come from quality-gate (deterministic), only judgment dimensions are model-scored. Not for building UI (use ui-design)."
---
```
- [ ] **Step 2: Enforce the contract.** Add to `## Scored mode` + `## Rubric`: the Accessibility + Color/contrast dimensions are scored from `quality-gate:gate` output (INVOKE the `quality-gate:gate` skill on the input's tokens/DESIGN.md or, for a URL, its Lighthouse pass) — the model NEVER estimates contrast when the gate is available; if unavailable, say so (fail-loud). Judgment dimensions (hierarchy, flow, trust, etc.) are model-scored. Add an `## Adversarial pass`: after the first score, a second independent pass tries to REFUTE the top findings; keep only those that survive.
- [ ] **Step 3: Verify + Commit**

Run: `python3 -c "import re;t=open('plugins/design/visual-critique/skills/critique/SKILL.md').read();assert 'name: critique' in re.match(r'^---\n(.*?)\n---',t,re.S).group(1);print('ok')"` → `ok`
Run: `grep -E '^## (Input router|Rubric|Output|Scored mode|Adversarial pass)' plugins/design/visual-critique/skills/critique/SKILL.md | wc -l` → `>=5`
Run: `grep -q 'quality-gate:gate' plugins/design/visual-critique/skills/critique/SKILL.md && echo OK` → `OK`
```bash
git add plugins/design/visual-critique/skills/critique
git commit -m "feat: visual-critique critique skill (absorb v2 review, contrast via quality-gate, adversarial pass)"
```

---

### Task 3: `visual-critique` eval + acceptance

**Files:**
- Create: `plugins/design/visual-critique/evals/critique-bad-ui/{index.html,EXPECTED.md}`, `evals/README.md`

- [ ] **Step 1: bad-UI fixture** — a small HTML page with known defects (light-gray text on white failing contrast, no hierarchy, unlabeled input, no focus, tap target < 44px). ~40 lines.
- [ ] **Step 2: EXPECTED.md** — assert `critique` flags each defect at ≥ its severity; AND the contrast finding comes from `quality-gate:gate` (deterministic), NOT a model estimate. Scored mode returns a /100 with Accessibility scored from the gate.
- [ ] **Step 3: README** — how to run; SKIP note if a tool is unavailable.
- [ ] **Step 4: Verify + Commit**

Run: `ls plugins/design/visual-critique/evals/critique-bad-ui/{index.html,EXPECTED.md} && grep -qi 'quality-gate\|contrast\|/100' plugins/design/visual-critique/evals/critique-bad-ui/EXPECTED.md && echo OK` → `OK`
```bash
git add plugins/design/visual-critique/evals
git commit -m "test: visual-critique eval (defect catch + contrast from quality-gate)"
```
- [ ] **Step 5: Acceptance (controller)** — invoke `critique` on the fixture; confirm defects caught + the contrast finding is gate-sourced (deterministic), not model-estimated.

---

### Task 4: `ui-design` scaffold + register + migrate taste-rules + design-intelligence

**Files:**
- Create: `plugins/design/ui-design/.claude-plugin/plugin.json`, `NOTICE`, `README.md`
- Modify: `.claude-plugin/marketplace.json`
- Move: `plugins/design/ui-ux-studio/skills/knowledge/{taste-rules.md,design-intelligence.md}` → `plugins/design/ui-design/skills/knowledge/`

- [ ] **Step 1: plugin.json**
```json
{
  "name": "ui-design",
  "version": "0.1.0",
  "description": "Build or redesign UI — page, component, screen, or layout — as an ORIGINAL design blended from ≥2 references (never a single-brand clone). Retrieves references from design-references, applies craft + anti-boring rules, has a genre gate (product vs marketing) and a data-viz sub-skill, scores itself by CALLING visual-critique, and validates contrast via quality-gate. Never self-grades.",
  "author": { "name": "Pranav Dalal", "email": "Pdalal@officebeacon.com" },
  "keywords": ["design", "ui", "frontend", "synthesis", "data-viz"],
  "license": "MIT",
  "dependencies": ["design-references", "visual-critique", "quality-gate"]
}
```
- [ ] **Step 2: NOTICE** — our v2 ui-ux-build + taste-rules + design-intelligence (MIT); Hallmark rules (MIT), frontend-design anti-default (Apache) distilled; no vendored files.
- [ ] **Step 3: README** ≤50 lines.
- [ ] **Step 4: git mv taste-rules.md + design-intelligence.md** into `ui-design/skills/knowledge/`.
- [ ] **Step 5: register in marketplace** — `{ "name": "ui-design", "source": "./plugins/design/ui-design", "description": "Reference-blended UI build; calls design-references + visual-critique + quality-gate; never self-grades." }`.
- [ ] **Step 6: Verify + Commit**

Run: `python3 -c "import json,os;p=json.load(open('plugins/design/ui-design/.claude-plugin/plugin.json'));assert p['dependencies']==['design-references','visual-critique','quality-gate'];assert os.path.isfile('plugins/design/ui-design/skills/knowledge/taste-rules.md');print('ok')"` → `ok`
```bash
git add plugins/design/ui-design plugins/design/ui-ux-studio .claude-plugin/marketplace.json
git commit -m "feat: scaffold ui-design plugin, migrate taste-rules + design-intelligence, register"
```

---

### Task 5: `ui-design` knowledge — synthesis, genre, data-viz

**Files:**
- Create: `plugins/design/ui-design/skills/knowledge/{synthesis.md,genre.md,data-viz.md}`

- [ ] **Step 1: synthesis.md** — the 4-step blend method: retrieve (call design-references) → extract a DISTINCT idea from each of ≥2 refs (palette / grid / motion / type) → synthesize novel blend + anti-boring guardrail → provenance manifest naming which ref gave which idea; anti-copy rule (no single axis inherited unchanged). `## Sources` (Hallmark forced-diversification, ours).
- [ ] **Step 2: genre.md** — the product-vs-marketing genre intent-gate: how to classify the build's genre and SWAP rulesets (not average) — product UI (density, states, efficiency) vs marketing (hero, narrative, conversion). Concrete signals for each.
- [ ] **Step 3: data-viz.md** — NET-NEW craft: data-shape→chart mapping (categorical/sequential/diverging/relational/temporal), encoding channels, colorblind-safe palettes (state exact palettes), axis/scale discipline, when NOT to chart. `## Sources` (first-party).
- [ ] **Step 4: Verify + Commit**

Run: `grep -qi 'provenance\|>=2\|two distinct' plugins/design/ui-design/skills/knowledge/synthesis.md && grep -qi 'product\|marketing' plugins/design/ui-design/skills/knowledge/genre.md && grep -qi 'colorblind\|sequential\|diverging' plugins/design/ui-design/skills/knowledge/data-viz.md && echo OK` → `OK`
```bash
git add plugins/design/ui-design/skills/knowledge
git commit -m "feat: ui-design knowledge (synthesis, genre gate, net-new data-viz)"
```

---

### Task 6: `ui-design` build skill (calls retrieve + critique + gate; never self-grades)

**Files:**
- Create: `plugins/design/ui-design/skills/ui-design/SKILL.md`

**Interfaces:**
- Consumes: `../knowledge/{synthesis,genre,data-viz,taste-rules,design-intelligence}.md`; CALLS `design-references:retrieve`, `visual-critique:critique`, `quality-gate:gate`.
- Produces: `ui-design:ui-design` — reference-blended build + provenance; scored externally.

- [ ] **Step 1: SKILL.md** — frontmatter verbatim (name: ui-design; description reflecting genre gate, ≥2-ref blend, calls critique+gate, never self-grades). Body:
  - `## Zero-assumption gate` — ask when <100% confident; emit nothing until answered.
  - `## Genre` — classify per `../knowledge/genre.md`; pick the ruleset (swap, not average).
  - `## Retrieve` — INVOKE `design-references:retrieve` with the request tags; get ≥2 refs across sources.
  - `## Synthesize + emit` — per `../knowledge/synthesis.md` + taste-rules + design-intelligence; emit code in the target stack (default React+Tailwind); real states; data-viz per `../knowledge/data-viz.md` when charts are needed.
  - `## Validate (never self-grade)` — INVOKE `quality-gate:gate` for contrast (fix + re-gate on fail) AND INVOKE `visual-critique:critique` (scored mode) to score the build; the skill does NOT read a rubric or attest contrast itself.
  - `## Output contract` — the emitted UI + a provenance block naming ≥2 references + which idea each gave + the visual-critique score + confirmation of zero anti-boring/anti-copy violations.
- [ ] **Step 2: Verify + Commit**

Run: `python3 -c "import re;t=open('plugins/design/ui-design/skills/ui-design/SKILL.md').read();assert 'name: ui-design' in re.match(r'^---\n(.*?)\n---',t,re.S).group(1);print('ok')"` → `ok`
Run: `grep -E '^## (Zero-assumption gate|Genre|Retrieve|Synthesize \+ emit|Validate \(never self-grade\)|Output contract)' plugins/design/ui-design/skills/ui-design/SKILL.md | wc -l` → `6`
Run: `grep -q 'design-references:retrieve' plugins/design/ui-design/skills/ui-design/SKILL.md && grep -q 'visual-critique:critique' plugins/design/ui-design/skills/ui-design/SKILL.md && grep -q 'quality-gate:gate' plugins/design/ui-design/skills/ui-design/SKILL.md && echo OK` → `OK`
```bash
git add plugins/design/ui-design/skills/ui-design
git commit -m "feat: ui-design build skill (genre gate, blended synthesis, calls retrieve/critique/gate, never self-grades)"
```

---

### Task 7: `ui-design` eval + acceptance (blend + no self-grade)

**Files:**
- Create: `plugins/design/ui-design/evals/build-blend/EXPECTED.md`, `evals/README.md`

- [ ] **Step 1: EXPECTED.md** — prompt "build a pricing section for a developer-tools startup." Assertions: retrieves ≥2 refs from ≥2 sources; output names ≥2 refs in provenance with which idea each gave; does NOT clone one ref; genre classified (product vs marketing); the build is scored by CALLING visual-critique (a /100 appears) and contrast validated by quality-gate; the build does NOT self-attest contrast (regression: no self-scored contrast claim in the output).
- [ ] **Step 2: README** — how to run; SKIP note.
- [ ] **Step 3: Verify + Commit**

Run: `grep -qi 'provenance\|>=2\|two' plugins/design/ui-design/evals/build-blend/EXPECTED.md && grep -qi 'visual-critique\|quality-gate\|self-attest\|self-grade' plugins/design/ui-design/evals/build-blend/EXPECTED.md && echo OK` → `OK`
```bash
git add plugins/design/ui-design/evals
git commit -m "test: ui-design eval (blend ≥2 refs, external scoring, no self-grade)"
```
- [ ] **Step 4: Acceptance (controller)** — invoke `ui-design` on the prompt; confirm blend ≥2 sources w/ provenance, genre classified, and it CALLS visual-critique + quality-gate (does not self-grade).

---

### Task 8: `orchestrator` scaffold + register

**Files:**
- Create: `plugins/design/orchestrator/.claude-plugin/plugin.json`, `NOTICE`, `README.md`
- Modify: `.claude-plugin/marketplace.json`

- [ ] **Step 1: plugin.json**
```json
{
  "name": "orchestrator",
  "version": "0.1.0",
  "description": "Main entry for the design suite. Runs a zero-assumption gate, routes a design request to the right skill (build → ui-design, audit/score → visual-critique, design system → design-systems), enforces build-calls-critique (nothing self-grades), runs the adversarial build→score→refine loop, and persists tokens to a project system.md. Start here.",
  "author": { "name": "Pranav Dalal", "email": "Pdalal@officebeacon.com" },
  "keywords": ["design", "orchestrator", "routing"],
  "license": "MIT",
  "dependencies": ["ui-design", "visual-critique", "design-systems"]
}
```
- [ ] **Step 2: NOTICE** — our v2 zero-assumption gate + adversarial loop (MIT); Dammyjay93 system.md pattern (verify/re-express); julianoczkowski design-flow pattern. No vendored files.
- [ ] **Step 3: README** ≤50 lines.
- [ ] **Step 4: register in marketplace** — `{ "name": "orchestrator", "source": "./plugins/design/orchestrator", "description": "Design-suite entry: zero-assumption gate → route → adversarial score → system.md persist." }`.
- [ ] **Step 5: Verify + Commit**

Run: `python3 -c "import json;p=json.load(open('plugins/design/orchestrator/.claude-plugin/plugin.json'));assert set(p['dependencies'])=={'ui-design','visual-critique','design-systems'};print('ok')"` → `ok`
```bash
git add plugins/design/orchestrator/.claude-plugin plugins/design/orchestrator/NOTICE plugins/design/orchestrator/README.md .claude-plugin/marketplace.json
git commit -m "feat: scaffold orchestrator plugin and register"
```

---

### Task 9: `orchestrator` skill + system.md knowledge

**Files:**
- Create: `plugins/design/orchestrator/skills/knowledge/system-md.md`
- Create: `plugins/design/orchestrator/skills/orchestrate/SKILL.md`

- [ ] **Step 1: system-md.md** — the `system.md` persistence pattern (DESIGN.md format): read a project `system.md` on start (conform/reuse), write/update it after a build so decisions persist across sessions (drift prevention). `## Sources` (Dammyjay93 re-expressed, google-labs DESIGN.md).
- [ ] **Step 2: orchestrate/SKILL.md** — frontmatter verbatim (name: orchestrate; description = the entry). Body:
  - `## Zero-assumption gate` — ask when <100% confident; block until answered; applies to every route.
  - `## Design-context scan` — read project `system.md` (per `../knowledge/system-md.md`) + existing tokens; reuse; greenfield → let ui-design/design-systems synthesize.
  - `## Classify + route` — build → `/ui-design:ui-design`; audit/score → `/visual-critique:critique`; design system → `/design-systems:design-system`. A request needing a not-yet-installed stage (research/strategy/motion/landing) → say so, do not fake (Rule 12).
  - `## Adversarial gate` — any UI from ui-design is scored by `visual-critique:critique` (pass ≥90 & no category <70; contrast via quality-gate through those skills); refine ≤2 rounds, else report honestly. Enforce: the builder never reads the rubric.
  - `## Persist` — after a build, update `system.md`.
  - `## Deliver` — UI + provenance + scorecard.
- [ ] **Step 3: Verify + Commit**

Run: `python3 -c "import re;t=open('plugins/design/orchestrator/skills/orchestrate/SKILL.md').read();assert 'name: orchestrate' in re.match(r'^---\n(.*?)\n---',t,re.S).group(1);print('ok')"` → `ok`
Run: `grep -E '^## (Zero-assumption gate|Design-context scan|Classify \+ route|Adversarial gate|Persist|Deliver)' plugins/design/orchestrator/skills/orchestrate/SKILL.md | wc -l` → `6`
Run: `grep -q 'ui-design:ui-design' plugins/design/orchestrator/skills/orchestrate/SKILL.md && grep -q 'visual-critique:critique' plugins/design/orchestrator/skills/orchestrate/SKILL.md && echo OK` → `OK`
```bash
git add plugins/design/orchestrator/skills
git commit -m "feat: orchestrator skill (gate, route, adversarial score, system.md persistence)"
```

---

### Task 10: `orchestrator` eval + acceptance

**Files:**
- Create: `plugins/design/orchestrator/evals/route/EXPECTED.md`, `evals/README.md`

- [ ] **Step 1: EXPECTED.md** — assertions: (a) "audit https://stripe.com" routes to `visual-critique:critique`; "build a pricing page" routes to `ui-design:ui-design`; "make a design system" → `design-systems:design-system`; (b) an ambiguous prompt ("make it nicer", no target) → orchestrator ASKS, emits nothing; (c) a request needing a not-yet-installed stage ("run user interviews") is reported unavailable, not faked; (d) a build route runs the adversarial loop — ui-design's output is scored by visual-critique before delivery.
- [ ] **Step 2: README** — how to run.
- [ ] **Step 3: Verify + Commit**

Run: `grep -qi 'ui-design\|visual-critique\|ask\|unavailable' plugins/design/orchestrator/evals/route/EXPECTED.md && echo OK` → `OK`
```bash
git add plugins/design/orchestrator/evals
git commit -m "test: orchestrator eval (routing, zero-assumption, adversarial loop)"
```
- [ ] **Step 4: Acceptance (controller)** — invoke `orchestrate` on the route prompts; confirm correct routing, zero-assumption ask, unavailable-not-faked, and a build route triggers a visual-critique score.

---

### Task 11: Unregister `ui-ux-studio` + docs

**Files:**
- Modify: `.claude-plugin/marketplace.json` (remove the `ui-ux-studio` entry)
- Modify: `plugins/design/ui-ux-studio/README.md` (holding-pen note)
- Modify: `REFERENCES.md`, `docs/HANDOFF.md`

- [ ] **Step 1: remove ui-ux-studio from marketplace.** Delete its `plugins[]` entry (it's superseded; ui-design + visual-critique replace it). Do NOT delete the plugin directory yet — it still holds `motion-and-animation.md` + `product-and-ux-strategy.md` (homes are Phase 2 `interaction-motion` / Phase 3 `ux-strategy`).
- [ ] **Step 2: holding-pen note** — top of `plugins/design/ui-ux-studio/README.md`: "RETIRED from the marketplace. Its build/review skills are replaced by `ui-design` + `visual-critique`; `motion-and-animation.md` and `product-and-ux-strategy.md` remain here as a holding pen until Phase 2 (`interaction-motion`) and Phase 3 (`ux-strategy`) migrate them. Not installable."
- [ ] **Step 3: REFERENCES + HANDOFF** — update REFERENCES "Used in" paths for the migrated docs (ux-rubric→visual-critique, taste-rules+design-intelligence→ui-design). HANDOFF: State (Phase 1 built: visual-critique + ui-design + orchestrator; ui-ux-studio unregistered), Verified (eval acceptances: critique catches defects w/ gate-sourced contrast; ui-design blends ≥2 refs + calls critique/gate + no self-grade; orchestrator routes + adversarial loop), Next (Phase 2: interaction-motion + synthesis-engine; Phase 3 method plugins; Phase 4 landing), Resume (branch, master spec + this plan, run evals under plugins/design/*/evals).
- [ ] **Step 4: Verify + Commit**

Run: `python3 -c "import json;names=[p['name'] for p in json.load(open('.claude-plugin/marketplace.json'))['plugins']];assert 'ui-ux-studio' not in names;assert {'quality-gate','design-references','design-systems','visual-critique','ui-design','orchestrator'} <= set(names);print('ok')"` → `ok`
```bash
git add .claude-plugin/marketplace.json plugins/design/ui-ux-studio/README.md REFERENCES.md docs/HANDOFF.md
git commit -m "chore: unregister superseded ui-ux-studio; document Phase 1 and holding-pen KB"
```

---

## Self-Review

**Spec coverage (Phase 1 of v2 master spec):**
- visual-critique (multi-input, /100, contrast via quality-gate, adversarial pass, owns rubric) → Tasks 1–3. ✅
- ui-design (blend ≥2 refs via retrieve, genre gate, data-viz, calls critique+gate, never self-grades) → Tasks 4–7. ✅
- orchestrator (zero-assumption gate, route, adversarial loop, system.md) → Tasks 8–10. ✅
- Determinism contract (no self-grade; contrast via quality-gate; regression eval) → Tasks 2, 6, 7. ✅
- Cross-plugin skill calls + dependencies declared → Tasks 1/4/6/8/9 plugin.json + skill bodies. ✅
- v2 absorption + ui-ux-studio retirement (partial; motion/strategy parked) → Tasks 1,4,11. ✅
- Sourcing policy (wonjyou re-expressed, no vendored files) → Global Constraints + Task 2 NOTICE. ✅

**Placeholder scan:** No TBD/TODO. Exact frontmatter + section lists + verify greps; eval acceptances are controller-run; cross-plugin references are `/plugin:skill` calls (never file paths) per the contract.

**Type/name consistency:** plugin names (visual-critique/ui-design/orchestrator), skill names (critique/ui-design/orchestrate), cross-plugin calls (`design-references:retrieve`, `visual-critique:critique`, `quality-gate:gate`, `ui-design:ui-design`, `design-systems:design-system`), the pass threshold (≥90 & no cat <70), and the ≥2-ref provenance rule are consistent across tasks. `dependencies` arrays match the calls each plugin makes.

**Migration note:** `motion-and-animation.md` + `product-and-ux-strategy.md` intentionally stay in the unregistered ui-ux-studio as a holding pen (Phase 2/3 homes) — documented, not dropped.
