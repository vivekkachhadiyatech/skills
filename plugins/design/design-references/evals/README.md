# Design-References Evals

Evaluation specs for the `design-references` plugin skills.

## Structure

- `retrieve/` — Eval spec for the `retrieve` skill
- `synthesize/` — Eval spec for the `synthesize` skill
- `ingest/` — Eval spec for the `ingest` skill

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

### Synthesize Eval

**File:** `synthesize/EXPECTED.md`

**What it tests:**
- `synthesize` skill blends ≥2 references into ONE original spec
- Each axis (color, type, layout, motion, surface) is assigned to a parent reference
- ≥2 distinct parent references are represented across all five axes (diversity constraint)
- Every axis has a `transform:` documenting what changed from its parent (anti-copy divergence gate)
- The divergence gate is explicitly stated as `passed` in the provenance manifest
- Provenance manifest includes axis → parent → transform for full traceability
- A vibe line captures the blended character in one sentence
- A NEGATIVE case demonstrates that verbatim-copy attempts are caught and flagged as `divergence_gate: failed`

**Manual Test:**

1. Invoke the `synthesize` skill with three references (Linear, Stripe, PostHog) and the request: `"Create a dashboard design that feels organized and approachable — suitable for a team that wants to understand data without feeling overwhelmed."`
2. Verify output structure:
   - Axes: color, type, layout, motion, surface (all 5 present)
   - Each axis has: value, from (parent), transform
   - Provenance manifest with axis_map, distinct_parents ≥ 2, divergence_gate: passed
   - Vibe line is one sentence
3. Verify the anti-copy gate works:
   - A hypothetical spec where all axes are copied unchanged from one parent should be flagged as `divergence_gate: failed`
   - Minimum transforms (hue ≥15°, timing ≥20%, etc.) must be applied before `passed` is emitted

**Assertion Check:**

```bash
grep -qi 'divergence\|transform\|distinct parent\|axis' evals/synthesize/EXPECTED.md && echo OK
```

This confirms that the eval spec mentions divergence gate, transforms, distinct parents, and axis assignment requirements.

### Ingest Eval

**File:** `ingest/EXPECTED.md`

**What it tests:**
- `ingest` skill renders a reference URL via a browser MCP and extracts palette/fonts/radii + a screenshot path
- Fail-loud path: no browser MCP → `INGEST: UNAVAILABLE — no browser MCP.` + corpus-only fallback, flagged; never guesses the aesthetic from the name/URL
- Inspiration-only: extraction never copies brand/copy/layout; hands off to `synthesize` as ONE parent (≥2 required)

**Manual Test:**

1. Invoke the `ingest` skill with a reference URL: `ingest https://example-ref.com`
2. Verify output structure (browser MCP available):
   - Reference entry with `name`, `sourceUrl`, `palette` (chroma/temperature note), `fonts` (mono/sans note), `radii` (sharp/pill note), `signature`, `screenshotPath`
   - States inspiration-only; hands off to `synthesize` as ONE parent
3. Verify fail-loud path (no browser MCP):
   - `INGEST: UNAVAILABLE — no browser MCP.` emitted
   - Proceeds with corpus-only grounding (≥2 parents via `design-references:retrieve`), flagged

**Assertion Check:**

```bash
grep -qi 'UNAVAILABLE\|corpus-only' evals/ingest/EXPECTED.md && echo OK
```

This confirms that the eval spec covers both the browser-available and fail-loud paths.

## Adding New Evals

1. Create a new subdirectory under `evals/` for the skill (e.g., `evals/new-skill/`)
2. Write an `EXPECTED.md` spec with:
   - Prompt and success criteria
   - Expected output structure (with sample)
   - Assertion checklist
3. Update this README with the new eval details
