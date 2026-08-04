# R&D — How award studios build stunning motion + 3D web (vs generic AI output)

Deep-research (104 agents, 3-vote adversarial verification, 2026-08-03). Full raw output was at
`/tmp/.../tasks/wzy5owbb1.output` (ephemeral) — everything material is captured below. Feeds the
`feat/craft-generation-upgrades` handoff (Steps 9–12).

**Question:** How do Awwwards-tier studios (Lusion, Active Theory, Basement, Unseen, Resn, Trionn)
build genuinely stunning motion + WebGL/3D marketing sites, and how does that differ from generic AI
output? Angles: stack · craft · asset pipeline · workflow/systems · what separates "expensive" from "templated."

---

## Verified findings (high confidence, 3-0 unless noted)

1. **The "expensive" look is HAND-WRITTEN GLSL, not off-the-shelf.** From-scratch glass via multi-pass
   FBO (per-channel IOR **dispersion**, Blinn-Phong + **Fresnel**, separate Back/Front passes); **FBM +
   domain-warp fog**; **SDF masks**; **RGB-offset depth parallax**. Studios ship the shader code.
   *(6 claims, 3-0)* — `blog.maximeheckel.com/posts/refraction-dispersion-and-other-shader-light-effects/`

2. **Particles run on the GPU (GPGPU ping-pong FBOs, XYZ packed in RGB).** 3D worlds **bake lighting into
   textures** (`MeshBasicMaterial` + mix + noise breakup) and ship **GLB + Draco + KTX** compression.
   *(6 claims; compression 2-1)* — `threejs-journey.com/lessons/gpgpu-flow-field-particles-shaders`

3. **Scroll is decoupled from React** — uniforms driven from refs (not React state), **Lenis on
   `gsap.ticker`**, **DOM layered over the WebGL canvas**; **assets are often generative** (video → VGGT
   point cloud). *(5 claims, 3-0)* — `tympanus.net/codrops/2026/06/26/engineering-the-web-experience-behind-shopifys-spring-26-edition-everywhere/`

4. **Generic AI converges to ~12 stock motifs ("visual elevator music"); the differentiator is
   ANTI-TEMPLATING + craft, NOT the stack.** *(6 claims, 3-0)* — `ncbi.nlm.nih.gov/pmc/articles/PMC12827715/`
   (Cell Press 2025, SDXL+LLaVA study) + Lusion, Trionn (raw Three over R3F), Codrops 23+ tutorials.

## Refuted claims (0-3 — these are NOT the differentiators)
- ✗ "Award work runs a fixed Next.js + R3F + GSAP stack." **0-3** — `tympanus.net/codrops/2025/11/27/letting-the-creative-process-shape-a-webgl-portfolio/`. Stack is heterogeneous.
- ✗ "The scroll rig is always R3F + @14islands/r3f-scroll-rig (no Lenis/GSAP)." **0-3** — `github.com/14islands/codrops-scroll-rig-tutorial`. It's an *alternative*, not the rule.
- ✗ "The 'expensive feel' comes from per-interaction state machines (holdTime/vibrateAmt/clickBurst blended via Math.max)." **0-3** — `tympanus.net/codrops/2026/07/15/the-architecture-behind-trionn-coordinating-gsap-three-js-lenis-and-web-audio/`. Not the driver.

→ **Takeaway: the STACK is not the differentiator.** Single-file vanilla Three is fine; the win is
shaders + GPU + bespoke assets + anti-templating. Do NOT chase R3F.

## Caveats
2025–2026 sources, heavily Codrops + one shader blog (single-site exemplars). The ~12-motif result is
one SDXL+LLaVA study (not generalized). Studio stack claims are self-reported. Compression (Draco/KTX)
was 2-1, not unanimous.

---

## All 23 sources (by angle)

**Studio breakdowns & stack**
- `tympanus.net/codrops/2026/04/13/lusion-where-digital-craft-meets-ambitious-experimentation/` (Lusion)
- `tympanus.net/codrops/2025/11/27/letting-the-creative-process-shape-a-webgl-portfolio/` (primary)

**Craft / technical implementation**
- `blog.maximeheckel.com/posts/refraction-dispersion-and-other-shader-light-effects/` (dispersion glass — key)
- `blog.maximeheckel.com/posts/field-guide-to-tsl-and-webgpu/` (TSL / WebGPU)
- `threejs-journey.com/lessons/gpgpu-flow-field-particles-shaders` (GPGPU particles — key)
- `tympanus.net/codrops/2021/05/31/fbo-particles-with-three-js/` (FBO particles)
- `github.com/14islands/codrops-scroll-rig-tutorial` (r3f-scroll-rig)
- `tympanus.net/codrops/tag/postprocessing/` (post-processing recipes)
- `tympanus.net/codrops/2026/01/04/efecto-building-real-time-ascii-and-dithering-effects-with-webgl-shaders/` (ASCII/dither shaders)

**Stack decision / tool comparison**
- `cloud.needle.tools/compare/needle-vs-r3f-vs-spline`
- `cssauthor.com/best-3d-web-design-tools/`
- `snigdhachandrapaik.vercel.app/blogs/animated-website-libraries-nextjs-react`
- `svilenkovic.com/3d/three-js-vs-spline`
- `medium.com/design-bootcamp/awwward-winning-animation-techniques-for-websites-cb7c6b5a86ff`

**Asset pipeline & why stock reads generic**
- `tympanus.net/codrops/2025/04/08/3d-world-in-the-browser-with-blender-and-three-js/` (Blender→Three, baked lighting — key)
- `tympanus.net/codrops/2026/06/26/engineering-the-web-experience-behind-shopifys-spring-26-edition-everywhere/` (Shopify Spring'26, generative assets — key)
- `swivelme.co.uk/the-difference-between-stock-photos-and-custom-brand-photography-and-why-it-matters/` (custom vs stock)
- `ncbi.nlm.nih.gov/pmc/articles/PMC12827715/` (Cell Press — AI ~12-motif convergence)

**AI-generated vs award-winning gap (diagnostic)**
- `utsubo.com/blog/best-threejs-websites-2026`
- `tympanus.net/codrops/2026/07/15/the-architecture-behind-trionn-coordinating-gsap-three-js-lenis-and-web-audio/` (Trionn architecture)
- `dev.to/samareshdas/why-most-ai-generated-websites-still-feel-generic-and-what-actually-makes-a-product-feel-premium-33p2`
- `www.925studios.co/blog/ai-slop-web-design-guide`

---

## Diagnosis → our skill gaps (drives Steps 9–12)
| Finding | Our gap | Fix (step) |
|---|---|---|
| Hand-written GLSL is the craft | `three-3d-craft.md` tells builds to AVOID custom shaders | **9** — safe GLSL library (LYGIA includes, compile-in-real-GL) |
| GPGPU particles + baked lighting | CPU Points + basic lights | **11** — GPGPU + baked-lighting recipes |
| Bespoke/generative assets; stock reads generic | stock/procedural-primitive; media-asset not default | **10** — asset pipeline (GLB/Draco/KTX + Sketchfab/Quixel + media-asset default) |
| Post-processing (dispersion/DOF/CA) | bloom only | **11** — post-processing depth |
| Anti-templating is THE differentiator | corpus never studied award sites | **12** — ingest Lusion/AT/Trionn/Codrops into corpus |
| Stack is NOT the differentiator (refuted) | (we worried about single-file vs R3F) | keep single-file default; don't chase R3F |
