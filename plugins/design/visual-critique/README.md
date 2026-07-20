# visual-critique

Multi-input UI/UX audit for the design suite. Review a live URL, screenshot, source code, or Figma file into a prioritized findings table and a 12-category /100 scorecard.

## What It Does

**Input**: URL, screenshot, source, or Figma link.
**Output**: 
- Prioritized findings table (blocker → nit, by severity).
- 12-category scorecard (/100) across visual hierarchy, spacing, typography, color, layout, motion, consistency, content, UX heuristics, accessibility, mobile, and platform-specifics.

**Scoring**: Contrast and accessibility metrics are computed by `quality-gate` (never self-attested). Visual and judgment dimensions are scored by the model against the UX review rubric.

## Skills

- **visual-critique** — Multi-input audit skill. Produces findings and scorecard; calls quality-gate for deterministic checks.

## Dependencies

- `quality-gate` — Contrast, accessibility (WCAG), and design.md validation.

## Review Rubric

The 12-category rubric lives in `skills/knowledge/ux-rubric.md`. Each dimension specifies: what to check, pass heuristics, severity guidance, and concrete fix examples.

## Sources

- Nielsen heuristics (NN/g usability heuristics) — informing UX evaluation.
- WCAG 2.1 Level AA — accessibility baseline (delegated to quality-gate).
- Design systems research (Atomic Design, Material Design, Salesforce Lightning) — consistency and pattern standards.
