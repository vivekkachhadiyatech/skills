---
name: landing-3d
description: "Real-time 3D/WebGL scroll landing pages, emitted as ONE self-contained HTML file (vanilla Three.js via ES-module CDN + importmap — no bundler). Zero-assumption intake → art-direction gate (adds a 3D-motif axis) → reference grounding → HARD capability fallback (prefers-reduced-motion OR no-WebGL OR mobile/low-power → static poster, never a blank canvas) → lazy canvas mount under an LCP budget → scroll-driven camera delegated to interaction-motion (Lenis+GSAP ScrollTrigger) → a11y fallback content → browser-QA (canvas mounts, fallback fires, no WebGL/console errors) → forced critique. Use for a hero/section that needs genuine real-time 3D (rotating product, particle field, generative geometry). NOT for pre-rendered scroll video (that routes to media-asset:generate). a11y/perf/contrast verified by quality-gate, never self-attested."
---

# Landing 3D

Build a real-time 3D/WebGL scroll landing page. Knowledge lives in `../knowledge/` — do not answer from memory. Read `three-3d-webgl.md` (reliability: init, fallback, perf, dispose, the self-diagnosing gate) AND **`three-3d-craft.md` (scene craft: bloom/lighting/material/motion discipline, the ANTI-TROPE list, concept-first grounding, references/libraries)**. For a flagship/cinematic brief also read **`shader-craft.md` (hand-GLSL recipes — dispersion glass, FBM fog, GPGPU particles, baked lighting, cinematic post; the highest-leverage premium move, made safe via LYGIA includes + real-GL compile)** and **`asset-pipeline.md` (bespoke/generated visual as the default hero; GLB+Draco+KTX loading; stock reads generic)**. Reliability makes it run; craft makes it not look generic — the recurring miss is engineering-sound but mediocre-looking 3D. This is a specialization of `landing-page`; reuse its art-direction, reference-grounding, and gate discipline, and add the 3D-specific gates below.

**Scope check first.** Real-time 3D is expensive and fails on weak devices. Use this skill ONLY when the brief genuinely needs live 3D (a rotating/explorable object, a reactive particle field, generative geometry, a scroll-driven camera through a scene). If the effect is a fixed cinematic that could be a video, STOP — that is `media-asset:generate` (pre-rendered), not this. `scroll-world`-style pre-rendered scroll video is NOT this skill.

---

## 1. Zero-assumption intake gate

Do not emit until unambiguous. Ask (with a recommended default) if any is unknown:
- What is the 3D subject, concretely? (product mesh + source `.glb`? procedural geometry? particle field?) A 3D page with no real subject is decoration — reject or downgrade to `landing-page`.
- Performance budget + audience devices? (desktop-first vs must-run-on-mid-mobile). This sets the DPR cap and whether the mobile fallback is poster-only.
- Asset: is there a `.glb`/`.gltf` model (and its poly/texture budget), or is geometry generated in-code?
- Motion appetite: idle auto-rotate only, or full scroll-driven camera/scrubbing?
- Brand/tokens: reuse existing (scan first) or net-new?

## 2. Art-direction gate (commit DIRECTION + a 3D-motif axis)

Read `../knowledge/art-direction.md` AND `../knowledge/three-3d-craft.md` (§ Anti-trope + § Concept-first). Commit a DIRECTION (five axes + token set + signature move) BEFORE any code. Add a sixth position for this skill: **3D motif** — what the geometry *is* and why it belongs to the brand's domain, not a generic floating blob.

**Commit an art-direction MAP for flagship/cinematic briefs** (`../knowledge/cinematic-art-direction.md`): per-section tone + composition shape + the one signature moment. Avoid the uniform section-stack ceiling — require ≥2 tonal shifts (not all-dark), one memorable signature beat, the subject spotlit/separated (not dark-on-dark murk) and composed with the type, and composition variety per section.

**Reject the expected answer.** If the 3D-motif is a trope from `three-3d-craft.md` § Anti-trope — radial particle burst, a single glowing core in a void, a **rotating globe** (esp. for travel/global products — it is THE expected answer), uniform bloom, or "abstract gradient blob rotating" — reject it and re-pick a bold, domain-specific concept, or justify it hard against the brief. Commit ONE bold idea grounded in real ingested references (Step 3), not memory. Generic-but-competent 3D is the recurring miss.

## 3. Reference grounding (mandatory — never build from memory)

Ground every build in ≥2 REAL, current, best-in-class exemplars chosen for THIS brief, extracted per-axis. Follow `../../../design-references/skills/knowledge/live-reference-retrieval.md`. Priority order; do NOT stop at the first miss:
1. Infer brief dimensions (`{genre, industry, mood, motion-depth, era, 3D-motif, layout-family}`).
2. **Named reference** → `design-references:ingest <url>` (browser MCP), OR `WebFetch <url>` to pull palette / type / layout / imagery / motion.
3. **No name → live first (primary, not fallback):** derive 2–3 queries from the brief (domain + mood + genre + "awwwards/webgl/inspiration" + 3D studios: Lusion / Active Theory / Cosmos), `WebSearch`, then `WebFetch` the top 2–3 real exemplars and extract their axes.
4. **Corpus** → `design-references:retrieve` for on-file entries to supplement (the 3D corpus is thin — a cache, not the source).

Then `design-references:synthesize`: assign each axis (color, type, layout, motion, **imagery**, surface) to a DIFFERENT parent, diverge, never clone. Provenance names which parent informed which axis and how you DIVERGED.

**FAIL LOUD if you reached zero real references** (ingest + WebFetch + WebSearch + corpus all unavailable) — say so; never silently build from memory. Building 3D from the spec + memory is the documented cause of competent-but-generic output. Real imagery matters too: placeholder/random stock (picsum) reads as unfinished — source domain-true imagery (product/vehicle/subject), not random fillers. Follow `../knowledge/asset-pipeline.md`: for a flagship brief the hero visual should be bespoke/generated (`media-asset:generate`, spend-gated) or real — stock is the last resort and reads generic; if you must ship stock, flag it as the ceiling.

## 4. Stack decision

Read `../knowledge/three-3d-webgl.md` (§ Stack). Two good defaults — pick by what the brief needs:
- **Vanilla Three.js single-file** (ES module importmap + CDN) — when the artifact must be ONE self-contained `.html` (matches the suite's shape). Drive scroll with a fixed full-screen canvas + normal-scroll DOM + a damped progress `p`; **do NOT pin sections** (GSAP `ScrollTrigger` pinning + heavy WebGL was a repeated source of scroll JANK).
- **React Three Fiber (R3F) + drei** — **prefer this when smoothness on an unknown GPU matters** (it usually does). drei `<PerformanceMonitor>` + `<AdaptiveDpr>` auto-scale quality to whatever GPU runs it, and `<ScrollControls damping>` gives smooth scroll with NO pinning. In this suite, single-file + GSAP pinning JANKED on a real GPU; R3F auto-scaling did not. This is a build (`npm`), not a single file — worth it for a heavy hero. Add `@react-three/a11y` for focus/labels (verify it isn't stale), `@14islands/r3f-scroll-rig` for scroll-synced canvas.
- **Spline `<spline-viewer>` / react-spline** — only if the brief hands you a Spline scene. Real Core-Web-Vitals cost → REQUIRE lazy-load + poster.
Don't pull a bundler for a trivial hero; but don't ship a jank-prone single-file pinned scene either when R3F would self-tune. State the tier + why.

**The signature shader beat (flagship briefs).** Once the direction wants glass/atmosphere/dense particles/a lit world, build it from `../knowledge/shader-craft.md` (dispersion glass, FBM domain-warp fog, GPGPU particles, baked lighting, cinematic post) — a stock `MeshPhysicalMaterial` look is the generic ceiling. Use LYGIA includes for noise/curl/SDF (never hand-roll — that's the recurring compile bug), inline the include source for a self-contained file, and **compile every shader in a REAL GL context** before trusting it (§ 0 of shader-craft; a compile error silently blacks the hero). Pick ONE signature shader beat, not all recipes at once.

## 5. HARD capability fallback gate (the defining rule of this skill)

The page MUST render meaningfully with NO WebGL. Before mounting a canvas, gate on ALL of:
- `prefers-reduced-motion: reduce` → do NOT init WebGL; show the poster.
- WebGL unavailable / context-creation fails → show the poster (wrap init in try/catch + a `webgl-detect` check).
- Mobile / low-power / save-data (`navigator.hardwareConcurrency` low, coarse pointer + small viewport, or `navigator.connection.saveData`) → poster by default unless the brief explicitly green-lit mobile 3D.

The poster is a real static hero (a high-quality still of the 3D subject + the headline/CTA), never a blank or spinner-only region. A canvas that can render nothing on a failure path is a defect this skill exists to prevent. See `../knowledge/three-3d-webgl.md` § Fallback.

## 6. Lazy mount under an LCP budget

The WebGL canvas must NOT block Largest Contentful Paint. Mount it lazily: paint the poster + copy first, then init Three.js on `IntersectionObserver` (canvas in view) / `requestIdleCallback`. Cap `renderer.setPixelRatio(Math.min(devicePixelRatio, 2))`. Pause the render loop when the canvas is offscreen (`IntersectionObserver`) and on `visibilitychange`. See § Performance.

## 6b. Premium finish layer (required for premium/luxury/flagship briefs)

The 3D hero can be gorgeous while the surrounding DOM reads flat — that is the recurring "clean but not premium" miss. Apply `../../../ui-design/skills/knowledge/premium-finish.md` to the whole page, not just the canvas: **micro-typography** (`optimizeLegibility`, `font-feature-settings`, `text-wrap: balance`/`pretty`, tracked caps, no widows), **filmic texture** (grain/noise over the flat dark surface + depth-from-light — a flat noir reads "digital"), **motion choreography** (staggered / split-text / mask reveals for the editorial sections — NOT one uniform fade-up — plus **momentum scroll** via Lenis, not CSS `scroll-behavior: smooth`), and **detail density** (all states, tactile hover, considered focus/`::selection`, custom cursor where it fits). `visual-critique` scores this as **Craft & Finish**; a premium brief must clear its finish test.

## 7. Scroll + animation judgment (delegate)

Scroll-driven camera/geometry is animation — route it through `interaction-motion:motion` (should-this-animate gate, easing/duration). Scroll driving uses Lenis + GSAP ScrollTrigger per `interaction-motion` knowledge; drive the camera/object from ScrollTrigger progress, not raw scroll. GSAP is free-to-use but PROPRIETARY — load it from npm/CDN, do not vendor its source into the repo.

## 8. Accessibility (WebGL is invisible to AT)

A `<canvas>` is opaque to assistive tech. REQUIRE: the poster/fallback DOM carries the real semantic content (headline, CTA, description) so the page is fully usable with the canvas absent; `<canvas>` gets an `aria-label` or `role="img"` + label, or is `aria-hidden` when purely decorative and the DOM already conveys the meaning. Any 3D object that is a control (clickable hotspot) needs a real focusable DOM counterpart. Never put the ONLY copy/CTA inside the WebGL scene.

## 9. Browser-QA (delegate — never self-attest)

`quality-gate:gate` for contrast + lint. Then `quality-gate:behavior <url>` — and for 3D assert additionally (state these to the behavior run): the canvas actually mounts and its context is live on a capable browser; the **poster fallback renders** under emulated `prefers-reduced-motion` (all content visible, no blank canvas); NO WebGL/console errors; the render loop pauses offscreen. If no browser MCP → behavior returns UNVERIFIED; surface it, do not claim the 3D works. Never self-report a11y/contrast/perf — that is a defect.

**REAL-GPU verification is mandatory for VISUAL judgment (the #1 lesson — see `three-3d-craft.md` § 0).** Headless/software renderers (swiftshader) LIE for 3D: they over-bloom (bright things clip to flat white), cannot measure FPS/smoothness, and mis-map pinned scroll. A "looks good / runs smooth" claim from a headless capture is a defect. Judge the actual look + smoothness on a REAL GPU:
- Deploy to a public URL → load via `chrome-devtools` MCP; OR local URL → `claude-in-chrome` extension (drives the user's real browser).
- If neither is available: mark VISUAL + PERF **UNVERIFIED**, and get a **user screenshot** (fastest real signal) before iterating. Do NOT run refine rounds against headless frames — you will chase artifacts (over-bloom, wrong scroll position) that don't exist on the real GPU.

Follow `../../../quality-gate/skills/knowledge/visual-qa.md` (the pre-review gate). Two 3D-specific musts:
- **Capture every scroll beat as a still, not just the hero.** The automation tab is often backgrounded → rAF paused → the camera freezes mid-dolly and a screenshot lies (this exact bug produced a frozen extreme-closeup). Expose a deterministic state hook — a `?p=<0..1>` progress param or `window.__qa.setProgress(p)` — that jumps the camera to each beat WITHOUT rAF, and capture each. Also initialize the camera AT beat 0 so frame 1 is framed (no origin flash).
- **Measure FPS with a real trace** (chrome-devtools `performance_start_trace`); flag sustained < 50fps. Never claim "smooth" from a still.
- **UNVERIFIED is a delivery blocker for this skill.** Do NOT present a 3D build as ready for review on static/headless frames alone — deliver PASS (real-GPU beats + FPS + fallback captured) or an explicit UNVERIFIED-blocker naming what's unchecked and the user capture needed.

Also verify the GLSL compiles in a REAL GL context (headless-gl or the browser), not just `node --check` — shader-compile bugs recurred (a scalar swizzled as `snoise(...).z`; `sample`/other GLSL reserved words as identifiers; a uniform's precision differing between vertex+fragment). A shader compile error silently kills the whole hero.

## 10. Forced critique

`visual-critique:critique <frames> --score`. **Pass REAL-GPU frames** (from the Step-9 real-browser check) — NOT headless/swiftshader captures; a critique scored on over-bloomed, mis-positioned headless frames scores a lie and sends the refine loop chasing artifacts. Pass the settled hero frame (after entrance/first 3D render) PLUS one frame per scroll-driven beat at its settled position, AND the poster-fallback frame (reduced-motion) — so the critic scores both the 3D and the degraded path. Require ≥90 with no category catastrophically low; iterate ≤2 rounds; feed back scores + category names ONLY. If only headless frames exist, say so and treat the score as PROVISIONAL until a real-GPU/user eyeball confirms.

## Output contract

- DIRECTION committed (five axes + **3D-motif** + token set + signature move).
- Provenance ≥2 parents with divergence noted.
- Stack tier + why (single-file Three.js vs R3F+adaptive; prefer R3F when GPU smoothness matters).
- Concept is NOT a trope (§ anti-trope) — one bold, reference-grounded idea, or a justified exception.
- Bloom/tone-mapping disciplined (ACES + high threshold; no flat-white blowout) per `three-3d-craft.md`.
- Visual + perf verified on a REAL GPU (or explicitly UNVERIFIED / pending user eyeball) — never claimed from a headless capture.
- HARD fallback present and described: reduced-motion + no-WebGL + mobile/low-power ALL degrade to a real poster (not blank).
- Lazy-mount + DPR cap + offscreen-pause described (LCP not blocked).
- A11y: real content lives in the DOM/poster, canvas labeled or aria-hidden; no copy trapped in WebGL.
- Behavior: PASS/UNVERIFIED quoted from `quality-gate:behavior`, including the poster-fallback assertion — never self-attested.
- Critique: <score>/100 quoted from `visual-critique:critique` (incl. the fallback frame) — never self-attested.
- A11y/contrast/perf come from quality-gate, quoted — or an explicit "not verified (tool unavailable)".
