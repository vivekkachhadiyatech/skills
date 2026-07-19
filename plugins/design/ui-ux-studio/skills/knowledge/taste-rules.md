# Taste Rules

Craft and anti-boring rules for the `ui-ux-build` skill. Apply these every time UI is generated. Read alongside `ux-rubric.md` (evaluation lens); this doc is the **build** lens.

---

## Craft rules

### Typography

- **Modular scale:** base 16px, ratio 1.25 (Major Third). Steps: 12.8 / 16 / 20 / 25 / 31.25 / 39 / 48.8px. Never invent intermediate sizes.
- **Display face for headings:** pick a real editorial or geometric face (e.g. Geist, Cal Sans, Fraunces, Syne, Archivo). Fall back to `system-ui` only for utility/dashboard density; label it a deliberate choice.
- **Tight heading tracking:** `letter-spacing: -0.02em` to `-0.04em` on display sizes (≥ 31px). Body tracking: 0.
- **Line height:** 1.15–1.25 for headings, 1.5–1.6 for body, 1.35–1.45 for UI labels.
- **Weight contrast:** pair one heavy cut (700–900) with one regular cut (400). Never use 500 as the only weight — it reads as indecision.

### Depth & shadow

- **Layered soft shadows, not flat:** compose 2–3 shadow stops per elevation level. Example for a card:
  ```
  box-shadow:
    0 1px 2px hsl(220 40% 10% / 0.04),
    0 4px 12px hsl(220 40% 10% / 0.08),
    0 12px 32px hsl(220 40% 10% / 0.06);
  ```
- **Elevation is semantic:** 3 levels max — surface (0), raised (card/popover), floating (modal/toast). Never mix levels arbitrarily.
- **Dark mode:** shadows on dark surfaces use lower opacity and a slightly warm hue; pure black shadows flatten on dark backgrounds.

### Color

- **Saturated accent + neutral ramp:** pick one accent (e.g. `oklch(65% 0.22 260)` for indigo, `oklch(68% 0.19 145)` for green). Build a neutral ramp from 50–950 with a slight chromatic lean toward the accent — no pure `#808080` grays.
- **Dark mode is not just inversion:** surface colors shift (950 → 50 is a starting point, then tune), accent gets brighter (`oklch` lightness +5–10%), text hierarchy shrinks in contrast gap (don't rely on max contrast for secondary text).
- **Semantic tokens:** `--color-bg`, `--color-surface`, `--color-surface-raised`, `--color-text`, `--color-text-muted`, `--color-accent`, `--color-accent-subtle`, `--color-border`. Hard-code nothing else.
- **Avoid even-step gray palettes with no chromatic shift:** they make every product look the same.

### Spacing

- **4/8px system:** all spacing values are multiples of 4px. Preferred ramp: 4, 8, 12, 16, 24, 32, 48, 64, 96, 128.
- **Density is intentional:** editorial/marketing → generous (24–48px section gaps). Dashboard → compact (8–12px internal, 24px sections). Don't use the same density for every product type.
- **Asymmetric rhythm over symmetric:** more space above a heading than below its preceding section. More left padding on text inside a bordered card than top/bottom.

### Responsive layout

- **Responsive is a redesign, not a shrink** — recompose nav, grid, type scale, spacing, and CTA placement per breakpoint (desktop/tablet/mobile), not just fluid scaling.

### Motion & easing

> Full motion vocabulary, easing tiers, and the standards checklist live in `motion-and-animation.md` — apply them; do not restate here.

- **Entrance:** `ease-out` (decelerate into place). CSS: `cubic-bezier(0, 0, 0.2, 1)`. Duration: 200–300ms.
- **Exit:** `ease-out` (decelerate away). CSS: `cubic-bezier(0, 0, 0.2, 1)`. Duration: 150–200ms. (See `motion-and-animation.md` — hard rule: never ease-in on exits.)
- **State change / hover / press:** `ease-in-out`, 100–150ms for micro-interactions (button press scale, color shift).
- **Spring feel for layout shifts:** `cubic-bezier(0.34, 1.56, 0.64, 1)` — slight overshoot for panels sliding in or modals appearing.
- **Never animate `width`, `height`, `margin`, `top`, `left`:** only `transform` and `opacity` (compositor thread). Use `transform: scaleY()` + `transform-origin` for height reveals.
- **`prefers-reduced-motion` fallback is not optional:**
  ```css
  @media (prefers-reduced-motion: reduce) {
    *, *::before, *::after { transition-duration: 0.01ms !important; animation-duration: 0.01ms !important; }
  }
  ```

### States — every component ships all three

- **Empty state:** illustration or icon + heading + one-line description + optional CTA. Never a blank area.
- **Loading state:** skeleton screens matching layout shape (not generic spinner unless the action is < 300ms). Pulse animation at 1.5s, `ease-in-out`.
- **Error state:** icon + plain-language message + specific recovery action. No "An error occurred." No bare status codes exposed to users.

---

## Anti-boring guardrail

These patterns signal templated, low-craft output. Zero of them may appear in generated UI.

| # | Don't | Why it reads as templated |
|---|-------|--------------------------|
| 1 | Default Bootstrap or plain Tailwind prose defaults with no customization | Instantly recognizable component library defaults |
| 2 | Single flat `box-shadow: 0 1px 3px rgba(0,0,0,0.1)` on every elevated element | One-dimensional depth that reads as a form field, not a product |
| 3 | Centered card on a uniform gray `#F3F4F6` background as the entire layout | The "just put it in a card" fallback — no composition, no context |
| 4 | `font-family: -apple-system, BlinkMacSystemFont, sans-serif` when a product personality is warranted | System font stack is a reasonable default; using it everywhere is an aesthetic abdication |
| 5 | Zero motion / all `transition: none` | Flat, unresponsive — feels unfinished |
| 6 | No dark mode or a dark mode that is just `background: #000; color: #fff` | Hard flip dark mode misses elevation, chromatic shift, and contrast calibration |
| 7 | Evenly-stepped gray palette with no chromatic lean (`#F9F9F9`, `#E0E0E0`, `#9E9E9E`…) | No personality; every product looks identical |
| 8 | Symmetric 3-column feature card grid as the only or primary layout | The most overused marketing pattern; signals "I ran a template" |
| 9 | Purple-to-blue gradient hero unless the brand explicitly calls for it | The default "modern SaaS" look; instantly ages the design |
| 10 | No empty, loading, or error states — happy path only | Signals the UI was never actually thought through |
| 11 | `letter-spacing: normal` (i.e., 0) on large display headings | Loose tracking on big type looks unrefined; tight tracking is the craft signal |
| 12 | Icon + label + description in perfectly equal-weight card triplets with no visual hierarchy within each card | Internal card hierarchy of zero reads as a list, not a designed component |

---

## Output contract

Every response from `ui-ux-build` MUST include a brief craft attestation block. Place it after the code, before any explanation:

```
<!-- craft attestation
  vibe: <chosen reference vibe, e.g. "editorial dark / Fraunces + Geist Mono">
  craft rules applied: typography scale, layered shadows, oklch accent + neutral ramp, 4/8px spacing, ease-out entrance motion, skeleton loading state
  contrast check: every text-bearing token >=4.5:1 body / >=3:1 large on its surface, in every theme
  guardrail check: none of the 12 anti-boring items present
-->
```

The `contrast check` is a computation, not a claim. Verify **every token that renders as text** against the surface it sits on, in **each theme you ship** — and that explicitly includes accent colors used for numbers, eyebrows, active nav, status chips, and labels. A token that passes as secondary body text routinely fails as a big accent number on a light surface; checking only the neutral text ramp is the common miss. If any token fails, correct it and emit the fixed value — never ship the claim without the check.

If a guardrail item was consciously chosen (e.g., purple gradient because the brand spec requires it), note the exception explicitly:

```
  guardrail exception: #9 — gradient retained, brand spec mandates it
```

No attestation block = the build output is incomplete.

---

## Sources

- **emilkowalski/skills** (MIT) — motion easing curves, micro-interaction timing, and the `prefers-reduced-motion` pattern.
- **VoltAgent/awesome-design-md** (MIT) — curated design principles and heuristics that informed the anti-boring guardrail list.
