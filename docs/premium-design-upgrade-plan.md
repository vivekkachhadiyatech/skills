# Premium-design upgrade plan (build skills → non-AI, reference-grounded, cinematic)

**Problem:** the 4 build skills (`ui-design`, `landing-page`, `landing-3d`, `motion`) produce
competent-but-"AI-generated"-looking output. Root causes: reference grounding is corpus-first
(thin, 2D-only) not requirement-first + live; no premium-technique recipes (video-hero,
scroll-sequence); no structural (design-system) grounding; no anti-slop detector.

**Sources (R&D 2026-08):** cindyzhu "$5k scroll animation" (scroll-linked image sequence),
"Cinematic sites in 10 min" PDF (looping video behind glass hero + serif + black), tasteskill.dev
(brief-inference → design-system grounding → hard pre-flight anti-slop checks).

Ordered so each step is independently shippable.

**Status:** Steps 1–8 ALL DONE. Needs `/reload-plugins` to go live.

## Step 8 — Cinematic art-direction (composition, above structure+finish)
Root cause of "clean but still not premium" (found by looking at LUMEN via ego + claude-in-chrome):
even with the finish layer, output was a **uniform section-stack** — one tone (11 near-black sections),
one section shape repeated, no signature moment, imagery as decoration not lit hero.
**New:** `interactive-landing-page/skills/knowledge/cinematic-art-direction.md` — requires an
art-direction MAP (per-section tone + composition + the ONE signature moment): tonal rhythm (≥2
luminance shifts), one memorable beat (pinned scrub / image-sequence), image-as-spotlit-hero, and
composition variety per beat. **Edits:** `landing-page` + `landing-3d` art-direction steps require the
map; `anti-slop.md` adds composition tells (one-note tone, uniform shape, no signature moment,
image-as-decoration) — absence of a signature moment on a flagship brief caps Craft & Finish.

## Step 7 — Premium finish layer (added after NOCTURNE measured clean-but-flat)
Root cause found by evidence (NOCTURNE computed styles + skill grep): the suite had a taste *detector*
(anti-slop) and a *structure* grader (12-cat rubric), but **no spec/gate for the micro-craft finish** —
so structurally-clean output passed 91 while feeling un-premium. Missing: micro-typography
(optimizeLegibility, font-feature-settings, `text-wrap: balance`/`pretty`, tracked caps, widows),
filmic texture (grain over flat dark), motion choreography (staggered/split/mask reveals + momentum
scroll — not uniform fade-up), detail density (all states, custom cursor, tactile hover).
**New:** `ui-design/skills/knowledge/premium-finish.md` (the spec + a finish test).
**Edits:** `ux-rubric.md` adds a 13th scored category **Craft & Finish** (premium brief must be ≥80);
`critique` scores it; `ui-design` (Step 2b), `landing-page` (Step 5b), `landing-3d` (Step 6b) each
require applying it.

## Step 6 — Real visual QA as a pre-review gate (added after the Altura pressure-test)
**New:** `quality-gate/skills/knowledge/visual-qa.md` — motion captured per-beat via a deterministic
state hook (`?p=`/`window.__qa`) so a backgrounded tab's paused rAF can't hide a frozen frame; FPS
measured by a real perf trace (flag <50fps); ≥3 widths; fallback frame. **Rule 0: never present a
build "for review" until visual QA passes OR it's explicitly flagged UNVERIFIED with the reason.**
**Edits:** `quality-gate:behavior` (motion/FPS/3-width), `landing-3d` + `landing-page` Step 9
(UNVERIFIED = delivery blocker, state-hook + FPS), `orchestrate` Deliver (blocking pre-review gate +
visual-QA verdict in the output).

---

## Step 1 — Cinematic-technique recipe library (highest lever; also the prototype)
**New:** `interactive-landing-page/skills/knowledge/cinematic-recipes.md`
- **Video-hero loop**: full-bleed `<video autoplay muted loop playsinline object-cover>` (or a
  self-contained canvas loop) behind a `.liquid-glass` nav/hero; serif display (Instrument Serif);
  black section bg (kills white flash); email-capture in glass. Swap-vibe levers: video / font / color.
  Pre-ship checklist (4 video attrs, black bg, invisible seam, muted+compressed, real-phone test).
- **Scroll-linked image sequence**: AI-generate word-identical start/end frames → interpolate →
  frames → `<canvas>` painted by GSAP ScrollTrigger frame index. (Reuse the FrameScrubber pattern.)
**Edit:** `landing-page/SKILL.md` stack router — add a **cinematic tier**: when the brief wants
"premium / cinematic / expensive / agency-look," reach for these recipes (not just CSS/Lenis tiers).
**Edit:** `media-asset/skills/generate/SKILL.md` — note it produces the loop video / sequence frames
that feed cinematic-recipes (close the asset loop).

## Step 2 — Requirement-first + live reference retrieval (make live PRIMARY, not fallback)
**New:** `design-references/skills/knowledge/live-reference-retrieval.md` — the playbook:
brief → infer `{genre, industry, mood, motion-depth, era, layout-family}` → derive 2–3 queries →
search current top-tier galleries (Awwwards / Godly / Mobbin / Land-book / Lapa / named studios) →
WebFetch 2–3 → extract per-axis. Corpus becomes a **cache**, not the source.
**Edit:** reference-grounding step in `ui-design`, `landing-page`, `landing-3d` — reorder so live
requirement-driven retrieval runs FIRST; corpus/`retrieve` supplements. (Builds on the WebSearch/
WebFetch fallback already added — promote it from fallback to primary.)

## Step 3 — Brief-inference + design-system grounding (structural anti-slop)
**New:** `ui-design/skills/knowledge/design-system-grounding.md` — brief dims → pick an established
system skeleton per genre (Linear / Vercel / shadcn+Radix / Carbon / Material / Polaris), ground
**structure** in it, THEN diverge aesthetically via Step-2 references. Structure-grounded +
reference-blended = not slop.
**Edit:** `ui-design/SKILL.md` (+ landing-page) — add a brief-inference + system-grounding step
before styling.

## Step 4 — Anti-slop detector
**New:** `quality-gate/skills/knowledge/anti-slop.md` — the AI-tells checklist: hero + 3 feature
cards, default indigo/violet, centered-everything, uniform spacing, no signature move, emoji bullets,
placeholder copy, generic stock, symmetrical everything.
**Edit:** `visual-critique/skills/critique/SKILL.md` — add a **distinctiveness / anti-slop** category
(model-judged, since it's taste not math); fail/flag templated output. (Keep `gate` deterministic.)

## Step 5 — Corpus enrichment with techniques (not just sites)
**Edit:** `design-references/skills/knowledge/references/INDEX.md` — add technique-tagged entries for
the cinematic patterns (video-hero, scroll-sequence, liquid-glass, cinematic-serif) so `retrieve`
can surface a *technique*, not only a palette.

---

## Dependency order
1 (recipes) → 2 (live refs) → 3 (system grounding) → 4 (anti-slop gate) → 5 (corpus).
Steps 1–2 are the biggest levers (the "expensive look" + requirement-first references).

## Proof
Step 1's video-hero recipe is prototyped at `/Users/vivek/Downloads/cinematic-hero-proto/` to
validate the look before codifying it into the skill.
