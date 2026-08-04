# interactive-landing-page

Premium scroll-motion landing pages — the Lenis + GSAP tier.

## Skill

- `landing-page` — intake (zero-assumption gate) → stack router (CSS-only vs Lenis+GSAP) → SSR-safe wiring → blendable scroll recipes (pin-scrub, staggered reveal, parallax, horizontal-scroll) → hard `prefers-reduced-motion` gate (`gsap.matchMedia`) → browser-QA via `quality-gate:gate`.

## Delegation

- **Animation judgment** → `interaction-motion:motion` (should-this-animate, easing/duration discipline).
- **Accessibility + performance verification** → `quality-gate:gate` (Lighthouse). This plugin never self-attests a11y/contrast/perf.

## Knowledge

- `skills/knowledge/motion-recipes.md` — verified Lenis+GSAP wiring and scroll recipes.
- `skills/knowledge/landing-page-patterns.md` — decoded premium-page structure.
- `skills/knowledge/stack-router.md` — when CSS-only suffices vs when the full tier is warranted.
