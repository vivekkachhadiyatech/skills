# ui-design

Build or redesign UI as original, reference-blended output.

## What it does

Synthesizes layouts, components, screens, or pages from ≥2 design references (never single-brand clones). Applies craft rules (taste-rules, design-intelligence) and anti-boring patterns. Includes:

- Genre gate: product UI vs marketing/brand collateral
- Data-viz sub-skill for charts and data presentation
- Scoring via external visual-critique (never self-grades)
- Contrast validation via quality-gate

## Dependencies

- **design-references** — retrieves reference corpus
- **visual-critique** — audits and scores output
- **quality-gate** — WCAG contrast + a11y lint

## How it works

1. Retrieve references from design-references
2. Apply taste-rules + design-intelligence (stored locally)
3. Synthesize original UI blending ≥2 sources
4. Call visual-critique for scoring feedback
5. Call quality-gate for contrast validation
6. Return design + audit results

Never self-grades; always delegates scoring and validation to dependencies.
