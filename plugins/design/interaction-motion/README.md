# Interaction Motion

Motion judgment gate + animation library router for the design suite.

## What It Does

- **Should-this-animate gate** — judgement: motion aids (vs. distracts); prefers-reduced-motion mandatory.
- **Library router** — CSS, Motion.dev, GSAP, or Lenis per use case.
- **Motion quality lint** — delegated to quality-gate; never self-attested. Validates transform/opacity-only, easing, duration.

## Skills

- **motion-judgment** — Should this element animate? Route to CSS/Motion/GSAP/Lenis.

## Dependencies

- `quality-gate` — Motion quality linting (WCAG contrast, anti-patterns, easing rules).

## Sources

- emilkowalski/skills (animation vocabulary, standards) — MIT
- GSAP docs — distilled, no vendored code
- Motion.dev docs — distilled, no vendored code
- Lenis docs — distilled, no vendored code

See `NOTICE` for full license details.
