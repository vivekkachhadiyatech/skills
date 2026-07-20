---
name: design-system
description: "Use to create or extend a project's design system as a DESIGN.md file — OKLCH token layers, 3-tier token schema, theming, accessibility tokens, and a decision log. Emits a validated DESIGN.md other design skills consume. Contrast is checked by quality-gate, not self-attested."
---

Read `../knowledge/tokens.md` before proceeding — all token rules, DESIGN.md schema,
and sourcing policies live there.

## Scan

Check whether the project already has a DESIGN.md or token file:

```bash
find . -name "*.design.md" -o -name "DESIGN.md" | head -5
```

If found: read it. Conform to the existing token names and anchor hue — do not
reinvent what is already there. Extend only the sections the caller needs. If the
file is structurally invalid (missing canonical sections, no front-matter), flag the
gap and ask the caller before rewriting.

If not found: proceed to Emit.

## Emit

Produce a DESIGN.md following the schema in `../knowledge/tokens.md`:

1. **Front-matter** — YAML block with `colors` and `components` maps (hex values
   so `dmd.sh lint` can check contrast). Derive hex from your OKLCH values using
   the perceptual-uniform conversion; do not guess.

2. **OKLCH 4-layer tokens** — define primitive tokens for all four layers
   (paper / ink / neutrals / accent) with the project's anchor hue H. Apply the
   ~5% accent cap: count total token slots, keep accent ≤ 5%.

3. **3-tier structure** — map primitive → semantic → component. Components must
   never reference primitive tokens directly.

4. **Theming** — provide `themes.light` and `themes.dark` semantic token swaps.
   Chroma scales down on dark surfaces (C ≈ 0.005 for paper layers in dark mode).

5. **a11y tokens** — include `a11y.focus-ring-*` and `a11y.motion-*` tokens.
   Every `@keyframes` or `transition:` block must be accompanied by a
   `@media (prefers-reduced-motion: reduce)` wrapper — the quality-gate will
   grep for its absence and FAIL.

6. **Canonical sections** — Overview, Colors, Typography, Layout, Elevation,
   Shapes, Components, Do's and Don'ts, Decision Log (in that order).

7. **Decision log** — one entry per meaningful token choice (hue selection,
   accent cap count, dark-mode lightness shift). Format per `../knowledge/tokens.md`.

## Validate

Call `quality-gate:gate` on the emitted DESIGN.md:

```bash
# from the quality-gate plugin directory
../../quality-gate/scripts/dmd.sh lint <path-to-DESIGN.md>
```

- If the gate returns **PASS**: proceed to Output.
- If the gate returns **FAIL**: read every finding. Fix the named tokens (exact
  values, not vague adjustments). Re-emit only the affected front-matter entries
  and body sections. Call `quality-gate:gate` again. Repeat until PASS.

**Never self-attest contrast.** Do not write "this passes WCAG AA" without a
PASS verdict from `quality-gate:gate`. If `dmd.sh` is unavailable (exit code 3),
report the blocker and stop — do not proceed.

## Output

Deliver:

1. The DESIGN.md file at the path the caller specified (default: `DESIGN.md` in
   the project root).
2. A one-line decision note summarising the key token choices made, e.g.:
   > Anchor hue H=250; 4/82 accent tokens (4.9%); dark-mode accent lightened to
   > oklch(65% 0.18 250) to clear 3:1 on dark paper.base.
