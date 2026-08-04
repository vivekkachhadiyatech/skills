# Asset pipeline — the imagery/model ceiling (stock reads generic; bespoke reads premium)

Deep-research (`docs/research/2026-08-03-award-motion-3d-web-craft.md`) named this the honest ceiling:
generic AI/stock visuals converge to ~12 stock motifs ("visual elevator music"); award sites use
**bespoke or generative assets** — custom renders, commissioned photography, generative point clouds,
baked 3D worlds. The stack is not the differentiator; the assets (and anti-templating) are. This file
is the pipeline: **what to load, where to source it, and why the default premium visual is a generated
render, not a stock image.**

Applies to both `landing-page` (imagery) and `landing-3d` (models/textures).

---

## 0. The hierarchy of "expensive" (pick the highest you can afford)

1. **Bespoke render / generated visual** (via `media-asset:generate`, or a real 3D render) — DEFAULT
   for a flagship brief. A prompt-shaped render of THIS product/scene reads bespoke and carries no
   third-party watermark or recognizable stock face.
2. **Commissioned / real product photography** — when the brief has real assets, always prefer them.
3. **Generative asset** — video → point cloud (VGGT), captured geometry, procedural texture. What
   Shopify's Spring'26 did; reads unmistakably custom.
4. **CC0 / permissive stock 3D + textures** (Poly Haven, Quaternius, Kenney, ambientCG) — fine for
   *props and textures* in a scene, never for THE hero.
5. **Stock photography** (Pexels/Unsplash) — LAST resort. Reads demo-grade, shows recognizable
   faces/places, and risks a visible brand/logo in the frame. Use only as a scaffold to be replaced.

**The rule:** for any brief that says premium / cinematic / agency / expensive, the hero visual should
be tier 1–3. Dropping to stock (tier 5) is the single most common reason a build "looks AI-generated."
If you must ship stock, say so and flag it as the known ceiling (this is honest per Rule 12).

## 1. media-asset as the DEFAULT premium visual (not an afterthought)

`media-asset:generate` (paid, fal.ai, hard spend gate) is the practical tier-1 path for a fictional
brand with no real assets. Reach for it FIRST on a flagship brief, not after stock disappoints.

- **What to generate:** the hero image/render, section key-art, a texture/matcap, or (cinematic tier)
  a 5s seamless loop video / a start-end frame pair for a scroll image-sequence (see
  `cinematic-recipes.md` — media-asset already feeds it).
- **Spend gate is real:** `media-asset` states the estimated cost and refuses without explicit
  confirmation. So: propose the generated-asset direction to the user, name the cost, get the go. If
  spend is declined, fall back down the hierarchy (§ 0) and FLAG that the imagery is at the ceiling —
  don't silently ship stock and call it premium.
- **The agent never handles the key** (media-asset's contract). Don't ask for or paste an API key.

## 2. 3D model loading — GLB + Draco + KTX2 (the compressed pipeline)

When a scene needs real geometry (a product model, a populated world), ship it compressed. Award
pipelines are GLB + Draco (geometry) + KTX2 (textures) — the finding was 2-1 on compression, so treat
KTX2 as recommended-not-mandatory, but Draco is standard.

```js
import { GLTFLoader }  from 'three/addons/loaders/GLTFLoader.js';
import { DRACOLoader } from 'three/addons/loaders/DRACOLoader.js';
import { KTX2Loader }  from 'three/addons/loaders/KTX2Loader.js';

const draco = new DRACOLoader().setDecoderPath('https://www.gstatic.com/draco/versioned/decoders/1.5.7/');
const ktx2  = new KTX2Loader().setTranscoderPath('https://cdn.jsdelivr.net/npm/three/examples/jsm/libs/basis/').detectSupport(renderer);
const loader = new GLTFLoader().setDRACOLoader(draco).setKTX2Loader(ktx2);
loader.load(url, (gltf) => scene.add(gltf.scene));
```

- **Compress before shipping** with `gltf-transform` (donmccurdy, MIT):
  `gltf-transform optimize in.glb out.glb --compress draco --texture-compress ktx2`. An uncompressed GLB
  can be 10–50× larger — it blows the LCP budget the landing-3d gate enforces.
- **Budget:** keep the hero model under a few MB after compression; lazy-load it (mount under the LCP
  budget, `three-3d-webgl.md`), show the poster until it's ready.
- **Draco decoder / KTX2 transcoder are external** (gstatic / jsDelivr CDN above) — a single-file build
  still needs network for these. That's standard and acceptable; note it's not a hermetic offline file.
- **Baked-lighting worlds:** the KTX2 textures ARE the lightmaps (`shader-craft.md` § 4) —
  `MeshBasicMaterial`, no runtime lights.

## 3. Where to source (verify license per use)

| Need | Source | License | Notes |
|---|---|---|---|
| Hero visual / key-art / loop | **`media-asset:generate`** | your generation | Tier-1 default. Spend-gated. |
| PBR / GLB props (NOT the hero) | Poly Haven · Quaternius · Kenney · ambientCG | CC0 | Credit in footer anyway. Compress. |
| HDRI (reflections) | Poly Haven · ambientCG | CC0 | Or procedural env (self-contained). |
| Higher-fidelity 3D models | **Sketchfab** (filter: downloadable + CC) · **Quixel Megascans** | mixed — CHECK per asset | Sketchfab has CC-BY *and* restrictive; Megascans is free with an Epic/Fab account but has its own EULA. Verify the specific asset's license before shipping. Never assume. |
| Textures/materials | Poly Haven · ambientCG · Megascans | CC0 / EULA | ≤2K, compress to KTX2/webp. |
| Stock photo (last resort) | Pexels · Unsplash | free-commercial | Reads generic; risks visible faces/brands. Flag as ceiling. |
| Fonts | Google Fonts · Fontshare | open | Self-host + subset. |

**License discipline (Rule 19-adjacent):** Sketchfab and Megascans are NOT blanket-free — each asset
carries its own terms. Read the specific license, keep attribution, and if it's ambiguous, don't ship
it. CC0 (Poly Haven/Quaternius/Kenney/ambientCG) is the safe default for props/textures.

## 4. Anti-generic checklist (before shipping any asset)

- Is the HERO visual bespoke/generated/real (tier 1–3), or did it quietly become stock? If stock →
  flag it, don't call the build premium.
- Any recognizable stock face, watermark, or third-party logo/brand in frame? Remove it.
- Models compressed (Draco, ideally KTX2)? Under the LCP budget? Lazy-loaded behind the poster?
- Every non-CC0 asset's license actually checked and attributed?
- Does the imagery look like it belongs to THIS brand's world, or is it interchangeable with any
  competitor's? Interchangeable = generic; that's the whole failure this file exists to prevent.

---

## Sources
- Deep-research `docs/research/2026-08-03-award-motion-3d-web-craft.md` — bespoke/generative assets as differentiator; stock ~12-motif convergence (Cell Press); Shopify Spring'26 generative pipeline; Blender→Three baked-lighting worlds; GLB+Draco+KTX (2-1).
- `gltf-transform` (donmccurdy, MIT) — Draco/KTX2/meshopt compression CLI.
- Three.js `GLTFLoader`/`DRACOLoader`/`KTX2Loader` (addons) — loading path.
- Poly Haven · ambientCG · Quaternius · Kenney — CC0. Sketchfab · Quixel Megascans — mixed/EULA, verify per asset. Pexels/Unsplash — stock (last resort).
- `media-asset:generate` (this suite) — the spend-gated tier-1 generation path; feeds `cinematic-recipes.md`.
