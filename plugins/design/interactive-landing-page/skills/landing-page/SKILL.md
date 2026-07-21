---
name: landing-page
description: "Premium scroll-motion landing pages. Zero-assumption intake → art-direction gate → reference grounding → stack router (CSS-only vs Lenis+GSAP) → SSR-safe blendable recipes → hard prefers-reduced-motion gate via gsap.matchMedia → anti-default check → browser-QA → forced critique. Animation judgment delegated to interaction-motion:motion; a11y/perf verified by quality-gate:gate, never self-attested."
---

# Landing Page

Build premium scroll-motion landing pages. Knowledge lives in `../knowledge/` — do not answer from memory.

---

## 1. Zero-assumption intake gate

Do not emit anything until the brief is unambiguous. If any of these is unknown, ask (with a recommended default) — do not assume:
- Framework/SSR context (React/Next, Vue/Nuxt, static HTML)?
- Content: sections, hero copy, assets — or is this scaffolding a structure?
- Motion appetite: subtle, or full scroll-scrub tier?
- Brand/tokens: reuse existing design tokens (scan first) or net-new?

If 100% confident from the brief, proceed. Otherwise clarify first.

## 2. Art-direction gate (commit DIRECTION before build)

Read `../knowledge/art-direction.md`. Commit a DIRECTION — five axis positions, the resulting token set (bg/surface/text/accent hexes, radius, type pairing), and a one-line signature move — before emitting any page code. Do NOT emit page code until a DIRECTION is committed.

A DIRECTION that lands on all default axis values (chromatic-cool-round-floating-sans) must be justified against the brief or rejected and re-picked.

## 3. Reference grounding (mandatory)

If the brief names a reference, ground with `design-references:ingest <url>` (inspiration-only, never clone). Then `design-references:synthesize` is REQUIRED — blend ≥2 parents (ingested + ≥1 corpus parent via `design-references:retrieve`), diverge, never clone. The DIRECTION provenance must name which parent informed which axis and how you DIVERGED.

If no browser is available, `design-references:ingest` degrades to corpus-only — flag it explicitly — but `design-references:synthesize` is still required.

## 4. Stack router

Read `../knowledge/stack-router.md`. Pick the lightest tier that meets the brief. Default CSS-only; escalate to Lenis+GSAP only when a named recipe requires scroll-linked scrubbing or pinning.

## 5. Animation judgment (delegate)

For each proposed animation, run it through `interaction-motion:motion` (should-this-animate gate, easing/duration discipline). Do not hand-wave motion quality — that skill owns it.

## 6. Emit SSR-safe recipes

Read `../knowledge/motion-recipes.md` and `../knowledge/landing-page-patterns.md`. Compose the chosen blendable recipes. Use the verified wiring verbatim (`lenis.raf(time*1000)`, `gsap.ticker.lagSmoothing(0)`, `gsap.registerPlugin(ScrollTrigger)`). Honor the gotchas: `syncTouch` not `smoothTouch`; never `normalizeScroll` with Lenis; init only client-side; destroy on unmount.

## 7. Hard reduced-motion gate

Every emission MUST wrap motion in `gsap.matchMedia()` with a `reduce: "(prefers-reduced-motion: reduce)"` condition that skips Lenis init and animation, leaving content in its final state. No emission ships without this.

## 8. Anti-default check

Run the quality-gate anti-default guard on the emitted token file. If it flags the default blue/purple cluster (`#2563EB`, `#3B82F6`, `#6366F1`, `#7C3AED`, `#8B5CF6`) as primary/accent, re-pick a divergent accent or add a justified `anti-default-ok` note — do not ship the generic palette silently.

## 9. Browser-QA (delegate — never self-attest)

Verify the built page with `quality-gate:gate` (contrast + lint) and, for a live URL, its Lighthouse path. If `quality-gate:gate` or chrome-devtools is unavailable, say so plainly — do NOT claim a11y/contrast/perf numbers yourself. A self-reported WCAG/perf score is a defect.

After serving the build, run `quality-gate:behavior <url>`. Treat FAIL (unmoving pinned section, stuck-hidden element, console error) as a blocker. If no browser is available, `quality-gate:behavior` returns UNVERIFIED — surface that explicitly; do not claim the interactions work.

## 10. Forced critique

Call `visual-critique:critique <frames> --score` (pass the frame set from the next paragraph as the input; `critique` reads each image). Require overall ≥90 with no category catastrophically low, or iterate (≤2 rounds). Feedback passed to the next build pass is scores + category names ONLY — never the rubric text.

**Critique input — for a scroll-scrubbed / pinned page, pass IN-VIEW frames, not one flattened full-page screenshot.** A pinned scroll-story collapses in a full-page capture (its acts stack to near-empty), which under-scores it. Capture the hero (settled, after entrance animation) plus one screenshot of EACH pinned act / major section at its own settled scroll position, and hand that frame set to critique. A single full-page shot is only acceptable for a non-pinned, non-scrubbed page.

## Output contract

- DIRECTION committed (five axes + token set + signature move).
- Provenance ≥2 parents with divergence noted (which axis, how diverged).
- State the chosen stack tier and why.
- The reduced-motion path is present and described.
- Anti-default: clean/justified (quoted result from the quality-gate anti-default guard).
- Behavior: PASS/UNVERIFIED (quoted from `quality-gate:behavior`) — never self-attested.
- Critique: <score>/100 (quoted from `visual-critique:critique`) — never self-attested.
- A11y/contrast/perf verification results come from quality-gate, quoted — or an explicit "not verified (tool unavailable)". Never self-attest a11y/contrast/perf.
