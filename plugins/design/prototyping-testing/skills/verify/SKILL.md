---
name: verify
description: "Browser QA for a live URL via chrome-devtools Lighthouse. Reports a11y (≥90) and performance (≥70) scores deterministically from audit JSON. Never estimates — if chrome-devtools MCP is unavailable, fails loud."
---

Read `../knowledge/testing-methods.md` § Verification before producing output.

## Step 1 — Validate input

Require a live URL. If not provided, ask: "Please provide the live URL to audit."

Do not accept file paths, localhost without a running server, or prototype descriptions —
those are not verifiable by Lighthouse.

## Step 2 — Run Lighthouse

Call chrome-devtools MCP `lighthouse_audit` with:
- `url`: the provided URL
- `categories`: `["accessibility", "performance"]`

If the tool is unavailable, FAIL LOUD immediately:
"chrome-devtools MCP is unavailable — cannot run Lighthouse. Verify did NOT pass."
Do not estimate scores. Do not proceed.

## Step 3 — Parse results

From the audit JSON:

1. Extract `categories.accessibility.score` × 100 → a11y score.
2. Extract `categories.performance.score` × 100 → perf score.
3. Collect all failing audits: entries in `audits` where `score < 1` and
   `scoreDisplayMode` is not `"informative"` or `"manual"`.

## Step 4 — Report

**Verdict header** (always first):

```
VERIFY: PASS  (or FAIL)
A11y: [score]/100  |  Perf: [score]/100
```

**Failing audits table** (only if any fail):

```
| Audit ID | Description | Score | Impact |
|----------|-------------|-------|--------|
```

**Pass case:**
```
VERIFY: PASS
A11y: 94/100  |  Perf: 82/100
No failing audits above threshold.
```

**Fail case:**
```
VERIFY: FAIL

A11y: 74/100  |  Perf: 61/100

| Audit ID           | Description                          | Score | Impact |
|--------------------|--------------------------------------|-------|--------|
| color-contrast     | Background and foreground colors ... | 0.0   | serious |
| image-alt          | Image elements have [alt] attributes | 0.0   | critical |
```

## Thresholds

| Category | Pass | Fail |
|----------|------|------|
| Accessibility | ≥ 90 | < 90 |
| Performance | ≥ 70 | < 70 |

One category failing = overall FAIL. No partial credit.
