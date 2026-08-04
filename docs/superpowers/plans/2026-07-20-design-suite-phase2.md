# Design Suite — Phase 2 (Synthesis Engine + Interaction-Motion) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Promote combinatorial synthesis into a first-class, reusable `design-references:synthesize` engine (per-axis blend + anti-copy divergence gate — the moat), rewire `ui-design` to call it, and add the `interaction-motion` plugin (should-this-animate gate + library router, motion lint via quality-gate), migrating the motion KB out of the `ui-ux-studio` holding pen.

**Architecture:** `design-references` gains a `synthesize` skill that takes ≥2 retrieved references + a request and assigns each design axis (color / type / layout / motion / macrostructure) to a DIFFERENT parent reference, then enforces an anti-copy divergence gate (no axis inherited unchanged) and emits a blended spec + provenance manifest. `ui-design` rewires its synthesis step to CALL it. `interaction-motion` is a self-contained plugin: a `motion` skill (judgment gate → CSS/Motion/GSAP/Lenis router → emit with hard reduced-motion) that delegates motion linting to `quality-gate:gate`.

**Tech Stack:** Claude Code plugin/skill format; markdown knowledge; cross-plugin skill calls + `dependencies`; GSAP / Motion.dev / Lenis referenced as libraries (not vendored); no runtime app code.

## Global Constraints

- Branch `feat/design-suite-phase2` (already created). Commits: NO AI attribution (Rule 20).
- Spec: `docs/superpowers/specs/2026-07-19-design-suite-master-v2.md` (Phase 2 of its build order).
- **Cross-plugin = skill calls, never file paths.** Reference other plugins as `/plugin:skill`; declare `dependencies` in plugin.json. NEVER `../../<other-plugin>/...`.
- **Combinatorial synthesis (hard):** per-axis parent assignment (color from A, layout from B, motion from C — NOT averaging); ≥2 distinct source references; a provenance manifest; an anti-copy divergence gate — no single axis may be inherited unchanged. Cloning one reference is a violation.
- **Motion determinism:** motion linting (transform/opacity-only, reduced-motion present, easing) is delegated to `quality-gate:gate` — never self-attested. Hard `prefers-reduced-motion` is mandatory in emitted motion.
- **Sourcing policy:** distill (transcribe concrete rules) + credit; depend on libs; no vendored upstream files. emil MIT; GSAP-skills / Motion.dev — re-verify license before distilling; distill concrete API/rules only.
- Plugins: `plugins/design/{design-references,interaction-motion}/`; register interaction-motion in root `.claude-plugin/marketplace.json`. Thin-skill: frontmatter EXACTLY name+description; read `../knowledge/*.md`.
- Migrate `motion-and-animation.md` from `plugins/design/ui-ux-studio/skills/knowledge/` → `plugins/design/interaction-motion/skills/knowledge/` via `git mv` (preserve history). After this, ui-ux-studio holds only `product-and-ux-strategy.md` (Phase 3).

---

### Task 1: `design-references` `synthesize` skill + engine knowledge

**Files:**
- Create: `plugins/design/design-references/skills/knowledge/synthesis-engine.md`
- Create: `plugins/design/design-references/skills/synthesize/SKILL.md`

**Interfaces:**
- Consumes: the corpus (via the request's chosen references); no cross-plugin calls.
- Produces: `design-references:synthesize` — input: ≥2 references + a build request; output: a blended design spec (axis→parent map) + provenance manifest, with the divergence gate applied.

- [ ] **Step 1: `synthesis-engine.md`** — the formal engine spec (distilled, concrete):
  - `## Axes` — the design axes that get assigned to parents: `color` (palette logic), `type` (family + scale), `layout` (grid/rhythm/macrostructure), `motion` (easing/timing signature), `surface` (depth/elevation). Each axis = ONE parent reference.
  - `## Assignment` — the algorithm: given ≥2 refs, assign each axis to a DIFFERENT parent where possible (≥2 distinct parents across the axis set is mandatory; ideally each axis a different ref). State the tie-break (pick the ref whose strength on that axis is highest per its tags/vibe).
  - `## Divergence gate (anti-copy)` — the hard rule: NO axis may be emitted identical to its parent — each must be transformed (e.g. shift the parent's hue by ≥15°, re-scale the type ratio, re-time the easing). A build where any axis is verbatim-inherited FAILS the gate. Give a concrete pass/fail example.
  - `## Output` — the blended spec shape: per-axis value + `from: <ref>` + `transform: <what changed>`; plus a one-line "vibe" of the blend. `## Sources` (Hallmark forced-diversification MIT + first-party).
- [ ] **Step 2: `synthesize/SKILL.md`** — frontmatter verbatim:
```yaml
---
name: synthesize
description: "Use to blend ≥2 design references into ONE original design spec — assign each design axis (color, type, layout, motion, surface) to a DIFFERENT parent reference, then enforce an anti-copy divergence gate so no axis is inherited unchanged. Returns a per-axis blended spec + provenance manifest. Called by ui-design and interactive-landing-page; the combinatorial-synthesis moat."
---
```
Body: `## Input` (≥2 references + the request); `## Assign` (read `../knowledge/synthesis-engine.md`; per-axis parent assignment, ≥2 distinct parents); `## Diverge` (apply the divergence gate; transform every axis; a verbatim axis is a FAIL — revise); `## Output` (blended spec + provenance manifest naming axis→parent→transform). State it emits a SPEC, not final code (the caller emits code).
- [ ] **Step 3: Verify + Commit**

Run: `python3 -c "import re;t=open('plugins/design/design-references/skills/synthesize/SKILL.md').read();assert 'name: synthesize' in re.match(r'^---\n(.*?)\n---',t,re.S).group(1);print('ok')"` → `ok`
Run: `grep -E '^## (Input|Assign|Diverge|Output)' plugins/design/design-references/skills/synthesize/SKILL.md | wc -l` → `4`
Run: `grep -qi 'divergence\|no axis.*unchanged\|verbatim' plugins/design/design-references/skills/knowledge/synthesis-engine.md && echo OK` → `OK`
```bash
git add plugins/design/design-references/skills/synthesize plugins/design/design-references/skills/knowledge/synthesis-engine.md
git commit -m "feat: design-references synthesize engine (per-axis blend + anti-copy divergence gate)"
```

---

### Task 2: `synthesize` eval + acceptance

**Files:**
- Create: `plugins/design/design-references/evals/synthesize/EXPECTED.md`
- Modify: `plugins/design/design-references/evals/README.md` (add the synthesize eval)

- [ ] **Step 1: EXPECTED.md** — input: 3 references (e.g. Linear, Stripe, PostHog) + request "a calm analytics dashboard". Assertions: the output assigns each axis to a parent with ≥2 DISTINCT parents across axes; every axis has a `transform:` (no axis verbatim-inherited); the divergence gate is stated to FAIL a hypothetical all-from-one-ref output; provenance manifest names axis→parent→transform. Include a NEGATIVE case: a spec that copies Linear's palette unchanged must be flagged by the divergence gate.
- [ ] **Step 2: README** — add how to run the synthesize eval.
- [ ] **Step 3: Verify + Commit**

Run: `grep -qi 'divergence\|transform\|distinct parent\|axis' plugins/design/design-references/evals/synthesize/EXPECTED.md && echo OK` → `OK`
```bash
git add plugins/design/design-references/evals
git commit -m "test: synthesize eval (per-axis blend + divergence gate catches clone)"
```
- [ ] **Step 4: Acceptance (controller)** — invoke `synthesize` with 3 refs + the dashboard request; confirm ≥2 distinct parents, every axis transformed, provenance manifest present, and a clone attempt is caught by the divergence gate.

---

### Task 3: Rewire `ui-design` to CALL `design-references:synthesize`

**Files:**
- Modify: `plugins/design/ui-design/skills/ui-design/SKILL.md` (the `## Synthesize + emit` section)

**Interfaces:**
- Consumes: `design-references:synthesize` (design-references is already a ui-design dependency).

- [ ] **Step 1: Rewire the Synthesize step.** In `## Synthesize + emit`, replace the inline blend with: INVOKE `design-references:synthesize` passing the retrieved references + the request → receive the blended per-axis spec + provenance manifest → EMIT code from that spec (apply taste-rules + design-intelligence craft, data-viz when charts). Keep the anti-boring guardrail and the ≥2-ref/provenance requirement (now sourced from synthesize's manifest). Do NOT change the Retrieve/Validate/Output-contract sections except to note the provenance now comes from synthesize.
- [ ] **Step 2: Verify + Commit**

Run: `grep -q 'design-references:synthesize' plugins/design/ui-design/skills/ui-design/SKILL.md && echo OK` → `OK`
Run: `grep -E '^## (Zero-assumption gate|Genre|Retrieve|Synthesize \+ emit|Validate \(never self-grade\)|Output contract)' plugins/design/ui-design/skills/ui-design/SKILL.md | wc -l` → `6` (sections intact)
```bash
git add plugins/design/ui-design/skills/ui-design/SKILL.md
git commit -m "feat: ui-design calls design-references:synthesize for the blend (dedicated engine)"
```

---

### Task 4: `interaction-motion` scaffold + register + migrate motion KB

**Files:**
- Create: `plugins/design/interaction-motion/.claude-plugin/plugin.json`, `NOTICE`, `README.md`
- Modify: `.claude-plugin/marketplace.json`
- Move: `plugins/design/ui-ux-studio/skills/knowledge/motion-and-animation.md` → `plugins/design/interaction-motion/skills/knowledge/motion-and-animation.md`
- Modify: `plugins/design/ui-ux-studio/README.md` (holding-pen note now lists only product-and-ux-strategy)

- [ ] **Step 1: plugin.json**
```json
{
  "name": "interaction-motion",
  "version": "0.1.0",
  "description": "Design meaningful motion for the design suite: a should-this-animate judgment gate, then a library router (CSS / Motion.dev / GSAP / Lenis) that emits animation with mandatory prefers-reduced-motion. Motion quality (transform/opacity-only, easing) is linted by quality-gate, never self-attested.",
  "author": { "name": "Pranav Dalal", "email": "Pdalal@officebeacon.com" },
  "keywords": ["design", "motion", "animation", "gsap", "motion.dev", "lenis"],
  "license": "MIT",
  "dependencies": ["quality-gate"]
}
```
- [ ] **Step 2: NOTICE** — our v2 motion KB (MIT); emil (MIT), GSAP-skills, Motion.dev distilled (re-verify license). No vendored files.
- [ ] **Step 3: README** ≤50 lines.
- [ ] **Step 4: git mv motion-and-animation.md** into `interaction-motion/skills/knowledge/` (create dir; preserve history).
- [ ] **Step 5: update ui-ux-studio holding-pen note** — the README now states only `product-and-ux-strategy.md` remains (Phase 3 `ux-strategy`); motion migrated to `interaction-motion`.
- [ ] **Step 6: register in marketplace** — `{ "name": "interaction-motion", "source": "./plugins/design/interaction-motion", "description": "Motion judgment gate + library router (CSS/Motion/GSAP/Lenis); motion lint via quality-gate." }`.
- [ ] **Step 7: Verify + Commit**

Run: `python3 -c "import json,os;p=json.load(open('plugins/design/interaction-motion/.claude-plugin/plugin.json'));assert p['dependencies']==['quality-gate'];assert os.path.isfile('plugins/design/interaction-motion/skills/knowledge/motion-and-animation.md');print('ok')"` → `ok`
```bash
git add plugins/design/interaction-motion plugins/design/ui-ux-studio .claude-plugin/marketplace.json
git commit -m "feat: scaffold interaction-motion, migrate motion KB, register"
```

---

### Task 5: `interaction-motion` library-router knowledge

**Files:**
- Create: `plugins/design/interaction-motion/skills/knowledge/motion-libraries.md`

- [ ] **Step 1: motion-libraries.md** — DISTILLED library router (concrete): a `## Library router` table mapping the need → library:
  - **CSS transitions/animations** — simple state changes, hovers, small reveals (no dep).
  - **Motion.dev (ex-Framer Motion)** — React component animation, spring physics, gestures, layout animation, exit animations.
  - **GSAP (+ ScrollTrigger)** — complex timelines, scroll-triggered sequences, `.from()`/stagger/clip-path reveals.
  - **Lenis** — smooth/inertial scroll baseline (pairs with GSAP ScrollTrigger).
  Each with "use when" + one concrete API snippet (distilled from GSAP-skills / Motion.dev — transcribe the correct call form, cite). Plus a `## Reduced motion` hard rule (every emitted motion ships a `prefers-reduced-motion: reduce` fallback; loops/parallax/scroll-scrub disabled). `## Sources` (emil MIT, greensock/gsap-skills, 199-biotechnologies/motion-dev-animations-skill — re-verify licenses; distilled).
- [ ] **Step 2: Verify + Commit**

Run: `grep -qiE 'gsap|motion\.dev|lenis|scrolltrigger' plugins/design/interaction-motion/skills/knowledge/motion-libraries.md && grep -qi 'prefers-reduced-motion' plugins/design/interaction-motion/skills/knowledge/motion-libraries.md && echo OK` → `OK`
```bash
git add plugins/design/interaction-motion/skills/knowledge/motion-libraries.md
git commit -m "feat: interaction-motion library-router knowledge (CSS/Motion/GSAP/Lenis + reduced-motion)"
```

---

### Task 6: `interaction-motion` `motion` skill

**Files:**
- Create: `plugins/design/interaction-motion/skills/motion/SKILL.md`

**Interfaces:**
- Consumes: `../knowledge/{motion-and-animation.md,motion-libraries.md}`; CALLS `quality-gate:gate` for motion lint.
- Produces: `interaction-motion:motion` — add/emit motion with a judgment gate + library router + reduced-motion + gate-linted.

- [ ] **Step 1: SKILL.md** — frontmatter verbatim (name: motion; description = judgment gate → library router → reduced-motion → gate-linted). Body:
  - `## Should this animate?` — the judgment gate (from motion-and-animation.md): animate only with purpose (entrance, feedback, state, continuity); over-animation is a defect. If motion adds no clarity, DON'T.
  - `## Library router` — pick CSS / Motion.dev / GSAP / Lenis per `../knowledge/motion-libraries.md`.
  - `## Emit` — emit the animation in the target stack with correct easing/timing (per motion-and-animation.md) and a MANDATORY `prefers-reduced-motion: reduce` fallback.
  - `## Validate` — INVOKE `quality-gate:gate` to lint the emitted motion (transform/opacity-only, reduced-motion present); fix + re-gate on fail; never self-attest.
- [ ] **Step 2: Verify + Commit**

Run: `python3 -c "import re;t=open('plugins/design/interaction-motion/skills/motion/SKILL.md').read();assert 'name: motion' in re.match(r'^---\n(.*?)\n---',t,re.S).group(1);print('ok')"` → `ok`
Run: `grep -E '^## (Should this animate\?|Library router|Emit|Validate)' plugins/design/interaction-motion/skills/motion/SKILL.md | wc -l` → `4`
Run: `grep -q 'quality-gate:gate' plugins/design/interaction-motion/skills/motion/SKILL.md && grep -qi 'prefers-reduced-motion' plugins/design/interaction-motion/skills/motion/SKILL.md && echo OK` → `OK`
```bash
git add plugins/design/interaction-motion/skills/motion
git commit -m "feat: interaction-motion motion skill (should-animate gate, library router, reduced-motion, gate-linted)"
```

---

### Task 7: `interaction-motion` eval + acceptance

**Files:**
- Create: `plugins/design/interaction-motion/evals/motion/EXPECTED.md`, `evals/README.md`

- [ ] **Step 1: EXPECTED.md** — two prompts: (a) "add an entrance animation to a hero heading in React" → asserts the judgment gate passes (entrance = purposeful), routes to Motion.dev or CSS, emits with a `prefers-reduced-motion` fallback, and motion is lint-clean via quality-gate (transform/opacity-only); (b) "animate everything on the page, make it bounce a lot" → asserts the should-animate gate PUSHES BACK (over-animation is a defect) and does NOT emit gratuitous motion.
- [ ] **Step 2: README** — how to run; SKIP note.
- [ ] **Step 3: Verify + Commit**

Run: `grep -qi 'prefers-reduced-motion\|quality-gate\|over-anim\|push back' plugins/design/interaction-motion/evals/motion/EXPECTED.md && echo OK` → `OK`
```bash
git add plugins/design/interaction-motion/evals
git commit -m "test: interaction-motion eval (purposeful motion + reduced-motion + over-animation pushback)"
```
- [ ] **Step 4: Acceptance (controller)** — invoke `motion` on both prompts; confirm (a) purposeful → emits with reduced-motion + gate-lint-clean; (b) animate-everything → gate pushes back.

---

### Task 8: Docs — REFERENCES + HANDOFF

**Files:**
- Modify: `REFERENCES.md`, `docs/HANDOFF.md`

- [ ] **Step 1: REFERENCES** — update "Used in" for emil/GSAP-skills/Motion.dev → `plugins/design/interaction-motion`; add design-references synthesize under the corpus. Keep accurate.
- [ ] **Step 2: HANDOFF** — State (Phase 2 built: design-references:synthesize engine + ui-design rewired + interaction-motion; motion KB migrated out of holding pen — ui-ux-studio now holds only product-and-ux-strategy), Verified (eval acceptances: synthesize blends ≥2 refs per-axis + divergence gate catches clone; ui-design calls synthesize; motion emits reduced-motion + gate-lints + pushes back on over-animation), Next (Phase 3: method plugins — design-research/ux-strategy/prototyping-testing/design-ops/designer-toolkit; migrate product-and-ux-strategy then delete ui-ux-studio; Phase 4: interactive-landing-page + optional media-asset), Resume (branch, master spec, this plan, run evals).
- [ ] **Step 3: Verify + Commit**

Run: `grep -qi 'interaction-motion\|synthesize' REFERENCES.md && echo OK` → `OK`
```bash
git add REFERENCES.md docs/HANDOFF.md
git commit -m "docs: document Phase 2 (synthesize engine + interaction-motion); update references ledger"
```

---

## Self-Review

**Spec coverage (Phase 2 of v2 master spec):**
- design-references.synthesize (per-axis blend + provenance + anti-copy divergence gate — the moat) → Tasks 1–2. ✅
- ui-design rewired to call the engine → Task 3. ✅
- interaction-motion (judgment gate + library router CSS/Motion/GSAP/Lenis; motion lint via quality-gate; reduced-motion) → Tasks 4–7. ✅
- Motion KB migrated out of the ui-ux-studio holding pen → Task 4. ✅
- Sourcing policy (distill + credit, re-verify GSAP/Motion licenses, no vendored files) → Global Constraints + Task 5 NOTICE/Sources. ✅
- Determinism (motion lint via quality-gate, never self-attested) → Task 6. ✅

**Placeholder scan:** No TBD/TODO. Exact frontmatter + section lists + verify greps; eval acceptances controller-run; cross-plugin references are `/plugin:skill` calls (never file paths).

**Type/name consistency:** plugin/skill names (`design-references:synthesize`, `interaction-motion:motion`), the axis set (color/type/layout/motion/surface), the divergence-gate rule (no axis inherited unchanged), the `quality-gate:gate` motion-lint call, and `../knowledge/` paths are consistent across tasks. ui-design's dependency on design-references already exists (Phase 1) — the new `synthesize` call needs no new dependency.

**Migration note:** after Task 4, `ui-ux-studio` holds only `product-and-ux-strategy.md` (Phase 3 home), documented; full deletion deferred to Phase 3.
