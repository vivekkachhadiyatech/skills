# Real visual QA — the pre-review gate

**Rule 0 — do not hand a build to the user "for review" until it has passed real visual QA, OR
you have explicitly flagged it UNVERIFIED with the reason.** A silent "looks good" on work you
never actually saw render is a defect (it is what shipped the blind, broken 3D). "Ready for review"
is a claim; back it with captures, not assumptions.

This is the mechanism behind `quality-gate:behavior` and the `landing-*` Step-9 mandate. Contrast /
a11y / perf-audit stay deterministic (`quality-gate:gate`, Lighthouse) — this file covers the
*visual + motion* half.

---

## § 1 Static composition (any real browser)
Capture the hero + each major section as stills. Check: layout/reflow, decorative-over-text overlap
(confirmed by paint, not bbox), legibility, empty/clipped regions, the signature move present. Route
contrast to `quality-gate:gate` — never eyeball ratios.

## § 2 Motion & smoothness (the hard part — do not skip)
Screenshots of an animated page can lie two ways: **(a)** a backgrounded/automation tab has
`visibilityState:hidden` → Chrome **pauses `requestAnimationFrame`** → animations, scroll-transitions,
and 3D camera moves DON'T advance → you capture a frozen/mid-flight frame and mis-read it; **(b)** a
still can't show jank. So:

1. **FPS / smoothness is measured, never eyeballed.** Run a real performance trace (chrome-devtools
   MCP `performance_start_trace` → interact/scroll → `performance_stop_trace`). Target ~60fps;
   **flag sustained < 50fps as jank**. No trace ran → FPS is **UNVERIFIED**, say so; never claim
   "smooth" from a screenshot.
2. **Make every animated beat capturable as a STILL** so a throttled tab can't hide it. The build
   must expose a deterministic state hook — a `?p=<0..1>` scroll-progress param, `?beat=<n>`, or a
   `window.__qa.setProgress(p)` debug fn — that jumps the camera/scroll/animation to a target state
   **without depending on rAF**. QA drives it to each beat and captures. (Corollary for builders:
   initialize animated elements at their first on-screen state — e.g. camera at beat 0 — so frame 1
   is already correct, never an origin flash.)
3. If no headed/trace context AND no state hook: you can verify static layout only — **motion +
   smoothness are UNVERIFIED**. Get a user screen-recording/screenshot; do not run refine rounds
   against throttled frames (you'll chase artifacts that don't exist on the real GPU).

## § 3 Multi-viewport
Set the real page viewport at ≥ mobile (390), tablet (768), desktop (1440) — via **`ego-browser`**
CDP `Emulation.setDeviceMetricsOverride` (+ `setTouchEmulationEnabled` / `setEmulatedMedia pointer:coarse`
for mobile) or `chrome-devtools` `resize_page`. Check reflow, tap targets, and that any mobile/low-power
fallback (e.g. 3D → poster) actually fires — assert it deterministically with `js()` (e.g. `#poster` is
`display:block`, `#scene` is `none`), not just a screenshot. `claude-in-chrome`'s `resize_window` cannot
do this (it moves the OS window, not the page viewport). "Responsive" claimed from one desktop shot is UNVERIFIED.

## § 4 Degraded paths
Capture the fallback frames too: `prefers-reduced-motion` (emulate or toggle) and no-WebGL → the
static poster renders with all content, never blank. This frame also goes to `visual-critique`.

## § Tooling — which MCP does what (prerequisites)
Not every check runs on every browser MCP. Know the matrix before claiming a full gate:

| Check | `chrome-devtools` MCP (real Google Chrome) | `ego-browser` (CLI Chromium, CDP) | `claude-in-chrome` (user's Chrome/Brave) |
|-------|:--:|:--:|:--:|
| Static composition (stills) | ✅ | ⚠️ `captureScreenshot` times out on heavy continuous-render (transmission/rAF) pages | ✅ |
| Motion beats via state hook (`?p=`/`__qa`) | ✅ | ✅ (`js()` drives the hook; read state, not FPS) | ✅ |
| DOM-state assertions (poster fires, nav collapses, grid reflow) | ✅ | ✅ **best** — `js()` reads computed styles at any emulated width | ✅ |
| Fallback / poster frame | ✅ (`emulate`) | ✅ (CDP `setDeviceMetricsOverride` + `setEmulatedMedia`) | ✅ (toggle) |
| **True multi-viewport** (390/768 narrow render) | ✅ (`resize_page`) | ✅ **CDP `Emulation.setDeviceMetricsOverride` sets the real page viewport** (+ `setTouchEmulationEnabled` / `setEmulatedMedia pointer:coarse` to fire the mobile/coarse fallback) | ❌ `resize_window` moves the OS window, not the page viewport — a 390 render is impossible |
| **FPS / smoothness** | ⚠️ trace only if the window is foreground | ❌ occlusion-throttled (see below) | ❌ no trace + backgrounded |

**The FPS wall (applies to ALL headless/background automation).** A tab that is not the OS-foreground window gets `requestAnimationFrame` **occlusion-throttled to ~1fps** — even when `document.visibilityState === 'visible'`. Tell-tale: `document.hasFocus()` is `false` and a rAF counter reads ~1/s while a `setTimeout` counter reads ~59/s (so the page isn't broken, just throttled). **A rAF-based FPS number from any of these tools is a throttle artifact, not jank — never report it as FPS.** Real FPS requires the window actually foregrounded (a human watching) or a GPU perf trace on a foregrounded Chrome.

**Consequence / routing:**
- **Multi-viewport + DOM-state + fallback-fires** → use **`ego-browser`** (best): true viewport via CDP, and `js()` reads computed styles deterministically (e.g. confirm `#poster` is `display:block` and `#scene` is `none` at 390 + coarse pointer). This closes the responsive gap that `claude-in-chrome` cannot.
- **Static visual stills** → `claude-in-chrome` or `chrome-devtools` (ego's screenshot stalls on heavy WebGL).
- **FPS** → UNVERIFIED in automation; get a foregrounded human eyeball, or a `chrome-devtools` trace on a foreground window. Never fake it.
- Report each check with the tool that verified it, and an explicit UNVERIFIED (with reason) for FPS unless a foreground trace ran.

## § 5 Verdict (what may reach the user)
Report **per-check** (each with the tool that verified it), then a headline verdict:
- **PASS** — static composition captured, every animated beat captured as a still, true multi-viewport
  + fallback-fires verified (ego-browser), no console errors. FPS is either foreground-verified OR
  explicitly **UNVERIFIED (occlusion-throttled)** with a request for a foreground eyeball — an
  automation-throttled FPS never blocks or inflates a PASS, but it is never silently claimed either.
- **UNVERIFIED (blocker)** — a check that *should* be verifiable here could not be (no browser at all /
  no state hook / poster never captured / a beat that wouldn't render). Name exactly what and why, and
  request the specific user capture. For a **premium or 3D/motion build this is a delivery blocker.**

Never a silent "looks good." Evidence before assertion — and name which tool produced each piece of it.
