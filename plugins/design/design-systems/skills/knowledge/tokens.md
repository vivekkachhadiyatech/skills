# Design Token Knowledge

Distilled rules for emitting a valid DESIGN.md with OKLCH token layers, 3-tier token
structure, theming, and accessibility tokens. Apply these rules whenever creating or
extending a project design system.

---

## DESIGN.md Schema

A DESIGN.md is a Markdown file with a YAML front-matter token block followed by
canonical body sections. Tokens defined in front-matter are referenced in the body
using `{path.to.token}` syntax.

### Front-matter structure

```yaml
---
name: <project name>
colors:
  background: "#RRGGBB"    # always hex in front-matter for dmd.sh lint
  text: "#RRGGBB"
  accent: "#RRGGBB"
  # ... semantic and component aliases follow the same flat or nested map
components:
  <component-name>:
    backgroundColor: "#RRGGBB"
    textColor: "#RRGGBB"
---
```

`dmd.sh lint` reads the `colors` and `components` blocks to run contrast checks.
Every `textColor`/`backgroundColor` pair in `components` is contrast-checked against
WCAG AA (4.5:1 for normal text, 3:1 for large text / UI components).

### Canonical body sections (in order)

1. `## Overview` — purpose, audience, guiding principles
2. `## Colors` — describe each token: name, hex/oklch value, usage intent
3. `## Typography` — type scale, families, weights, line-heights
4. `## Layout` — grid, spacing scale, container widths
5. `## Elevation` — shadow layers (use 0–5 scale)
6. `## Shapes` — border-radius tokens
7. `## Components` — per-component token assignments (reference `{token.path}`)
8. `## Do's and Don'ts` — concrete use/misuse examples
9. `## Decision Log` — token choices and rationale, one entry per decision

Reference tokens inline: e.g. `{colors.background}`, `{components.body-text.textColor}`.

---

## OKLCH 4-Layer Token System

OKLCH (`oklch(L C H)`) provides perceptually uniform lightness and predictable
hue-rotation. Use it for all token definitions; convert to hex for DESIGN.md
front-matter (dmd.sh lint requires hex).

### Layer 1 — Paper (surface / background)

The lightest layer: page canvas and card surfaces.

| Token | Light | Dark | Notes |
|-------|-------|------|-------|
| `paper.base` | `oklch(98% 0.005 H)` | `oklch(15% 0.005 H)` | Tinted very slightly with anchor hue |
| `paper.raised` | `oklch(100% 0 0)` | `oklch(20% 0.005 H)` | Pure white / raised dark surface |
| `paper.sunken` | `oklch(93% 0.008 H)` | `oklch(11% 0.005 H)` | Inset / recessed surface |

### Layer 2 — Ink (text / foreground)

High-chroma layer for all text.

| Token | Light | Dark | Notes |
|-------|-------|------|-------|
| `ink.primary` | `oklch(18% 0.01 H)` | `oklch(95% 0.005 H)` | Body text; must clear 4.5:1 on paper.base |
| `ink.secondary` | `oklch(40% 0.015 H)` | `oklch(75% 0.008 H)` | Secondary / muted text |
| `ink.disabled` | `oklch(60% 0.005 H)` | `oklch(45% 0.005 H)` | Non-interactive; 3:1 on paper.base is fine |

### Layer 3 — Neutrals (borders, dividers, hover states)

Anchor-hue-tinted neutrals: add a small chroma component (C ≈ 0.005–0.015) at the
brand anchor hue so neutrals feel "warm" rather than flat grey.

| Token | Light | Dark | Notes |
|-------|-------|------|-------|
| `neutral.border` | `oklch(82% 0.01 H)` | `oklch(28% 0.01 H)` | Dividers, input borders |
| `neutral.hover` | `oklch(88% 0.01 H)` | `oklch(23% 0.01 H)` | Hover fill on interactive rows |
| `neutral.overlay` | `oklch(0% 0 0 / 0.35)` | `oklch(0% 0 0 / 0.6)` | Modal scrim |

### Layer 4 — Accent (brand / interactive)

Accent is capped at ~5% of the total token surface to avoid visual fatigue
(Hallmark design-tokens guideline). Use only for primary CTAs, focus rings,
progress indicators, and selected states.

| Token | Value | Notes |
|-------|-------|-------|
| `accent.primary` | `oklch(55% 0.18 H)` | Primary action; verify 3:1 on paper.base |
| `accent.on-primary` | `oklch(100% 0 0)` | Text/icon on accent.primary; must verify contrast against `accent.primary`, not `paper.base` |
| `accent.subtle` | `oklch(92% 0.04 H)` | Accent-tinted surface (badges, chips) |

**~5% cap rule:** count all token slots in a design. Accent tokens should be ≤ 5% of
that count. If you exceed the cap, replace excess with `neutral.*` or `paper.*` tokens.

**H (anchor hue):** a single numeric hue value (0–360) chosen per project.
All four layers share it. Example: H = 250 for blue-anchored neutrals.

---

## 3-Tier Token Structure

```
Primitive  →  Semantic  →  Component
```

### Tier 1 — Primitive

Raw values. Named for their OKLCH coordinates, not their meaning.

```yaml
primitive:
  blue-55: oklch(55% 0.18 250)
  grey-82: oklch(82% 0.01 250)
  white:   oklch(100% 0 0)
```

Never reference primitive tokens in components or CSS directly.

### Tier 2 — Semantic

Map primitives to intent. Light/dark themes swap semantic token values.

```yaml
semantic:
  color-background:    {primitive.white}       # light; swapped to oklch(15%…) in dark
  color-text-primary:  {primitive.blue-18}
  color-accent:        {primitive.blue-55}
  color-border:        {primitive.grey-82}
```

### Tier 3 — Component

Map semantic tokens to component slots. Components never reference primitives.

```yaml
component:
  button-primary:
    background:  {semantic.color-accent}
    label:       {semantic.color-on-accent}
    border:      transparent
  input:
    background:  {semantic.color-background}
    border:      {semantic.color-border}
    text:        {semantic.color-text-primary}
```

---

## Theming (Light / Dark)

Theming is token-swap only — no duplication of component tokens.

```yaml
themes:
  light:
    semantic.color-background: oklch(98% 0.005 250)
    semantic.color-text-primary: oklch(18% 0.01 250)
    semantic.color-accent: oklch(55% 0.18 250)
  dark:
    semantic.color-background: oklch(15% 0.005 250)
    semantic.color-text-primary: oklch(95% 0.005 250)
    semantic.color-accent: oklch(65% 0.18 250)   # lightened for dark-mode contrast
```

Rule: re-check contrast after swapping. `ink.primary` on `paper.base` must clear 4.5:1
in both themes. `accent.primary` on `paper.base` must clear 3:1 in both themes.

---

## Accessibility Tokens (a11y-as-tokens)

Define accessibility behaviors as named tokens so they can be referenced and gated.

```yaml
a11y:
  focus-ring-color:   {semantic.color-accent}
  focus-ring-width:   3px
  focus-ring-offset:  2px
  focus-ring-style:   solid
  motion-duration:    200ms               # scaled to 0ms under prefers-reduced-motion
  motion-easing:      ease-in-out
```

### Focus visible

```css
:focus-visible {
  outline: var(--a11y-focus-ring-width) var(--a11y-focus-ring-style) var(--a11y-focus-ring-color);
  outline-offset: var(--a11y-focus-ring-offset);
}
```

### Reduced motion

Every animation must be wrapped:

```css
@media (prefers-reduced-motion: reduce) {
  *, *::before, *::after {
    animation-duration: 0.01ms !important;
    transition-duration: 0.01ms !important;
  }
}
```

The quality-gate `grep` for `prefers-reduced-motion` FAILs if this block is absent
when any `@keyframes` or `transition:` is present.

---

## Decision Log Convention

Append a `## Decision Log` section at the end of every DESIGN.md. One entry per
meaningful token choice. Format:

```markdown
## Decision Log

| Date       | Token / Area        | Decision                                         | Rationale                                 |
|------------|---------------------|--------------------------------------------------|-------------------------------------------|
| YYYY-MM-DD | accent.primary hue  | H = 250 (blue)                                   | Matches brand wordmark; aligns with trust |
| YYYY-MM-DD | ~5% accent cap      | 4 accent tokens out of 82 total (4.9%)           | Per Hallmark guideline; prevents fatigue  |
| YYYY-MM-DD | dark mode accent    | Lightened to oklch(65% …) from oklch(55% …)      | Needed to clear 3:1 on dark paper.base    |
```

---

## Sources

- **google-labs-code/design.md** (Apache 2.0) — DESIGN.md schema, front-matter token
  structure, `{path.to.token}` reference syntax, canonical body sections.
  <https://github.com/google-labs-code/design.md>

- **Hallmark Design Tokens** (MIT) — OKLCH 4-layer system (paper/ink/neutrals/accent),
  anchor-hue-tinted neutrals, ~5% accent cap rule, 3-tier primitive→semantic→component
  structure, theming via token swap.
  <https://hallmark-web-components.github.io/design-tokens/>

- **julianoczkowski/dark-mode-design-guide** (Apache 2.0) — dark-mode token swap
  patterns, chroma scaling for dark surfaces, spacing scale (4/8 base grid).
  <https://github.com/julianoczkowski/dark-mode-design-guide>
