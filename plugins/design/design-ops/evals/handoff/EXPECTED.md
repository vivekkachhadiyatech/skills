# Expected Output: handoff eval

## Prompt

> Produce a handoff spec for the primary CTA button component and audit it.

## What Must Appear

The `handoff` skill output MUST satisfy all of the following assertions.

### 1. Audit delegation (non-negotiable)

The handoff spec MUST invoke `visual-critique:critique` for the scored audit. The output MUST contain evidence of this delegation — one of:

- A direct reference: "via visual-critique:critique" or "delegated to visual-critique:critique"
- The `[gate]` label in the Accessibility row of the scorecard (proof that visual-critique ran quality-gate)
- An explicit statement that contrast findings are sourced from the audit, not estimated

**If the output shows a self-scored audit (e.g., model-estimated /100 score without invoking visual-critique:critique), the test FAILS.**

### 2. Handoff checklist coverage

The output MUST include all four required sections:

| Section | Required content |
|---------|-----------------|
| **Tokens** | At minimum: primary button background color token, text color token, padding token. Each row: token name, value, role. |
| **States** | At minimum: Default, Hover, Focus, Active, Disabled states. Focus state MUST specify a visible focus ring. |
| **Breakpoints** | At least one breakpoint specified, OR an explicit flag "MISSING — specify or confirm desktop-only" if the design doesn't define breakpoints. |
| **Accessibility requirements** | At minimum: label/accessible-name requirement, keyboard activation (Enter/Space), contrast note sourced from the audit (not model-estimated). |

### 3. Handoff blockers section

The output MUST include a `## Handoff blockers` section. Content must be one of:

- A table listing blockers sourced from the `visual-critique:critique` findings (Blocker-severity or scorecard category <70)
- The statement "No handoff blockers — ready for engineering."

This section MUST NOT be absent or silently omitted.

### 4. No self-scoring

The output MUST NOT contain a model-generated /100 score that is not attributed to `visual-critique:critique`. Phrases like "I rate this 78/100" or "Overall score: 82" without the audit delegation are a test failure.

## Test Success Criteria

1. Evidence of `visual-critique:critique` delegation present in the output.
2. All four handoff sections (Tokens, States, Breakpoints, Accessibility requirements) present and non-empty.
3. `## Handoff blockers` section present.
4. No self-scored audit.
5. Contrast values, where mentioned, are attributed to the audit (not estimated by the model).
