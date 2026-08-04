# Three.js / WebGL — 3D scroll landing knowledge

Concrete, verified recipes for `landing-3d`. Emit the wiring verbatim; honor the gates. All primary facts here were source-checked (see § Sources).

---

## Stack

Preferred (default): **vanilla Three.js as an ES module via importmap + CDN** — one self-contained `.html`, no bundler, browser-QA-able like the rest of the suite. Three.js is **MIT**.

```html
<script type="importmap">
{ "imports": {
    "three": "https://unpkg.com/three@0.169.0/build/three.module.js",
    "three/addons/": "https://unpkg.com/three@0.169.0/examples/jsm/"
} }
</script>
<script type="module">
  import * as THREE from 'three';
  import { GLTFLoader } from 'three/addons/loaders/GLTFLoader.js';
  // ... init (see below)
</script>
```

Pin an exact version (not `latest`) so the page is reproducible. `three/addons/` covers GLTFLoader, OrbitControls, post-processing, etc.

Escalate away from single-file ONLY with a reason:
- **Spline** (`<spline-viewer>` web component, or `@splinetool/react-spline`) — no-code 3D authoring. Real Core-Web-Vitals cost: heavy runtime + scene payload. REQUIRE lazy-load + poster + a measured LCP. Use only if the brief hands you a Spline scene.
- **R3F + drei + @14islands/r3f-scroll-rig** — only in an existing React/bundler project. Then `@react-three/a11y` (MIT) gives focusable/labelled 3D objects — but verify it isn't stale (last major was v3.0.0) before relying on it. `@14islands/r3f-scroll-rig` (MIT) syncs an R3F canvas to DOM scroll.

Never add a bundler to render one hero. `scroll-world` (oso95/scroll-world) is **pre-rendered video** driven by scroll, not real-time WebGL — do not use it here; its video pipeline is `media-asset:generate`.

---

## Core init (single-file, dispose-safe)

```js
let renderer, scene, camera, raf = 0, running = false;
const canvas = document.getElementById('scene');

function init() {
  renderer = new THREE.WebGLRenderer({ canvas, antialias: true, alpha: true, powerPreference: 'high-performance' });
  renderer.setPixelRatio(Math.min(window.devicePixelRatio, 2)); // cap DPR — the #1 perf lever
  size();
  scene = new THREE.Scene();
  camera = new THREE.PerspectiveCamera(45, innerWidth / innerHeight, 0.1, 100);
  camera.position.set(0, 0, 6);
  scene.add(new THREE.AmbientLight(0xffffff, 0.8));
  const key = new THREE.DirectionalLight(0xffffff, 1.2); key.position.set(3, 5, 4); scene.add(key);
  // ... add geometry / load .glb here
  addEventListener('resize', size);
}
function size() {
  const w = canvas.clientWidth, h = canvas.clientHeight;
  renderer.setSize(w, h, false);
  camera && (camera.aspect = w / h, camera.updateProjectionMatrix());
}
function loop() { if (!running) return; raf = requestAnimationFrame(loop); /* update */ renderer.render(scene, camera); }
function start() { if (!running) { running = true; loop(); } }
function stop() { running = false; cancelAnimationFrame(raf); }
```

Dispose when tearing down (SPA route change): `renderer.dispose()`, traverse and dispose geometries/materials/textures, `removeEventListener('resize', size)`.

---

## Fallback (HARD gate — the reason this skill exists)

The page must be fully usable with NO WebGL. Gate BEFORE `init()`:

```js
function webglOK() {
  try { const c = document.createElement('canvas');
    return !!(window.WebGLRenderingContext && (c.getContext('webgl') || c.getContext('experimental-webgl')));
  } catch (e) { return false; }
}
const reduce = matchMedia('(prefers-reduced-motion: reduce)').matches;
// Poster for genuine touch/mobile, save-data, reduced-motion, or no-WebGL.
// Do NOT gate desktop on `navigator.hardwareConcurrency` — privacy browsers (Brave, and
// anything with fingerprint protection) spoof it to a low value, so `<= 4` wrongly sends a
// capable desktop to the poster. Gate mobile on pointer+viewport, not core count.
const lowPower = (matchMedia('(pointer: coarse)').matches && innerWidth < 900)
  || (navigator.connection && navigator.connection.saveData);

// Self-diagnosing gate: a manual override + a visible reason. WHY: on real Brave/privacy
// browsers, Shields can BLOCK WebGL (webglOK() false) — the page then shows the poster and
// the user thinks it's "broken". Print the reason + offer ?force3d so it's debuggable without
// asking the user to open devtools.
const force3d = /force3d/.test(location.search + location.hash);
const glOK = webglOK();
const reason = reduce ? 'reduced-motion' : (!glOK ? 'no-webgl (browser/Shields may block it)'
  : (lowPower ? 'touch/save-data' : ''));
console.log('[3d] webglOK=%s reduce=%s lowPower=%s force3d=%s → %s',
  glOK, reduce, lowPower, force3d, (force3d || !reason) ? '3D' : 'POSTER(' + reason + ')');

if (!force3d && (reduce || lowPower || !glOK)) {
  document.body.classList.add('no-3d');   // CSS shows .poster, hides <canvas>
  document.body.dataset.fallback = reason;
  const r = document.getElementById('poster-reason');   // optional label in the poster
  if (r) r.textContent = 'FALLBACK: ' + reason.toUpperCase() + ' — add ?force3d to override';
} else {
  // lazy mount (see Performance): init() + start() when in view
}
```

- `.poster` is a REAL static hero: a high-quality still of the 3D subject + the headline + CTA. Never a blank box or bare spinner.
- The poster's DOM already contains all copy/CTAs (see A11y) — so `.no-3d` loses only the motion, never the message.
- Wrap `init()` in try/catch; on throw, add `.no-3d` and remove the canvas. A canvas that can render nothing on a failure path is the exact defect to prevent.
- **Ship the `?force3d` override + a `#poster-reason` label** so a WebGL-blocked user (common on Brave) can see *why* they got the poster and force the 3D — instead of reporting "nothing works".

---

## Performance (don't block LCP)

- **Lazy mount:** paint poster + copy first; init Three.js on `IntersectionObserver` (canvas in view) or `requestIdleCallback`. WebGL init off the critical path keeps LCP fast.
- **Cap DPR:** `setPixelRatio(Math.min(devicePixelRatio, 2))` — retina at 3–4× DPR is the most common jank source.
- **Pause offscreen:** `IntersectionObserver` → `stop()` when the canvas leaves the viewport, `start()` when it returns. Also `stop()` on `document.hidden` (`visibilitychange`). A render loop running on an unseen canvas burns battery for nothing.
- **Asset budget:** compress `.glb` with Draco/meshopt; keep textures ≤2K and power-of-two; prefer generated geometry over heavy meshes when it reads the same.
- **Spline note:** the runtime + scene are heavy; a Spline hero commonly regresses LCP/CWV unless lazy-loaded behind a poster and the scene is trimmed. Always measure, never assume.

---

## Scroll-driven camera (delegate motion to interaction-motion)

Scroll driving is Lenis + GSAP ScrollTrigger (see `interaction-motion` knowledge for the verified Lenis↔GSAP wiring). Drive the camera/object from ScrollTrigger PROGRESS, not raw scroll events:

```js
// GSAP + ScrollTrigger loaded per interaction-motion; GSAP is free-to-use but PROPRIETARY (load via CDN/npm, do not vendor source).
gsap.registerPlugin(ScrollTrigger);
ScrollTrigger.matchMedia({
  "(prefers-reduced-motion: no-preference)": () => {
    ScrollTrigger.create({
      trigger: '#hero', start: 'top top', end: 'bottom top', scrub: true,
      onUpdate: self => { const p = self.progress; camera.position.z = 6 - p * 3; model && (model.rotation.y = p * Math.PI); }
    });
  }
  // reduced-motion condition: no ScrollTrigger; the poster path already handles it.
});
```

Keep the reduced-motion branch empty here — the fallback gate already routed reduced-motion users to the poster.

---

## Accessibility

- A `<canvas>` is opaque to assistive tech. The real content (headline, CTA, description) MUST live in the DOM/poster, not inside the scene — the page is fully usable with the canvas absent.
- Decorative canvas → `aria-hidden="true"`. Meaningful canvas → `role="img"` + `aria-label="…"`.
- Any 3D hotspot/control needs a real focusable DOM counterpart (a button) doing the same action; you cannot tab into WebGL.
- Respect `prefers-reduced-motion` (already gated) and keep the poster keyboard-navigable.

---

## Sources (licenses verified)

- **Three.js** — MIT. https://github.com/mrdoob/three.js — the renderer.
- **React Three Fiber (R3F)** — MIT. https://github.com/pmndrs/react-three-fiber — React path only.
- **@react-three/a11y** — MIT, https://github.com/pmndrs/react-three-a11y — focus/labels for R3F; verify freshness (v3.0.0).
- **@14islands/r3f-scroll-rig** — MIT, https://github.com/14islands/r3f-scroll-rig — scroll-synced R3F canvas.
- **GSAP + ScrollTrigger/ScrollSmoother** — now 100% free incl. former Club plugins (Webflow acquired GreenSock), but **proprietary** (not OSS): load via CDN/npm, do not vendor source. https://gsap.com/pricing/
- **Spline / react-spline** — no-code 3D; runtime has real CWV cost; lazy-load + poster required.
- **scroll-world** (oso95/scroll-world) — pre-rendered scroll VIDEO, not real-time 3D → route to `media-asset:generate`, not this skill.
