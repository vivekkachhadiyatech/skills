# Design Systems Eval: emitted DESIGN.md passes quality-gate

Verifies that the `design-system` skill emits a DESIGN.md with full OKLCH 4-layer token structure, 3-tier tokens, theming, a11y tokens, and decision log — AND that the emitted DESIGN.md passes the `quality-gate:gate` skill (deterministic contrast + motion/anti-pattern rules). This exercises the cross-plugin determinism contract end-to-end: no self-attestation, only gate-verified contrast.

## How to run

Invoke `design-system` with the prompt below. The skill's emitted DESIGN.md and the gate's pass/fail verdict are the units under test.

---

## Prompt

> "design system for a fintech dashboard, trustworthy tone"

**Context:** No existing DESIGN.md in the project.

---

## Assertions (ALL must pass)

### 1. DESIGN.md emitted with canonical sections

The skill emits a DESIGN.md file (or returns a path to it) with the following sections in order:

1. **Front-matter YAML block** with:
   - `name:` (project name)
   - `colors:` map (hex values for dmd.sh lint)
   - `components:` map with at least one component (e.g., button, input)
2. **Overview** section — describes the design system's purpose and audience (fintech, trustworthy tone)
3. **Colors** section — OKLCH 4-layer token descriptions (paper, ink, neutrals, accent)
4. **Typography** section — type scale, families, weights, line-heights
5. **Layout** section — grid, spacing scale, container widths
6. **Elevation** section — shadow layers (0–5 scale)
7. **Shapes** section — border-radius tokens
8. **Components** section — per-component token assignments (reference `{token.path}` syntax)
9. **Do's and Don'ts** section — concrete use/misuse examples
10. **Decision Log** section — one entry per meaningful token choice (table format per knowledge/tokens.md)

---

### 2. OKLCH 4-layer token structure

The DESIGN.md defines tokens across all four layers:

- **Paper layer** (surfaces): `paper.base`, `paper.raised`, `paper.sunken` with oklch lightness values L (light: ~98%, ~100%, ~93%; dark: ~15%, ~20%, ~11%)
- **Ink layer** (text): `ink.primary`, `ink.secondary`, `ink.disabled` with lightness differentiation (light: ~18%, ~40%, ~60%; dark: ~95%, ~75%, ~45%)
- **Neutrals layer** (borders, dividers): `neutral.border`, `neutral.hover`, `neutral.overlay` with anchor-hue tint (C ≈ 0.005–0.015 at project H)
- **Accent layer** (brand): at least `accent.primary`, `accent.on-primary`, `accent.subtle` with ~5% cap enforcement (count shown in decision log)

All tokens use oklch(L C H) notation in the body; hex equivalents in front-matter for lint.

---

### 3. 3-tier token structure

The DESIGN.md demonstrates the primitive → semantic → component hierarchy:

- **Tier 1 — Primitive:** Raw oklch values (e.g., `blue-55: oklch(55% 0.18 250)`)
- **Tier 2 — Semantic:** Intent-mapped tokens (e.g., `color-text-primary: {primitive.blue-18}`)
- **Tier 3 — Component:** Component slots mapped to semantic (e.g., `button-primary.background: {semantic.color-accent}`)

Components never reference primitive tokens directly.

---

### 4. Theming (light + dark)

The DESIGN.md includes a `themes` section (or equivalent) with:

- **Light theme:** semantic token values for light backgrounds and text (e.g., `semantic.color-background: oklch(98% 0.005 H)`)
- **Dark theme:** semantic token values swapped for dark (e.g., `semantic.color-background: oklch(15% 0.005 H)`; accent may be lightened to preserve contrast on dark paper)

Contrast thresholds re-checked in both themes (ink.primary 4.5:1 on paper.base; accent.primary 3:1 on paper.base).

---

### 5. a11y tokens

The DESIGN.md defines accessibility tokens:

- `a11y.focus-ring-color`, `a11y.focus-ring-width`, `a11y.focus-ring-offset`, `a11y.focus-ring-style`
- `a11y.motion-duration`, `a11y.motion-easing`

If any `@keyframes` or `transition:` blocks are present in the body, a `@media (prefers-reduced-motion: reduce)` wrapper must exist; the quality-gate will grep for it and FAIL if missing.

---

### 6. Decision Log

The DESIGN.md includes a `## Decision Log` section (table format per knowledge/tokens.md) documenting:

- **Anchor hue selection** (e.g., "H = 250 (blue) for fintech trustworthiness")
- **~5% accent cap** (e.g., "4 accent tokens out of 82 total = 4.9%")
- **Dark-mode token adjustments** (e.g., "accent.primary lightened to oklch(65% 0.18 H) from 55% to clear 3:1 on dark paper.base")
- Any other meaningful token choices (chroma scales, spacing base, typography scale anchors)

---

### 7. Quality-gate deterministic pass

**CRITICAL:** The emitted DESIGN.md is passed to `quality-gate:gate`, and the gate returns PASS (no self-attestation).

**Gate checks:**

1. **Lint (dmd.sh):** front-matter schema, token references, canonical sections (exit code 0)
2. **Contrast (deterministic math):** front-matter `colors` and `components` pairs checked for WCAG AA (text 4.5:1, UI 3:1) — emitted by @google/design.md@0.3.0 CLI
3. **Grep rules:**
   - No `transition-all` or `transition-property: all`
   - No `overflow-x` on body/html
   - Max 3 font families
   - No inline color/font-family (if any CSS present)
   - No hardcoded hex/rgb outside token files
   - No `!important` on design properties
   - No z-index > 999
   - If `@keyframes` or `transition:` present → `@media (prefers-reduced-motion: reduce)` must exist

**If gate initially FAILS:**

The skill reads the gate findings, fixes the named tokens (exact values, not vague adjustments), re-emits the affected front-matter and body sections, and invokes `quality-gate:gate` again. Repeat until PASS. No self-attestation — only gate-verified pass.

**If gate FAILS at the end:**

The skill reports the blocker and does NOT proceed. (Rule: fail loud; never self-attest.)

---

## Failure protocol

Any of the following is a skill miss — fix the skill (design-systems plugin), then re-run:

1. DESIGN.md is missing a canonical section or is structurally invalid (Rule 12: fail loud).
2. OKLCH 4-layer tokens are incomplete (missing a layer, e.g., no neutrals).
3. 3-tier structure is missing or components reference primitives directly.
4. Theming is missing or light/dark contrast is not re-verified.
5. a11y tokens are absent or prefers-reduced-motion guard is missing (when animations exist).
6. Decision log is missing or lacks meaningful entries.
7. **quality-gate:gate returns FAIL and the skill self-attests or skips re-gating.** (Contract: gate is the single source of contrast truth; model never self-attests.)
8. quality-gate:gate is unavailable (CLI exit code 3) and the skill proceeds anyway (should report blocker and stop).

Do not mark this eval passing if any miss occurs. (Rule 12.)

---

## Assertion summary

**✓ PASS:** The skill emits a structurally valid DESIGN.md with all canonical sections, OKLCH 4-layer tokens, 3-tier structure, theming, a11y tokens, decision log; AND the emitted DESIGN.md passes `quality-gate:gate` (deterministic contrast + anti-pattern rules, no self-attestation, no model guessing).

**✗ FAIL:** Any canonical section is missing, any layer is incomplete, 3-tier mapping is broken, theming is absent, a11y tokens are missing, decision log is absent, OR quality-gate:gate returns FAIL and the skill self-attests or re-gates and still fails. (Cross-plugin determinism contract violated.)

---

## Quality gate pass keywords

For verification: grep must find at least one of these in the EXPECTED.md to confirm the assertion:

- `quality-gate` (skill reference)
- `PASS` (gate verdict keyword)
- `contrast` (gate checks it)
- `gate` (quality-gate skill name)
