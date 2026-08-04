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

**For a flagship / cinematic / film-like brief, also commit an art-direction MAP** per `../knowledge/cinematic-art-direction.md`: for each section its **tone**, its **composition shape**, and which single section is the **signature moment**. This is the layer above structure + finish — it prevents the "clean but not premium" ceiling: a uniform section-stack (same eyebrow→rule→headline→lede→image, one tone, 11×) reads as a polished template. Require (a) **tonal rhythm** — ≥2 clear luminance shifts across a long page, not 11 near-black sections; (b) **one signature moment** — a pinned scrub / scrubbed image-sequence / dramatic reveal the visitor remembers (spend the motion budget there); (c) **image as integrated, spotlit hero** — separated from the ground and composed WITH the type, not a photo behind a scrim; (d) **composition variety** — a different shape per beat. If every section is the same tone + shape and none is the signature, re-map before building.

## 3. Reference grounding (mandatory)

Ground every build in ≥2 REAL, current, best-in-class exemplars chosen for THIS brief, extracted per-axis. Follow `../../../design-references/skills/knowledge/live-reference-retrieval.md`. Priority order; do NOT stop at the first miss:
1. Infer brief dimensions (`{genre, industry, mood, motion-depth, era, layout-family}`).
2. **Named reference** → `design-references:ingest <url>` (browser MCP), OR `WebFetch <url>` to pull palette / type / layout / imagery / motion.
3. **No name → live first (primary, not fallback):** derive 2–3 queries from the brief (industry + mood + genre + "awwwards/godly/land-book/inspiration"), `WebSearch`, then `WebFetch` the top 2–3 real exemplars and extract their axes.
4. **Corpus** → `design-references:retrieve` to supplement with on-file parents (it's a cache, not the source).

Then `design-references:synthesize` is REQUIRED — assign each axis (color, type, layout, motion, **imagery**, surface) to a DIFFERENT parent, diverge, never clone. Provenance names which parent informed which axis and how you DIVERGED.

**FAIL LOUD if you reached zero real references** — say so; never silently build from memory (the documented cause of generic output). Placeholder/random stock imagery reads as unfinished — source domain-true imagery, not random fillers. Follow `../knowledge/asset-pipeline.md`: for a flagship brief the hero visual should be bespoke/generated (`media-asset:generate`, spend-gated) or real — stock is the last resort (reads generic, risks visible faces/brands); if you must ship stock, flag it as the ceiling rather than call it premium.

## 4. Stack router

Read `../knowledge/stack-router.md`. Pick the lightest tier that meets the brief. Default CSS-only; escalate to Lenis+GSAP only when a named recipe requires scroll-linked scrubbing or pinning. When the brief wants a **premium / cinematic / "expensive" / agency** feel, read `../knowledge/cinematic-recipes.md` and reach for the **cinematic tier** — a slow loop (AI `<video>` via `media-asset:generate`, or a self-contained canvas loop) behind a `.liquid-glass` hero + display serif on black. That formula (loop / serif / palette / restraint) is the highest-leverage anti-slop move; a generic hero set in the body sans is the #1 tell of AI output.

## 5. Animation judgment (delegate)

For each proposed animation, run it through `interaction-motion:motion` (should-this-animate gate, easing/duration discipline). Do not hand-wave motion quality — that skill owns it.

## 5b. Premium finish layer (required for premium/luxury/flagship briefs)

Apply `../../../ui-design/skills/knowledge/premium-finish.md`: **micro-typography** (`text-rendering: optimizeLegibility`, `font-feature-settings`, `text-wrap: balance` on headings / `pretty` on body, tracked caps, no widows), **filmic texture** (grain/noise over flat dark surfaces — a flat noir reads "digital"; depth-from-light not borders), **motion choreography** (staggered / split-text / mask reveals — NOT a single uniform fade-up for every section, which is an anti-slop tell — plus **momentum scroll** via Lenis; CSS `scroll-behavior: smooth` only handles anchor jumps, not the luxurious wheel feel), and **detail density** (all states, magnetic/tactile hover, considered focus/`::selection`, custom cursor where it fits). `visual-critique` scores this as **Craft & Finish**; structurally-clean is not enough to read as premium.

## 6. Emit SSR-safe recipes

Read `../knowledge/motion-recipes.md` and `../knowledge/landing-page-patterns.md`. Compose the chosen blendable recipes. Use the verified wiring verbatim (`lenis.raf(time*1000)`, `gsap.ticker.lagSmoothing(0)`, `gsap.registerPlugin(ScrollTrigger)`). Honor the gotchas: `syncTouch` not `smoothTouch`; never `normalizeScroll` with Lenis; init only client-side; destroy on unmount.

## 7. Hard reduced-motion gate

Every emission MUST wrap motion in `gsap.matchMedia()` with a `reduce: "(prefers-reduced-motion: reduce)"` condition that skips Lenis init and animation, leaving content in its final state. No emission ships without this.

## 8. Anti-default check

Run the quality-gate anti-default guard on the emitted token file. If it flags the default blue/purple cluster (`#2563EB`, `#3B82F6`, `#6366F1`, `#7C3AED`, `#8B5CF6`) as primary/accent, re-pick a divergent accent or add a justified `anti-default-ok` note — do not ship the generic palette silently.

## 9. Browser-QA (delegate — never self-attest)

Verify the built page with `quality-gate:gate` (contrast + lint) and, for a live URL, its Lighthouse path. If `quality-gate:gate` or chrome-devtools is unavailable, say so plainly — do NOT claim a11y/contrast/perf numbers yourself. A self-reported WCAG/perf score is a defect.

After serving the build, run `quality-gate:behavior <url>` — which now runs the **real visual QA gate** (`quality-gate/knowledge/visual-qa.md`): static composition + **motion captured per beat via a state hook** (not a frozen rAF-throttled still) + **FPS trace** + ≥3 widths + the fallback frame. Treat FAIL (unmoving pinned section, stuck-hidden element, console error, sustained jank) as a blocker. **Do not present the build for review until visual QA PASSES or you explicitly flag it UNVERIFIED with the reason + the user capture needed** — a silent "looks good" on frames you never saw render is a defect. If no browser is available, it returns UNVERIFIED — surface that as a blocker for a premium/motion build; do not claim the interactions work.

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
