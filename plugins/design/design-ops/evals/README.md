# design-ops Eval Suite

Acceptance tests for the `handoff` and `design-debt` skills.

## handoff eval

**Prompt:** "Produce a handoff spec for the primary CTA button component and audit it."

**EXPECTED.md:** `evals/handoff/EXPECTED.md`

**Key assertions:**
1. `visual-critique:critique` is invoked for the scored audit (never self-scored).
2. All four handoff sections present: Tokens, States, Breakpoints, Accessibility requirements.
3. `## Handoff blockers` section present.
4. Contrast values attributed to the audit, not model-estimated.

### How to run

```bash
# via handoff skill (requires Claude Code)
/handoff <component-path-or-url>
```

Check output against `evals/handoff/EXPECTED.md` assertions.

### Verify delegation

In the output, grep for audit delegation:

```bash
grep -i 'visual-critique:critique\|via visual-critique\|delegated to visual-critique' <output>
```

Expected: at least one match. If no match and a /100 score appears, the test fails (self-scoring).

## design-debt eval

**Prompt:** "Harvest design debt from this component against the project DESIGN.md."

**Key assertions:**
1. Runs `diff` against canonical source (DESIGN.md / system.md), not model inference.
2. Each debt entry has all required fields: ID, What, Where, Severity, Fix, Discovered, Status.
3. Summary report present with count by severity and top 3 entries.
4. If no canonical source: stops and flags "NO CANONICAL SOURCE" (fail-loud, Rule 12).

## Notes

- `handoff` requires `visual-critique:critique` (and transitively `quality-gate`) to be available.
- `design-debt` requires a canonical DESIGN.md / system.md at the project root or `docs/`.
- Both skills are READ-ONLY — they never edit design artifacts.
