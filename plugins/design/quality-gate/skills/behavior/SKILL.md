---
name: behavior
description: "Behavioral verification of a built page via a browser MCP. Drives the live URL and asserts (from real evaluation, not inspection): no console errors, nothing stuck at opacity:0 at its own in-view scroll position, scroll-triggered/pinned sections actually change transform, and no section overlaps another (a pinned section that fails to release). Fails loud when no browser MCP is available — never estimates. Complements quality-gate:gate (which covers contrast/a11y/perf)."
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

1. Navigate to the URL; wait for load.
2. Record console errors after load.
3. Capture the transform of every scroll-animated container (elements under a ScrollTrigger/pinned/`[class*="track"]`/`[class*="walk"]`) at scroll position 0.
4. Scroll through the page in steps to the bottom, then to ~80% of any pinned horizontal section.
5. Re-capture those transforms; record any console errors that appeared during scroll.
6. **Stuck-hidden — sample IN-VIEW, never at page-bottom.** For each element that reveals on scroll (headings, `.act`/section content, `[class*="reveal"]`), scroll it to the viewport centre, then read its computed opacity. Flag ONLY elements at `opacity:0` (or `visibility:hidden`) while at their OWN in-view position — those are reveals that never fired. An element that is `opacity:0` merely because it has been scrolled far past (a deliberate scrubbed fade-out) is NOT stuck; sampling only at page-bottom false-flags it, so don't.
7. **Section overlap.** For each major content section (hero, each pinned act, CTA, footer) scroll it to its settled position and check that no OTHER content section with opacity>0.05 occupies the same viewport region. A pinned/sticky section that fails to release paints over the next section — record the overlapping pair.

## Step 4 — Verdict (fail-loud, deterministic thresholds)

```
BEHAVIOR: PASS | FAIL | UNVERIFIED
console errors: <n>   (any → FAIL)
elements stuck at opacity:0 IN-VIEW: <n>   (>0 → FAIL — a reveal never fired at its own scroll position)
scroll-animated transform changed: <yes|no>   (a pinned/scrubbed section that does NOT change → FAIL)
section overlap: <none | pair(s)>   (any unintended overlap → FAIL — e.g. a pinned section not releasing onto the next)
```
Any one failing condition = overall FAIL, with the evidence (the two transforms, the error list, the in-view stuck selectors, the overlapping pair). Never soften a FAIL.

## Output contract
Report the verdict block verbatim + the evidence. This is a gate result the caller quotes; do not self-congratulate, do not hide a FAIL.
