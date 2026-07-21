---
name: behavior
description: "Behavioral verification of a built page via a browser MCP. Drives the live URL and asserts (from real evaluation, not inspection): no console errors, nothing stuck at opacity:0 after scroll, and scroll-triggered/pinned sections actually change transform. Fails loud when no browser MCP is available — never estimates. Complements quality-gate:gate (which covers contrast/a11y/perf)."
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
6. Count elements still at computed `opacity:0` after the scroll-through (reveal/reduced-motion safety).

## Step 4 — Verdict (fail-loud, deterministic thresholds)

```
BEHAVIOR: PASS | FAIL | UNVERIFIED
console errors: <n>   (any → FAIL)
elements stuck at opacity:0: <n>   (>0 → FAIL — a reveal never fired)
scroll-animated transform changed: <yes|no>   (a pinned/scrubbed section that does NOT change → FAIL)
```
Any one failing condition = overall FAIL, with the evidence (the two transforms, the error list, the stuck selectors). Never soften a FAIL.

## Output contract
Report the verdict block verbatim + the evidence. This is a gate result the caller quotes; do not self-congratulate, do not hide a FAIL.
