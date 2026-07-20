# ux-strategy Evaluations

Fidelity guards (Rule 9) — methods must produce grounded artifacts, not unverified opinions.

## strategy

**What it tests:** The `ux-strategy` skill runs a competitive analysis for 3 note-taking
apps, produces a filled comparison matrix (≥ 5 axes × 4 columns), delivers a single
testable positioning recommendation, and applies the evidence-grounding gate (every claim
cited or flagged as `[ASSUMPTION: ...]`).

**Prompt:** "Competitive analysis of 3 note-taking apps (Notion, Obsidian, Bear) and a
positioning recommendation for a new note-taking product targeting developers."

**Expected output:** `evals/strategy/EXPECTED.md`

**Verify:**

```bash
grep -E 'comparison matrix|positioning recommendation|evidence|ASSUMPTION' \
  plugins/design/ux-strategy/evals/strategy/EXPECTED.md | wc -l
```

Expected: ≥ 4

---

## Related

- `evals/strategy/EXPECTED.md` — full assertions
- `skills/ux-strategy/SKILL.md` — the skill definition
- `skills/knowledge/strategy-methods.md` — method procedures (competitive analysis §)
