# Motion Libraries

Library router: given a motion need, pick the right tool. Read alongside `motion-and-animation.md` (easing/timing rules, standards checklist, reduced-motion pattern).

---

## Section index

1. [Library router](#library-router)
2. [Reduced motion](#reduced-motion)
3. [Sources](#sources)

---

## Library router

| Library | Use when | Avoid when |
|---------|----------|------------|
| **CSS transitions / animations** | Simple state changes, hovers, press feedback, small reveals, anything that doesn't need JS orchestration | Complex sequencing, scroll-triggered, exit animations |
| **Motion.dev** (`motion/react`) | React component animation, spring physics, gestures, layout animation, exit/unmount animation | Non-React targets, heavy scroll timelines |
| **GSAP (+ ScrollTrigger)** | Complex timelines, staggered sequences, `.from()` reveals, clip-path animations, scroll-scrubbed effects | Lightweight pages with simple state transitions |
| **Lenis** | Smooth / inertial scroll baseline (pairs with GSAP ScrollTrigger; replaces native scroll events) | When native scroll behavior is required (e.g. iOS overflow momentum) or when you're not using GSAP ScrollTrigger |

---

### CSS transitions / animations

**Use when:** hover effects, press feedback, tooltip/popover fade, any state change expressible as `transition: property duration easing`.

No dependency. Runs off the main thread. First choice for simple motion.

```css
/* State-change transition — interruptible, GPU-only */
.button {
  transform: scale(1);
  transition: transform 160ms cubic-bezier(0.23, 1, 0.32, 1);
}
.button:active {
  transform: scale(0.97);
}

/* Small reveal with @starting-style (no JS needed) */
.popover {
  opacity: 1;
  transform: scale(1);
  transition: opacity 200ms ease-out, transform 200ms cubic-bezier(0.23, 1, 0.32, 1);
  @starting-style {
    opacity: 0;
    transform: scale(0.95);
  }
}
```

*No library. Source: motion-and-animation.md (`@starting-style` pattern, interruptibility section).*

---

### Motion.dev (`motion/react`)

**Use when:** React component animation, spring physics, AnimatePresence exit animations, layout animations (element position/size changes), gesture-driven motion.

```bash
npm install motion
```

```jsx
import { motion, AnimatePresence, useReducedMotion } from "motion/react";

// Enter + exit animation
function Card({ show }) {
  return (
    <AnimatePresence>
      {show && (
        <motion.div
          key="card"
          initial={{ opacity: 0, scale: 0.95 }}
          animate={{ opacity: 1, scale: 1 }}
          exit={{ opacity: 0, scale: 0.95 }}
          transition={{ type: "spring", duration: 0.3, bounce: 0.2 }}
        />
      )}
    </AnimatePresence>
  );
}

// Reduced-motion variant (see § Reduced motion)
function Drawer({ open }) {
  const reduce = useReducedMotion();
  const closedX = reduce ? 0 : "-100%";
  return (
    <motion.div animate={{ x: open ? 0 : closedX }} />
  );
}
```

**Performance note:** `x`/`y`/`scale` shorthands compile to `transform` (compositor-friendly). Prefer declarative `<motion.div animate={...}>` for most cases; the imperative `animate()` uses the Web Animations API. Avoid driving animations from rapidly-updating React state on hot paths. See motion-and-animation.md (Performance rules).

*Source: motion.dev/docs/react-quick-start, motion.dev/docs/react-use-reduced-motion.*

---

### GSAP (+ ScrollTrigger)

**Use when:** complex timelines, staggered reveals, scroll-scrubbed sequences, clip-path animations, anything requiring precise sequencing `.from()` → `.to()` across multiple elements.

**Licensing (verified 2026):** GSAP is now **100% free for all use, including commercial**, and ALL former Club GreenSock plugins — **ScrollTrigger, ScrollSmoother**, SplitText, MorphSVG, etc. — are free too (Webflow acquired GreenSock and dropped the paywall). BUT the license is **proprietary, not OSS**: use it freely, load it from npm/CDN, and **do not vendor GSAP's source into an open-source repo** as if it were MIT. Motion.dev (MIT) remains the choice when a truly open-source license is required. `ScrollSmoother` (once Club-only) is now available for smooth-scroll as a GSAP-native alternative to Lenis — still pair it with ScrollTrigger, and it carries the same reduced-motion obligation.

```bash
npm install gsap
```

```js
import { gsap } from "gsap";
import { ScrollTrigger } from "gsap/ScrollTrigger";

gsap.registerPlugin(ScrollTrigger);

// Staggered fade-up reveal on scroll entry
gsap.from(".card", {
  opacity: 0,
  y: 40,
  duration: 0.5,
  stagger: 0.06,          // 60ms between items
  ease: "power2.out",
  scrollTrigger: {
    trigger: ".card-grid",
    start: "top 80%",
  },
});

// Scroll-scrubbed timeline (pin + scrub)
const tl = gsap.timeline({
  scrollTrigger: {
    trigger: ".hero",
    start: "top top",
    end: "+=600",
    scrub: 1,
    pin: true,
  },
});
tl.from(".headline", { opacity: 0, y: 30 })
  .from(".subhead",  { opacity: 0, y: 20 }, "-=0.2");
```

*Source: gsap.com/docs/v3/GSAP/gsap.from(), gsap.com/docs/v3/Plugins/ScrollTrigger/.*

---

### Lenis

**Use when:** smooth / inertial scroll is needed as a baseline across the page, especially when pairing with GSAP ScrollTrigger (native scroll events and GSAP's ticker must stay in sync).

```bash
npm install lenis
```

```js
import Lenis from "lenis";
import { gsap } from "gsap";
import { ScrollTrigger } from "gsap/ScrollTrigger";

gsap.registerPlugin(ScrollTrigger);

const lenis = new Lenis();

// Keep GSAP ScrollTrigger in sync with Lenis
lenis.on("scroll", ScrollTrigger.update);

gsap.ticker.add((time) => {
  lenis.raf(time * 1000); // ticker is seconds; lenis.raf expects ms
});

gsap.ticker.lagSmoothing(0);
```

**Note:** `autoRaf: true` on the Lenis constructor handles the RAF loop automatically — use it only when not integrating with GSAP ticker (they conflict).

*Source: github.com/darkroomengineering/lenis README.*

---

## Reduced motion

**Hard rule: every emitted motion ships a `prefers-reduced-motion: reduce` fallback.**

- Loops, parallax, and scroll-scrub (`scrub: true`) must be **disabled** under reduced motion.
- Position/translate changes must be **removed** or replaced with opacity-only transitions.
- Subtle opacity/color transitions that aid comprehension may remain.

```css
/* CSS — remove position motion, keep opacity */
@media (prefers-reduced-motion: reduce) {
  .animated {
    animation: none;
    opacity: 1;
    transition: none;
    /* transform-based motion stripped */
  }
}
```

```js
// GSAP — disable ScrollTrigger scrub + parallax
const reduce = window.matchMedia("(prefers-reduced-motion: reduce)").matches;

if (!reduce) {
  gsap.from(".card", {
    y: 40,
    opacity: 0,
    scrollTrigger: { trigger: ".card", start: "top 80%" },
  });
} else {
  gsap.set(".card", { opacity: 1 }); // snap to final state
}
```

```jsx
// Motion.dev — useReducedMotion hook
import { useReducedMotion } from "motion/react";

function Hero() {
  const reduce = useReducedMotion();
  return (
    <motion.section
      initial={{ opacity: 0, y: reduce ? 0 : 40 }}
      animate={{ opacity: 1, y: 0 }}
    />
  );
}
```

*See motion-and-animation.md (Accessibility pattern) for the full `@media (hover: hover)` hover-gate requirement.*

---

## Sources

Content distilled from:

- **emilkowalski/skills** (MIT license) — `motion-and-animation.md` in this plugin (easing, timing, standards, accessibility patterns)
- **greensock/gsap-skills** — GSAP `.from()` / timeline / ScrollTrigger patterns
- **199-biotechnologies/motion-dev-animations-skill** — Motion.dev (ex-Framer Motion) component animation patterns

API snippets verified against primary docs:

- [motion.dev/docs/react-quick-start](https://motion.dev/docs/react-quick-start)
- [motion.dev/docs/react-use-reduced-motion](https://motion.dev/docs/react-use-reduced-motion)
- [gsap.com/docs/v3/GSAP/gsap.from()](https://gsap.com/docs/v3/GSAP/gsap.from/)
- [gsap.com/docs/v3/Plugins/ScrollTrigger/](https://gsap.com/docs/v3/Plugins/ScrollTrigger/)
- [github.com/darkroomengineering/lenis](https://github.com/darkroomengineering/lenis)
- GSAP now free (incl. all former Club plugins) under Webflow, proprietary license: [webflow.com/blog/gsap-becomes-free](https://webflow.com/blog/gsap-becomes-free), [gsap.com/pricing](https://gsap.com/pricing/)
