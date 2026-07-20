# design-ops

Design operations layer for the design suite. Bridges design artifacts to engineering and tracks design health over time.

## What It Does

**handoff** — Produce a dev-ready handoff spec from a design input (URL, screenshot, Figma, or source). A scored audit of the design is delegated to `visual-critique:critique`; design-ops never self-scores. Output covers tokens, component states, breakpoints, and a11y requirements.

**design-debt** — Harvest and track design debt into a structured ledger (what / where / severity / fix). Detects drift against the project `DESIGN.md` or `system.md` using deterministic diff.

## Dependencies

- `visual-critique` — Scored UI audit (12-category /100 scorecard). Called by `handoff`; never substituted with self-scoring.

## Knowledge Base

`skills/knowledge/ops-methods.md` — Critique frameworks, handoff spec protocol, debt-ledger convention, and drift detection method.

## Sources

See `NOTICE` for licensing and attribution.
