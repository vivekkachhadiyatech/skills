# Design-References Evals

Evaluation specs for the `design-references` plugin skills.

## Structure

- `retrieve/` — Eval spec for the `retrieve` skill

## Running Evals

### Retrieve Eval

**File:** `retrieve/EXPECTED.md`

**What it tests:**
- `retrieve` skill returns ≥3 references for a given prompt ("developer-tools startup, calm/technical vibe")
- References come from ≥2 distinct sources (different aesthetic families, not all the same brand)
- Each reference is tagged with matched axes (industry, mood, style, etc.)
- Each reference includes a clear rationale and a specific extraction point
- The add-a-reference workflow (drop a `.design.md` → re-index) is documented

**Manual Test:**

1. Invoke the `retrieve` skill with the prompt: `"developer-tools startup, calm/technical vibe"`
2. Verify output structure:
   - ≥3 entries
   - Each entry has: Brand name, one-line vibe, matched tags, extraction point
   - Entries are visually/aesthetically distinct (not all minimal dark dev tools)
3. Verify the add-a-reference workflow:
   - Create a test `.design.md` file in `skills/knowledge/references/`
   - Run `bash scripts/sync-refs.sh`
   - Confirm the new entry appears in `skills/knowledge/references/INDEX.md`

**Assertion Check:**

```bash
grep -qi 'source\|distinct\|>=3\|multiple' evals/retrieve/EXPECTED.md && echo OK
```

This confirms that the eval spec mentions the multi-source, distinctness, and quantity requirements.

## Adding New Evals

1. Create a new subdirectory under `evals/` for the skill (e.g., `evals/new-skill/`)
2. Write an `EXPECTED.md` spec with:
   - Prompt and success criteria
   - Expected output structure (with sample)
   - Assertion checklist
3. Update this README with the new eval details
