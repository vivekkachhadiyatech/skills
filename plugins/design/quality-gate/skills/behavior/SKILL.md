---
name: behavior
description: "Behavioral verification of a built page via a browser MCP, run at multiple viewport widths. Drives the live URL and asserts (from real evaluation, not inspection): no console errors, nothing stuck at opacity:0 at its own in-view scroll position, scroll-triggered/pinned sections actually change transform, and nothing overlaps text/CTAs — neither a section that fails to release nor a decorative panel/glow painting over the headline. Overlap is confirmed by actual paint (higher-or-equal z, opaque, on-screen), not bounding-box math. Fails loud when no browser MCP is available — never estimates. Complements quality-gate:gate (which covers contrast/a11y/perf)."
---

# Behavior

Verify a built page actually *behaves* — reveals fire, scroll animations move, nothing is stuck hidden, no runtime errors. Contrast/a11y/perf are `quality-gate:gate`'s job; this is the interaction half.

## Step 1 — Require a live URL

Require a running URL (`http://localhost:…` or a live `https://…`). If given a file path or a description, ask for a served URL. Do not inspect source in place of driving the page.

## Step 2 — Pick a browser MCP (fail loud if none)

Use `chrome-devtools` MCP (preferred: `navigate_page`, `evaluate_script`, `list_console_messages`) or `claude-in-chrome`. If NEITHER is available, STOP and report:
`BEHAVIOR: UNVERIFIED — no browser MCP available. Did NOT pass.`
Do not estimate, do not inspect source as a substitute.

## Step 3 — Drive and measure

**Run the full measure at ≥2 viewport widths** (e.g. 1440×900 AND 1920×1080). Overlap and text-wrap bugs are width-dependent — a layout that reads clean at 1440 can collide at 1920. Report each check per width; any width failing = FAIL.

1. Navigate to the URL; wait for load.
2. Record console errors after load.
3. Capture the transform of every scroll-animated container (elements under a ScrollTrigger/pinned/`[class*="track"]`/`[class*="walk"]`) at scroll position 0.
4. Scroll through the page in steps to the bottom, then to ~80% of any pinned horizontal section.
5. Re-capture those transforms; record any console errors that appeared during scroll.
6. **Stuck-hidden — sample IN-VIEW, never at page-bottom.** For each element that reveals on scroll (headings, `.act`/section content, `[class*="reveal"]`), scroll it to the viewport centre, then read its computed opacity. Flag ONLY elements at `opacity:0` (or `visibility:hidden`) while at their OWN in-view position — those are reveals that never fired. An element that is `opacity:0` merely because it has been scrolled far past (a deliberate scrubbed fade-out) is NOT stuck; sampling only at page-bottom false-flags it, so don't.
7. **Overlap — sections AND decorative layers over text (paint-confirmed).** For each major section (hero, each pinned act, CTA, footer) at its settled position, check that nothing paints over its text/CTAs:
   - **section-vs-section:** a pinned/sticky section that fails to release and covers the next one.
   - **decorative-vs-text:** a floating panel / glass card / glow (e.g. a hero's `.os-panel`, `[aria-hidden]`/`inert` decoration) overlapping the headline, sub, or a CTA — the exact "text overlapping the animation" defect.
   Confirm it is REAL paint, not bounding-box math: call `document.elementsFromPoint()` at the text's centre AND edges (centre alone misses edge glyphs) — it returns the elements in paint order, top of stack first. It is a true overlap only if a decorative/other-section element appears BEFORE the text element in that stack (i.e. paints on top) and is on-screen, `opacity>0.05`, and not `visibility:hidden`. An intersecting box that is transparent, lower-z, `visibility:hidden`, or scrolled off-screen is NOT an overlap — do not flag it. Record the overlapping pair + the width it occurred at.

## Step 4 — Verdict (fail-loud, deterministic thresholds)

```
BEHAVIOR: PASS | FAIL | UNVERIFIED
console errors: <n>   (any → FAIL)
elements stuck at opacity:0 IN-VIEW: <n>   (>0 → FAIL — a reveal never fired at its own scroll position)
scroll-animated transform changed: <yes|no>   (a pinned/scrubbed section that does NOT change → FAIL)
overlap (paint-confirmed): <none | pair(s) + width>   (a section-over-section OR a decorative panel/glow over text/CTA at ANY tested width → FAIL)
widths tested: <e.g. 1440, 1920>
```
Report the block per tested width (or note "same at all widths"). Any one failing condition at any width = overall FAIL, with the evidence (the two transforms, the error list, the in-view stuck selectors, the overlapping pair + width). Never soften a FAIL.

## Output contract
Report the verdict block verbatim + the evidence. This is a gate result the caller quotes; do not self-congratulate, do not hide a FAIL.
