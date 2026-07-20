# Stack Router — CSS-only vs Lenis+GSAP

Choose the lightest tier that meets the brief. Adding Lenis+GSAP to a page that needs none is over-engineering and a perf cost.

| Signal | Tier |
|--------|------|
| Reveal-on-enter, hover, simple parallax, no scroll-linked timeline | **CSS-only** — `@media (prefers-reduced-motion)`, `animation-timeline: view()` where supported, IntersectionObserver for reveals. No JS animation library. |
| Scroll-scrubbed timelines, pinning, horizontal-scroll, coordinated multi-layer parallax | **Lenis + GSAP** — the full tier from `motion-recipes.md`. |
| Page-to-page transitions on a multi-page marketing site | Add **Barba** on top of the GSAP tier. |
| Touch carousel with pagination/autoplay | Add **Swiper**; otherwise CSS scroll-snap. |

Default to CSS-only. Escalate only when a named recipe in `landing-page-patterns.md` requires scroll-linked scrubbing or pinning. Whatever tier you pick, the reduced-motion gate is mandatory.

## Sources

- First-party routing heuristic (Pranav Dalal v2); native `view()`/scroll-snap per MDN.
