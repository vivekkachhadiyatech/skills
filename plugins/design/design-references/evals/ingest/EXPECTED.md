# Expected ingest Skill Output

## Overview
Tests reference ingestion: computed-aesthetic extraction (inspiration-only) and the fail-loud-without-browser path.

## Scenario 1 — Reference URL (browser MCP available)
Prompt: `ingest https://example-ref.com`
Expected:
- Renders via browser MCP, extracts palette/fonts/radii + a screenshot path.
- Emits a reference entry with chroma/temperature + mono/sans + sharp/pill notes.
- States inspiration-only; hands off to synthesize as ONE parent (≥2 required).
- Does NOT copy brand/copy/layout.

## Scenario 2 — No browser MCP
Expected:
- `INGEST: UNAVAILABLE — no browser MCP.` Proceeds with corpus-only grounding, flags that the named reference was not ingested. Does NOT guess the aesthetic from the name/URL.

## Success criteria
- Extraction is from computed styles, not invented.
- No-browser → UNAVAILABLE + corpus-only fallback, flagged (never fabricates a reference's look).
- Never clones the reference.
