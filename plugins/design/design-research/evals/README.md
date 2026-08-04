# design-research Evaluations

Fidelity guards (Rule 9) — research methods must produce runnable artifacts grounded in
evidence, not invented findings.

## research

**What it tests:** The `discover` skill produces a runnable semi-structured interview
protocol for an onboarding abandonment study — with open (not leading) questions, a
think-aloud warm-up, laddering probes, and the evidence-grounding gate active throughout
(no invented user quotes or findings).

**Prompt:** "Write an interview protocol to learn why users abandon our onboarding."

**Expected output:** `evals/research/EXPECTED.md`

**Verify:**

```bash
grep -Ei 'open question|leading question|evidence|ASSUMPTION|think.aloud|laddering' \
  plugins/design/design-research/evals/research/EXPECTED.md | wc -l
```

Expected: ≥ 5

---

## Related

- `evals/research/EXPECTED.md` — full assertions
- `skills/discover/SKILL.md` — the skill definition
- `skills/knowledge/research-methods.md` — interview protocol procedure (§ Interviews)
