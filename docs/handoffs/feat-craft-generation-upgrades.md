# Continuation — feat/craft-generation-upgrades

> Resuming in a new session? Assume zero memory of the prior one. Read top-to-bottom,
> run **Verify current state**, then start at **Next action**.

**Task:** Harden the design suite so it produces genuinely *premium / stunning* motion + 3D
marketing sites (Awwwards-tier), not "clean but templated / demo-grade" output.
**Success =** a flagship build reads as an agency/award site — real craft (shaders, bespoke
assets, choreography), not procedural-toy 3D or stock-photo demos; `visual-critique` Craft & Finish
≥80 AND it actually *feels* expensive on a foreground eyeball.
**Branch:** `feat/craft-generation-upgrades` (NOT merged; all work below is uncommitted — `git status`).

---

## Done so far (this task) — Steps 1–8, all live after `/reload-plugins`
Plan + status: `docs/premium-design-upgrade-plan.md` (read it — has each step's files).
1. **Live requirement-first references** — `design-references/knowledge/live-reference-retrieval.md`; ingest degrades to WebFetch; reference-grounding in ui-design/landing-page/landing-3d runs web-first, fail-loud.
2. **Cinematic recipes** — `interactive-landing-page/knowledge/cinematic-recipes.md` (video-hero loop + liquid-glass + scroll image-sequence); landing-page stack-router "cinematic tier"; media-asset feeds it.
3. **Design-system grounding** — `ui-design/knowledge/design-system-grounding.md` (ground structure in Linear/Radix/Carbon then diverge); ui-design Step 2b.
4. **Anti-slop detector** — `visual-critique/knowledge/anti-slop.md` + a critique "anti-slop pass".
5. **Technique corpus** — `design-references/knowledge/references/INDEX.md` technique-tagged entries.
6. **Real-visual-QA gate** — `quality-gate/knowledge/visual-qa.md` (state hook per beat, FPS, ≥3 widths, fallback frame; tooling matrix incl. **ego-browser** = best for true multi-viewport + DOM; FPS occlusion-throttled everywhere); wired into behavior + landing-* Step 9 + orchestrate Deliver (blocking pre-review gate).
7. **Premium-finish layer** — `ui-design/knowledge/premium-finish.md` (micro-typography/optimizeLegibility/font-feature/text-wrap-balance/tabular, filmic grain, momentum/Lenis choreography, detail density); ux-rubric adds 13th category **Craft & Finish**; critique scores it; ui-design/landing-page/landing-3d require it.
8. **Cinematic art-direction** — `interactive-landing-page/knowledge/cinematic-art-direction.md` (art-direction MAP: per-section tone + composition + ONE signature moment; tonal rhythm ≥2 shifts; image-as-spotlit-hero); wired into landing-page/landing-3d art-direction step; anti-slop.md adds composition tells.

## Deep-research findings (verified, 104 agents) — the basis for Steps 9–12
**FULL report (durable, all 23 sources + refuted claims + caveats):** `docs/research/2026-08-03-award-motion-3d-web-craft.md`. Read it — condensed highlights below.
- **The "expensive" look is HAND-WRITTEN GLSL**, not off-the-shelf: multi-pass FBO glass (per-channel IOR dispersion, Fresnel, back/front passes), FBM + domain-warp fog, SDF masks, RGB-offset depth parallax. [Heckel, Trionn]
- **GPU particles (GPGPU ping-pong FBOs, XYZ in RGB); 3D worlds bake lighting into textures** (MeshBasicMaterial + noise) with GLB+Draco+KTX. [three.js-journey, Codrops]
- **Scroll decoupled from React** (uniforms from refs, Lenis on gsap.ticker, DOM over canvas); **assets often generative** (video→VGGT point cloud). [Codrops/Shopify Spring'26, 14islands]
- **Generic AI → ~12 stock motifs; the differentiator is ANTI-TEMPLATING + craft, NOT the stack.** [Cell Press 2025]
- **REFUTED (0-3):** no single winning stack (Trionn uses raw Three over R3F; some use r3f-scroll-rig w/o Lenis). **Stack is NOT the differentiator.** → our single-file-vanilla default is fine; do NOT chase R3F. Chase shaders + assets + anti-templating.

## The diagnosis (what's wrong with our skills)
Suite optimizes **process + safety** (gates, fallbacks, single-file, *avoiding* shader bugs). Award work
optimizes **craft + anti-templating** (hand GLSL, GPGPU, baked light, bespoke assets, one bold idea).
**Root cause: `three-3d-craft.md` steers builds AWAY from custom GLSL** ("scaled transparent shells,
no custom shader") — the single highest-leverage thing that makes 3D stunning. We coded away from the ceiling.

---

## Steps 9–12 — DONE (uncommitted, needs `/reload-plugins` to go live)
1. **Step 9+11 (shader craft): new `interactive-landing-page/skills/knowledge/shader-craft.md`** — one
   cohesive hand-GLSL recipe library: § 0 safety discipline (LYGIA includes for noise/curl/SDF +
   compile-in-real-GL + real-GPU judge = shaders are now safe, reversing the away-from-shaders stance);
   § 1 dispersion glass (screen-space FBO, per-channel IOR + Fresnel); § 2 FBM domain-warp fog; § 3 GPGPU
   FBO particles (curl flow field); § 4 baked lighting; § 5 post-processing (CA/DOF/grain/color-grade);
   a when-to-use router (one signature shader beat per build). Steps 9 and 11 folded into this one file
   (ponytail — all hand-GLSL craft).
2. **Step 10: new `interactive-landing-page/skills/knowledge/asset-pipeline.md`** — the "expensive" asset
   hierarchy (bespoke/generated > commissioned > generative > CC0 props > stock LAST); `media-asset` as
   the DEFAULT tier-1 hero visual; GLB+Draco+KTX2 loading (gltf-transform compress); Sketchfab/Megascans
   sourcing with per-asset license discipline; anti-generic checklist.
3. **Step 12: corpus** — INDEX.md already had Lusion/Active Theory/Bruno Simon/Codrops distilled axes
   (Step 5); added **Trionn** (the research's key architecture exemplar: raw Three+GSAP+Lenis+audio,
   editorial type over canvas). Live per-build ingestion stays wired via `live-reference-retrieval.md`.

**Wiring (so the files aren't dead):** `three-3d-craft.md` intro now points to both; `landing-3d` intake
reads both on flagship briefs + Step 3 (asset-pipeline for imagery) + Step 4 (shader-craft for the
signature beat); `landing-page` Step 3 (asset-pipeline for imagery); `media-asset` SKILL (default premium
hero, not just an add-on). All refs verified resolvable.

## Next action
- **`/reload-plugins`** then a flagship dogfood build (the LUMEN-style brief the user was unsatisfied
  with) to prove Steps 9–12 lift real premium-ness — that dissatisfaction was the craft/asset gap these
  steps fill, per the diagnosis below.
- **Commit decision still open** — Steps 1–12 all uncommitted; user hasn't chosen to commit. Ask before
  committing (Rule 14/20: no AI-attribution trailers).

## Verify current state
```
cd /Users/vivek/Projects/personal/skills
git branch --show-current            # feat/craft-generation-upgrades
git status --short | wc -l            # ~30 changed/new files (Steps 1-8), uncommitted
ls plugins/design/interactive-landing-page/skills/knowledge/   # cinematic-recipes.md, cinematic-art-direction.md, three-3d-craft.md present
ls plugins/design/ui-design/skills/knowledge/premium-finish.md plugins/design/quality-gate/skills/knowledge/visual-qa.md
grep -c "Craft & Finish" plugins/design/visual-critique/skills/knowledge/ux-rubric.md   # >=1 (13th category)
ls plugins/design/interactive-landing-page/skills/knowledge/shader-craft.md plugins/design/interactive-landing-page/skills/knowledge/asset-pipeline.md  # Steps 9-11, 10
grep -rl "shader-craft.md\|asset-pipeline.md" plugins/design/ | wc -l   # >=6 (files referencing the new KB)
grep -c "^## Trionn" plugins/design/design-references/skills/knowledge/references/INDEX.md   # 1 (Step 12)
# then in Claude Code: /reload-plugins   (skills only go live after this)
```

## Decisions & assumptions not yet obvious from code
- **Stack is NOT the differentiator** (deep-research, refuted 0-3) — keep single-file vanilla Three as default; the win is shaders/assets/anti-templating, not R3F.
- For **car / vehicle** marketing sites, route `landing-page` (cinematic photography), NOT `landing-3d` — a procedural car reads as toy; real premium sites are photo/render-driven.
- **Imagery is the honest ceiling** for fictional brands: stock (Pexels — free-commercial, no attribution, but no brand-endorsement) reads demo + shows real badges. Real fix = bespoke render/AI/commissioned (Step 10).
- Steps 1–8 are **not committed** — user hasn't decided to commit yet. Ask before committing (Rule 14/20: no AI-attribution trailers).

## Gotchas
- **FPS is UNVERIFIABLE in automation** — every headless/bg tab occlusion-throttles rAF to ~1fps even when `visibilityState:visible` (tell: `hasFocus()` false, rAF~1 vs setTimeout~59). Only a foregrounded human eyeball or a foreground GPU trace measures real FPS. Never report a rAF FPS number.
- **ego-browser**: best for true multi-viewport (`Emulation.setDeviceMetricsOverride` + `setEmulatedMedia pointer:coarse`) and DOM-state via `js()`; its `captureScreenshot` is FLAKY on heavy continuous-render pages (times out) — use claude-in-chrome for stills there. Lenis intercepts `scrollTo` (use `window.__qa.setProgress` hook or reduced-motion emulation to position for capture).
- **Demo builds** live in `~/Downloads/` (altura, nocturne, lumen, cinematic-hero-proto, jack-3d-creator, etc.) — all localhost servers were KILLED at session end; re-serve with `python3 -m http.server <port>` from the folder. User was "not satisfied" with LUMEN's premium-ness → the reason is Steps 9–12 (craft/assets), not a bug.
- **Build 3D safely**: past shader bugs = scalar-swizzle curl (`snoise(...).z`), `sample` reserved word, uniform precision mismatch — compile GLSL in a REAL GL context, not `node --check`. LYGIA includes avoid these (Step 9).
- Cross-plugin KB refs use `../../../<plugin>/skills/knowledge/<file>.md` (3 levels up from a skill's SKILL.md). Verified working.
