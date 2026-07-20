# Skills Repo — Handoff

**Date:** 2026-07-20 · **Branch:** feat/design-suite-phase1 · **Last verified:** all 11 Phase 1 SDD tasks reviewed; ACCEPTANCE PASSED (visual-critique bridges HTML→contrast; ui-design blends refs + calls critique/gate + zero self-grade; orchestrator routes all 5 scenarios + adversarial loop).

## State

**Design Suite Phase 1** built on `feat/design-suite-phase1`: visual-critique + ui-design + orchestrator plugins (8 marketplace plugins now: system-design-skills, quality-gate, design-references, design-systems, visual-critique, ui-design, orchestrator; ui-ux-studio unregistered/holding-pen).

- `visual-critique`: multi-input audit (URL/screenshot/code/Figma) → prioritized findings + 12-category /100 score; contrast sourced via quality-gate.
- `ui-design`: reference-blended UI build (≥2 refs via retrieve); calls design-references + visual-critique + quality-gate; never self-grades.
- `orchestrator`: design-suite entry, zero-assumption gate → route (audit/build+adversarial/design-system/ASK) → score → system.md persist.

Branch not yet merged to main. ui-ux-studio retired from marketplace; motion-and-animation.md + product-and-ux-strategy.md held in plugins/design/ui-ux-studio/ pending Phase 2 (interaction-motion) and Phase 3 (ux-strategy) migration.

## Verified

- **critique catches defects:** gate-sourced contrast (WCAG) via quality-gate determinism contract; HTML input → valid scoring.
- **ui-design blends ≥2 refs + calls critique/gate:** design-references:retrieve invoked; calls visual-critique:critique + quality-gate:gate; zero self-grade (no score, no internal rubric call).
- **orchestrator routes all 5 scenarios:** audit (→critique) → build+adversarial (→ui-design) → design-system (→systems:design-system) → ASK (passthrough) → UNAVAILABLE (honest gate, not faked).
- **All 11 Phase 1 tasks:** Tasks 1–11 reviewed clean; no TBDs, no placeholder greps.

## Next

**Phase 2 roadmap:**
- `interaction-motion`: motion + animation defs; migrate motion-and-animation.md out of ui-ux-studio holding pen.
- Synthesis engine (design-references:synthesize); multi-stage method plugins.

**Phase 3:** `ux-strategy` plugin; migrate product-and-ux-strategy.md out of holding pen.

**Phase 4:** Landing page + marketplace.

## Resume / where things live

- **Branch:** `feat/design-suite-phase1`
- **V2 Master Spec:** `docs/superpowers/specs/2026-07-19-design-suite-master-v2.md`
- **Phase 1 Plan:** `docs/superpowers/plans/2026-07-20-design-suite-phase1.md`
- **Run evals:** under `plugins/design/*/evals/` (quality-gate, design-references, design-systems, visual-critique, ui-design, orchestrator).
- **Cross-plugin dependencies:** declared in `plugins/design/{visual-critique,ui-design,orchestrator}/plugin.json`.
- **Test scenario:** run orchestrator with audit/build/design-system/ASK/UNAVAILABLE inputs; evals must pass threshold ≥90 overall, no category <70.
