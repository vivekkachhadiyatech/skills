# Shader craft — the hand-GLSL recipe library (this is the premium look)

`three-3d-craft.md` covers scene craft (bloom, lighting, material, composition). This file covers the
one thing that most separates award 3D from generic AI 3D: **hand-written GLSL**. Deep-research (23
sources, `docs/research/2026-08-03-award-motion-3d-web-craft.md`) found the "expensive" look is
custom shaders — multi-pass FBO dispersion glass, FBM + domain-warp fog, GPGPU particles, baked
lighting, post-processing passes — **not** off-the-shelf materials. Studios ship the shader code.

**This reverses a past stance.** This suite used to steer builds AWAY from custom shaders (bug fear).
That coded away from the ceiling: the single highest-leverage move for stunning 3D is a shader, and
the bug fear is solved by discipline (§ 0), not avoidance. Reach for a recipe here before you settle
for a stock `MeshPhysicalMaterial` look.

Read this BEFORE committing a 3D direction that wants glass, fog/atmosphere, dense particles, a lit
world, or cinematic post — i.e. almost any flagship 3D brief.

---

## 0. The safety discipline that makes shaders SAFE (read first — this is why we can do this now)

Every recurring shader bug in this suite came from writing GLSL blind, then judging blind. Both are
fixed by process, not by avoiding shaders:

1. **Use LYGIA includes for the math, never hand-roll noise/curl/SDF.** The compile bugs that scared us
   off — scalar-swizzle curl (`snoise(...).z`), bad simplex, `sample`/reserved-word identifiers,
   vertex/fragment precision mismatch — all live in the hand-rolled math. LYGIA
   (`patriciogonzalezvivo/lygia`) ships battle-tested `noise/`, `generative/` (fbm, curl, worley),
   `sdf/`, `lighting/`, `color/` includes. **First choice for every building block.**
   - **Self-contained file:** paste the specific include's source inline (with a `// LYGIA <path>`
     credit comment) — do NOT runtime-fetch `lygia.xyz` in a shipped single-file build (network dep,
     defeats self-containment, CORS/outage risk). Use `lygia.xyz/resolve.esm.js` only during dev to
     resolve `#include` lines, then inline the result.
2. **Compile in a REAL GL context before you trust it.** `node --check` does NOT compile GLSL. A
   compile error silently kills the whole hero (black canvas). Verify with the browser console
   (`gl.getShaderInfoLog` on a failed compile) or `headless-gl`. Do this after pasting ANY recipe and
   after every edit to a shader string.
3. **Judge the RESULT on a real GPU** (`three-3d-craft.md` § 0). Swiftshader over-blooms and can't
   measure FPS — scoring a shader on headless frames scores a lie.

With these three, a shader is no more risky than any other code. The recipes below assume them.

**Uniform hygiene** (kills the precision-mismatch class): declare `precision highp float;` at the top
of the fragment shader; declare a uniform with the SAME type/precision in vertex and fragment; drive
time/scroll uniforms from JS refs (`uniforms.uTime.value = t`), never from React state (re-render
churn). `ShaderMaterial` gives you `projectionMatrix`/`modelViewMatrix`/`position`/`uv`/`normal` for
free — `RawShaderMaterial` does not (declare them yourself). Prefer `ShaderMaterial` unless you need
the control.

---

## 1. Dispersion glass (the signature "expensive" shader)

The multi-pass FBO glass from Maxime Heckel's refraction/dispersion writeup is the canonical
award-glass look: render the scene to a texture, then a glass mesh samples that texture with a
**per-channel** refraction offset (R, G, B refract by slightly different amounts → chromatic
dispersion at the edges) plus a **Fresnel** rim (edges more reflective/opaque than the face).

**Practical web version — screen-space refraction** (one extra pass, no true back/front FBO stack;
enough for a hero and far cheaper):

```js
// Pass 1: render everything EXCEPT the glass into an FBO.
const rt = new THREE.WebGLRenderTarget(innerWidth, innerHeight);
// each frame: glass.visible = false; renderer.setRenderTarget(rt); renderer.render(scene, camera);
//            glass.visible = true;  renderer.setRenderTarget(null); renderer.render(scene, camera);
```

```glsl
// --- glass fragment shader ---
precision highp float;
uniform sampler2D uScene;   // the FBO from pass 1
uniform vec2  uResolution;
uniform float uIor;         // ~1.15 base refraction strength (screen-space, not physical IOR)
uniform float uDispersion;  // ~0.015 — per-channel spread; the whole effect
uniform float uFresnelPow;  // ~3.0
varying vec3 vWorldNormal;
varying vec3 vViewDir;

void main() {
  vec2 uv = gl_FragCoord.xy / uResolution;
  // refract the screen-space sample along the surface normal
  vec2 n = vWorldNormal.xy;
  // sample R/G/B at increasing offset → dispersion fringe at the edges
  float r = texture2D(uScene, uv - n * uIor * (1.0 - uDispersion)).r;
  float g = texture2D(uScene, uv - n * uIor).g;
  float b = texture2D(uScene, uv - n * uIor * (1.0 + uDispersion)).b;
  vec3 refracted = vec3(r, g, b);

  // Fresnel: edges reflect/whiten, face is clear
  float fres = pow(1.0 - max(dot(normalize(vViewDir), normalize(vWorldNormal)), 0.0), uFresnelPow);
  vec3 col = mix(refracted, vec3(1.0), fres * 0.6);
  gl_FragColor = vec4(col, 1.0);
}
```

- **The dispersion is the whole point** — `uDispersion` 0 looks like cheap plastic; ~0.01–0.02 gives
  the prismatic edge that reads as real glass. Push it on curved/edgy geometry (bevels, rounded
  cubes), not flat planes (flat = no normal variation = no fringe).
- Tint by multiplying `refracted` by a glass color BEFORE the Fresnel mix. Keep it subtle.
- **True multi-pass** (separate back-face then front-face FBO passes, real per-channel IOR via
  `refract()` with three IORs) is the higher-fidelity version — do it only if the glass is THE hero
  and you have GPU headroom; the screen-space version above is the default.
- Anti-blowout: the Fresnel-to-white mix can clip — keep the `* 0.6` cap and ACES tone-map the
  composite (`three-3d-craft.md` § 1).

## 2. FBM + domain-warp fog / atmosphere (depth without geometry)

Flat dark backgrounds read "digital." Volumetric-feeling fog on a full-screen plane (or as a
background shader) adds the atmospheric depth award sites have. Use LYGIA's `fbm` + a domain-warp
(feed noise into noise) — do NOT hand-roll the noise.

```glsl
precision highp float;
uniform float uTime;
uniform vec2  uResolution;
varying vec2 vUv;
#include "lygia/generative/fbm.glsl"   // dev-resolve, then inline the source for shipping

void main() {
  vec2 uv = vUv * 3.0;
  // domain warp: offset the sample point by another fbm field → billowing, non-repeating
  vec2 warp = vec2(fbm(uv + uTime * 0.05), fbm(uv + vec2(5.2, 1.3) - uTime * 0.04));
  float f = fbm(uv + warp * 1.5);
  f = smoothstep(0.2, 0.9, f);              // shape the density
  vec3 fogA = vec3(0.02, 0.03, 0.06);       // deep base
  vec3 fogB = vec3(0.12, 0.10, 0.22);       // accent (tie to brand)
  gl_FragColor = vec4(mix(fogA, fogB, f), 1.0);
}
```

- Domain-warping (`fbm(uv + fbm(uv))`) is what makes it read as billowing atmosphere vs. a static
  cloud texture — the single move that lifts it above generic noise.
- Slow it down: multiply time by 0.03–0.06. Fast noise reads as TV static, not fog.
- As real depth fog on 3D geometry instead: use Three's built-in `scene.fog` (`FogExp2`) for the cheap
  version; the shader plane above is for the stylized full-screen atmosphere behind the hero.
- SDF masks (LYGIA `sdf/`) let you cut a crisp shape out of the fog (a logo, a horizon) — combine
  `f * step(sdfShape, 0.0)`.

## 3. GPGPU particles (dense, GPU-simulated — the particle look that isn't a CPU `Points` toy)

A few thousand CPU-animated `Points` reads generic. Award particle fields run on the GPU: positions
live in a floating-point texture, a simulation shader advects them through a **curl-noise flow field**
each frame (ping-pong between two render targets), and a render shader draws them. XYZ packed in RGB.

Structure (three.js-journey GPGPU flow-field lesson is the canonical reference):

```
1. positionsTexture (DataTexture, RGBA float, one texel per particle = its XYZ)
2. two FBOs (ping/pong). Simulation shader reads texel → advects → writes new XYZ.
3. Points geometry with a `reference` attribute (each vertex's UV into the position texture).
4. Vertex shader reads the current position texture at `reference`, sets gl_Position.
```

Simulation fragment shader (the flow field — LYGIA curl, NOT a hand-rolled scalar swizzle):

```glsl
precision highp float;
uniform sampler2D uPositions;  // previous frame's XYZ
uniform float uTime, uDelta;
varying vec2 vUv;
#include "lygia/generative/curl.glsl"   // vec3 curl(vec3) — the correct 3-sample potential

void main() {
  vec3 pos = texture2D(uPositions, vUv).xyz;
  vec3 flow = curl(pos * 0.4 + uTime * 0.05);   // divergence-free → swirling, no sinks
  pos += flow * uDelta * 0.5;
  gl_FragColor = vec4(pos, 1.0);
}
```

- **Curl noise is why it swirls beautifully instead of drifting** — it's divergence-free, so particles
  never collapse to a point or fly off uniformly. Hand-rolling curl is exactly the recurring compile
  bug (`snoise(...).z` on a scalar); LYGIA's `curl` samples a proper vec3 potential. Use it.
- Additive blending + low per-point alpha (~0.4) + a sharp radial falloff in the point's frag shader →
  a dense mass reads as *many points with dark cores*, not a solid glow (`three-3d-craft.md` § 1).
- Reset/respawn: store an initial-position texture and lerp back toward it, or wrap, so the field
  doesn't dissipate over a long scroll.
- This is genuinely more code than a `Points` cloud. Worth it for a hero particle beat; overkill for
  incidental sparkle (use `Points` there).

## 4. Baked lighting (a lit world without runtime light cost)

Real-time lights are expensive and often read flat. The Codrops "3D world in the browser with Blender
+ Three" approach: **bake** the lighting in Blender (or an offline pass) into a lightmap/vertex-color
texture, ship it on a `MeshBasicMaterial` (no runtime lighting), and break up the flatness with a
noise mix in the shader. Cheap to render, looks lit.

- **Material:** `MeshBasicMaterial` with the baked texture as `map` — it ignores scene lights (that's
  the point; the light is already painted in).
- **Breakup:** a small `onBeforeCompile` injection or a custom shader that mixes the baked map with a
  faint FBM (LYGIA) so large flat surfaces get organic variation instead of a dead gradient.
- **Assets:** GLB + Draco (geometry) + KTX2 (the baked textures) — see `asset-pipeline.md`. This is the
  path when the brief wants an explorable *scene/world*, not a single hero object.
- The hero-object path (one raymarched or PBR object) does NOT need this — baked lighting is for
  populated scenes where per-light cost would tank FPS.

## 5. Post-processing passes (cinematic grade — beyond bloom)

Bloom is table-stakes (`three-3d-craft.md` § 1). Cinematic post adds depth and film character via
`EffectComposer` custom `ShaderPass`es. Order: render → bloom → DOF → chromatic aberration → grain →
color grade → output.

**Chromatic aberration** (radial — a film-lens signature; subtle):

```glsl
precision highp float;
uniform sampler2D tDiffuse;
uniform vec2 uResolution;
uniform float uAmount;   // ~0.003 — MORE than this reads broken, not cinematic
varying vec2 vUv;
void main() {
  vec2 dir = vUv - 0.5;                    // radial: 0 at center, grows to edges
  float r = texture2D(tDiffuse, vUv - dir * uAmount).r;
  float g = texture2D(tDiffuse, vUv).g;
  float b = texture2D(tDiffuse, vUv + dir * uAmount).b;
  gl_FragColor = vec4(r, g, b, 1.0);
}
```

- **Depth of field:** Three ships `BokehPass` (`examples/jsm/postprocessing/BokehPass`). A shallow
  focal plane on the hero, background soft = instant premium. Cheaper fake: blur by screen-space
  distance from a focal Y. Use the real `BokehPass` for a hero, the fake for ambient.
- **Film grain:** add per-pixel noise scaled ~0.03–0.06 over the composite (LYGIA `generative/random`
  or a hash) — kills the "too-clean digital" flatness. Animate the seed per frame so it shimmers like
  real grain, don't leave it static.
- **Color grade:** the biggest cinematic lever. Either a tone curve (lift shadows toward a hue, roll
  highlights toward a warm/cool) in a final pass, OR a 3D LUT texture (`.cube` → PNG strip) sampled
  per pixel — the same tool colorists use. A cohesive grade makes disparate elements feel shot on one
  camera. Do this last, over everything.
- **Restraint:** every pass costs GPU and can over-process into "Instagram filter" territory. CA ≤
  0.003, grain ≤ 0.06, grade subtle. Verify the stack's cost on a real GPU (§ 0.3) — post is where FPS
  quietly dies.

---

## When to reach for which (quick router)

| Brief wants… | Recipe |
|---|---|
| Glass / crystal / liquid / prism hero | § 1 dispersion glass |
| Atmosphere, depth, "not a flat void" background | § 2 FBM domain-warp fog |
| Dense reactive particle field (hero beat) | § 3 GPGPU particles |
| Explorable lit scene/world (many surfaces) | § 4 baked lighting |
| Cinematic finish on any of the above | § 5 post-processing (DOF + CA + grain + grade) |
| Incidental sparkle, a few dozen points | plain `Points` — do NOT GPGPU |
| Single metal/plastic hero object | PBR `MeshPhysicalMaterial` (`three-3d-craft.md` § 3), maybe § 5 |

Pick ONE signature shader beat per build (`three-3d-craft.md` § 5 — one focal idea). Stacking dispersion
glass + GPGPU + fog + heavy post in one view reads busy and tanks FPS. Craft is one bold shader done
well, graded and lit, not every recipe at once.

---

## Sources
- Maxime Heckel — refraction/dispersion/Fresnel shader-light effects (`blog.maximeheckel.com`) — § 1.
- three.js-journey — GPGPU flow-field particles lesson; Codrops FBO particles (2021) — § 3.
- Codrops — "3D world in the browser with Blender + Three.js" (baked lighting) — § 4; post-processing tag — § 5.
- LYGIA (`patriciogonzalezvivo/lygia`) — noise/fbm/curl/sdf/color includes; the compile-safety backbone (§ 0).
- Deep-research `docs/research/2026-08-03-award-motion-3d-web-craft.md` (23 sources, 3-vote verified) — the "expensive = hand GLSL" finding and the anti-templating framing.
