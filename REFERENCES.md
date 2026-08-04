# Design Suite — References Ledger

Single source of truth for **every reference used** in the design-suite, **what we took**
from each, **how it's used**, and its **status**. Living document — update it whenever a new
reference is adopted or a source's content is distilled into the suite. Licenses: distill +
credit, never wholesale-copy; each distilled KB doc also keeps a `## Sources` note, and
`design-core/NOTICE` retains every upstream license notice.

Legend — **Take:** KB (knowledge we read) · Skill (behavior we redesign) · Format (schema) ·
Tool (CLI/deterministic) · Recipe (technique) · Corpus (reference entries) · Asset (media).
**Status:** in-v2 (shipped) · P0 (Phase 0) · later (a stage phase) · optional · research-only.

---

## A. Core design-skill sources

| Source | URL | License | What we took | Take | Used in | Status |
|---|---|---|---|---|---|---|
| **VoltAgent/awesome-design-md** → awesome-claude-design | github.com/VoltAgent/awesome-design-md · awesome-claude-design | MIT | 74–127 brand DESIGN.md as the reference corpus; **design-references:synthesize** blends ≥2 refs per axis (color/type/layout/motion/surface) w/ anti-copy divergence gate (no axis inherited unchanged) + provenance | Corpus/KB | `plugins/design/design-references/knowledge/` (seed 8 in P0, full later); synthesize engine in `design-references:synthesize` | in-v2 → P0 |
| **emilkowalski/skills** (6 skills + STANDARDS/AUDIT/PLAN-TEMPLATE) | github.com/emilkowalski/skills | MIT | motion easings/durations/vocab + `prefers-reduced-motion`; critique/improve behaviors; apple-design principles | KB + Skill | `plugins/design/interaction-motion/knowledge/` (motion-and-animation); visual-critique (P1) | in-v2 |
| **Owl-Listener/designer-skills** (97 skills/9 plugins; 239/88/33 across 5 collections) | github.com/Owl-Listener/designer-skills | MIT © 2026 MC Dean | the 9-stage encoded "what/when/never" rules + skill behaviors | KB + Skill | `plugins/design/{design-research,ux-strategy,prototyping-testing,design-ops,designer-toolkit}/knowledge/` (Phase 3 method plugins) | P1–3 |
| **nutlope/hallmark** (Together AI, 13k★) | github.com/nutlope/hallmark | MIT | 57 slop-test gates → anti-boring guardrail; 20 themes → directions; **extract-DNA** → corpus ingestion; redesign-with-different-fingerprint; slop gates → audit dimensions | KB + Skill | `plugins/design/ui-design/` (taste-rules, design-intelligence), `plugins/design/design-systems/`, the add-a-reference path | P0/P1 (HIGH) |
| **jiji262/claude-design-skill** | github.com/jiji262/claude-design-skill | verify | anti-slop rules + 10-philosophy pack; HTML/deck/proto templates; WebSearch-first product facts | KB + Skill | `taste-rules.md`/`design-intelligence.md`; landing templates; a web-facts build step | later |
| **Anthropic frontend-design** | github.com/anthropics/skills/…/frontend-design | Anthropic | named AI-default looks to avoid; two-pass self-critique; UX writing patterns | KB + Skill | `plugins/design/{design-intelligence.md,designer-toolkit}/` (anti-boring foundations + actionable error copy) | P1–3 |
| **wonjyou/design-audit** | github.com/wonjyou/design-audit | verify | 6-category audit + ASK severity scoring (re-derived from primary Nielsen/Fitts/Hick, not vendored) | KB | `plugins/design/{prototyping-testing,design-research}/` (heuristic methodology, usability rubric) | P1–3 |
| **Dammyjay93/interface-design** | github.com/Dammyjay93/interface-design | verify | 6 encoded directions; `system.md` token persistence | KB + Skill | `design-intelligence.md`; `system-md.md` persistence behavior | P0 (system.md) |
| **julianoczkowski/designer-skills** (8 skills, `design-flow`) | github.com/julianoczkowski/designer-skills | verify | orchestrator pattern (guided/skippable/confirm-between-steps); 8 named philosophies | Skill (pattern) | `plugins/design/orchestrator/` (routes to all 9 method stages) + `ux-strategy` methodology | P3 |

## B. Format + deterministic tooling

| Source | URL | License | What we took | Take | Used in | Status |
|---|---|---|---|---|---|---|
| **google-labs-code/design.md** — format spec + `@google/design.md` CLI | github.com/google-labs-code/design.md · npm `@google/design.md` | Apache-2.0 | the canonical DESIGN.md schema (YAML tokens + `{path.to.token}` + sections); `lint` (deterministic WCAG contrast + broken refs), `export` (Tailwind/DTCG), `diff` (drift), `spec` | Format + Tool | `plugins/design/quality-gate/` (contrast gate + lint), `plugins/design/design-systems/` (synthesis + export) | P0 |

## C. Motion / animation KB

| Source | URL | License | What we took | Take | Used in | Status |
|---|---|---|---|---|---|---|
| **greensock/gsap-skills** (official GreenSock) | github.com/greensock/gsap-skills | verify | authoritative GSAP: core/timelines/ScrollTrigger/plugins/frameworks/perf | KB | `plugins/design/interaction-motion/knowledge/motion-and-animation.md`, `landing-craft.md` | interaction / landing |
| **199-biotechnologies/motion-dev-animations-skill** | github.com/199-biotechnologies/motion-dev-animations-skill | verify | Motion.dev (ex-Framer Motion): 120fps, spring physics, scroll, gestures | KB + Skill | `plugins/design/interaction-motion/knowledge/motion-and-animation.md`; Motion/Framer emit path | interaction |
| **freshtechbro/claudedesignskills** | github.com/freshtechbro/claudedesignskills | verify | 3D/WebGL/animation: Three.js, GSAP, R3F, Framer, Babylon | KB + Skill | interaction + landing 3D/WebGL | interaction / landing |

## D. Landing-page craft

| Source | URL | License | What we took | Take | Used in | Status |
|---|---|---|---|---|---|---|
| **unitedcarriers.com** + `united-carriers.netlify.app/main.js` | unitedcarriers.com/?ref=lapaninja | our R&D | reverse-engineered recipe: Lenis smooth-scroll + GSAP (ScrollTrigger `.from`/stagger/clip-path, easings `circ.inOut`/`power3`) + Barba transitions + Swiper; no-WebGL DOM tier | Recipe | `landing-craft.md` | P0 (KB) / P9 (skill) |
| **oso95/scroll-world** | github.com/oso95/scroll-world | MIT | scroll-scrubbed 3D camera-flight technique (map scroll → video playback), seam crossfade, blob-seeking engine | Recipe + Skill | `interactive-landing-page/` advanced tier | P9 |
| **darkroomengineering/lenis** | github.com/darkroomengineering/lenis | MIT | smooth/inertial scroll library | Recipe (lib) | landing baseline | P9 |
| **GSAP / Barba.js / Swiper** | greensock.com · barba.js · swiperjs.com | libs | animation engine / page transitions / carousels | Recipe (libs) | landing | P9 |
| Codrops/tympanus, devdreaming (GSAP+Lenis tutorials) | tympanus.net/codrops · devdreaming.com | blog | technique references | research | landing R&D | research-only |

## E. Media-asset generation (OPTIONAL — external paid APIs, not core UI logic)

| Source | URL | License | What we took | Take | Used in | Status |
|---|---|---|---|---|---|---|
| **higgsfield-ai/skills** (+ AKCodez, robonuggets community) | github.com/higgsfield-ai/skills | verify + paid API | AI image/video generation (30+ models) — hero imagery, video backgrounds | Asset | `designer-toolkit/` + landing (optional) | optional |
| **Seedance skills** (songguoxs, dexhunter, robonuggets, smixs) | github.com/topics/seedance-2 | verify + paid API | ByteDance video-gen prompts — motion graphics, promo clips; prompt-formula.md distilled into `media-asset` | Asset | `plugins/design/media-asset/knowledge/prompt-formula.md` | optional |
| **fal.ai** | fal.ai | provider ToS (no license on our side) | AI image/video generation API; depend-not-distill (thin ~20-line wrapper, hard spend gate, fail-loud) | Tool (provider) | `plugins/design/media-asset/` (sole provider wrapper; isolated — nothing depends on it) | optional |

*Higgsfield + Seedance are media generators, not UI design. In scope only as an optional,
availability-gated asset step (e.g. the video-flight landing tier scroll-world produces).*

## F. Our own (built this session, absorbed into the suite)

| Source | What it is | → Suite |
|---|---|---|
| **ui-ux-studio v2 — KB** | references-full (74 brands), taste-rules, motion-and-animation, design-intelligence, ux-rubric+Scorecard | → design-references (corpus), ui-design (taste/intelligence), interaction-motion (motion), visual-critique (rubric) |
| **ui-ux-studio v2 — product-and-ux-strategy** | competitive analysis, service/experience maps, IA methodology (Phase 3 migration) | `plugins/design/ux-strategy/knowledge/` |
| **ui-ux-studio v2 — ui-ux-build** | reference-grounded anti-boring builder + zero-assumption gate + contrast self-check | absorbed → `ui-design` (+ combinatorial synthesis) |
| **ui-ux-studio v2 — ui-ux-review** | multi-input audit (URL/screenshot/source/Figma) + 12-category /100 scored mode | absorbed → `visual-critique` |

## H. Landing-page creative/behavioral spine (internal — no new external sources)

The `interactive-landing-page` skill now enforces a 5-gate creative + behavioral spine on every build:
- **Reference-grounded art-direction:** `design-references:ingest` + `design-references:synthesize` (≥2 parents) required before emitting tokens; corpus-only fallback must be flagged.
- **Anti-default guard:** the quality-gate anti-default guard blocks AI-default blue/purple cluster primaries unless an explicit `anti-default-ok` justification is present in the DIRECTION.
- **Behavioral verification:** `quality-gate:behavior` called for interactive interactions (pinned scroll, horizontal scroll); no-browser yields UNVERIFIED, never a fabricated PASS.
- **Forced critique:** `visual-critique:critique --score` called post-build; iterate ≤2 rounds if score < 90.

No external sources added. Behavior encoded in `plugins/design/interactive-landing-page/evals/landing-page/EXPECTED.md` (Scenario 3).

## G. Research-only sources (cited, not distilled)

Julian Oczkowski Medium article (seed) · composio.dev/top-design-skills · superdesign.dev ·
mindstudio.ai · rotbart Medium (screenshot testing) · claudemarketplaces.com ·
ComposioHQ/awesome-claude-skills · travisvn/awesome-claude-skills.

---

## License status

**Confirmed:** MIT — Owl-Listener (© 2026 MC Dean), emil, VoltAgent, nutlope/hallmark,
oso95/scroll-world, darkroomengineering/lenis. Apache-2.0 — google-labs-code/design.md
(© 2026 Google LLC).
**To verify before distilling:** greensock/gsap-skills, motion-dev-animations-skill,
freshtechbro/claudedesignskills, higgsfield-ai/skills + Seedance skills, jiji262,
julianoczkowski, wonjyou/design-audit, Dammyjay93/interface-design.

## Maintenance

When a new reference is adopted: add a row here, add a `## Sources` note in the KB doc that
distilled it, retain its notice in `design-core/NOTICE`, and add it to
`design-core/skills/knowledge/SOURCES-COVERAGE.md` (the fail-loud coverage check). Nothing is
used without an entry here (Rule 12 — no silent adoption).
