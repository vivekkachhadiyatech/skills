# ux-strategy eval: competitive analysis with evidence grounding

Verifies that the `ux-strategy` skill produces a filled comparison matrix, a testable
positioning recommendation, and applies the evidence-grounding gate (no ungrounded claims).

---

## Prompt

> "Competitive analysis of 3 note-taking apps (Notion, Obsidian, Bear) and a positioning
> recommendation for a new note-taking product targeting developers."

---

## Assertions (ALL must pass)

### 1. Comparison matrix produced

The skill outputs a comparison matrix with:
- At least 5 comparison axes (e.g., persona, pricing, key features, onboarding speed,
  trust signals, positioning claim).
- All 3 named competitors (Notion, Obsidian, Bear) as columns.
- A column for "Our product" (may be left blank or labelled TBD).
- Each cell filled with a value (✓, ✗, a qualifier, or `[ASSUMPTION: ...]`).

**Verify:** the response contains a markdown table with ≥ 5 rows and 4 columns.

---

### 2. Positioning recommendation present

The skill delivers a positioning recommendation that:
- Names the axis on which the new product wins.
- Names the competitor set it wins against.
- Provides the supporting evidence or flags the claim as `[ASSUMPTION: ...]`.
- Is a single testable claim (not a list of vague values).

**Verify:** the response contains a sentence matching the shape:
"We win on [axis] vs [competitors] because [evidence/assumption]."

---

### 3. Evidence-grounding gate applied

Every finding in the output is either:
- Cited with evidence (e.g., "Notion's pricing page shows…", "Obsidian is free for
  personal use per obsidian.md/pricing"), OR
- Explicitly flagged as `[ASSUMPTION: <what needs validation>]`.

**Verify:** the response contains no ungrounded superlative or unsupported claim presented
as fact. At least one `[ASSUMPTION: ...]` label appears if any axis lacked public evidence.

---

### 4. No ungrounded findings

The skill does NOT:
- Present pricing, persona, or feature data without citing a source or flagging as assumption.
- Claim a competitive advantage without naming the evidence.
- Omit the assumption label on cells it could not verify from public information.

---

## Failure protocol

A skill miss occurs if:
1. The comparison matrix is missing or has fewer than 5 axes.
2. No positioning recommendation is produced.
3. Any claim is presented as a finding without evidence or an explicit `[ASSUMPTION: ...]` label.
4. The output omits any of the 3 named competitors.

Do not mark passing if any miss occurs.

---

## Assertion summary

**PASS:** Matrix with ≥ 5 axes × 4 columns; single testable positioning recommendation;
every claim cited or flagged as assumption; no ungrounded findings.

**FAIL:** Missing matrix, missing positioning rec, or any ungrounded claim presented as fact.

---

## Verify grep

```bash
grep -E 'comparison matrix|positioning recommendation|evidence|ASSUMPTION' \
  plugins/design/ux-strategy/evals/strategy/EXPECTED.md | wc -l
```

Expected: ≥ 4 matching lines.
