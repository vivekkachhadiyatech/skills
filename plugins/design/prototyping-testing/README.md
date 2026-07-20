# prototyping-testing

Choose the right prototype fidelity, evaluate usability with Nielsen's 10 heuristics,
and verify live pages with Lighthouse. Contrast and a11y are always delegated to
`quality-gate` — never self-attested.

## Skills

- **prototype** — fidelity ladder (paper → wireframe → hi-fi → coded); produces the
  right-fidelity prototype recommendation and artifact brief.
- **heuristic-eval** — Nielsen-10 heuristic evaluation with 0–4 severity ratings;
  delegates contrast/a11y findings to `quality-gate:gate`.
- **verify** — browser QA via chrome-devtools Lighthouse; reports a11y and perf findings
  deterministically from the audit JSON.

## Knowledge base

- `skills/knowledge/testing-methods.md` — prototyping fidelity ladder, Nielsen-10
  heuristics (re-derived from primary source), 0–4 severity scale, Lighthouse verification
  procedure, and out-of-scope callouts (A/B statistics, moderated-study logistics).

## Evals

- `evals/heuristic-eval/` — prompt triggering a Nielsen-10 eval; EXPECTED asserts
  findings with severity scores and that contrast/a11y is sourced from `quality-gate:gate`.

## Scope

**In scope:** prototyping fidelity decisions, heuristic walkthroughs, browser QA.
**Out of scope:** A/B test statistical analysis, moderated usability study logistics.

## Sourcing

See `NOTICE` for upstream attribution. Heuristics re-derived from Nielsen 1994 primary;
wonjyou/ux-heuristics consulted for structure only (UNLICENSED — no content reproduced).
