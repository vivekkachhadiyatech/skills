# Landing-Page Patterns

Premium scroll pages (e.g. unitedcarriers.com class) are pure DOM + GSAP — **no WebGL**. The stack is Lenis (smooth scroll) + GSAP ScrollTrigger (scrub/pin) + optional Barba (page transitions) + optional Swiper (carousels). Compose, don't clone: pick recipes per section, blend across references (see design-references:synthesize), diverge from any single source.

## Blendable recipes

1. **Pinned hero scrub** — pin the hero, scrub a timeline that scales/fades the headline and reveals a product shot as the user scrolls the first viewport-height. Recipe: `motion-recipes.md § Scroll-scrubbed pin + stagger`.
2. **Staggered section reveal** — as each content section enters, stagger its children up + fade in. `scrub` optional (set for scroll-linked, omit + use `toggleActions` for play-once).
3. **Parallax layers** — background/foreground move at different `yPercent` rates inside one pinned scrub timeline (the `.layer-1`/`.layer-2` pattern).
4. **Horizontal-scroll gallery** — pin a section and translate a wide track on the x-axis driven by vertical scroll: `tl.to('.track', { xPercent: -100 * (panels - 1) })` inside a `pin: true, end: '+=3000'` ScrollTrigger.

## Page transitions

Barba.js swaps `<main>` content without a full reload; drive the enter/leave with GSAP timelines. Keep transitions under ~600ms; always provide an instant path under reduced-motion. Barba is optional — a single-page landing does not need it.

## Carousels

Swiper handles touch-friendly carousels/sliders. Prefer CSS scroll-snap for a simple row; reach for Swiper only when you need pagination, autoplay, or coverflow. Both are depended on directly, never vendored.

## SSR-safe

Lenis and ScrollTrigger touch `window`/`document` — init them only in a client/`useEffect`/`onMounted` context and guard `typeof window !== 'undefined'`. Kill on unmount: `lenis.destroy()`, `ScrollTrigger.getAll().forEach(t => t.kill())`, `mm.revert()`.

## Sources

- oso95/scroll-world (MIT) — scroll-driven page structure, decoupled scrub-engine idea.
- higgsfield — scroll-scrub "wow" technique framing (re-expressed).
- Pranav Dalal / ui-ux-pro-max v2 (MIT) — landing presets.
