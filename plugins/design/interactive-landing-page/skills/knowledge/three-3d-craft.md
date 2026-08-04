# Three.js / WebGL — CRAFT knowledge (making 3D look GOOD, not just run)

`three-3d-webgl.md` covers *reliability* (init, fallback, perf, dispose). This file covers *scene craft* — bloom, lighting, material, motion, composition. **`shader-craft.md` covers the single highest-leverage move — hand-written GLSL (dispersion glass, FBM fog, GPGPU particles, baked lighting, cinematic post) — which deep-research found is what most separates award 3D from generic AI 3D. For a flagship 3D brief, read `shader-craft.md` too; a stock `MeshPhysicalMaterial` look is the generic ceiling.** For models/textures/imagery, `asset-pipeline.md` (bespoke/generated visual beats stock, GLB+Draco+KTX loading). Every rule here comes from a recurring failure: builds that were engineering-sound but looked mediocre or blew out. Read this BEFORE committing a 3D DIRECTION and BEFORE tuning a scene.

---

## 0. The verification truth (read first)

**A headless/software renderer (swiftshader) is NOT sufficient to judge 3D.** It over-blooms (bright things clip to flat white), can't measure FPS/smoothness at all, and mis-maps pinned scroll. Scoring `visual-critique` on swiftshader frames = scoring a lie. Judge 3D on a **real GPU**:
- Deploy to a public URL → load via `chrome-devtools` MCP, OR local URL → `claude-in-chrome` extension (drives the user's real browser).
- If neither is available, mark **visual + perf UNVERIFIED** and require a user eyeball (a screenshot from the user is the fastest real signal). Do NOT claim it "looks good" from a headless capture.

This is the #1 lesson: most 3D misses trace to judging blind.

---

## 1. Bloom & tone-mapping discipline (the #1 recurring visual bug)

Bright emissive/particles/metal repeatedly blew to a **flat white blob** (forge molten, neural core, triptych device, molten particles). The fix is always the same — make it a default, not a per-build rediscovery:

- **ACES tone-map the composite:** `renderer.toneMapping = THREE.ACESFilmicToneMapping; renderer.toneMappingExposure ≈ 1.0`. Highlights roll off instead of clipping to 255.
- **Bloom threshold high, strength low:** `UnrealBloomPass` `threshold ≈ 0.85–0.9` (only true speculars bloom, never midtones), `strength ≈ 0.4–0.6`, `radius ≤ 0.5`. A hot-but-correct bloom shows a **dark core → bright rim**, not a uniform white cloud.
- **Clamp source emissive:** cap emissive intensity (~0.6–1.4) so no surface hits 1.0 luminance *before* bloom. If it's white before bloom, no bloom setting saves it.
- **Additive particles:** lower per-point alpha (~0.45) + a sharp radial falloff so a dense mass reads as *many points with dark cores*, not a solid glow. Not everything should glow — reserve emissive for the ONE thing that matters.
- Half-res raymarch/particle RT exaggerates bloom too — tune on the real GPU.

## 2. Lighting

Generic 3D is under-lit or flat-lit. Premium 3D is *composed light*:
- **3-point rig:** a KEY (strong, off-axis), a FILL (soft, opposite, ~1/3 key), a RIM/back light (separates the object from the background — this is what makes it read as *solid*). Cut the key hard if the object blows out (the forge device blew white from an over-bright key, not just bloom).
- **Environment = reflections carry the color story.** Real reflections (HDRI PMREM, or `RoomEnvironment`, or a *procedural* studio gradient sampled off the reflected ray) make metal/glass believable. No env = plastic. Procedural env keeps the file self-contained (no external HDRI/CORS).
- **Edge-lit silhouette** on the hero/climax object so it separates from the dark — the triptych reveal only "read as a machine" once a rim light was added.

## 3. Material

- **PBR ranges:** metal `metalness ~0.9`, `roughness 0.2–0.45` (a streak specular, not a mirror plate — high polish + a bright light = white blowout). Glass `transmission 0.5–0.7` (NOT 1.0 — 1.0 catches a pure-white hotspot), `ior ~1.5`, add tint. Cap `envMapIntensity ~0.45–0.7`.
- **Fresnel rim** (cyan/accent) on chrome for the premium edge glow.
- **Nothing perfect:** micro-roughness variation, subtle wear reads more real than a flawless surface.

## 4. Motion taste

- **Organic vs mechanical easing:** liquid/organic = long noise-driven easings; mechanical/UI = crisp `ease-out` (`cubic-bezier(0,0,.2,1)`), 150–300ms. Don't mix carelessly. (Delegated to `interaction-motion:motion` — but the *character* per act is a craft choice.)
- **Restraint > flash.** Slow camera drift + one focal motion beats ten competing animations. Calm reads premium; busy reads amateur.
- **Continuous, no cuts.** Scroll-driven camera = ONE keyframe path or a damped progress `p`; never jump between states.
- **Telegraph in the static frame:** the still (reduced-motion) render should already read as intentional — draw-in targets, connectors, mid-count numbers.
- **Settle guarantee:** any scroll-driven text/geometry MUST reach a clean terminal state at `progress→1` (the neural climax scrambled because the reveal never settled). Force-settle on the final beat; don't dissolve the last one.

## 5. Composition

- **ONE focal object / idea per view.** Negative space around it. The eye needs somewhere to rest.
- **Camera framing:** rule-of-thirds, don't center-and-symmetric everything (reads static). Off-center the hero; save dead-center for finality.
- **Copy legibility over 3D is non-negotiable:** solid/near-solid scrim panels behind text (≥0.85 alpha) — copy on bare busy 3D was a repeat failure. A soft dark plate is fine; legibility wins over subtlety.

## 6. ANTI-TROPE — reject the expected answer

The recurring "not out of the box" failure = defaulting to the same vocabulary. Before building, if the concept is one of these, **reject it and re-pick** (or justify against the brief):
- radial particle burst / starfield
- a single glowing core in a dark void
- a rotating globe (especially for travel/global products — it's THE expected answer)
- uniform bloom everywhere
- "abstract gradient blob rotating"

Instead: **commit ONE bold, reference-grounded concept** that's specific to *this* product's domain. For a travel app the out-of-box move is NOT a globe — it's "the itinerary drawing itself", "type as terrain/topographic map", a "paper-craft diorama". Ground the choice in real ingested references (§ 7), not memory.

## 7. Concept-first + reference grounding (do this BEFORE code)

1. **Ingest real award references** — when a browser MCP is available, `design-references:ingest` actual 3D award sites (see § Resources) to extract their real palette/motion/material/composition axes. Corpus-only fallback is a LAST resort, not the default — and the corpus needs 3D entries (it currently has only 2D product sites — a known gap to fill).
2. **Synthesize ≥2 into ONE original concept** with the anti-copy divergence gate. Assign each axis (color / motion / material / composition) to a different parent; diverge each.
3. Only then commit the DIRECTION (+ 3D-motif) and build.

---

## Resources — best 3D-web references, libraries, KB (adoption verdicts)

### Reference corpus to INGEST (aesthetic grounding — inspiration only, never clone)
| Source | What | Use |
|--------|------|-----|
| **Awwwards** (3D/WebGL filter) · **Godly** · **Codrops** demos | The bar for award 3D — art direction, motion character | `design-references:ingest` a few per build; extract axes, diverge |
| **Lusion**, **Active Theory**, **Bruno Simon** (bruno-simon.com) | Canonical premium WebGL studios/portfolios | Motion/material/composition reference. Study, don't copy layouts |
| **Codrops "Tympanus"** tutorials (GPGPU particles, grid displacement + RGB shift, liquid raymarching) | Working technique references | Re-implement the *technique*, not the demo |

**Gap to fix:** `design-references/references/full.md` (the corpus) is all 2D product sites. Add distilled 3D entries (the studios above) so `retrieve`/`synthesize` has 3D to blend.

### Libraries / engines (adopt as stack — verify versions per build)
| Source | License | Verdict |
|--------|---------|---------|
| **Three.js** (mrdoob/three.js) | MIT | Core renderer — single-file default. |
| **React Three Fiber + drei** (pmndrs) | MIT | **Recommended for smoothness on unknown GPUs** — `<PerformanceMonitor>` + `<AdaptiveDpr>` auto-scale, `<ScrollControls>` = smooth scroll with NO pinning (single-file + GSAP pinning JANKED; R3F auto-scaling did not). Elevate this above single-file when perf matters. |
| **@react-postprocessing** (pmndrs) | MIT | Bloom/DOF/effects for R3F. Bloom disciplined per § 1. |
| **@react-three/a11y** (pmndrs) | MIT | Focus/labels for 3D. ⚠️ **stale** — latest is v3.0.0 (2022, verified); test before relying. |
| **@14islands/r3f-scroll-rig** | **ISC** (permissive, not MIT) | Scroll-synced R3F canvas. |
| **GSAP + ScrollTrigger/ScrollSmoother** | free-to-use, **proprietary** | Now free (Webflow/GreenSock). Load via CDN/npm; **do NOT vendor as OSS**. For scroll-3D prefer R3F `<ScrollControls>` (no pin) OR GSAP progress-driven with NO pinning (pinning + heavy WebGL = jank). |
| **Spline / react-spline** | wrapper MIT, **scenes proprietary** (Spline editor) | No-code 3D; real Core-Web-Vitals cost — lazy-load + poster required. Only if handed a Spline scene. |
| **pmndrs/react-three-next** | MIT | Maintained R3F + Next.js starter — reference architecture if going the R3F-project route. |

### Technique / shader references (re-implement or include — canonical, verified)
| Source | License | Use |
|--------|---------|-----|
| **LYGIA** (patriciogonzalezvivo/lygia) | permissive (see repo) | **Reusable multi-language SHADER LIBRARY** — battle-tested `noise/`, `sdf/`, `generative/curl`, `lighting/`, `color/` GLSL includes. **USE THIS instead of hand-writing noise/curl/SDF** — it prevents exactly the recurring compile bugs (scalar-swizzle curl, bad simplex). First choice for shader building blocks. |
| **glNoise** (FarazzShaikh/glNoise) | MIT | GLSL noise library (Perlin/Simplex/Worley) — lighter alternative to LYGIA for just noise. |
| **Inigo Quilez** (iquilezles.org/articles/distfunctions) | reference | SDF primitives, `opSmoothUnion` (polynomial smin), soft shadows, raymarching, palettes — THE raymarched-metal reference. |
| **The Book of Shaders** (thebookofshaders.com) | reference | Noise, fBm, patterns, GLSL fundamentals. |
| **Ashima / Stefan Gustavson `webgl-noise`** (github.com/stegu/webgl-noise) | **MIT** | Canonical GLSL simplex. ⚠️ curl needs a **vec3 potential** (3 offset samples) — swizzling a scalar `snoise(...).z` is a compile error that recurred; `sample` is a **GLSL reserved word**. (Prefer LYGIA's curl to avoid this.) |

### Assets — prefer CC0, keep the hero model-free
| Need | Source | License |
|------|--------|---------|
| HDRI (chrome reflections) | **Poly Haven** · ambientCG | CC0 — credit in footer. Or use a **procedural env** to stay self-contained. |
| PBR textures | Poly Haven · ambientCG | CC0. Compress (ktx2/webp), ≤2K. |
| GLB props (not the hero) | Poly Haven · Quaternius · Kenney | CC0/permissive, Draco/meshopt. |
| Fonts | Google Fonts · Fontshare | Self-host + subset. |
| Tool index | **threejsresources.com** · Fasani/three-js-resources | Living directory of libs/loaders/debug tools. |

Asset hygiene: CC0 preferred, credit in the footer anyway; the raymarched hero is math (no model) so the only real asset weight is one HDRI — or go procedural for zero external assets.

---

## Sources
- Inigo Quilez (SDF/raymarch/smin), The Book of Shaders (noise/GLSL) — technique references, re-implemented. Ashima/Gustavson `webgl-noise` — MIT.
- **LYGIA** (patriciogonzalezvivo/lygia) + **glNoise** (FarazzShaikh, MIT) — shader-include libraries; prefer over hand-rolled noise/curl/SDF to avoid recurring compile bugs.
- pmndrs (R3F, drei, react-postprocessing, react-three-a11y v3.0.0/2022, react-spline wrapper, react-three-next) — MIT. 14islands/r3f-scroll-rig — **ISC**. Spline scenes proprietary.
- **gltf-transform** (donmccurdy, MIT) — glb Draco/meshopt compression for any prop models.
- Poly Haven, ambientCG, Quaternius, Kenney — CC0 assets. Google Fonts, Fontshare — fonts.
- Awwwards, Godly, Codrops/Tympanus, Lusion, Active Theory, Bruno Simon — aesthetic references (ingest via design-references, never clone).
- Recurring-failure rules distilled from this suite's own 3D builds (bloom blowout, blind-QA, shader reserved-words/scalar-swizzle, pinning jank, unsettled reveals).
