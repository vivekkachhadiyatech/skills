# UI-Design Eval Suite

Acceptance tests for the `ui-design` skill: genre classification, multi-reference retrieval and synthesis (≥2 refs from ≥2 sources), blend execution without cloning, and external scoring via `quality-gate:gate` and `visual-critique:critique`.

## Fixtures

### build-blend

A pricing section build for a developer-tools startup.

**Files:**
- `build-blend/EXPECTED.md` — Assertion table and success criteria.

**What it tests:**
- `design-references:retrieve` returns ≥2 references from ≥2 distinct sources
- Output names each reference with the specific axis (palette, type, grid, etc.) it contributes
- Blend is documented with anti-copy transformations for each ref — no cloning
- Genre is classified (product UI vs. marketing vs. split) and ruleset applied
- `quality-gate:gate` is INVOKED on contrast — deterministic sourcing, not model estimate
- `visual-critique:critique` is INVOKED in scored mode — numeric score (/100) returned
- The output does NOT self-grade: no self-assessed contrast, score, or quality claims (regression test)

## How to Run

### Manual Test: Build Pricing Section

```bash
# Invoke the ui-design skill with the test prompt
# (Requires Claude Code with ui-design skill installed)
/ui-design "Build a pricing section for a developer-tools startup. Target stack: React + Tailwind. Tone: calm, technical, approachable."
```

**Expected:**
- React + Tailwind component code
- Synthesis provenance block naming ≥2 refs with axis contributions
- Blend documented with anti-copy transforms
- Genre classified (likely "product UI" or "split" — public pricing is marketing, but interaction is product-like)
- Attestation block showing:
  - `quality-gate:gate` result (pass or fixed findings)
  - `visual-critique:critique` numeric score and findings (verbatim from the tool)
  - NO self-scored contrast or quality claims

### Assertion Checks

Run the composite verification to confirm the eval spec documents the requirements:

```bash
grep -qi 'provenance\|>=2\|two' evals/build-blend/EXPECTED.md && \
grep -qi 'visual-critique\|quality-gate\|self-attest\|self-grade' evals/build-blend/EXPECTED.md && \
echo OK
```

**Expected:** `OK`

This confirms that EXPECTED.md includes:
- Multi-source retrieval and provenance documentation (`provenance`, `>=2`, `two`)
- External scoring and no-self-grade requirements (`visual-critique`, `quality-gate`, `self-attest`, `self-grade`)

## Skip Note

**Currently skipped:** Controller acceptance test (full end-to-end run with `ui-design` skill). This runs separately after eval creation.

To run the full acceptance test once the eval is merged:

```bash
# Controller will invoke /ui-design with the prompt from EXPECTED.md
# and verify: ≥2 sources, blend + anti-copy, genre, external scoring (no self-grade)
```

## Notes

- **design-references:retrieve** skill required; must return ≥2 refs from distinct sources.
- **quality-gate:gate** skill required; provides deterministic contrast checking (sourced, not model-estimated).
- **visual-critique:critique** skill required; provides numeric scoring and findings in scored mode.
- **Chrome-in-Chrome MCP** may be needed if design-references:retrieve fetches live references.
- If any required skill is unavailable, the ui-design build MUST FAIL loudly (fail-loud per Rule 12), not degrade gracefully.
