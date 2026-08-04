---
name: behavior
description: "Behavioral verification of a built page via a browser MCP, run at multiple viewport widths. Drives the live URL and asserts (from real evaluation, not inspection): no console errors, nothing stuck at opacity:0 at its own in-view scroll position, scroll-triggered/pinned sections actually change transform, nothing overlaps text/CTAs — neither a section that fails to release nor a decorative panel/glow painting over the headline — and no bordered region renders empty (placeholder with no content) or has its content clipped at a section seam. Overlap is confirmed by actual paint (higher-or-equal z, opaque, on-screen), not bounding-box math. Fails loud when no browser MCP is available — never estimates. Complements quality-gate:gate (which covers contrast/a11y/perf)."
---

# Behavior

Verify a built page actually *behaves* — reveals fire, scroll animations move, nothing is stuck hidden, no runtime errors. Contrast/a11y/perf are `quality-gate:gate`'s job; this is the interaction half.

## Step 1 — Require a live URL

Require a running URL (`http://localhost:…` or a live `https://…`). If given a file path or a description, ask for a served URL. Do not inspect source in place of driving the page.

## Step 2 — Pick a browser MCP (fail loud if none)

Use `chrome-devtools` MCP (preferred: `navigate_page`, `evaluate_script`, `list_console_messages`) or `claude-in-chrome`. If NEITHER is available, STOP and report:
`BEHAVIOR: UNVERIFIED — no browser MCP available. Did NOT pass.`
Do not estimate, do not inspect source as a substitute.

**Headless-driver fallback (no MCP but Node available):** a headless Playwright/puppeteer driver is an acceptable substitute when it runs the SAME assertions (console errors, in-view opacity, transform change, paint-order overlap, empty/clipped containers) at ≥2 widths. `anomalyco/browser-control` (MIT) is a maintained option that drives Playwright and exposes page-snapshot/QA primitives — reference or vendor it (MIT, OK for an open-source repo) instead of hand-rolling a one-off harness. A headless driver counts as PASS-capable only if it evaluates the live page; a static/source read never does.

## Step 3 — Drive and measure

Also read `../knowledge/visual-qa.md` — the visual+motion half of QA and the **pre-review gate**: a build is not "ready for review" until this passes OR is explicitly flagged UNVERIFIED with the reason. Beyond the behavioral assertions below, that file governs three things this step MUST honor:
- **Motion is not eyeballed from a still.** A backgrounded/automation tab has `visibilityState:hidden` → Chrome pauses `requestAnimationFrame` → animations/scroll/3D-camera DON'T advance, so a screenshot freezes mid-flight and lies. Capture each animated beat via a deterministic state hook (`?p=`, `?beat=`, `window.__qa.setProgress`) so it renders as a still regardless of rAF throttle; never claim motion works from a frozen frame.
- **FPS is measured, not judged.** Run a real performance trace (chrome-devtools `performance_start_trace`→scroll→`performance_stop_trace`); flag sustained < 50fps as jank. No trace → FPS is UNVERIFIED.
- **≥3 widths** (mobile 390 · tablet 768 · desktop 1440) — confirm reflow + that any mobile/low-power fallback fires.

**Run the full measure at ≥2 viewport widths minimum** (e.g. 1440×900 AND 1920×1080; prefer the 3-width set above). Overlap and text-wrap bugs are width-dependent — a layout that reads clean at 1440 can collide at 1920. Report each check per width; any width failing = FAIL.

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
8. **Empty / placeholder containers.** For each visible bordered or backgrounded container (cards, framed panels, hero side regions — elements with a `border`, non-transparent `background`, or `box-shadow` and a rendered box ≥ ~80×80px), assert it actually contains content: non-whitespace text, OR a descendant `<svg>`/`<img>`/`<canvas>`/`<video>` with a painted box > 0. Flag any that render as border/grid/background ONLY with no content child — an unfilled placeholder (e.g. a hero artifact region that never got its drawing). A container whose only children are decorative pseudo-elements/grid lines counts as empty.
9. **Clipped at a section seam.** For each section boundary, flag any element whose content box is cut by an ancestor's clip: the element's `getBoundingClientRect()` extends past an ancestor section's box while that ancestor (or a wrapper) has `overflow:hidden`/`clip`, so text or an artifact is visibly sliced at the seam. A deliberately masked full-bleed background is not this — flag only when *content* (text, an artifact, a bordered card) is severed.

## Step 4 — Verdict (fail-loud, deterministic thresholds)

```
BEHAVIOR: PASS | FAIL | UNVERIFIED
console errors: <n>   (any → FAIL)
elements stuck at opacity:0 IN-VIEW: <n>   (>0 → FAIL — a reveal never fired at its own scroll position)
scroll-animated transform changed: <yes|no>   (a pinned/scrubbed section that does NOT change → FAIL)
overlap (paint-confirmed): <none | pair(s) + width>   (a section-over-section OR a decorative panel/glow over text/CTA at ANY tested width → FAIL)
empty/placeholder containers: <n + selectors>   (>0 → FAIL — a bordered/backgrounded region with no content child)
content clipped at section seam: <none | selectors + width>   (>0 → FAIL — text/artifact/card severed by an ancestor clip)
widths tested: <e.g. 1440, 1920>
```
Report the block per tested width (or note "same at all widths"). Any one failing condition at any width = overall FAIL, with the evidence (the two transforms, the error list, the in-view stuck selectors, the overlapping pair + width). Never soften a FAIL.

## Output contract
Report the verdict block verbatim + the evidence. This is a gate result the caller quotes; do not self-congratulate, do not hide a FAIL.
