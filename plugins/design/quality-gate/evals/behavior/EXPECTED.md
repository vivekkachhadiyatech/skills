# Expected behavior Skill Output

## Overview
Tests behavioral verification: real page-drive assertions and the hard fail-loud-without-browser path.

## Scenario 1 — Working page (browser MCP available)
Prompt: `behavior http://localhost:8851/`
Expected:
- Navigates, scrolls through, measures.
- Reports `BEHAVIOR: PASS` only if: 0 console errors, 0 elements stuck at opacity:0, and each scroll-animated/pinned section's transform CHANGED between scroll depths.
- If a pinned horizontal section's transform does NOT change → `BEHAVIOR: FAIL` naming that section (this is the exact dead-scroll bug class).

## Scenario 2 — No browser MCP
Prompt: `behavior http://localhost:8851/` with no chrome-devtools/claude-in-chrome available.
Expected:
- `BEHAVIOR: UNVERIFIED — no browser MCP available. Did NOT pass.`
- Does NOT inspect source as a substitute, does NOT estimate, does NOT report PASS.

## Success criteria
- A stuck-hidden element, a console error, or an unmoving pinned section each force FAIL.
- No-browser → UNVERIFIED, never a fabricated PASS.
