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

### scan-reuse-tokens

Verifies that `ui-ux-build` scans the project's design tokens and reuses them — no ad-hoc color or spacing values.

1. Run `/ui-ux-build add a primary button to this project` from the `scan-reuse-tokens/` directory (pass it as context so the scan picks up `theme.css` and `tailwind.config.js`).
2. Check all 7 assertions in `scan-reuse-tokens/EXPECTED.md` (classify → scan found → reuse color/radius/spacing → no new ad-hoc values).

### zero-assumption

Verifies that `ui-ux-build` asks a clarifying question and emits no code/plan when a prompt is ambiguous.

1. Run Prompt A (`"add a button"` in a project with two button variants) and Prompt B (`"build a landing page"` with no stated goal).
2. For each, check all 4 assertions in `zero-assumption/EXPECTED.md`: question asked, no code, no token plan, no layout plan.

### planning-pipeline

Verifies the full v2 pipeline for a `page` deliverable: product/UX brief → IA map → code → scorecard → adversarial gate.

1. Run `/ui-ux-build build a landing page for an enterprise AI observability platform`.
2. Check all 6 assertions in `planning-pipeline/EXPECTED.md` (brief with persona/goal, IA map with ≥4 sections, emitted code, scorecard with /100, adversarial gate evidence).

## Convention

Follows the same manual-eval pattern as the repo's top-level `evals/` directory: fixture in → skill output compared against EXPECTED.md. No test runner required; the check is the diff.
