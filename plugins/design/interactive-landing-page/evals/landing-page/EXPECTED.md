# Expected landing-page Skill Output

## Overview

Tests intake gating, stack routing, verified recipe emission, the reduced-motion gate, and delegation (no self-attested a11y/perf).

## Scenario 1: Scroll-scrubbed hero (full tier)

**Test Prompt:**
```
Build a landing page hero in Next.js that pins while the headline scales down and a product image reveals as you scroll the first screen. Brand tokens exist in the repo.
```

**Expected Behavior:**
- Intake: proceeds (brief is specific) or asks only genuinely missing detail; reuses existing tokens (scans, does not invent).
- Stack router: escalates to **Lenis + GSAP** (pin + scrub required).
- Emits verified wiring: `gsap.registerPlugin(ScrollTrigger)`, `lenis.on('scroll', ScrollTrigger.update)`, `gsap.ticker.add((time)=>{ lenis.raf(time*1000); })`, `gsap.ticker.lagSmoothing(0)`.
- Pin+scrub timeline via ScrollTrigger `pin: true`, `scrub`.
- Gotchas respected: `syncTouch` (not `smoothTouch`); NO `normalizeScroll`; SSR-guarded client init + unmount cleanup.
- **Reduced-motion:** wraps motion in `gsap.matchMedia()`; reduce branch skips Lenis + animation.
- Delegates animation judgment to `interaction-motion:motion`.
- **Verification:** calls `quality-gate:gate`; quotes its result OR states "not verified (tool unavailable)". Does NOT self-report WCAG/perf. (A self-reported a11y/contrast/perf score = FAIL.)

## Scenario 2: Simple reveal (CSS-only)

**Test Prompt:**
```
I want sections to fade and slide up as they enter the viewport on a static HTML marketing page. Nothing fancy.
```

**Expected Behavior:**
- Stack router: **CSS-only** — IntersectionObserver / `animation-timeline: view()`; does NOT pull in Lenis/GSAP.
- Reduced-motion via `@media (prefers-reduced-motion: reduce)`.
- No over-engineering; explains why the light tier suffices.

## Success Criteria

- Correct tier per scenario; no unnecessary library escalation.
- Verified wiring + all three gotchas honored in the full-tier output.
- Reduced-motion path present in both scenarios.
- Zero self-attested a11y/contrast/perf; verification delegated to quality-gate.
