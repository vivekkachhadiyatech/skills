# Skills Repo — Handoff

**Date:** 2026-08-03 · **Branch:** `feat/craft-generation-upgrades` (open, uncommitted) · **Last verified:** Steps 1–8 skill upgrades live after `/reload-plugins`; 3 flagship demos built + QA'd on real GPU (Altura/NOCTURNE/LUMEN); deep-research (104 agents) diagnosed the remaining craft gap.

## Active work → see `docs/handoffs/feat-craft-generation-upgrades.md`

Current branch hardens the design suite toward genuinely premium motion/3D output. **Steps 1–8 DONE**
(live references · cinematic recipes · design-system grounding · anti-slop · technique corpus ·
real-visual-QA gate + ego-browser tooling · premium-finish layer · cinematic art-direction) — see
`docs/premium-design-upgrade-plan.md`. **Steps 9–12 NEXT** (from deep-research): reverse the anti-shader
stance → a safe GLSL craft library; an asset pipeline (GLB/Draco/KTX + Sketchfab/Quixel + media-asset
as default premium visual); GPGPU + post-processing recipes; ingest real award sites into the corpus.
**Root finding:** the suite is strong on process/gates but codes *away* from the craft (hand-written GLSL,
bespoke assets) that actually makes sites stunning — `three-3d-craft.md` even tells builds to avoid shaders.
Resume from the continuation handoff above; nothing on this branch is committed yet.

## Prior state (merged)

Design Suite Phase 4 complete (merged). Current branch adds the **5-gate creative + behavioral spine** to `interactive-landing-page`:
1. DIRECTION committed (5 axes + token set) before any build
2. `design-references:synthesize` ≥2 parents before token emit
3. Anti-default guard: no blue/purple cluster primary without `anti-default-ok`
4. `quality-gate:behavior` called; no-browser → UNVERIFIED (not false PASS)
5. `visual-critique:critique --score` forced; iterate ≤2 rounds if <90

InboxOS proof run: v2 DIRECTION (warm-black + mint, non-generic), synthesize 2 parents, horizontal scroll verified via browser drive, a11y 100, critique 74 → iterate.

## Verified

- 5 eval-assert keywords present in EXPECTED.md (DIRECTION, synthesize, anti-default, behavior, critique)
- `15 plugins valid` (marketplace.json count + all plugin.json parse)
- `test-anti-default.sh` → PASS
- `test-media-gen.sh` → media self-check ok

## Next

Merge `feat/landing-creative-behavioral-spine` to main. No other open work.

## Resume / where things live

- **Branch:** `feat/landing-creative-behavioral-spine`
- **Eval:** `plugins/design/interactive-landing-page/evals/landing-page/EXPECTED.md` (Scenario 3)
- **References ledger:** `REFERENCES.md` (section H)
- **V2 Master Spec:** `docs/superpowers/specs/2026-07-19-design-suite-master-v2.md`

## Landing-page gate refinements (2026-07-21)

Shipped to main: `quality-gate:behavior` now samples stuck-opacity IN-VIEW (not page-bottom) + checks section-overlap (pinned-release bug); `interactive-landing-page` feeds `visual-critique` IN-VIEW act frames for scroll-scrubbed pages (a flattened full-page shot under-scores them). Proven on a QuantumOS cinematic build: behavioral gate caught a hero headline stuck at opacity:0 that Lighthouse passed at a11y 100; forced critique went 71→81→86→91 (cleared ≥90) after correct in-view input + named-defect fixes.
