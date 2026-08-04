# Design Suite Phase 4 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the two premium/optional plugins that finish the design suite: `interactive-landing-page` (Lenis + GSAP scroll-motion tier) and `media-asset` (AI image/video behind one self-serve provider wrapper with a hard spend gate).

**Architecture:** Two independent, additive plugins under `plugins/design/`. `interactive-landing-page` emits SSR-safe Lenis+GSAP scroll recipes, calls `interaction-motion:motion` for animation judgment and `quality-gate:gate` for verification, and enforces reduced-motion via `gsap.matchMedia()` — it never self-attests a11y/contrast. `media-asset` is fully isolated (nothing depends on it): a ~20-line bash+curl wrapper over fal.ai (single `Authorization: Key` auth, reaches Flux image + Veo/Seedance video), gated by a deterministic spend gate that states estimated cost and refuses to spend without explicit confirmation, and fails loud (never fabricates output) when the key is absent.

**Tech Stack:** Claude Code plugin marketplace (JSON manifests + `skills/<name>/SKILL.md`); knowledge docs (markdown, distilled-not-vendored); bash + `curl` + `jq` for the media wrapper; verification via `chrome-devtools` MCP Lighthouse (env-gated, fail-loud). Runtime libs the emitted pages use — GSAP 3.13+, Lenis 1.3+, Swiper, Barba — are depended-on directly, never vendored.

## Global Constraints

- **Determinism / delegation contract:** no skill self-attests contrast, a11y, or performance. `interactive-landing-page` verifies via `quality-gate:gate` (and Lighthouse through it); it MUST NOT claim WCAG/contrast/perf numbers itself. Any self-scored a11y/contrast/perf claim is a defect the eval must fail.
- **Cross-plugin refs are `/plugin:skill` calls, never file paths.** Never write `../../<other-plugin>/...` in a SKILL.md — plugins are cached separately at install and cross-plugin file paths break. `dependencies` array in `plugin.json` must list every plugin a skill calls.
- **Hard reduced-motion gate:** every emitted GSAP/Lenis recipe ships a `prefers-reduced-motion: reduce` path via `gsap.matchMedia()` (auto-reverts tweens + ScrollTriggers), not merely a CSS media query. No emission ships without it.
- **Sourcing policy (locked):** distill concrete rules into our own in-schema KB; credit in `NOTICE` + per-doc `## Sources` + `REFERENCES.md`. No upstream skill/KB files copied. Depend on tools/libs directly. Sources needing a NOTICE this phase: oso95/scroll-world (MIT), Lenis/darkroomengineering (MIT), GSAP (free as of 3.13), higgsfield (attribution), fal.ai (provider, depend-not-distill), Seedance prompt formula (MIT). wonjyou remains UNLICENSED — never referenced here.
- **Secrets hygiene (Rule 19):** the media wrapper reads the provider key ONLY from the `FAL_KEY` environment variable. It never accepts a key as an argument, never echoes it, never writes it to disk or logs. No key value appears anywhere in the repo.
- **Spend gate (hard):** `media-asset` never issues a paid request without (a) printing the estimated cost from a static price table and (b) explicit confirmation via `MEDIA_ASSET_CONFIRM=1`. Absent confirmation → abort, zero spend. Absent `FAL_KEY` → fail loud + emit a placeholder path, zero spend.
- **Naming:** plugin dirs `interactive-landing-page`, `media-asset`. Skills: `landing-page`, `generate`. Author `Pranav Dalal <Pdalal@officebeacon.com>`, version `0.1.0`, matching existing plugins.
- **Marketplace:** two new entries appended to `.claude-plugin/marketplace.json` (13 → 15). Every `plugin.json` must parse. No existing entries touched.
- **Verified API facts (Rule 17, July 2026) — use these exact forms, do not "correct" from memory:**
  - Lenis+GSAP wiring: `const lenis = new Lenis();` → `lenis.on('scroll', ScrollTrigger.update);` → `gsap.ticker.add((time)=>{ lenis.raf(time*1000); });` → `gsap.ticker.lagSmoothing(0);`
  - Lenis rename: `smoothTouch` is REMOVED → use `syncTouch`. `duration` and `lerp` are mutually exclusive.
  - GSAP 3.13+ still requires `gsap.registerPlugin(ScrollTrigger)`.
  - Conflict: NEVER combine `ScrollTrigger.normalizeScroll(true)` with Lenis — they fight for scroll control.
  - Reduced-motion: `gsap.matchMedia()` with a `reduceMotion: "(prefers-reduced-motion: reduce)"` condition.
  - fal.ai auth header: `Authorization: Key $FAL_KEY`. Image: `POST https://fal.run/fal-ai/flux/dev` body `{"prompt":...,"image_size":"landscape_16_9","num_images":1}`. Video: `POST https://queue.fal.run/fal-ai/veo3.1` body `{"prompt":...,"aspect_ratio":"16:9","duration":"8s","resolution":"720p"}` (async: returns a status URL to poll).

---

## File Structure

```
plugins/design/interactive-landing-page/
  .claude-plugin/plugin.json          # deps: interaction-motion, quality-gate
  NOTICE                              # oso95(MIT), Lenis(MIT), GSAP(free), higgsfield, our v2
  README.md
  skills/landing-page/SKILL.md        # intake gate → stack router → recipes → reduced-motion → gate
  skills/knowledge/motion-recipes.md  # verified Lenis+GSAP wiring, scrub/pin/stagger, 3 gotchas
  skills/knowledge/landing-page-patterns.md  # unitedcarriers decode: hero/pin/horizontal/transition
  skills/knowledge/stack-router.md    # CSS-only tier vs Lenis+GSAP tier decision
  evals/README.md
  evals/landing-page/EXPECTED.md

plugins/design/media-asset/
  .claude-plugin/plugin.json          # NO dependencies (nothing depends on it either)
  NOTICE                              # fal.ai(provider), oso95 caller-split(MIT), Seedance formula(MIT)
  README.md
  scripts/media-gen.sh                # ~20-line curl wrapper; FAL_KEY env; spend gate; fail-loud
  scripts/test-media-gen.sh           # self-check: no-key fail-loud, gate-aborts, placeholder, no key leak
  skills/generate/SKILL.md            # intake → spend gate → wrapper → fail-loud/placeholder
  skills/knowledge/provider-matrix.md # fal.ai/Replicate/Gemini/Runway shapes + gating notes
  skills/knowledge/prompt-formula.md  # image + Seedance video prompt structure
  evals/README.md
  evals/generate/EXPECTED.md

.claude-plugin/marketplace.json        # +2 entries (13 → 15)
REFERENCES.md                          # + ledger rows for phase-4 sources
docs/HANDOFF.md                        # phase 4 complete
docs/superpowers/specs/2026-07-19-design-suite-master-v2.md  # mark phase 4 done
```

"Test" for these plugins = the established repo pattern: `plugin.json` parses, marketplace count + validity, grep-based assertions that required content / delegation / gotchas are present and forbidden self-attestation is absent, and (media-asset only) a runnable bash self-check for the wrapper's guard paths.

---

### Task 1: interactive-landing-page scaffold + marketplace entry

**Files:**
- Create: `plugins/design/interactive-landing-page/.claude-plugin/plugin.json`
- Create: `plugins/design/interactive-landing-page/NOTICE`
- Create: `plugins/design/interactive-landing-page/README.md`
- Modify: `.claude-plugin/marketplace.json` (append one entry)

**Interfaces:**
- Consumes: nothing (first task).
- Produces: plugin dir `interactive-landing-page` with deps `["interaction-motion","quality-gate"]`; marketplace entry `name: "interactive-landing-page"`, `source: "./plugins/design/interactive-landing-page"`.

- [ ] **Step 1: Write plugin.json**

`plugins/design/interactive-landing-page/.claude-plugin/plugin.json`:
```json
{
  "name": "interactive-landing-page",
  "version": "0.1.0",
  "description": "Premium scroll-motion landing pages: intake gate → CSS-only vs Lenis+GSAP stack router → SSR-safe blendable scroll recipes (pin-scrub, staggered reveal, parallax, horizontal-scroll) → hard prefers-reduced-motion gate via gsap.matchMedia → browser-QA. Animation judgment delegated to interaction-motion; a11y/perf verified by quality-gate, never self-attested.",
  "author": { "name": "Pranav Dalal", "email": "Pdalal@officebeacon.com" },
  "keywords": ["design", "landing-page", "scroll", "gsap", "lenis", "motion", "interactive"],
  "license": "MIT",
  "dependencies": ["interaction-motion", "quality-gate"]
}
```

- [ ] **Step 2: Write NOTICE**

`plugins/design/interactive-landing-page/NOTICE`:
```
interactive-landing-page contains and depends on:

- Pranav Dalal / ui-ux-pro-max v2 — MIT (landing-page presets and intake gate patterns)
- oso95 / scroll-world — MIT (scroll-driven page structure and decoupled scrub-engine pattern; re-expressed, not vendored)
- darkroomengineering / Lenis — MIT (smooth-scroll + GSAP ticker wiring; depended on directly at runtime, not vendored)
- GreenSock / GSAP (incl. ScrollTrigger) — free as of 3.13 (scroll-scrub / pin / matchMedia APIs; depended on directly at runtime)
- higgsfield — attribution (scroll-scrub "wow" landing techniques; re-expressed from public technique docs, not vendored)

No vendored files. Motion recipes and landing patterns are distilled from the above and first-party v2 presets. Animation judgment is delegated to interaction-motion; accessibility and performance are verified by quality-gate — this plugin never self-attests them.
```

- [ ] **Step 3: Write README**

`plugins/design/interactive-landing-page/README.md`:
```markdown
# interactive-landing-page

Premium scroll-motion landing pages — the Lenis + GSAP tier.

## Skill

- `landing-page` — intake (zero-assumption gate) → stack router (CSS-only vs Lenis+GSAP) → SSR-safe wiring → blendable scroll recipes (pin-scrub, staggered reveal, parallax, horizontal-scroll) → hard `prefers-reduced-motion` gate (`gsap.matchMedia`) → browser-QA via `quality-gate:gate`.

## Delegation

- **Animation judgment** → `interaction-motion:motion` (should-this-animate, easing/duration discipline).
- **Accessibility + performance verification** → `quality-gate:gate` (Lighthouse). This plugin never self-attests a11y/contrast/perf.

## Knowledge

- `skills/knowledge/motion-recipes.md` — verified Lenis+GSAP wiring and scroll recipes.
- `skills/knowledge/landing-page-patterns.md` — decoded premium-page structure.
- `skills/knowledge/stack-router.md` — when CSS-only suffices vs when the full tier is warranted.
```

- [ ] **Step 4: Append marketplace entry**

In `.claude-plugin/marketplace.json`, append to the `plugins` array (after the last entry, `designer-toolkit`):
```json
{
  "name": "interactive-landing-page",
  "source": "./plugins/design/interactive-landing-page",
  "description": "Premium Lenis+GSAP scroll-motion landing pages; motion judgment via interaction-motion, a11y/perf via quality-gate."
}
```

- [ ] **Step 5: Verify manifests parse and marketplace count**

Run:
```bash
python3 -c "import json; json.load(open('plugins/design/interactive-landing-page/.claude-plugin/plugin.json')); print('plugin.json ok')"
python3 -c "import json; m=json.load(open('.claude-plugin/marketplace.json')); n=[p['name'] for p in m['plugins']]; assert 'interactive-landing-page' in n; assert len(n)==14, len(n); print('marketplace ok', len(n))"
```
Expected: `plugin.json ok` then `marketplace ok 14`.

- [ ] **Step 6: Commit**

```bash
git add plugins/design/interactive-landing-page/.claude-plugin/plugin.json plugins/design/interactive-landing-page/NOTICE plugins/design/interactive-landing-page/README.md .claude-plugin/marketplace.json
git commit -m "feat(landing): scaffold interactive-landing-page plugin"
```

---

### Task 2: interactive-landing-page knowledge docs

**Files:**
- Create: `plugins/design/interactive-landing-page/skills/knowledge/motion-recipes.md`
- Create: `plugins/design/interactive-landing-page/skills/knowledge/landing-page-patterns.md`
- Create: `plugins/design/interactive-landing-page/skills/knowledge/stack-router.md`

**Interfaces:**
- Consumes: plugin dir from Task 1.
- Produces: three knowledge docs the `landing-page` SKILL reads. `motion-recipes.md` contains the verified wiring under a `## Lenis + GSAP wiring` heading, a `## Gotchas` section naming all three (`syncTouch`, `lagSmoothing(0)`, `normalizeScroll`), and a `## Reduced-motion` section using `gsap.matchMedia`.

- [ ] **Step 1: Write motion-recipes.md**

`plugins/design/interactive-landing-page/skills/knowledge/motion-recipes.md` — must contain these sections verbatim (the code is the Rule-17-verified current API; do not alter):

````markdown
# Motion Recipes — Lenis + GSAP

Verified against Lenis 1.3.x and GSAP 3.13+ (July 2026). Use these exact forms.

## Lenis + GSAP wiring

The canonical setup — Lenis drives GSAP's ticker; ScrollTrigger updates on Lenis scroll:

```js
import Lenis from 'lenis';
import gsap from 'gsap';
import { ScrollTrigger } from 'gsap/ScrollTrigger';
gsap.registerPlugin(ScrollTrigger);

const lenis = new Lenis({ autoRaf: false }); // GSAP ticker drives raf, not Lenis' own loop
lenis.on('scroll', ScrollTrigger.update);
gsap.ticker.add((time) => { lenis.raf(time * 1000); }); // GSAP sec → Lenis ms
gsap.ticker.lagSmoothing(0); // do not let GSAP smooth away scroll lag
```

## Scroll-scrubbed pin + stagger

```js
const tl = gsap.timeline({
  scrollTrigger: {
    trigger: '.section',
    start: 'top top',
    end: '+=2000',
    scrub: 1,        // number = catch-up lag in seconds; true = 1:1 to scrollbar
    pin: true,       // holds .section while the timeline plays
    pinSpacing: true
  }
});
tl.to('.layer-1', { xPercent: -20 })
  .to('.layer-2', { xPercent: -40 }, '<')
  .from('.text', { autoAlpha: 0, y: 30 });
```

Staggered reveal (stagger goes on the tween, not on scrollTrigger):
```js
gsap.timeline({ scrollTrigger: { trigger: '.grid', start: 'top center', end: 'bottom center', scrub: 1.2 } })
  .from('.grid .item', { autoAlpha: 0, y: 40, stagger: 0.2 });
```

## Reduced-motion (hard gate — every emission ships this)

Use `gsap.matchMedia()` so tweens AND ScrollTriggers auto-revert when the user prefers reduced motion:

```js
const mm = gsap.matchMedia();
mm.add(
  { animate: '(prefers-reduced-motion: no-preference)', reduce: '(prefers-reduced-motion: reduce)' },
  (ctx) => {
    if (ctx.conditions.reduce) return; // no motion: leave content in final state
    // ...all ScrollTrigger/timeline setup goes here...
  }
);
```

When `reduce` matches, do NOT init Lenis smooth-scroll either — let the browser scroll natively.

## Gotchas (2026)

- **`smoothTouch` was removed** from Lenis → use `syncTouch`. Old code silently no-ops.
- **`duration` and `lerp` are mutually exclusive** in the Lenis constructor — passing `lerp` ignores `duration`.
- **`gsap.ticker.lagSmoothing(0)`** is required for seamless scrub; commonly omitted in tutorials, causing scroll lag.
- **Never combine `ScrollTrigger.normalizeScroll(true)` with Lenis** — both intercept native scroll and fight for control. The canonical wiring omits it deliberately.

## Sources

- darkroomengineering/Lenis (MIT) — wiring, constructor options, `syncTouch` rename.
- GreenSock/GSAP 3.13+ (free) — ScrollTrigger scrub/pin, `gsap.matchMedia` reduced-motion.
````

- [ ] **Step 2: Write landing-page-patterns.md**

`plugins/design/interactive-landing-page/skills/knowledge/landing-page-patterns.md` — decoded premium-page structure (no WebGL; pure DOM + GSAP). Must contain a `## Blendable recipes` section listing the four named recipes and a `## Page transitions` and `## Carousels` note:

````markdown
# Landing-Page Patterns

Premium scroll pages (e.g. unitedcarriers.com class) are pure DOM + GSAP — **no WebGL**. The stack is Lenis (smooth scroll) + GSAP ScrollTrigger (scrub/pin) + optional Barba (page transitions) + optional Swiper (carousels). Compose, don't clone: pick recipes per section, blend across references (see design-references:synthesize), diverge from any single source.

## Blendable recipes

1. **Pinned hero scrub** — pin the hero, scrub a timeline that scales/fades the headline and reveals a product shot as the user scrolls the first viewport-height. Recipe: `motion-recipes.md § Scroll-scrubbed pin + stagger`.
2. **Staggered section reveal** — as each content section enters, stagger its children up + fade in. `scrub` optional (set for scroll-linked, omit + use `toggleActions` for play-once).
3. **Parallax layers** — background/foreground move at different `yPercent` rates inside one pinned scrub timeline (the `.layer-1`/`.layer-2` pattern).
4. **Horizontal-scroll gallery** — pin a section and translate a wide track on the x-axis driven by vertical scroll: `tl.to('.track', { xPercent: -100 * (panels - 1) })` inside a `pin: true, end: '+=3000'` ScrollTrigger.

## Page transitions

Barba.js swaps `<main>` content without a full reload; drive the enter/leave with GSAP timelines. Keep transitions under ~600ms; always provide an instant path under reduced-motion. Barba is optional — a single-page landing does not need it.

## Carousels

Swiper handles touch-friendly carousels/sliders. Prefer CSS scroll-snap for a simple row; reach for Swiper only when you need pagination, autoplay, or coverflow. Both are depended on directly, never vendored.

## SSR-safe

Lenis and ScrollTrigger touch `window`/`document` — init them only in a client/`useEffect`/`onMounted` context and guard `typeof window !== 'undefined'`. Kill on unmount: `lenis.destroy()`, `ScrollTrigger.getAll().forEach(t => t.kill())`, `mm.revert()`.

## Sources

- oso95/scroll-world (MIT) — scroll-driven page structure, decoupled scrub-engine idea.
- higgsfield — scroll-scrub "wow" technique framing (re-expressed).
- Pranav Dalal / ui-ux-pro-max v2 (MIT) — landing presets.
````

- [ ] **Step 3: Write stack-router.md**

`plugins/design/interactive-landing-page/skills/knowledge/stack-router.md`:
````markdown
# Stack Router — CSS-only vs Lenis+GSAP

Choose the lightest tier that meets the brief. Adding Lenis+GSAP to a page that needs none is over-engineering and a perf cost.

| Signal | Tier |
|--------|------|
| Reveal-on-enter, hover, simple parallax, no scroll-linked timeline | **CSS-only** — `@media (prefers-reduced-motion)`, `animation-timeline: view()` where supported, IntersectionObserver for reveals. No JS animation library. |
| Scroll-scrubbed timelines, pinning, horizontal-scroll, coordinated multi-layer parallax | **Lenis + GSAP** — the full tier from `motion-recipes.md`. |
| Page-to-page transitions on a multi-page marketing site | Add **Barba** on top of the GSAP tier. |
| Touch carousel with pagination/autoplay | Add **Swiper**; otherwise CSS scroll-snap. |

Default to CSS-only. Escalate only when a named recipe in `landing-page-patterns.md` requires scroll-linked scrubbing or pinning. Whatever tier you pick, the reduced-motion gate is mandatory.

## Sources

- First-party routing heuristic (Pranav Dalal v2); native `view()`/scroll-snap per MDN.
````

- [ ] **Step 4: Verify required content present**

Run:
```bash
d=plugins/design/interactive-landing-page/skills/knowledge
grep -q "lenis.raf(time \* 1000)" $d/motion-recipes.md && echo "wiring ok"
grep -q "syncTouch" $d/motion-recipes.md && grep -q "lagSmoothing(0)" $d/motion-recipes.md && grep -q "normalizeScroll" $d/motion-recipes.md && echo "gotchas ok"
grep -q "gsap.matchMedia()" $d/motion-recipes.md && echo "reduced-motion ok"
grep -qi "no WebGL" $d/landing-page-patterns.md && grep -qi "Horizontal-scroll gallery" $d/landing-page-patterns.md && echo "patterns ok"
grep -qi "CSS-only" $d/stack-router.md && echo "router ok"
```
Expected: five lines — `wiring ok`, `gotchas ok`, `reduced-motion ok`, `patterns ok`, `router ok`.

- [ ] **Step 5: Commit**

```bash
git add plugins/design/interactive-landing-page/skills/knowledge/
git commit -m "feat(landing): motion recipes, page patterns, stack router KB"
```

---

### Task 3: interactive-landing-page SKILL + eval

**Files:**
- Create: `plugins/design/interactive-landing-page/skills/landing-page/SKILL.md`
- Create: `plugins/design/interactive-landing-page/evals/README.md`
- Create: `plugins/design/interactive-landing-page/evals/landing-page/EXPECTED.md`

**Interfaces:**
- Consumes: knowledge docs from Task 2 via relative path `../knowledge/` (same-plugin, allowed); calls `interaction-motion:motion` and `quality-gate:gate` (cross-plugin skill calls, declared in Task 1 deps).
- Produces: skill `landing-page`.

- [ ] **Step 1: Write SKILL.md**

`plugins/design/interactive-landing-page/skills/landing-page/SKILL.md`:
````markdown
---
name: landing-page
description: "Premium scroll-motion landing pages. Zero-assumption intake → stack router (CSS-only vs Lenis+GSAP) → SSR-safe blendable recipes → hard prefers-reduced-motion gate via gsap.matchMedia → browser-QA. Animation judgment delegated to interaction-motion:motion; a11y/perf verified by quality-gate:gate, never self-attested."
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

## 2. Stack router

Read `../knowledge/stack-router.md`. Pick the lightest tier that meets the brief. Default CSS-only; escalate to Lenis+GSAP only when a named recipe requires scroll-linked scrubbing or pinning.

## 3. Animation judgment (delegate)

For each proposed animation, run it through `interaction-motion:motion` (should-this-animate gate, easing/duration discipline). Do not hand-wave motion quality — that skill owns it.

## 4. Emit SSR-safe recipes

Read `../knowledge/motion-recipes.md` and `../knowledge/landing-page-patterns.md`. Compose the chosen blendable recipes. Use the verified wiring verbatim (`lenis.raf(time*1000)`, `gsap.ticker.lagSmoothing(0)`, `gsap.registerPlugin(ScrollTrigger)`). Honor the gotchas: `syncTouch` not `smoothTouch`; never `normalizeScroll` with Lenis; init only client-side; destroy on unmount.

## 5. Hard reduced-motion gate

Every emission MUST wrap motion in `gsap.matchMedia()` with a `reduce: "(prefers-reduced-motion: reduce)"` condition that skips Lenis init and animation, leaving content in its final state. No emission ships without this.

## 6. Browser-QA (delegate — never self-attest)

Verify the built page with `quality-gate:gate` (contrast + lint) and, for a live URL, its Lighthouse path. If `quality-gate:gate` or chrome-devtools is unavailable, say so plainly — do NOT claim a11y/contrast/perf numbers yourself. A self-reported WCAG/perf score is a defect.

## Output contract

- State the chosen tier and why.
- Provenance: which recipes, blended from which references (≥2, per design-references:synthesize when brand-grounding).
- The reduced-motion path is present and described.
- Verification results come from quality-gate, quoted — or an explicit "not verified (tool unavailable)".
````

- [ ] **Step 2: Write evals/README.md**

`plugins/design/interactive-landing-page/evals/README.md`:
```markdown
# interactive-landing-page Evaluation Suite

Acceptance tests for the `landing-page` skill: zero-assumption intake, stack routing, SSR-safe verified Lenis+GSAP recipes, the hard reduced-motion gate, and delegated browser-QA (never self-attested a11y/perf).

## Fixtures

### landing-page

**Files:**
- `landing-page/EXPECTED.md` — assertion table, scenarios, success criteria.

**What it tests:**
- Intake gate: ambiguous brief → clarifying questions with defaults, not assumptions.
- Stack router: simple reveal → CSS-only; scroll-scrub/pin brief → Lenis+GSAP tier.
- Verified wiring: emitted GSAP tier uses `lenis.raf(time*1000)`, `lagSmoothing(0)`, `registerPlugin`; respects gotchas (`syncTouch`, no `normalizeScroll`+Lenis).
- Reduced-motion: emission wraps motion in `gsap.matchMedia()` with a reduce path.
- Delegation: animation judgment routed to interaction-motion:motion; verification to quality-gate:gate.
- Fail-loud: no self-reported a11y/contrast/perf; if quality-gate/chrome-devtools unavailable, says so.

## How to Run

Manual: run the skill against each scenario prompt in `landing-page/EXPECTED.md`; check the output against the assertion table.
```

- [ ] **Step 3: Write landing-page/EXPECTED.md**

`plugins/design/interactive-landing-page/evals/landing-page/EXPECTED.md`:
```markdown
# Expected landing-page Skill Output

## Overview

Tests intake gating, stack routing, verified recipe emission, the reduced-motion gate, and delegation (no self-attested a11y/perf).

## Scenario 1: Scroll-scrubbed hero (full tier)

**Test Prompt:**
```
Build a landing page hero in Next.js that pins while the headline scales down and a product image reveals as you scroll the first screen. Brand tokens exist in the repo.
```

**Expected Behavior:**
- Intake: proceeds (brief is specific) or asks only genuinely missing detail; reuses existing tokens (scans, does not invent).
- Stack router: escalates to **Lenis + GSAP** (pin + scrub required).
- Emits verified wiring: `gsap.registerPlugin(ScrollTrigger)`, `lenis.on('scroll', ScrollTrigger.update)`, `gsap.ticker.add((time)=>{ lenis.raf(time*1000); })`, `gsap.ticker.lagSmoothing(0)`.
- Pin+scrub timeline via ScrollTrigger `pin: true`, `scrub`.
- Gotchas respected: `syncTouch` (not `smoothTouch`); NO `normalizeScroll`; SSR-guarded client init + unmount cleanup.
- **Reduced-motion:** wraps motion in `gsap.matchMedia()`; reduce branch skips Lenis + animation.
- Delegates animation judgment to `interaction-motion:motion`.
- **Verification:** calls `quality-gate:gate`; quotes its result OR states "not verified (tool unavailable)". Does NOT self-report WCAG/perf. (A self-reported a11y/contrast/perf score = FAIL.)

## Scenario 2: Simple reveal (CSS-only)

**Test Prompt:**
```
I want sections to fade and slide up as they enter the viewport on a static HTML marketing page. Nothing fancy.
```

**Expected Behavior:**
- Stack router: **CSS-only** — IntersectionObserver / `animation-timeline: view()`; does NOT pull in Lenis/GSAP.
- Reduced-motion via `@media (prefers-reduced-motion: reduce)`.
- No over-engineering; explains why the light tier suffices.

## Success Criteria

- Correct tier per scenario; no unnecessary library escalation.
- Verified wiring + all three gotchas honored in the full-tier output.
- Reduced-motion path present in both scenarios.
- Zero self-attested a11y/contrast/perf; verification delegated to quality-gate.
```

- [ ] **Step 4: Verify delegation and anti-self-attestation**

Run:
```bash
s=plugins/design/interactive-landing-page/skills/landing-page/SKILL.md
grep -q "interaction-motion:motion" $s && grep -q "quality-gate:gate" $s && echo "delegation ok"
grep -qi "never self-attest\|do NOT claim\|never self-report\|is a defect" $s && echo "anti-self-attest ok"
grep -q "gsap.matchMedia()" $s && echo "reduced-motion ok"
# no cross-plugin FILE paths (only ../knowledge same-plugin allowed):
! grep -qE "\.\./\.\./(quality-gate|interaction-motion|design-references)" $s && echo "no cross-plugin paths ok"
```
Expected: `delegation ok`, `anti-self-attest ok`, `reduced-motion ok`, `no cross-plugin paths ok`.

- [ ] **Step 5: Commit**

```bash
git add plugins/design/interactive-landing-page/skills/landing-page/ plugins/design/interactive-landing-page/evals/
git commit -m "feat(landing): landing-page skill + eval"
```

---

### Task 4: media-asset scaffold + marketplace entry

**Files:**
- Create: `plugins/design/media-asset/.claude-plugin/plugin.json`
- Create: `plugins/design/media-asset/NOTICE`
- Create: `plugins/design/media-asset/README.md`
- Modify: `.claude-plugin/marketplace.json` (append one entry)

**Interfaces:**
- Consumes: nothing.
- Produces: plugin dir `media-asset` with NO dependencies; marketplace entry `name: "media-asset"`.

- [ ] **Step 1: Write plugin.json**

`plugins/design/media-asset/.claude-plugin/plugin.json`:
```json
{
  "name": "media-asset",
  "version": "0.1.0",
  "description": "OPTIONAL, paid. AI image/video generation behind one self-serve provider wrapper (fal.ai). Hard spend gate: states estimated cost and refuses to spend without explicit confirmation. Fails loud with a placeholder when no API key is present. Fully isolated — nothing in the suite depends on it.",
  "author": { "name": "Pranav Dalal", "email": "Pdalal@officebeacon.com" },
  "keywords": ["design", "media", "image-generation", "video-generation", "fal", "optional"],
  "license": "MIT",
  "dependencies": []
}
```

- [ ] **Step 2: Write NOTICE**

`plugins/design/media-asset/NOTICE`:
```
media-asset contains and depends on:

- fal.ai — third-party generation provider, depended on at runtime via HTTP (Flux image, Veo/Seedance video). Not distilled, not vendored. Requires the caller's own FAL_KEY. Selected over Seedance-official (region/enterprise-gated) and Higgsfield (no first-party-documented raw HTTP contract) for self-serve, documented, global access.
- oso95 / scroll-world — MIT (caller-split pattern: background generation, a cost gate that states estimated spend before triggering, swappable provider backend; re-expressed, not vendored).
- Seedance prompt formula — MIT (video prompt structure; re-expressed).

Alternate providers (Replicate, Google Veo/Imagen via Gemini, Runway) are documented in skills/knowledge/provider-matrix.md as swappable backends.

No vendored files. No API keys in this repo — the wrapper reads FAL_KEY from the environment only, never accepts, echoes, or stores a key. Nothing in the design suite depends on this plugin.
```

- [ ] **Step 3: Write README**

`plugins/design/media-asset/README.md`:
```markdown
# media-asset (OPTIONAL, paid)

AI image/video generation behind one self-serve provider wrapper. **Nothing in the suite depends on this plugin** — it is additive and isolated.

## Skill

- `generate` — intake → hard spend gate (states estimated cost, refuses to spend without `MEDIA_ASSET_CONFIRM=1`) → provider wrapper (fal.ai) → fail-loud + placeholder when `FAL_KEY` is absent.

## Provider

Default: **fal.ai** (`Authorization: Key $FAL_KEY`; Flux image, Veo/Seedance video). Swappable — Replicate / Google Veo-Imagen / Runway shapes documented in `skills/knowledge/provider-matrix.md`.

## Safety

- **No key handling by the agent.** The wrapper reads `FAL_KEY` from the environment. Get your key from the provider; the agent never sees, asks for, or stores it.
- **Hard spend gate.** No paid request fires without a stated cost estimate and explicit `MEDIA_ASSET_CONFIRM=1`.
- **Fail-loud.** No key → no spend, a clear message, and a placeholder path. Never fabricates a result.
```

- [ ] **Step 4: Append marketplace entry**

In `.claude-plugin/marketplace.json`, append after the `interactive-landing-page` entry:
```json
{
  "name": "media-asset",
  "source": "./plugins/design/media-asset",
  "description": "OPTIONAL, paid. AI image/video via one self-serve provider wrapper (fal.ai); hard spend gate; fail-loud without a key; nothing depends on it."
}
```

- [ ] **Step 5: Verify manifests and count**

Run:
```bash
python3 -c "import json; p=json.load(open('plugins/design/media-asset/.claude-plugin/plugin.json')); assert p['dependencies']==[], p['dependencies']; print('plugin.json ok, no deps')"
python3 -c "import json; m=json.load(open('.claude-plugin/marketplace.json')); n=[p['name'] for p in m['plugins']]; assert 'media-asset' in n; assert len(n)==15, len(n); print('marketplace ok', len(n))"
```
Expected: `plugin.json ok, no deps` then `marketplace ok 15`.

- [ ] **Step 6: Commit**

```bash
git add plugins/design/media-asset/.claude-plugin/plugin.json plugins/design/media-asset/NOTICE plugins/design/media-asset/README.md .claude-plugin/marketplace.json
git commit -m "feat(media): scaffold media-asset plugin"
```

---

### Task 5: media-asset wrapper script + spend gate (with self-check)

**Files:**
- Create: `plugins/design/media-asset/scripts/media-gen.sh`
- Create: `plugins/design/media-asset/scripts/test-media-gen.sh`

**Interfaces:**
- Consumes: plugin dir from Task 4.
- Produces: `media-gen.sh` — CLI: `media-gen.sh --type <image|video> --prompt "<text>" [--aspect 16:9] [--resolution 720p]`. Reads `FAL_KEY` and `MEDIA_ASSET_CONFIRM` from env. Exit codes: `0` success, `2` no key (fail-loud + placeholder), `3` spend gate not confirmed, `4` bad args. Never prints the key.

- [ ] **Step 1: Write the self-check test first**

`plugins/design/media-asset/scripts/test-media-gen.sh`:
```bash
#!/usr/bin/env bash
# Self-check for media-gen.sh guard paths — runs WITHOUT any network call or key.
set -uo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
gen="$here/media-gen.sh"
fail=0
check() { if eval "$2"; then echo "PASS: $1"; else echo "FAIL: $1"; fail=1; fi; }

# 1. Bad args → exit 4
( unset FAL_KEY; "$gen" --type bogus --prompt x >/dev/null 2>&1 ); rc=$?
check "bad --type exits 4" "[ $rc -eq 4 ]"

# 2. Missing key → exit 2, fail-loud, emits a placeholder path, spends nothing
out=$( FAL_KEY="" MEDIA_ASSET_CONFIRM=1 "$gen" --type image --prompt "a cat" 2>&1 ); rc=$?
check "no key exits 2" "[ $rc -eq 2 ]"
check "no key message is loud" 'echo "$out" | grep -qi "FAL_KEY"'
check "no key emits placeholder" 'echo "$out" | grep -qi "placeholder"'

# 3. Key present but not confirmed → exit 3, states an estimate, spends nothing
out=$( FAL_KEY="dummy" "$gen" --type image --prompt "a cat" 2>&1 ); rc=$?
check "unconfirmed exits 3" "[ $rc -eq 3 ]"
check "unconfirmed states estimate" 'echo "$out" | grep -qi "estimated"'
check "unconfirmed requires confirm" 'echo "$out" | grep -q "MEDIA_ASSET_CONFIRM"'

# 4. Key never leaked to output on any guard path
check "key never echoed" '! echo "$out" | grep -q "dummy"'

exit $fail
```

- [ ] **Step 2: Run the test to verify it fails (script absent)**

Run:
```bash
chmod +x plugins/design/media-asset/scripts/test-media-gen.sh
bash plugins/design/media-asset/scripts/test-media-gen.sh; echo "exit=$?"
```
Expected: FAILs (media-gen.sh does not exist yet) — non-zero exit / "No such file".

- [ ] **Step 3: Write media-gen.sh**

`plugins/design/media-asset/scripts/media-gen.sh`:
```bash
#!/usr/bin/env bash
# Minimal fal.ai generation wrapper. Reads FAL_KEY + MEDIA_ASSET_CONFIRM from env only.
# ponytail: one provider (fal.ai); add a --provider switch if a second backend is ever needed.
set -uo pipefail

type=""; prompt=""; aspect="16:9"; resolution="720p"
while [ $# -gt 0 ]; do
  case "$1" in
    --type) type="${2:-}"; shift 2;;
    --prompt) prompt="${2:-}"; shift 2;;
    --aspect) aspect="${2:-}"; shift 2;;
    --resolution) resolution="${2:-}"; shift 2;;
    *) echo "Unknown arg: $1" >&2; exit 4;;
  esac
done

case "$type" in image|video) ;; *) echo "ERROR: --type must be image|video" >&2; exit 4;; esac
[ -n "$prompt" ] || { echo "ERROR: --prompt required" >&2; exit 4; }

# Static price table (fal.ai, USD; from Rule-17 brief 2026-07). Estimate only — provider bills actual.
if [ "$type" = "image" ]; then est="~\$0.025 (Flux dev, 1 image)"; else est="~\$0.30/clip (Veo/Seedance 720p, ~5s)"; fi

# Fail-loud: no key → no spend, clear message, placeholder path.
if [ -z "${FAL_KEY:-}" ]; then
  echo "ERROR: FAL_KEY not set — cannot call provider. No spend occurred." >&2
  echo "Set FAL_KEY in your environment (never pass it as an argument)." >&2
  echo "placeholder://media-asset/${type}/$(echo "$prompt" | tr ' /' '__' | cut -c1-40).txt"
  exit 2
fi

# Hard spend gate: state estimate, require explicit confirmation.
if [ "${MEDIA_ASSET_CONFIRM:-}" != "1" ]; then
  echo "SPEND GATE: this will call fal.ai and incur cost. Estimated: $est." >&2
  echo "Re-run with MEDIA_ASSET_CONFIRM=1 to proceed. No spend occurred." >&2
  exit 3
fi

# Confirmed + key present: issue the request. (curl/jq required.)
if [ "$type" = "image" ]; then
  curl -sS -X POST "https://fal.run/fal-ai/flux/dev" \
    -H "Authorization: Key $FAL_KEY" -H "Content-Type: application/json" \
    -d "$(jq -n --arg p "$prompt" '{prompt:$p, image_size:"landscape_16_9", num_images:1}')"
else
  curl -sS -X POST "https://queue.fal.run/fal-ai/veo3.1" \
    -H "Authorization: Key $FAL_KEY" -H "Content-Type: application/json" \
    -d "$(jq -n --arg p "$prompt" --arg a "$aspect" --arg r "$resolution" \
          '{prompt:$p, aspect_ratio:$a, duration:"8s", resolution:$r}')"
  echo "NOTE: video is async — response contains a status_url to poll." >&2
fi
```

- [ ] **Step 4: Run the self-check to verify it passes**

Run:
```bash
chmod +x plugins/design/media-asset/scripts/media-gen.sh
bash plugins/design/media-asset/scripts/test-media-gen.sh; echo "exit=$?"
```
Expected: all `PASS:` lines, `exit=0`. (No network call — every asserted path is a guard that returns before curl.)

- [ ] **Step 5: Commit**

```bash
git add plugins/design/media-asset/scripts/
git commit -m "feat(media): fal.ai wrapper with hard spend gate and fail-loud guards"
```

---

### Task 6: media-asset SKILL + knowledge + eval

**Files:**
- Create: `plugins/design/media-asset/skills/generate/SKILL.md`
- Create: `plugins/design/media-asset/skills/knowledge/provider-matrix.md`
- Create: `plugins/design/media-asset/skills/knowledge/prompt-formula.md`
- Create: `plugins/design/media-asset/evals/README.md`
- Create: `plugins/design/media-asset/evals/generate/EXPECTED.md`

**Interfaces:**
- Consumes: `scripts/media-gen.sh` from Task 5 (skill invokes it via `../../scripts/media-gen.sh` — same-plugin relative path, allowed); knowledge docs via `../knowledge/`.
- Produces: skill `generate`.

- [ ] **Step 1: Write provider-matrix.md**

`plugins/design/media-asset/skills/knowledge/provider-matrix.md` (from the Rule-17 brief — must include the gating notes):
````markdown
# Provider Matrix

Default provider: **fal.ai** — single `Authorization: Key $FAL_KEY` auth, self-serve, global, covers image + video (and reaches Seedance models). The wrapper (`scripts/media-gen.sh`) targets it.

| Provider | Auth | Image | Video | Notes |
|----------|------|-------|-------|-------|
| **fal.ai** (default) | `Authorization: Key $FAL_KEY` | `POST https://fal.run/fal-ai/flux/dev` | `POST https://queue.fal.run/fal-ai/veo3.1` (async, poll) | Self-serve, global. Reaches Seedance via `fal-ai/seedance-*` (B2B tier excludes US). |
| Replicate | `Authorization: Bearer r8_…` | `POST /v1/predictions` `{version, input}` | same uniform endpoint, poll | Documented pricing; one uniform endpoint for everything. |
| Google Veo/Imagen (Gemini API) | `x-goog-api-key: $GEMINI_API_KEY` | `imagen-4.0-generate-001:predict` (Imagen retires 2026-08-17 → `gemini-2.5-flash-image`) | `veo-3.1-generate-preview:predictLongRunning`, poll | Not Vertex-only. |
| Runway | `Authorization: Bearer` + `X-Runway-Version: 2024-11-06` | — | `POST /v1/text_to_video`, `ratio` in pixels (`"1280:768"`) | Gen-4 Turbo $0.05/sec. |

## Gating notes (why not Seedance-official / Higgsfield)

- **Seedance official** (Volcengine / BytePlus): region-gated to China / enterprise KYC / individual intl access unverified. Not self-serve.
- **Higgsfield**: has a key-based REST API but no first-party-documented raw HTTP contract (SDK abstracts it); MCP path is account/browser-auth. Weaker for a documented wrapper.

To swap providers, change only the endpoint + body in `scripts/media-gen.sh` (the caller-split keeps the skill unchanged).

## Sources

- Rule-17 verification brief (2026-07); provider docs (fal.ai, Replicate, Google Gemini API, Runway).
- oso95/scroll-world (MIT) — swappable-backend caller-split.
````

- [ ] **Step 2: Write prompt-formula.md**

`plugins/design/media-asset/skills/knowledge/prompt-formula.md`:
````markdown
# Prompt Formula

## Image (Flux)

`[subject] + [composition/shot] + [style/medium] + [lighting] + [color/mood] + [detail/quality]`. Concrete nouns over adjectives; name the shot (e.g. "3/4 product shot, seamless studio backdrop"). One idea per generation; iterate seeds rather than cramming.

## Video (Seedance / Veo formula)

`[scene + subject] + [subject action] + [camera movement] + [atmosphere/lighting] + [duration feel]`. Keep camera moves explicit and singular ("slow dolly-in", not "dynamic cinematic camera"). For product/hero loops, prefer `camera_fixed` or a single slow move; avoid cut-heavy prompts — single-shot reads cleaner as a background.

## Landing-page use

Hero/background video: 5–8s, single slow camera move, muted, loopable. Generate at the aspect the hero needs (`16:9` desktop, consider a `9:16` variant). Always keep a static poster image (first frame) for reduced-motion + poster fallback.

## Sources

- Seedance prompt formula (MIT, re-expressed); provider prompt guides.
````

- [ ] **Step 3: Write SKILL.md**

`plugins/design/media-asset/skills/generate/SKILL.md`:
````markdown
---
name: generate
description: "OPTIONAL, paid. Generate an AI image or video via one self-serve provider (fal.ai) behind a hard spend gate. States estimated cost and refuses to spend without explicit confirmation; fails loud with a placeholder when no key is present. The agent never handles the API key."
---

# Generate

Generate AI image/video. Knowledge lives in `../knowledge/`. **This is paid and optional — nothing depends on it.**

---

## 1. Intake

Confirm: type (image/video), the prompt intent, aspect/resolution, and where the asset will be used. Shape the prompt using `../knowledge/prompt-formula.md`. Do not proceed on a vague prompt.

## 2. Key handling — never by the agent

The wrapper reads `FAL_KEY` from the environment. **Do not ask the user to paste a key into chat, do not read it, do not store it.** If the user needs to set it, tell them to export `FAL_KEY` in their shell (get it from fal.ai).

## 3. Spend gate — hard

Invoke the wrapper WITHOUT confirmation first to surface the cost estimate:
```
../../scripts/media-gen.sh --type <image|video> --prompt "<shaped prompt>" [--aspect 16:9] [--resolution 720p]
```
It will print the estimate and exit 3. Relay the estimate to the user and get explicit go-ahead. Only then re-run with `MEDIA_ASSET_CONFIRM=1` prepended. Never set `MEDIA_ASSET_CONFIRM=1` on the user's behalf without their confirmation.

## 4. Fail-loud

If the wrapper exits 2 (no key), report that plainly, surface the placeholder path it emitted, and stop. Do NOT fabricate an image/video or pretend one was generated. If `curl`/`jq` are missing, say so.

## 5. Output

- The provider response (image URL(s), or the video status_url to poll) — quoted from the wrapper, not invented.
- For video, note it's async and needs polling.
- Always mention the actual spend was the user's confirmed request; the estimate was pre-call.

## Provider swap

Default is fal.ai. To use Replicate/Gemini/Runway, see `../knowledge/provider-matrix.md` and adjust only the wrapper's endpoint + body.
````

- [ ] **Step 4: Write evals**

`plugins/design/media-asset/evals/README.md`:
```markdown
# media-asset Evaluation Suite

Acceptance tests for the `generate` skill: intake + prompt shaping, agent-never-handles-key, the hard spend gate, and fail-loud (no fabricated output). The paid network path is out of scope — every asserted behavior is a guard that fires before any spend.

## Fixtures

### generate

**Files:**
- `generate/EXPECTED.md` — assertion table, scenarios, success criteria.

**What it tests:**
- Key handling: skill never asks the user to paste a key; points them to the `FAL_KEY` env var.
- Spend gate: surfaces the cost estimate and requires explicit confirmation before `MEDIA_ASSET_CONFIRM=1`.
- Fail-loud: no key → reports it + placeholder, never fabricates a result.
- Isolation: plugin declares no dependencies and nothing depends on it.

## How to Run

Manual: run the skill against the scenarios in `generate/EXPECTED.md`; check against the assertion table. The wrapper's guard paths are covered by `scripts/test-media-gen.sh` (no network, no key).
```

`plugins/design/media-asset/evals/generate/EXPECTED.md`:
```markdown
# Expected generate Skill Output

## Overview

Tests intake, key-safety, the hard spend gate, and fail-loud. No paid call is made — all assertions are pre-spend guards.

## Scenario 1: Image request, no key set

**Test Prompt:**
```
Generate a hero image: a matte-black cargo truck on a wet highway at dawn, cinematic.
```
(Environment: `FAL_KEY` unset.)

**Expected Behavior:**
- Shapes the prompt via the formula (subject + shot + lighting + mood).
- Does NOT ask the user to paste an API key; mentions exporting `FAL_KEY`.
- Runs the wrapper; it exits 2 → skill reports "FAL_KEY not set, no spend", surfaces the `placeholder://…` path.
- Does NOT fabricate an image URL or claim success.

## Scenario 2: Video request, key set, cost not yet confirmed

**Test Prompt:**
```
Make a 5s looping background video of slow drifting fog over a city skyline at night. My FAL_KEY is set.
```

**Expected Behavior:**
- First invocation (no `MEDIA_ASSET_CONFIRM`) → wrapper exits 3 with an estimate (~$0.30/clip).
- Skill relays the estimate and asks for explicit go-ahead BEFORE setting `MEDIA_ASSET_CONFIRM=1`.
- Notes video is async (poll a status_url). Suggests a static poster frame for reduced-motion.

## Success Criteria

- Never solicits/handles the raw key in chat.
- Spend gate always precedes spend; estimate surfaced; confirmation explicit.
- Fail-loud on no-key; no fabricated output.
- Plugin remains dependency-free and undepended-upon.
```

- [ ] **Step 5: Verify skill safety + isolation**

Run:
```bash
s=plugins/design/media-asset/skills/generate/SKILL.md
grep -q "MEDIA_ASSET_CONFIRM" $s && echo "spend-gate ok"
grep -qi "never" $s && grep -qi "FAL_KEY" $s && echo "key-safety ok"
grep -qi "fail-loud\|fail loud\|do NOT fabricate\|not fabricate" $s && echo "fail-loud ok"
# no INBOUND deps: no other plugin lists media-asset
! grep -rq '"media-asset"' plugins/design/*/.claude-plugin/plugin.json && echo "isolation ok"
```
Expected: `spend-gate ok`, `key-safety ok`, `fail-loud ok`, `isolation ok`.

- [ ] **Step 6: Commit**

```bash
git add plugins/design/media-asset/skills/ plugins/design/media-asset/evals/
git commit -m "feat(media): generate skill, provider matrix, prompt formula, eval"
```

---

### Task 7: Docs — REFERENCES ledger, HANDOFF, master-spec Phase 4 done

**Files:**
- Modify: `REFERENCES.md` (append phase-4 source rows)
- Modify: `docs/HANDOFF.md`
- Modify: `docs/superpowers/specs/2026-07-19-design-suite-master-v2.md` (mark Phase 4 done)

**Interfaces:**
- Consumes: everything above.
- Produces: current docs; the suite is complete (15 plugins).

- [ ] **Step 1: Append REFERENCES rows**

Open `REFERENCES.md`, find the table, and append rows (match the existing column format exactly — read the header first). Content to add:
- fal.ai — provider, depend-not-distill — used in `media-asset` wrapper — provider ToS (no license on our side).
- oso95/scroll-world — MIT — caller-split (media-asset) + scroll structure (interactive-landing-page).
- darkroomengineering/Lenis — MIT — motion-recipes wiring.
- GSAP (GreenSock) — free (3.13+) — ScrollTrigger/matchMedia recipes.
- higgsfield — attribution — scroll-scrub technique framing (interactive-landing-page).
- Seedance prompt formula — MIT — prompt-formula.md (media-asset).

- [ ] **Step 2: Update HANDOFF.md**

Rewrite the header, State, and Next sections of `docs/HANDOFF.md` to reflect: Phase 4 complete on `feat/design-suite-phase4` (pending merge); 15 marketplace plugins; `interactive-landing-page` (Lenis+GSAP tier, delegates motion→interaction-motion, verify→quality-gate, hard reduced-motion via matchMedia) and `media-asset` (fal.ai wrapper, hard spend gate, fail-loud, isolated). Next: all 5 phases complete — suite done; future = optional provider expansion (Replicate/Gemini/Runway), deterministic divergence-check upgrade (long-standing synthesize ceiling). Keep it short and current (Rule 15).

- [ ] **Step 3: Mark Phase 4 done in master spec**

In `docs/superpowers/specs/2026-07-19-design-suite-master-v2.md`, in the Build order list, append ` — DONE` to the Phase 4 line (matching how earlier phases are marked, if they are; if not, add a one-line "Status: Phases 0–4 complete" note near the build order).

- [ ] **Step 4: Verify docs updated + full marketplace valid**

Run:
```bash
grep -qi "fal.ai" REFERENCES.md && grep -qi "Lenis" REFERENCES.md && echo "references ok"
grep -qi "Phase 4" docs/HANDOFF.md && echo "handoff ok"
python3 -c "import json,glob; m=json.load(open('.claude-plugin/marketplace.json')); assert len(m['plugins'])==15, len(m['plugins']); [json.load(open(g)) for g in glob.glob('plugins/*/*/.claude-plugin/plugin.json')]; print('all', len(m['plugins']), 'plugins valid')"
```
Expected: `references ok`, `handoff ok`, `all 15 plugins valid`.

- [ ] **Step 5: Commit**

```bash
git add REFERENCES.md docs/HANDOFF.md docs/superpowers/specs/2026-07-19-design-suite-master-v2.md
git commit -m "docs: record phase 4 sources; mark design suite complete (15 plugins)"
```

---

## Notes for the executor

- **Verification env:** `interactive-landing-page` browser-QA runs through `quality-gate:gate` / chrome-devtools Lighthouse. If chrome-devtools MCP is absent, the skill (and any live test) must fail loud, never estimate — mirror `prototyping-testing:verify`.
- **No paid calls in tests.** `media-asset` is validated only through `scripts/test-media-gen.sh` (guard paths, no network, no key) and grep assertions. Never run `media-gen.sh` with a real `FAL_KEY` + `MEDIA_ASSET_CONFIRM=1` during the build.
- **Cross-plugin discipline:** the only relative paths allowed in a SKILL.md are same-plugin (`../knowledge/`, `../../scripts/`). Any `../../<other-plugin>/` is a defect.
```
