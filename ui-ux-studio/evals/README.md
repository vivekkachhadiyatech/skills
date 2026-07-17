# ui-ux-studio evals

These are **manual / agent-run behavioral checks** — not automated unit tests. They verify that each skill produces the right output for a known input (Rule 9: tests verify intent).

## How to run

### review-bad-ui

1. Invoke the `ui-ux-review` skill against `review-bad-ui/index.html`.
2. Compare the skill's findings table to `review-bad-ui/EXPECTED.md`.
3. Every bullet in EXPECTED.md must appear in the output at or above the stated minimum severity.
4. A missed finding is a skill bug — fix the rubric / skill, then re-run (Rule 12: fail loud).

### build-vibe

1. Invoke the `ui-ux-build` skill with the prompt in `build-vibe/EXPECTED.md`.
2. Check each assertion in EXPECTED.md against the skill's output.
3. All four assertions must pass; any miss is a skill bug.

## Convention

Follows the same manual-eval pattern as the repo's top-level `evals/` directory: fixture in → skill output compared against EXPECTED.md. No test runner required; the check is the diff.
