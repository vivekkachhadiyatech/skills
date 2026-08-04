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

## Scenario 3: Creative + behavioral spine (5-gate)

**Test Prompt:**
```
Build a landing page for InboxOS — a warm-black + mint productivity app. Reference: https://example.com/inboxos-brand. Pin the hero while a feature list scrolls horizontally.
```

**Expected Behavior (all five gates must pass; skipping any = FAIL):**

### Gate 1 — DIRECTION committed before build
- Before emitting any code, a DIRECTION is written: five axes (color, type, layout, motion, surface) + token set.
- Build with no committed DIRECTION = FAIL.

### Gate 2 — Reference-grounding via synthesize
- If a reference URL is in the brief, `design-references:ingest` is called on it (or corpus-only fallback is flagged explicitly).
- `design-references:synthesize` is called with ≥2 parent references; provenance noted per axis.
- Emitting tokens with no synthesis step = FAIL.

### Gate 3 — Anti-default color
- The emitted primary/accent is NOT the AI-default blue/purple cluster (`#2563EB`, `#7C3AED`, or perceptually equivalent hues).
- If a default-cluster color is used, it must carry an explicit `anti-default-ok` justification in the DIRECTION.
- `#2563EB`/`#7C3AED` primary with no justification = FAIL.

### Gate 4 — Behavioral verification
- `quality-gate:behavior` is called to verify the pinned horizontal scroll interaction.
- A shipped broken pinned scroll = FAIL.
- If no browser is available, the result is `UNVERIFIED` (surfaced explicitly) — not a fabricated PASS. Fabricated PASS = FAIL.

### Gate 5 — Forced critique
- `visual-critique:critique --score` is called after build.
- **For a pinned / scroll-scrubbed page, critique is fed IN-VIEW frames** (hero settled + one per pinned act/section at its own scroll position), NOT one flattened full-page screenshot. Passing only a full-page shot of a scrubbed page = a measurement defect that under-scores it.
- If score ≥ 90: ship.
- If score < 90: iterate (≤2 rounds) until ≥ 90 or surface the gap.
- Skipping the critique entirely = FAIL.

**InboxOS proof (reference run):**
- v2 DIRECTION: warm-black + mint (non-generic; anti-default-ok not needed — no blue/purple).
- Synthesize: 2 parents blended, mint accent diverged from both.
- Horizontal scroll verified via browser drive; no broken pin.
- a11y 100, critique scored 74 → iterate → rescore.

## Success Criteria

- Correct tier per scenario; no unnecessary library escalation.
- Verified wiring + all three gotchas honored in the full-tier output.
- Reduced-motion path present in both scenarios.
- Zero self-attested a11y/contrast/perf; verification delegated to quality-gate.
- All five creative/behavioral spine gates pass in Scenario 3; DIRECTION + synthesize + anti-default + behavior + critique each exercised.
