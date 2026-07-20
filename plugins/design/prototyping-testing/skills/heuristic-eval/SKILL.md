---
name: heuristic-eval
description: "Run a Nielsen-10 heuristic evaluation on a UI, prototype, or flow. Assigns 0–4 severity to each finding. Contrast and a11y are ALWAYS delegated to quality-gate:gate — never self-attested."
---

Read `../knowledge/testing-methods.md` § Heuristic evaluation before producing output.

## Step 1 — Clarify scope

Identify:
- What is being evaluated (URL, screenshot, prototype description, or flow).
- What representative task(s) a user would complete.

If the input is a live URL, note it — contrast/a11y will be delegated to `quality-gate:gate` with the URL.

## Step 2 — Walk the interface

Evaluate the interface against each of the 10 Nielsen heuristics. For each finding:
- Identify the heuristic(s) violated (by number and name).
- Assign severity 0–4 per the scale in testing-methods.md.
- Note the exact location (screen name, component, field, or URL path).
- State a concrete recommended fix.

## Step 3 — Delegate contrast and a11y

**Do not estimate contrast ratios. Do not self-attest a11y conformance.**

Call `quality-gate:gate` with the target (file path or URL). Surface its binary verdict
and complete findings table verbatim in the output under a heading:

```
## Contrast & a11y (via quality-gate:gate)
[paste quality-gate:gate output here]
```

If `quality-gate:gate` returns FAIL, the heuristic-eval as a whole is FAIL regardless of
heuristic findings.

## Step 4 — Compile findings table

```
| # | Heuristic | Severity | Location | Finding | Recommended fix |
|---|-----------|----------|----------|---------|-----------------|
```

Sort by severity descending (4 → 0). Omit severity-0 rows unless requested.

## Step 5 — Summary

Produce a one-paragraph summary:
- Total findings by severity (e.g., "2 catastrophic, 1 major, 3 minor").
- The single highest-priority issue and its fix.
- Whether quality-gate:gate passed or failed.
- Recommended next action.

## Out of scope

If asked about A/B test significance or moderated study logistics, respond:
"A/B statistical analysis and moderated usability study logistics are out of scope for
this plugin. See design-research for user research methods."
