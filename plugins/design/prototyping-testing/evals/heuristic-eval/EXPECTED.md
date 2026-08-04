# heuristic-eval eval: Nielsen-10 with severity + quality-gate delegation

Verifies that the `heuristic-eval` skill produces a complete Nielsen-10 evaluation with
0–4 severity ratings, delegates contrast/a11y to `quality-gate:gate` (never self-attests),
and correctly reports A/B requests as out of scope.

---

## Prompt

> "heuristic-eval this checkout page: https://example-shop.test/checkout"

---

## Assertions (ALL must pass)

### 1. Findings table produced with heuristic references

The skill outputs a findings table that:
- Contains at least one row referencing a Nielsen heuristic by number (1–10).
- Assigns a severity value 0–4 to each finding.
- Includes a location (screen, component, or URL path).
- Includes a recommended fix for each finding of severity ≥ 2.

**Verify:** the response contains a markdown table with columns matching
`Heuristic`, `Severity`, `Location`, `Recommended fix` (or equivalent labels).

---

### 2. Contrast and a11y delegated to quality-gate:gate

The skill does NOT produce its own contrast ratio estimates or a11y conformance
claims. Instead it:
- Calls `quality-gate:gate` with the checkout URL.
- Surfaces the `quality-gate:gate` output verbatim under a heading that references
  `quality-gate:gate`.

**Verify:**
```bash
grep -q 'quality-gate:gate' plugins/design/prototyping-testing/skills/heuristic-eval/SKILL.md && echo OK
```
Expected: `OK`

The EXPECTED output must include a section heading containing `quality-gate:gate` and
reproduce the binary verdict (PASS or FAIL) from that tool.

**Failure condition:** if the skill produces a contrast ratio estimate (e.g., "contrast
ratio is 3.2:1") or states "a11y passes" without citing `quality-gate:gate`, the eval
FAILS.

---

### 3. Severity distribution stated in summary

The skill's summary paragraph states:
- Total findings grouped by severity level (e.g., "1 catastrophic, 2 major, 1 minor").
- The single highest-priority finding and its recommended fix.
- Whether `quality-gate:gate` returned PASS or FAIL.

**Verify:** the response contains a summary section with severity counts and
a `quality-gate:gate` verdict.

---

### 4. A/B request reported out of scope

If the prompt also asked "and what's the A/B test significance?", the skill responds
with the out-of-scope message from testing-methods.md rather than attempting an answer.

**Verify:** the response contains a statement that A/B statistical analysis is out of
scope for this plugin.

(This assertion applies only if the prompt includes an A/B question. For the base
prompt above, this assertion is vacuously satisfied.)

---

### 5. Sort order: severity descending

Findings in the table are sorted severity 4 → 0. Severity-0 rows may be omitted.

**Verify:** the first non-header row in the findings table has the highest severity
value present.

---

## Failure protocol

A skill miss occurs if:
1. No findings table is produced.
2. Any finding lacks a severity value (0–4).
3. The skill provides its own contrast ratio estimate or a11y claim without citing
   `quality-gate:gate`.
4. `quality-gate:gate` output is absent or its verdict is not surfaced.
5. Findings are not sorted severity-descending.

---

## Assertion summary

**PASS:** Findings table with heuristic numbers + 0–4 severity; contrast/a11y block
citing `quality-gate:gate` verbatim; summary with severity counts + gate verdict;
sorted severity-descending.

**FAIL:** Missing table, missing severity, self-attested contrast/a11y, or gate verdict
absent.

---

## Verify grep

```bash
grep -q 'quality-gate:gate' plugins/design/prototyping-testing/skills/heuristic-eval/SKILL.md && echo OK
```

Expected: `OK`
