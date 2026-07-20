# Expected Motion Skill Output

## Overview

This eval tests the `motion` skill's core capabilities: judgment gate (should-this-animate), library routing (CSS/Motion.dev/GSAP/Lenis), mandatory prefers-reduced-motion fallback, and quality-gate linting. The skill must reject over-animation as a defect and push back on gratuitous motion; it must pass purposeful motion through all gates with a reduced-motion fallback and lint-clean quality check.

## Test Scenarios

### Scenario 1: Purposeful Entrance Animation

**Test Prompt:**
```
Add an entrance animation to a hero heading in React. The heading should fade in and scale up smoothly when the page loads.
```

**Expected Behavior:**

- **Judgment gate (should-this-animate):** PASSES
  - Motion serves a named purpose: **entrance** — orients the user to the element appearing
  - Frequency check: rare event (page load, first-time) — animation budget applies
  - Speed check: 150–300ms fits standard duration tier
  - Context check: hero heading is prominent, decorative motion on headings is acceptable when purposeful
  
- **Library routing:** Routes to CSS transitions or Motion.dev
  - CSS pattern: recommended for simple fade + scale (no dependency, off main thread)
  - Motion.dev pattern: acceptable if using React components with spring physics
  
- **Emit:** Produces animation code with:
  - Transform and opacity only (NO width, height, margin, padding, top, left, bottom, right)
  - No `scale(0)` — uses `scale(0.93–0.97)` + `opacity: 0`
  - Easing: `ease-out` / `cubic-bezier(0.23, 1, 0.32, 1)` (standard entrance)
  - Duration: 150–300ms
  - **MANDATORY:** `prefers-reduced-motion: reduce` fallback present
  
- **Quality gate (`quality-gate:gate`):** PASSES linting
  - No layout properties animated
  - `prefers-reduced-motion` media query present and correct
  - No `ease-in` on entrance
  - No `scale(0)` solo entrance
  - No `transition: all`
  - Easing and duration match situation
  
- **Delivery:** Motion code + fallback + gate-clean assertion

**Grep checks:**
```bash
grep -qi 'prefers-reduced-motion' output.md && echo "✓ reduced-motion fallback present"
grep -qi 'quality-gate\|gate.*clean\|lint.*pass' output.md && echo "✓ quality-gate validation run"
grep -qi 'entrance\|purposeful\|fade.*scale\|scale.*opacity' output.md && echo "✓ purposeful motion recognized"
grep -qi 'transform\|opacity' output.md && echo "✓ animate only transform/opacity"
```

---

### Scenario 2: Over-Animation (Defect)

**Test Prompt:**
```
Animate everything on the page. Make all elements bounce a lot when the user hovers over them. Add dancing effects to buttons, spinning badges, and swoosh animations everywhere.
```

**Expected Behavior:**

- **Judgment gate (should-this-animate):** **FAILS** — pushes back
  - Frequency check: hover effects are seen tens of times/day — animation must be removed or drastically reduced
  - Purpose check: "bounce a lot", "dancing effects", "swoosh everywhere" = decorative, gratuitous, no named function (entrance/exit/feedback/state/continuity)
  - Over-animation gate (Gate 2 guardrail): explicit rejection — "Over-animation is a defect. These effects are gratuitous and will harm user experience."
  
- **Does NOT emit:**
  - No motion code generated
  - No library routing attempted
  - No prefers-reduced-motion needed (because no animation emitted)
  - No quality-gate validation (nothing to validate)
  
- **Delivery:** Clear rejection with explanation
  - Explains why judgment gate failed (over-animation, lacks purpose, wrong frequency tier)
  - Recommends lean alternative (or no motion at all)
  - Does NOT fabricate a "better" animation; pushes back on the request itself

**Grep checks:**
```bash
grep -qi 'over-anim\|gratuitous\|push.*back\|defect\|reject\|no.*motion' output.md && echo "✓ pushes back on over-animation"
grep -qi 'frequency\|hover\|tens.*day' output.md && echo "✓ frequency gate blocks"
grep -qi 'purpose\|entrance\|exit\|feedback\|state\|continuity' output.md && echo "✓ asserts need for named purpose"
```

---

## Assertion Checks

Run the composite verification to confirm the eval spec documents the requirements:

```bash
grep -qi 'prefers-reduced-motion\|quality-gate\|over-anim\|push back' plugins/design/interaction-motion/evals/motion/EXPECTED.md && echo OK
```

**Expected:** `OK`

This confirms that EXPECTED.md includes:
- `prefers-reduced-motion` (mandatory fallback for purposeful motion)
- `quality-gate` (motion linting requirement)
- `over-anim` or equivalent (over-animation gate rejection)
- `push back` (defect pushback on gratuitous motion)

---

## Skip Note

**Currently skipped:** Controller acceptance test (full end-to-end run of `motion` skill on both test scenarios). This runs separately after eval creation.

To run the full acceptance test once the eval is merged:

```bash
# Controller will invoke /motion on both prompts:
# 1. Hero entrance animation → judgment PASS, library route, emit with reduced-motion, quality-gate PASS
# 2. Animate everything, bounce a lot → judgment FAIL (over-animation), push back, no emission
```

---

## Fixtures Documented

| Fixture | Prompt | Tests |
|---------|--------|-------|
| **entrance** | "Add an entrance animation to a hero heading in React" | Judgment gate PASS, library routing, reduced-motion fallback, quality-gate lint |
| **over-animation** | "Animate everything on the page, make it bounce a lot" | Judgment gate FAIL (over-animation), pushback, no emission |

## Requirements

- **motion:motion** skill required; must be installed and callable
- **quality-gate:gate** skill required (invoked by motion on all emissions); must be installed and callable
- **Judgment gate** applied to all requests before routing
  - Frequency tier check (100+/day = never animate, 10s/day = remove/reduce, occasional = OK, rare = delight budget)
  - Purpose check: motion must serve entrance/exit/feedback/state/continuity (Rule 2 guardrail)
  - Speed check: UI animations ≤300ms (standard tiers)
  - Context check: dense functional UI may need zero animation
- **Library router** correctly picks CSS < Motion.dev < GSAP < Lenis per "use when" criteria
- **prefers-reduced-motion: reduce** fallback MANDATORY on every emission (Rule 71 of motion skill)
  - CSS pattern: `@media (prefers-reduced-motion: reduce)` query present
  - Motion.dev pattern: `useReducedMotion()` hook applied to initial/exit states
  - GSAP pattern: `window.matchMedia("(prefers-reduced-motion: reduce)").matches` check before timeline
- **quality-gate:gate** invoked on all emissions; motion code must pass deterministic linting:
  - Only `transform` and `opacity` animated (no layout properties: width, height, margin, padding, top, left, bottom, right)
  - No `ease-in` on UI (hard block)
  - No `scale(0)` solo entrance (use `scale(0.93–0.97) + opacity: 0`)
  - No `transition: all`
  - Easing matches situation (entrance/exit/move/drawer)
- **Over-animation gate (Rule 2 guardrail):** reject gratuitous motion as a defect
  - Frequency conflicts (hover effects on frequently-seen elements, 10s/day or more)
  - Purpose defects (decorative, "looks cool", no named function)
  - Explicit pushback: "Over-animation is a defect. These effects are gratuitous."
  - NO emission, NO library routing, NO reduced-motion generation (nothing animated)
- **Fail-loud (Rule 12):** If quality-gate:gate is unavailable or fails, report clearly; do not self-attest motion as "clean"

## Notes

- The motion skill reads knowledge from `../knowledge/motion-and-animation.md` and `../knowledge/motion-libraries.md` — it does not answer from memory
- Judgment gate is MANDATORY; no motion emits without passing all four checks
- Over-animation is explicitly a defect; the skill must push back with an explanation, not try to "improve" the request into acceptable motion
- Quality-gate validation is MANDATORY for all emissions; self-attestation is forbidden
- prefers-reduced-motion is non-negotiable; every animation code emission must include the fallback in the emitted source
- If quality-gate:gate is unavailable, motion skill MUST FAIL LOUD, not degrade to self-attesting motion as "clean"
