# orchestrator

Main entry point for the design suite.

## What it does

1. **Zero-assumption gate**: Checks if a design request is valid and actionable
2. **Routes to the right skill**: 
   - Build requests → `ui-design`
   - Audit/scoring → `visual-critique`
   - Design system work → `design-systems`
3. **Enforces critique discipline**: Nothing self-grades; build always calls critique
4. **Runs the adversarial loop**: Build → score → refine cycles
5. **Persists learning**: Writes tokens to a project `system.md`

## Dependencies

- `ui-design`: Reference-blended UI building
- `visual-critique`: Multi-input UI audit and scoring
- `design-systems`: Design token and system generation

## Start here

Use orchestrator when you need to:
- Route a design task across the suite
- Build UI with guaranteed critique
- Establish or update a project design system
- Run design refinement cycles
