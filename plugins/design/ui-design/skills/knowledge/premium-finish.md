# Premium finish — the craft layer that reads as "expensive"

Structurally-clean UI (clear hierarchy, AA contrast, consistent components) scores well and still
feels *un-premium*. The difference is the **finish layer**: ~four buckets of micro-craft that
separate "correct" from "expensive." A premium brief REQUIRES these; the critique scores them
(`ux-rubric.md` → **Craft & Finish**). Apply them; don't leave them to chance.

Companion to `taste-rules.md` (which covers base craft: tracking, shadow, spacing, easing timing).
This file covers the finish `taste-rules` doesn't.

---

## 1. Micro-typography (the fastest premium tell)
- `text-rendering: optimizeLegibility` on display; `-webkit-font-smoothing: antialiased`.
- `font-feature-settings`: enable `"kern" 1, "liga" 1` everywhere; `"dlig"` + `"ss0x"` on display faces
  that offer them; `font-variant-numeric: oldstyle-nums` in running prose, `tabular-nums` for specs/prices/times.
- **Kill widows/orphans:** `text-wrap: balance` on headings, `text-wrap: pretty` on body/lede. Fallback:
  `&nbsp;` the last two words of a headline so it never drops one word alone.
- **Tracking discipline:** display tight (−0.02 to −0.04em); **all-caps labels/eyebrows POSITIVE**
  (+0.12 to +0.28em) — caps without tracking read cheap; body 0.
- Measure 60–75ch on body; leading ~1.5–1.65 body, 0.95–1.1 display. `hanging-punctuation: first` where supported.

## 2. Filmic texture & depth (dark-luxe especially)
- **Grain/noise over flat surfaces.** A flat `#0B0A0C` reads "digital"; a low-opacity grain reads "film."
  Fixed full-screen SVG `feTurbulence` noise, opacity ~3–6%, `mix-blend-mode: overlay` (or soft-light),
  `pointer-events:none`. Static (no animation) → nearly free; reduced-motion safe.
- **Depth from light, not borders:** soft radial vignettes / directional glows; layer 2–3 near-black
  surface tints — never one flat fill. Gradients considered, not default `linear-gradient(blue,purple)`.
- On light luxe: paper/linen texture at very low opacity does the same job.

## 3. Motion choreography (not just easing timing)
- **Entrances are orchestrated, not a uniform fade-up** (uniform fade-up is an anti-slop tell). Stagger
  children 60–120ms; **split-text** line/word reveals rising from behind a `clip-path`/mask; directional
  intent per section. Route through `interaction-motion:motion` + `motion-recipes.md` (it has stagger).
- **Momentum scroll.** Use Lenis (or equivalent) for weighted inertia — CSS `scroll-behavior: smooth`
  only smooths anchor jumps, NOT the wheel feel. This single change is most of the "luxurious scroll."
  Disable under reduced-motion.
- **Hover with intent:** magnetic CTAs, hairline underline-draws, image scale-on-reveal, cursor-follow
  glow. Micro 100–150ms; reveals 600–1100ms; ease `cubic-bezier(.16,1,.3,1)` or a custom curve — vary it
  per gesture, don't use one curve for everything.
- **One signature interactive moment** per page (the beat people remember).

## 4. Detail density (the "sweated" layer)
- **Custom cursor** (or a magnetic dot / cursor-follow highlight) on fine pointers when it fits the
  brand — never on coarse/touch.
- **Every state designed:** default / hover / focus-visible / active / disabled / loading / empty / error
  — not just default. Skeletons over spinners.
- Brand-colored **focus rings** (offset), considered `::selection`, subtle custom scrollbar, and NO
  first-paint white flash on dark themes (set the bg before paint).
- Consistent icon stroke; domain-true imagery (never clip-art / random stock); specs as elegant cards.

---

## The finish test (run before calling it premium)
1. Zoom a heading to 200% — is the kerning/tracking/balance considered, or default?
2. Scroll with the wheel — does it have *weight* (momentum), or is it stiff (CSS-smooth only)?
3. Is the dark surface flat, or *filmed* with grain?
4. Do sections **arrive** (staggered/choreographed), or all fade up identically?
5. Hover the CTAs and links — is there tactile intent, or nothing?

If any answer is "default / nothing," it is not premium yet — regardless of how clean the structure is.
This is the layer that turns a 91-that-feels-flat into something that reads as an agency build.

## Sources
- Distilled from this suite's own gap: structurally-clean output (NOCTURNE, 91/100) measured as missing
  optimizeLegibility, font-feature-settings, text-wrap balance/pretty, grain, momentum scroll, and
  choreographed reveals — none of which the rubric or build steps previously required.
