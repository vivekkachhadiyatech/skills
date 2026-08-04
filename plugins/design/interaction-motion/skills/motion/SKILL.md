---
name: motion
description: "Judgment gate → library router → reduced-motion → gate-linted. Animate only with purpose; route to CSS / Motion.dev / GSAP / Lenis per need; every emission ships a prefers-reduced-motion fallback; quality linted by quality-gate:gate, never self-attested."
---

# Motion

Add or emit animation with purpose. Knowledge lives in `../knowledge/` — do not answer from memory.

---

## Should this animate?

Read `../knowledge/motion-and-animation.md` (§ Motion standards checklist → Frequency gate, § Over-animation guardrail) before proposing any motion.

Run the candidate through all four gates **in order**. If any gate fails, reject and document why — do not proceed to emit.

**Gate 1 — Frequency**
| Frequency | Decision |
|-----------|----------|
| 100+ times/day (keyboard shortcuts, command palette) | **No animation. Ever.** |
| Tens of times/day (hover effects, list navigation) | Remove or drastically reduce |
| Occasional (modals, drawers, toasts) | Standard animation OK |
| Rare / first-time (onboarding, celebrations) | Delight budget applies |

**Gate 2 — Purpose**
Motion must serve one of these named functions:
- **Entrance / exit** — orient the user to an element appearing or disappearing
- **Feedback** — confirm a press, hover, or interaction (e.g., `scale(0.97)` on `:active`)
- **State** — visually signal a change of mode or condition
- **Continuity** — keep the user spatially oriented across a layout or page transition

"It looks cool" on a frequently-seen element is not a purpose. Over-animation is a defect.

**Gate 3 — Speed**
Will it fit the standard duration tier? (from `../knowledge/motion-and-animation.md` § Duration tiers)
UI animations must stay under 300ms. Marketing / onboarding longer OK.

**Gate 4 — Context**
Is this dense, functional UI where decorative motion hinders rather than helps?

**If in doubt, don't animate.** The lean default is no motion. Motion earns its place; it is not a default.

---

## Library router

Read `../knowledge/motion-libraries.md` (§ Library router). Pick the first option whose "Use when" matches; don't reach for a heavier tool.

| Library | Pick when |
|---------|-----------|
| **CSS transitions / animations** | Hover, press feedback, tooltip/popover fade, simple state changes — anything expressible as `transition: property duration easing`. No dependency, off main thread, first choice. |
| **Motion.dev (`motion/react`)** | React component animation, spring physics, `AnimatePresence` exit/unmount, layout animation, gesture-driven motion. |
| **GSAP (+ ScrollTrigger)** | Complex timelines, staggered sequences, `.from()` reveals, clip-path animations, scroll-scrubbed effects. |
| **Lenis** | Smooth / inertial scroll baseline, always paired with GSAP ScrollTrigger. Do not use without GSAP unless native scroll is acceptable. |

---

## Emit

Emit the animation using the chosen library. Apply easing and timing from `../knowledge/motion-and-animation.md` (§ Easing & timing defaults):

- Entrances: `ease-out` / `cubic-bezier(0.23, 1, 0.32, 1)`, 150–300ms
- Exits: `ease-out`, shorter than entrance
- On-screen moves (A→B): `ease-in-out` / `cubic-bezier(0.77, 0, 0.175, 1)`
- Drawers / panels: `cubic-bezier(0.32, 0.72, 0, 1)`
- **Never `ease-in` on UI.** Hard block.
- Animate `transform` and `opacity` only. `height`, `width`, `margin`, `padding`, `top`, `left` = layout thrash = block.
- Never start from `scale(0)`. Use `scale(0.93–0.97) + opacity: 0`.
- **Animate a real affordance, not an empty box.** Draw-in / scroll-reveal motion needs a target the static frame already telegraphs — stroked SVG line-art (`stroke-dashoffset` draw-on), connector rails, sequenced numbering, a counter shown mid-count. If the reduced-motion render is a flat card or a final static value, there is nothing worth animating; the affordance is a build responsibility that precedes the motion layer (see `ui-design` taste-rules → Section composition, `interactive-landing-page` art-direction → Section craft mandates).

**MANDATORY: every emission must ship a `prefers-reduced-motion: reduce` fallback.**

CSS pattern:
```css
.element {
  opacity: 0;
  transform: scale(0.95);
  transition: opacity 200ms cubic-bezier(0.23, 1, 0.32, 1),
              transform 200ms cubic-bezier(0.23, 1, 0.32, 1);
}
.element.visible {
  opacity: 1;
  transform: scale(1);
}

@media (prefers-reduced-motion: reduce) {
  .element {
    transition: opacity 0.2s ease;
    transform: none; /* remove position/scale motion; keep opacity */
  }
}
```

Motion.dev pattern:
```jsx
import { motion, AnimatePresence, useReducedMotion } from "motion/react";

function Example({ show }) {
  const reduce = useReducedMotion();
  return (
    <AnimatePresence>
      {show && (
        <motion.div
          key="el"
          initial={{ opacity: 0, scale: reduce ? 1 : 0.95 }}
          animate={{ opacity: 1, scale: 1 }}
          exit={{ opacity: 0, scale: reduce ? 1 : 0.95 }}
          transition={{ type: "spring", duration: 0.3, bounce: 0.2 }}
        />
      )}
    </AnimatePresence>
  );
}
```

GSAP pattern:
```js
const reduce = window.matchMedia("(prefers-reduced-motion: reduce)").matches;

if (!reduce) {
  gsap.from(".card", {
    opacity: 0, y: 40, duration: 0.5,
    stagger: 0.06, ease: "power2.out",
    scrollTrigger: { trigger: ".card-grid", start: "top 80%" },
  });
} else {
  gsap.set(".card", { opacity: 1 }); // snap to final state, no position motion
}
```

---

## Validate

**INVOKE `quality-gate:gate`** to lint the emitted motion. Do not self-attest.

The gate checks:
- Only `transform` and `opacity` animated (no layout properties)
- `prefers-reduced-motion: reduce` fallback present
- No `ease-in` on UI entrances
- No `scale(0)` solo entrance
- No `transition: all`
- Easing curves match the situation

**On gate failure:** fix every flagged item, then re-invoke `quality-gate:gate`. Do not mark the task complete until the gate passes clean.
