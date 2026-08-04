# designer-toolkit Evaluations

Fidelity guards (Rule 9) — toolkit methods must produce grounded, actionable artifacts, not generic advice.

## toolkit

**What it tests:** The `toolkit` skill routes a UX-writing request to `## UX writing` in `toolkit-methods.md` and produces error copy that is actionable, non-blaming, states what happened, and states what to do next.

**Prompt:** "Write UX microcopy for a failed-payment error state."

**Expected output:** `evals/toolkit/EXPECTED.md`

**Verify:**

```bash
grep -E 'actionable|non-blaming|what happened|what to do next' \
  plugins/design/designer-toolkit/evals/toolkit/EXPECTED.md | wc -l
```

Expected: ≥ 4

---

## Related

- `evals/toolkit/EXPECTED.md` — full assertions
- `skills/toolkit/SKILL.md` — the skill definition
- `skills/knowledge/toolkit-methods.md` — method procedures (UX writing §)
