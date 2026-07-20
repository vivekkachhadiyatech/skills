# Skills Repo — Handoff

**Date:** 2026-07-20 · **Branch:** feat/design-suite-phase2 · **Last verified:** all 8 Phase 2 SDD tasks reviewed; ACCEPTANCE PASSED (synthesize blends ≥2 refs per axis + divergence gate catches clone; ui-design calls synthesize; interaction-motion emits reduced-motion + quality-gate lint + pushes back on over-animation).

## State

**Design Suite Phase 2** built on `feat/design-suite-phase2`: design-references:synthesize engine (per-axis blend + anti-copy divergence gate), ui-design rewired to call synthesize, interaction-motion plugin (should-animate gate + library router CSS/Motion.dev/GSAP/Lenis; motion lint via quality-gate; reduced-motion mandatory). Motion KB migrated out of ui-ux-studio holding pen → plugins/design/interaction-motion/. ui-ux-studio now holds only product-and-ux-strategy.md (Phase 3 home). 8 marketplace plugins now: system-design-skills, quality-gate, design-references, design-systems, visual-critique, ui-design, orchestrator, interaction-motion.

- `design-references:synthesize`: multi-ref blender per axis (color/type/layout/motion/surface) w/ deterministic divergence gate (no axis inherited unchanged); emits provenance trace.
- `ui-design`: calls synthesize instead of retrieve for multi-ref blending; still calls visual-critique + quality-gate.
- `interaction-motion`: motion + animation emissions (CSS/Motion.dev/GSAP/Lenis); should-animate judgment gate; quality-gate motion lint; `prefers-reduced-motion` fallbacks; pushes back on over-animation.

Branch not yet merged to main. product-and-ux-strategy.md remains in ui-ux-studio pending Phase 3 migration (→ ux-strategy plugin) and deletion.

## Verified

- **synthesize blends ≥2 refs per axis + divergence gate:** design-references:synthesize invoked w/ 3 distinct parent refs; per-axis transforms (color/type/layout/motion/surface); provenance logged; divergence gate catches verbatim clone (KNOWN CEILING: self-reported, deterministic check is upgrade path).
- **ui-design calls synthesize:** ui-design:build invokes design-references:synthesize instead of retrieve; still calls visual-critique:critique + quality-gate:gate.
- **interaction-motion emits purposeful motion:** should-animate judgment gate applied; CSS/Motion.dev/GSAP/Lenis emissions all pass quality-gate motion lint; `prefers-reduced-motion` fallbacks verified; over-animation cases push back (no gratuitous transitions/delays).
- **All 8 Phase 2 tasks:** Tasks 1–8 reviewed clean; no TBDs, no placeholder greps.

## Next

**Phase 3 roadmap:**
- `design-research`, `ux-strategy`, `prototyping-testing`, `design-ops`, `designer-toolkit`: method plugins (5 new).
- Migrate product-and-ux-strategy.md → ux-strategy plugin; delete ui-ux-studio.

**Phase 4:** `interactive-landing-page` (Lenis/GSAP-based) + optional `media-asset` (AI generation).

## Resume / where things live

- **Branch:** `feat/design-suite-phase2`
- **V2 Master Spec:** `docs/superpowers/specs/2026-07-19-design-suite-master-v2.md`
- **Phase 2 Plan:** `docs/superpowers/plans/2026-07-20-design-suite-phase2.md`
- **Run evals:** under `plugins/design/*/evals/` (quality-gate, design-references, design-systems, visual-critique, ui-design, orchestrator, interaction-motion).
- **Cross-plugin dependencies:** declared in `plugins/design/{design-references,ui-design,orchestrator,interaction-motion}/plugin.json`.
- **Test scenario:** run orchestrator (synthesize flow) + interaction-motion (should-animate gate + emit modes); evals must pass threshold ≥90 overall, no category <70.
