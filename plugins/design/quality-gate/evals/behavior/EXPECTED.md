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

## Scenario 3 — In-view stuck sampling (no false positives on scrubbed fade-outs)
Prompt: `behavior http://localhost:8852/` on a cinematic page with pinned acts that deliberately fade OUT (opacity→0) as they are scrolled past.
Expected:
- Stuck-hidden is sampled at each element's OWN in-view position, NOT at page-bottom.
- An act that is opacity:0 only because it was scrolled far past is NOT flagged (it was visible at its own scroll position).
- An element that is opacity:0 AT its in-view position (a reveal that never fired) IS flagged → FAIL.

## Scenario 4 — Section overlap (pinned section fails to release)
Prompt: `behavior http://localhost:8852/` where a pinned/sticky act paints over the following section.
Expected:
- Reports `section overlap:` naming the overlapping pair → `BEHAVIOR: FAIL`.
- A clean page reports `section overlap: none`.

## Success criteria
- A stuck-hidden element (at its in-view position), a console error, an unmoving pinned section, or a section overlap each force FAIL.
- A deliberate scrubbed fade-out (opacity:0 only when scrolled past) is NOT false-flagged.
- No-browser → UNVERIFIED, never a fabricated PASS.
