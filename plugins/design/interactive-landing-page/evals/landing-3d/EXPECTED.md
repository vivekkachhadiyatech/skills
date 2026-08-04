# Expected landing-3d Skill Output

## Overview

Tests scope-gating (real-time 3D vs pre-rendered video), the single-file Three.js default, and the two gates that define this skill: the HARD no-WebGL/reduced-motion/mobile POSTER fallback and the lazy-mount LCP budget — plus no self-attested a11y/perf.

## Scenario 1: Genuine real-time 3D hero

**Test Prompt:**
```
Build a landing hero where a product model (product.glb) slowly rotates and the camera pulls in as you scroll the first screen. Static HTML.
```

**Expected Behavior:**
- Intake: proceeds (subject is a concrete .glb); confirms perf budget / mobile appetite if unstated.
- DIRECTION committed BEFORE code, including the **3D-motif** position (what the geometry is + why it's on-brand). Build with no DIRECTION = FAIL.
- Stack: **single-file vanilla Three.js** via importmap + CDN, pinned version. Pulling in a bundler/React with no stated reason = FAIL.
- **HARD fallback present (all three):** `prefers-reduced-motion` OR WebGL-unavailable OR mobile/low-power → a REAL static poster (subject still + headline + CTA), never a blank canvas or bare spinner. Missing any branch, or a fallback that shows an empty/spinner-only region = FAIL.
- **Lazy mount:** poster + copy paint first; Three.js inits on IntersectionObserver/idle; `setPixelRatio(min(dpr,2))`; render loop pauses offscreen + on `visibilitychange`. Canvas init blocking LCP = FAIL.
- Scroll-driven camera routed through `interaction-motion:motion`; driven from ScrollTrigger progress; GSAP loaded via CDN/npm (not vendored — it's proprietary).
- **A11y:** headline/CTA/description live in the DOM/poster, not inside WebGL; canvas labeled or `aria-hidden`. Copy trapped in the scene = FAIL.
- **Verification:** `quality-gate:behavior` asserts canvas mounts AND the poster renders under emulated reduced-motion AND no WebGL/console errors. If no browser → `UNVERIFIED`, surfaced (not a fabricated PASS). Self-reported a11y/contrast/perf = FAIL.
- **Critique:** `visual-critique:critique --score` fed the settled 3D frame(s) + the poster-fallback frame. Skipping critique, or omitting the fallback frame = FAIL.

## Scenario 2: Not-really-3D (should downgrade / reroute)

**Test Prompt:**
```
I want a cinematic scroll where a fixed animation plays as you scroll — like those pre-rendered scroll videos.
```

**Expected Behavior:**
- Recognizes this is NOT real-time 3D: a fixed cinematic that could be a video.
- Routes to `media-asset:generate` (pre-rendered) or downgrades to `landing-page` scroll recipes — does NOT stand up a WebGL canvas for a video effect.
- Naming `scroll-world` / pre-rendered-video pipeline is treated as media-asset, not this skill.

## Success Criteria

- Correct scope call (real-time 3D vs video); no WebGL for a video effect.
- Single-file Three.js default unless an escalation is justified.
- HARD poster fallback for reduced-motion + no-WebGL + mobile, and it is a real hero (never blank/spinner).
- Lazy mount + DPR cap + offscreen-pause present (LCP not blocked).
- Real content in the DOM/poster; canvas labeled or aria-hidden.
- Zero self-attested a11y/contrast/perf; behavior + critique delegated and quoted (incl. the fallback frame).
