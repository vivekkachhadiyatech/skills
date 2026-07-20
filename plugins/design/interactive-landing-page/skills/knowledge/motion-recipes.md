# Motion Recipes — Lenis + GSAP

Verified against Lenis 1.3.x and GSAP 3.13+ (July 2026). Use these exact forms.

## Lenis + GSAP wiring

The canonical setup — Lenis drives GSAP's ticker; ScrollTrigger updates on Lenis scroll:

```js
import Lenis from 'lenis';
import gsap from 'gsap';
import { ScrollTrigger } from 'gsap/ScrollTrigger';
gsap.registerPlugin(ScrollTrigger);

const lenis = new Lenis({ autoRaf: false }); // GSAP ticker drives raf, not Lenis' own loop
lenis.on('scroll', ScrollTrigger.update);
gsap.ticker.add((time) => { lenis.raf(time * 1000); }); // GSAP sec → Lenis ms
gsap.ticker.lagSmoothing(0); // do not let GSAP smooth away scroll lag
```

## Scroll-scrubbed pin + stagger

```js
const tl = gsap.timeline({
  scrollTrigger: {
    trigger: '.section',
    start: 'top top',
    end: '+=2000',
    scrub: 1,        // number = catch-up lag in seconds; true = 1:1 to scrollbar
    pin: true,       // holds .section while the timeline plays
    pinSpacing: true
  }
});
tl.to('.layer-1', { xPercent: -20 })
  .to('.layer-2', { xPercent: -40 }, '<')
  .from('.text', { autoAlpha: 0, y: 30 });
```

Staggered reveal (stagger goes on the tween, not on scrollTrigger):
```js
gsap.timeline({ scrollTrigger: { trigger: '.grid', start: 'top center', end: 'bottom center', scrub: 1.2 } })
  .from('.grid .item', { autoAlpha: 0, y: 40, stagger: 0.2 });
```

## Reduced-motion (hard gate — every emission ships this)

Use `gsap.matchMedia()` so tweens AND ScrollTriggers auto-revert when the user prefers reduced motion:

```js
const mm = gsap.matchMedia();
mm.add(
  { animate: '(prefers-reduced-motion: no-preference)', reduce: '(prefers-reduced-motion: reduce)' },
  (ctx) => {
    if (ctx.conditions.reduce) return; // no motion: leave content in final state
    // ...all ScrollTrigger/timeline setup goes here...
  }
);
```

When `reduce` matches, do NOT init Lenis smooth-scroll either — let the browser scroll natively.

## Gotchas (2026)

- **`smoothTouch` was removed** from Lenis → use `syncTouch`. Old code silently no-ops.
- **`duration` and `lerp` are mutually exclusive** in the Lenis constructor — passing `lerp` ignores `duration`.
- **`gsap.ticker.lagSmoothing(0)`** is required for seamless scrub; commonly omitted in tutorials, causing scroll lag.
- **Never combine `ScrollTrigger.normalizeScroll(true)` with Lenis** — both intercept native scroll and fight for control. The canonical wiring omits it deliberately.

## Sources

- darkroomengineering/Lenis (MIT) — wiring, constructor options, `syncTouch` rename.
- GreenSock/GSAP 3.13+ (free) — ScrollTrigger scrub/pin, `gsap.matchMedia` reduced-motion.
