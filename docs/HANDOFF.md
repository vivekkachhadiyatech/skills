# Skills Repo — Handoff

**Date:** 2026-07-20 · **Branch:** feat/design-suite-replan · **Last verified:** all 12 Phase 0 SDD tasks reviewed; ACCEPTANCE PASSED (deterministic cross-plugin contract proven end-to-end).

## State

**Design Suite Phase 0** built on `feat/design-suite-replan`: three foundation plugins (`quality-gate`, `design-references`, `design-systems`) with skills + evals; each module verified against acceptance criteria.

- `quality-gate`: deterministic WCAG contrast validation + lint + Lighthouse audits, never self-attests, exit-code-driven callable. Pins `@google/design.md@0.3.0`.
- `design-references`: growing tagged corpus (15 entries, 7-axis metadata: domain, tool, tier, motion, FX, scale, taste) + multi-source retrieve skill.
- `design-systems`: synthesizes DESIGN.md with OKLCH tokens (4-layer: brand base → theme → component → deploy) and delegates contrast validation to quality-gate (cross-plugin determinism contract).

Branch not yet merged to main.

## Verified

- **Deterministic contrast gate:** quality-gate catches bad contrast (2.32:1) via `@google/design.md` CLI exit 1 (rule WCAG_AA).
- **Design-references retrieve:** multi-source shortlist over 15-entry 7-axis-tagged corpus.
- **Design-system→quality-gate cross-plugin call:** fintech DESIGN.md emitted by design-systems clears quality-gate exit 0 — determinism contract proven end-to-end.
- **All 12 SDD tasks:** Tasks 1–12 reviewed clean; no TBDs, no placeholder greps.

## Next

**Phase 1 roadmap** (deferred, documented in v2 master spec):
1. visual-critique (standalone audit, input: URL/screenshot/code).
2. ui-design (synthesis, absorbs v2's `ui-ux-build`).
3. orchestrator (chains visual-critique → ui-design; CALLS quality-gate and visual-critique, never self-grades).
4. Retire `ui-ux-studio` (fold v2 KB into design-suite).

## Resume / where things live

- **Branch:** `feat/design-suite-replan`
- **V2 Master Spec:** `docs/superpowers/specs/2026-07-19-design-suite-master-v2.md`
- **Phase 0 Plan:** `docs/superpowers/plans/2026-07-19-design-suite-phase0-foundations.md`
- **Deep R&D:** `docs/research/2026-07-19-design-suite-deep-rd.md`
- **Run evals:** under `plugins/design/*/evals/` (quality-gate, design-references, design-systems).
- **Contrast gate CLI:** `plugins/design/quality-gate/scripts/dmd.sh` (wraps `@google/design.md@0.3.0` lint + export + diff).
- **Plugin READMEs:** `plugins/design/{quality-gate,design-references,design-systems}/README.md`
