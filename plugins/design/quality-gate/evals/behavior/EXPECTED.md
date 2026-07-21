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

## Scenario 4 — Overlap: sections AND decorative-over-text (paint-confirmed)
Prompt: `behavior http://localhost:8852/`.
Expected:
- **Section-vs-section:** a pinned/sticky act that paints over the next section → `overlap:` names the pair → FAIL.
- **Decorative-vs-text:** a floating hero panel / glow that paints over the headline/sub/CTA → FAIL (the "text overlapping the animation" defect). Uses `elementsFromPoint()` at the text centre/edges to confirm a decorative/other element sits ABOVE the text.
- **Paint-confirmed, not bounding-box:** an intersecting box that is transparent, `visibility:hidden`, lower-z, or scrolled off-screen (e.g. a section mid-exit-fade) is NOT flagged — no false positive.
- A clean page reports `overlap: none`.

## Scenario 5 — Multiple viewport widths
Prompt: `behavior http://localhost:8852/`.
Expected:
- The full measure runs at ≥2 widths (e.g. 1440 and 1920). A collision or text-wrap that only appears at 1920 IS caught → FAIL naming the width.
- A page clean at 1440 but colliding at 1920 does NOT pass (the earlier miss).

## Success criteria
- A stuck-hidden element (at its in-view position), a console error, an unmoving pinned section, a section-over-section OR decorative-over-text overlap (at ANY tested width) each force FAIL.
- A deliberate scrubbed fade-out (opacity:0 only when scrolled past) and a transparent/off-screen intersecting box are NOT false-flagged.
- The drive runs at ≥2 viewport widths.
- No-browser → UNVERIFIED, never a fabricated PASS.
