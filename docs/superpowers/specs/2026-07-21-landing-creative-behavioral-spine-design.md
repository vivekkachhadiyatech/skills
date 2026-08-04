# Landing-Page Creative + Behavioral Spine — Design Spec

**Date:** 2026-07-21 · **Status:** approved (design), pending plan

## Problem

`interactive-landing-page` produces technically-clean but **aesthetically generic** output (regresses to the AI-default `#2563EB` blue + purple gradient + rounded pills) and can ship **broken interactions** (e.g. a pinned horizontal scroll that never translates) that no gate catches. Root cause, proven this session by rebuilding InboxOS the right way:

1. Reference-grounding (`design-references:synthesize`) is **optional** → with no grounding the build model falls back to its training prior (generic blue/purple).
2. A named reference is **never actually ingested** — brief *text* reaches a builder that never renders the site, so its aesthetic can't be blended.
3. `quality-gate` verifies only contrast/a11y/perf — **nothing verifies interaction behavior**, and `visual-critique:critique` (the /100 design judge) is **not forced** in the landing-page output contract.

The deterministic a11y spine is strong (it caught real WCAG contrast bugs). The **creative front-half and behavioral back-half are missing.** This spec adds them.

**Proof of the target behavior:** rebuilding InboxOS with a hand-authored DIRECTION artifact (warm near-black + one restrained mint accent, mono system, sharp corners, editorial) produced a non-generic page; a puppeteer drive confirmed the horizontal scroll now translates (−9.9→−5283px across panels 01→05); a forced critique honestly scored 74/100 and named the path to 95. This spec codifies that recipe.

## Architecture (3 plugins, 1 new deterministic script, rest SKILL/KB + MCP)

Determinism/fail-loud discipline is preserved: the deterministic guard is pure code; the browser-dependent steps (ingest, behavior) are **MCP-driven and fail loud when no browser is available** (mirroring `prototyping-testing:verify` and `visual-critique:critique`) — they never fabricate. The builder still self-attests nothing.

### Gap 1 — Art-direction gate → `interactive-landing-page`
- **New KB** `skills/knowledge/art-direction.md`: the five direction axes and their **non-default token consequences** — chroma (achromatic↔chromatic), type (mono↔sans), geometry (sharp↔round), depth (framed↔floating), temperature (warm↔cool) — plus the anti-default reject-list and a worked DIRECTION example.
- **SKILL step (mandatory, before build):** commit a **DIRECTION** — an explicit POV that takes a definite position on each axis with concrete token consequences (palette, radius, type pairing, signature motif). The skill MUST NOT emit page code until a DIRECTION is committed. A DIRECTION that lands on the default axis values (chromatic-cool-round-floating-sans, i.e. the generic template) must be justified against the brief or rejected.

### Gap 2 — Reference ingestion → `design-references`
- **New skill** `ingest`: given a reference URL, use a browser MCP (chrome-devtools or claude-in-chrome) to render it, extract computed **palette / font-families / border-radii** and a screenshot, and emit a corpus-shaped reference entry. That entry becomes an input to `synthesize`.
- **`synthesize` becomes mandatory** in the landing-page flow (≥2 parents, diverge — never clone). Ingested reference = one parent; corpus entries supply the others.
- **Fail-loud:** if no browser MCP is available, `ingest` says so and the flow degrades to **corpus-only** grounding (still ≥2 parents), explicitly flagged — never invents a reference's aesthetic.

### Gap 3 — Anti-default palette guard → `quality-gate`
- **New deterministic script** `scripts/anti-default.sh` (+ `test-anti-default.sh` + fixtures): scan a CSS or DESIGN.md for (a) colors within a hue-distance threshold of the AI-default cluster (blue `#2563EB`/`#3B82F6`/`#6366F1`, purple `#7C3AED`/`#8B5CF6`) used as primary/accent, and (b) pill radii (`border-radius` ≥ 9999px or 50% on buttons). Emits findings; exit 1 when the default cluster is the primary accent without a divergence note. Pure code (hue-distance math), no browser.
- Invoked by the landing-page skill on emitted tokens; a hit forces a divergence justification or a re-pick.

### Gap 4 — Behavioral verification → `quality-gate`
- **New skill** `behavior`: drive the built page via a browser MCP and assert, from real evaluation (not inspection): **(a)** no console errors after load + a scripted scroll-through; **(b)** no elements stuck at `opacity:0` post-scroll (reduced-motion/reveal safety); **(c)** scroll-triggered / pinned sections actually change `transform` between two scroll depths (catches the dead horizontal-scroll bug). Returns PASS/FAIL + evidence (the measured transforms, the error list).
- **Fail-loud:** if no browser MCP is available, report "not verified (no browser)" — never pass by inspection, never estimate. Mirrors `verify`.

### Gap 5 — Forced critique → `interactive-landing-page`
- **Output contract:** the skill MUST call `visual-critique:critique` in **scored** mode on a screenshot of the built page (screenshot input needs no live browser — `critique` `Read`s the image), meet a **≥90** overall threshold with no category catastrophically low, or **iterate (≤2 rounds)**. Feedback to the builder is **scores + category names only** (rubric isolation — the builder never reads the rubric, same contract the orchestrator enforces).
- **deps:** add `visual-critique` to `interactive-landing-page/plugin.json`.

## Data flow (the upgraded landing-page loop)
```
intake (zero-assumption)
  → [Gap1] commit DIRECTION (art-direction.md axes)          ← blocks build
  → [Gap2] ingest named reference (browser MCP) ─┐
           + retrieve ≥1 corpus parent            ├→ synthesize (mandatory, blend+diverge)
  → stack router (CSS vs Lenis+GSAP)  ────────────┘
  → emit tokens + page (SSR-safe, reduced-motion gate)
  → [Gap3] anti-default.sh on tokens              ← deterministic, must pass/justify
  → [Gap4] quality-gate:behavior (drive page)     ← fail-loud w/o browser
  → quality-gate:gate (contrast/a11y/perf)        ← existing
  → [Gap5] visual-critique:critique --score ≥90   ← ≤2 rounds, scores-only
  → deliver (provenance ≥2 parents, DIRECTION, gate + behavior + critique results quoted)
```

## Interfaces
- `design-references:ingest <url>` → reference entry `{name, palette[], fonts[], radii[], screenshotPath, sourceUrl}` or `UNAVAILABLE(no browser)`.
- `quality-gate/scripts/anti-default.sh <css|design.md>` → findings JSON + exit 0 (clean) / 1 (default cluster is primary accent) / 2 (bad args).
- `quality-gate:behavior <url>` → `{consoleErrors[], stuckHidden:int, scrollTransformChanged:bool, verdict:PASS|FAIL|UNVERIFIED}`.
- `visual-critique:critique <screenshot> --score` → existing 12-cat /100 (unchanged).

## Error handling / fail-loud
- No browser MCP → `ingest` degrades to corpus-only (flagged); `behavior` returns UNVERIFIED; neither fabricates. The skill delivers with an explicit "behavior not verified / reference not ingested (no browser)" banner rather than a false pass.
- `anti-default.sh` bad args → exit 2. It is deterministic and always runnable (no browser).
- Cross-plugin: all calls are `/plugin:skill` or same-plugin `../../scripts/` — no `../../<other-plugin>/` file paths.

## Testing
- `anti-default.sh` → `test-anti-default.sh` self-check + fixtures: a blue-`#2563EB`-primary fixture must exit 1; a mint-`#6EE7B7`-primary fixture must exit 0. Deterministic, no browser (mirrors `test-dmd.sh`, SKIP not needed).
- `ingest` + `behavior` → eval `EXPECTED.md` asserting the happy path AND the **fail-loud-without-browser** path (no fabrication).
- `interactive-landing-page` eval extended: asserts the DIRECTION gate blocks build, synthesize is mandatory (≥2 parents), anti-default is run, behavior is called, and critique is forced with the ≥90/≤2-round contract; a build that skips any of these = eval FAIL.

## Out of scope (YAGNI)
- Bundled puppeteer/node browser driver (MCP-driven is enough; the proof used puppeteer only because chrome-devtools couldn't find a Chrome binary — that's an env fix, not a plugin dep).
- Auto-iterating the build to a critique ≥95 (the loop is ≤2 rounds; hitting 95 is the builder's craft, not this spec's job).
- Video/motion-quality scoring beyond the transform-change behavioral check.

## Build order
1. `quality-gate` anti-default.sh + test + fixtures (deterministic, standalone).
2. `quality-gate` `behavior` skill + eval (browser MCP, fail-loud).
3. `design-references` `ingest` skill + eval; make synthesize the mandatory grounding.
4. `interactive-landing-page` art-direction.md KB + SKILL gate wiring (DIRECTION, mandatory synthesize, anti-default, behavior, forced critique) + deps `visual-critique`.
5. Extend `interactive-landing-page` eval to assert all five gates; docs (REFERENCES, HANDOFF).
