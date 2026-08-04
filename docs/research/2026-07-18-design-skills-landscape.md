# Design-Skills Landscape — Market R&D + Landing-Page Craft Decode

**Date:** 2026-07-18
**Method:** deep-research workflow (20 sources, 25 claims adversarially verified — 23 confirmed / 2 killed) + live static reverse-engineering of a reference landing page.
**Purpose:** inform a consolidated "design" skill (orchestrator + sub-skills) spanning all nine design-process stages, working with any UI input, and able to produce premium interactive landing pages.

---

## 1. Market map — AI design skills for coding agents (2026)

Three tiers. Confidence high unless noted (primary-source READMEs/SKILL.md, mostly 3-0 adversarial votes).

| Skill / collection | License | Stages covered | Taste grounding | Audits UI? | Generates landing pages? |
|---|---|---|---|---|---|
| **Owl-Listener/designer-skills** (97 skills, 30 cmds, 9 plugins) | MIT (© 2026 MC Dean) | **All 9** (research, systems, strategy, ui, interaction, proto-test, ops, toolkit, visual-critique) | Encoded rules — "taste made legible" | ✅ 7-critique + heuristic eval + system audit | ❌ not its focus |
| **julianoczkowski/designer-skills** (8 skills, `design-flow` orchestrator) | (verify) | brief→IA→tokens→build→review | Encoded — 8 named philosophies (Rams/Swiss/Brutalist…) | ✅ code + screenshot | 🟡 builds, not premium-interactive |
| **jiji262/claude-design-skill** | (verify) | ui-design + landing/deck/proto | Anti-slop rules + 10-philosophy pack + **live WebSearch (facts)** | ❌ generative-only | ✅ but **HTML artifacts, not production frameworks** |
| **Anthropic frontend-design** | (Anthropic) | ui aesthetic only | Encoded anti-default (names cream-serif, acid-green) + 2-pass self-critique | ❌ (critiques own plan) | 🟡 generative |
| **emilkowalski/emil-design-eng** | MIT | interaction/animation only | Encoded quant rules (durations, easing curves) | ✅ Before/After/Why table | ❌ teaching snippets only |
| **VoltAgent/awesome-claude-design** (68 DESIGN.md) | MIT | systems/ui only | Encoded token+rule+rationale | ❌ | 🟡 single-shot system |
| **wonjyou/design-audit** | (verify) | visual critique only | — | ✅ **screenshot + Figma only** (no live URL / source) | ❌ audit-only |
| **Dammyjay93/interface-design** | (verify) | ui + token persistence | 6 encoded directions; persists to `system.md` across sessions | ❌ (audit claim refuted 0-3) | 🟡 |

**Naming-collision caveats (verified):** (1) "designer-skills" = TWO different repos — julianoczkowski (8 skills, backs the Medium article) vs Owl-Listener (97 skills); (2) "frontend-design" = both Anthropic's official skill AND julianoczkowski's (8 philosophies) — not the same; (3) the seed's "awesome-design-md" is now VoltAgent/**awesome-claude-design** (68 DESIGN.md, hosted off-repo at getdesign.md).

**Refuted / excluded (adversarial):** (a) an over-scoped stage-boundary claim about Anthropic frontend-design (1-2); (b) that Dammyjay93/interface-design exposes `/design-review` + `/design-deslop` UI-audit commands — no evidence it audits URLs/screenshots/Figma/source (0-3).

---

## 2. The capability gap nobody fills (verified, high-confidence)

**No single option covers all three at once: 9-stage breadth + audits ANY-input UI + generates production-grade interactive landing pages.**
- Breadth exists (Owl-Listener) but not premium interactive/animated output.
- Best generator (jiji262) is **HTML-artifact-only** and doesn't audit.
- Audit tools (design-audit) take **only screenshots/Figma — not live URLs or source**.
- Taste is **almost universally encoded rules**; only jiji262 uses live web, and only for *facts*, not aesthetics. No head-to-head evidence that a live-inspiration corpus beats encoded rules for premium craft (open question).

---

## 3. Where our shipped `ui-ux-studio` v2 already sits

**Ahead of market** on the hardest-to-replicate axes:
- **Multi-input audit front door** (URL / screenshot / source / Figma) — nobody else does live-URL + source; design-audit stops at screenshot+Figma. ✅
- **Reference-pack grounding** (74 brand DESIGN.md distilled offline + fetch-on-demand) — market is almost all encoded-rules. ✅
- **Scored adversarial review (12-cat /100) + zero-assumption gate** — not seen in any surveyed skill. ✅

**Behind** on:
- **9-stage breadth** — we cover ui-design / interaction / visual-critique / partial ux-strategy; missing first-class design-research, prototyping-testing, design-ops, designer-toolkit (Owl-Listener's edge).
- **Production interactive landing pages** — builder emits strong single-file/React but not a motion-engine + smooth-scroll premium tier.

---

## 4. Landing-page craft decode — unitedcarriers.com/?ref=lapaninja

Reverse-engineered from the site's own `main.js` (49KB custom code) + HTML. **This was the deep-research open item — now closed.**

**Base:** Webflow shell, but `data-w-id` count = **0** → Webflow's native IX2 animations are **disabled**; all motion is hand-coded GSAP. (Webflow for layout/CMS, custom code for motion — the premium move.)

**Interaction stack (ref counts in `main.js`):**
| Lib | Refs | Role |
|---|---|---|
| **Lenis** | 27 | smooth/inertial scroll — the signature buttery feel |
| **GSAP** | core + many `.from()` | animation engine, scroll-triggered reveals |
| **Barba.js** | 16 | SPA page transitions (no white-flash reload) |
| **ScrollTo** | 28 | anchor/section scroll wired into Lenis |
| **Observer / IntersectionObserver** | 15 / 3 | scroll-triggered entrance animations |
| **Swiper** | 3 | carousels/sliders |
| **clipPath** | 2 | mask/wipe reveals |

**Motion signature (actual easings in the code):** `circ.inOut`, `power3.inOut`, `power3.out`, `power2.out`, `sine.inOut`, `power1.out` + `stagger`. = **weighty, smooth, sequenced** — long easings (not the default `power1`), staggered `.from()` entrances, clip-path heading wipes. **No WebGL/Three/Canvas** — pure DOM+GSAP, fully reproducible without shaders.

**Reproduction recipe (for an interactive-landing-page sub-skill):**
1. **Lenis** smooth-scroll baseline.
2. **GSAP + ScrollTrigger** entrance reveals — `.from()` + `stagger`, easings biased to `circ.inOut`/`power3`, clip-path wipes for headings.
3. **Barba** (or Next.js route transitions) for no-flash page changes.
4. **Swiper** for carousels.
5. `prefers-reduced-motion` kill-switch (emil's quant rules: <300ms UI, 100–160ms feedback, ease-out not ease-in) — the thing showcase sites often skip.

---

## 5. Recommendation (medium-confidence — a proposal synthesized from verified strengths)

**Extend `ui-ux-studio` rather than rebuild** — we already own the hardest parts (multi-input audit, reference pack, scored review, zero-assumption gate).

- **Orchestrator + sub-skills** modeled on julianoczkowski's `design-flow` (guided, skippable, confirm-between-steps), reusing Owl-Listener's "write the judgment down" encoded-rules for the missing stages.
- **Clone Owl-Listener (MIT)** as a KB/reference to fill design-research, prototyping-testing, design-ops, designer-toolkit — distill into our knowledge docs with attribution (as we did for emil + awesome-design-md).
- **Keep our multi-input audit front door** (extend nothing needed — we already beat the market's screenshot/Figma-only audit).
- **New `interactive-landing-page` sub-skill** — production framework + the Lenis/GSAP/Barba/Swiper recipe above + emil motion rules + required real-browser verification.
- **Hybrid taste grounding** — our reference pack + encoded anti-slop rules (Anthropic + jiji262) + live WebSearch for product facts (jiji262).
- **`system.md` token persistence** (Dammyjay93) so decisions survive across sessions — prevents drift.

---

## 6. Open questions (carry into design)

1. Production-grade vs HTML-artifact: no verified skill reliably ships real Next.js/React (with deps) interactive pages — the demo→production gap is unmeasured.
2. Does a live-inspiration corpus actually beat encoded rules for premium craft? No head-to-head evidence.
3. Reliable pipeline to audit a LIVE URL (rendered DOM + computed styles + interaction) vs a static screenshot — largely unaddressed in market.
4. Licenses to re-verify before cloning/distilling: julianoczkowski/designer-skills, jiji262, wonjyou/design-audit, Dammyjay93 (Owl-Listener = MIT confirmed; emil = MIT; VoltAgent = MIT).

---

## Sources (primary unless noted)
- github.com/Owl-Listener/designer-skills (MIT, © 2026 MC Dean)
- github.com/julianoczkowski/designer-skills · medium.com/@julian.oczkowski (blog)
- github.com/jiji262/claude-design-skill
- github.com/anthropics/skills/.../frontend-design/SKILL.md
- github.com/emilkowalski/skills/.../emil-design-eng/SKILL.md
- github.com/VoltAgent/awesome-claude-design
- github.com/wonjyou/design-audit · github.com/Dammyjay93/interface-design
- unitedcarriers.com/?ref=lapaninja + united-carriers.netlify.app/main.js (reverse-engineered)
- Landing craft: github.com/darkroomengineering/lenis, Codrops/tympanus GSAP+Lenis (2026)
