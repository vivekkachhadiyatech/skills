---
name: landing-page
description: "Premium scroll-motion landing pages. Zero-assumption intake → stack router (CSS-only vs Lenis+GSAP) → SSR-safe blendable recipes → hard prefers-reduced-motion gate via gsap.matchMedia → browser-QA. Animation judgment delegated to interaction-motion:motion; a11y/perf verified by quality-gate:gate, never self-attested."
---

# Landing Page

Build premium scroll-motion landing pages. Knowledge lives in `../knowledge/` — do not answer from memory.

---

## 1. Zero-assumption intake gate

Do not emit anything until the brief is unambiguous. If any of these is unknown, ask (with a recommended default) — do not assume:
- Framework/SSR context (React/Next, Vue/Nuxt, static HTML)?
- Content: sections, hero copy, assets — or is this scaffolding a structure?
- Motion appetite: subtle, or full scroll-scrub tier?
- Brand/tokens: reuse existing design tokens (scan first) or net-new?

If 100% confident from the brief, proceed. Otherwise clarify first.

## 2. Stack router

Read `../knowledge/stack-router.md`. Pick the lightest tier that meets the brief. Default CSS-only; escalate to Lenis+GSAP only when a named recipe requires scroll-linked scrubbing or pinning.

## 3. Animation judgment (delegate)

For each proposed animation, run it through `interaction-motion:motion` (should-this-animate gate, easing/duration discipline). Do not hand-wave motion quality — that skill owns it.

## 4. Emit SSR-safe recipes

Read `../knowledge/motion-recipes.md` and `../knowledge/landing-page-patterns.md`. Compose the chosen blendable recipes. Use the verified wiring verbatim (`lenis.raf(time*1000)`, `gsap.ticker.lagSmoothing(0)`, `gsap.registerPlugin(ScrollTrigger)`). Honor the gotchas: `syncTouch` not `smoothTouch`; never `normalizeScroll` with Lenis; init only client-side; destroy on unmount.

## 5. Hard reduced-motion gate

Every emission MUST wrap motion in `gsap.matchMedia()` with a `reduce: "(prefers-reduced-motion: reduce)"` condition that skips Lenis init and animation, leaving content in its final state. No emission ships without this.

## 6. Browser-QA (delegate — never self-attest)

Verify the built page with `quality-gate:gate` (contrast + lint) and, for a live URL, its Lighthouse path. If `quality-gate:gate` or chrome-devtools is unavailable, say so plainly — do NOT claim a11y/contrast/perf numbers yourself. A self-reported WCAG/perf score is a defect.

## Output contract

- State the chosen tier and why.
- Provenance: which recipes, blended from which references (≥2, per design-references:synthesize when brand-grounding).
- The reduced-motion path is present and described.
- Verification results come from quality-gate, quoted — or an explicit "not verified (tool unavailable)".
