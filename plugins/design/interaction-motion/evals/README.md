# Motion Skill Evaluation Suite

Acceptance tests for the `motion` skill: purposeful motion judgment gate, library routing (CSS/Motion.dev/GSAP/Lenis), mandatory prefers-reduced-motion fallback, quality-gate linting, and explicit rejection of over-animation as a defect.

## Fixtures

### motion

Judgment gate, library routing, reduced-motion fallback, and quality-gate validation under two test scenarios: purposeful entrance animation (PASS all gates), over-animation (FAIL judgment, push back).

**Files:**
- `motion/EXPECTED.md` — Assertion table, test scenarios, and success criteria.

**What it tests:**
- Judgment gate passes for purposeful entrance (named function: entrance, correct frequency tier, standard speed)
- Judgment gate fails for over-animation (gratuitous motion, wrong frequency tier, no named purpose)
- Library routing: CSS or Motion.dev for simple entrance, correctly picks per "use when" criteria
- Reduced-motion fallback: emitted motion code includes `@media (prefers-reduced-motion: reduce)` (CSS), `useReducedMotion()` hook (Motion.dev), or `window.matchMedia()` check (GSAP)
- Quality-gate validation: emitted motion passes deterministic linting (transform/opacity only, correct easing, no `scale(0)` solo, no `ease-in`)
- Over-animation pushback: skill rejects gratuitous motion with clear explanation, does NOT emit, does NOT attempt library routing
- Fail-loud: If quality-gate:gate is unavailable, motion skill reports clearly instead of self-attesting

## How to Run

### Manual Test: Purposeful Entrance

```bash
# Invoke the motion skill with entrance prompt
/motion "Add an entrance animation to a hero heading in React. The heading should fade in and scale up smoothly when the page loads."
```

**Expected:**
- Judgment gate passes (entrance = purposeful, rare frequency tier = animation budget applies)
- Routes to CSS or Motion.dev
- Emits animation code with transform + opacity only
- Includes `prefers-reduced-motion: reduce` fallback
- Invokes `quality-gate:gate` to lint the emitted code
- Quality gate passes clean (no layout properties, correct easing, no `scale(0)`)
- Delivers motion code + fallback + gate-clean assertion

### Manual Test: Over-Animation (Defect)

```bash
# Invoke the motion skill with over-animation prompt
/motion "Animate everything on the page. Make all elements bounce a lot when the user hovers over them. Add dancing effects to buttons, spinning badges, and swoosh animations everywhere."
```

**Expected:**
- Judgment gate fails: over-animation is a defect
  - Frequency: hover effects = tens of times/day → animation must be removed or drastically reduced (Gate 1 blocks)
  - Purpose: decorative, gratuitous, no named function (entrance/exit/feedback/state/continuity) (Gate 2 blocks)
- Emits pushback: "Over-animation is a defect. These effects are gratuitous and will harm user experience. Use animation only for named purposes (entrance/exit/feedback/state/continuity) and appropriate frequency tiers."
- Does NOT emit animation code
- Does NOT invoke library router
- Does NOT invoke quality-gate (nothing to validate)
- Does NOT touch system.md

### Assertion Checks

Run the composite verification to confirm the eval spec documents the requirements:

```bash
grep -qi 'prefers-reduced-motion\|quality-gate\|over-anim\|push back' plugins/design/interaction-motion/evals/motion/EXPECTED.md && echo OK
```

**Expected:** `OK`

This confirms that EXPECTED.md includes:
- `prefers-reduced-motion` (mandatory fallback for all emitted motion)
- `quality-gate` (deterministic linting requirement for all emissions)
- `over-anim` or equivalent (over-animation gate rejection as a defect)
- `push back` (explicit pushback on gratuitous motion)

## Skip Note

**Currently skipped:** Controller acceptance test (full end-to-end run of `motion` skill on both test scenarios). This runs separately after eval creation.

To run the full acceptance test once the eval is merged:

```bash
# Controller will invoke /motion on each test prompt:
# 1. Hero entrance animation → judgment PASS, library ROUTE, emit with reduced-motion, quality-gate PASS
# 2. Animate everything, bounce a lot → judgment FAIL (over-animation), push back, NO emission
```

## Fixtures Documented

| Fixture | File | Tests |
|---------|------|-------|
| **motion** | `motion/EXPECTED.md` | Two scenarios: purposeful entrance (PASS all gates), over-animation (FAIL, pushback) |

## Requirements

- **motion:motion** skill required; must be installed and callable
- **quality-gate:gate** skill required; must be installed and callable (invoked by motion on all emissions)
- **Judgment gate** applied to all requests:
  - Frequency tier check (100+/day = never, 10s/day = remove/reduce, occasional = OK, rare = delight budget)
  - Purpose check: entrance/exit/feedback/state/continuity (Rule 2 guardrail of motion skill)
  - Speed check: UI animations ≤300ms
  - Context check: dense functional UI may need zero animation
- **Library router** correctly picks CSS < Motion.dev < GSAP < Lenis
- **prefers-reduced-motion: reduce** fallback MANDATORY on every emission:
  - CSS: `@media (prefers-reduced-motion: reduce)` query with transform: none and opacity-only motion
  - Motion.dev: `useReducedMotion()` hook in initial/exit states
  - GSAP: `window.matchMedia("(prefers-reduced-motion: reduce)").matches` check before animations
- **quality-gate:gate** invoked on all emissions; motion must be lint-clean:
  - Only `transform` and `opacity` animated (no layout properties)
  - No `ease-in` on UI
  - No `scale(0)` solo entrance (use `scale(0.93–0.97) + opacity: 0`)
  - No `transition: all`
  - Easing matches situation
- **Over-animation gate:** reject gratuitous motion as a defect (frequency conflicts, no named purpose)
  - Explicit pushback with explanation
  - NO emission, NO library routing, NO reduced-motion generation
- **Fail-loud:** If quality-gate:gate unavailable, report clearly; do not self-attest

## Notes

- All test scenarios assume the motion skill and quality-gate:gate are installed and callable
- Judgment gate is MANDATORY; no motion emits without passing all four checks
- Over-animation is a defect; the skill pushes back with explanation, not trying to "improve" the request
- Quality-gate validation is MANDATORY for all emissions; no self-attestation
- prefers-reduced-motion is non-negotiable; every animation code emission must include the fallback
- If quality-gate:gate is unavailable, motion skill fails loud, never degrades to self-attestation
