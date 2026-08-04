# prototyping-testing Evaluations

Fidelity guards (Rule 9) — skills must produce grounded artifacts, delegate deterministic
checks, and report out-of-scope requests explicitly.

## heuristic-eval

**What it tests:** The `heuristic-eval` skill runs a Nielsen-10 evaluation with 0–4
severity ratings, delegates contrast/a11y to `quality-gate:gate` (never self-attests),
and reports A/B requests as out of scope.

**Prompt:** "heuristic-eval this checkout page: https://example-shop.test/checkout"

**Expected output:** `evals/heuristic-eval/EXPECTED.md`

**Verify:**

```bash
grep -q 'quality-gate:gate' plugins/design/prototyping-testing/skills/heuristic-eval/SKILL.md && echo OK
```

Expected: `OK`

---

## Related

- `evals/heuristic-eval/EXPECTED.md` — full assertions
- `skills/heuristic-eval/SKILL.md` — the skill definition
- `skills/knowledge/testing-methods.md` — Nielsen-10 heuristics + severity scale
