# Third-Party Notices

This repo is MIT-licensed (see `LICENSE`). It references and, where noted, distills or vendors
third-party work. This file tracks provenance and license obligations so the project stays
clean as an open-source release.

## Vendored / distilled (permissive — OK to include, keep attribution)

| Source | License | How used |
|--------|---------|----------|
| emilkowalski/skills | MIT | Motion easing/timing + reduced-motion patterns → `interaction-motion` knowledge |
| VoltAgent/awesome-design-md | MIT | Distilled brand vibe summaries → `design-references` corpus (summaries, not wholesale docs) |
| greensock/gsap-skills | — (patterns) | GSAP `.from()`/timeline/ScrollTrigger usage patterns → `interaction-motion` |
| 199-biotechnologies/motion-dev-animations-skill | — (patterns) | Motion.dev component-animation patterns → `interaction-motion` |
| Taste Skill (tasteskill.dev) | MIT | External taste rubric — cross-check reference only, NOT vendored |
| Three.js (mrdoob/three.js) | MIT | Loaded via CDN in `landing-3d` output; not vendored into this repo |
| React Three Fiber, drei, @react-three/a11y (pmndrs) | MIT | Referenced for the R3F path in `landing-3d` knowledge |
| @14islands/r3f-scroll-rig | MIT | Referenced for scroll-synced R3F |
| anomalyco/browser-control | MIT | Optional headless Playwright driver for `quality-gate:behavior` |
| oso95/scroll-world | MIT | Swappable-backend caller-split pattern; pre-rendered scroll-video reference |

## Proprietary — free to USE, must NOT be vendored as OSS

| Source | Terms | Rule |
|--------|-------|------|
| **GSAP + ScrollTrigger/ScrollSmoother** (Webflow/GreenSock) | 100% free for all use incl. commercial, but **proprietary license** | Load from npm/CDN in emitted output. **Do NOT copy GSAP source into this repo.** Prefer Motion.dev (MIT) where an OSS license is required. |

## Paid runtime services — behind the `media-asset` spend gate (no key handled by the agent)

| Service | Terms | Rule |
|---------|-------|------|
| fal.ai (Flux, Veo, **Seedance 2.0**) | Paid per call | `media-asset:generate` only, hard spend gate |
| Higgsfield | Paid API | Reach equivalents via fal.ai/Replicate; spend gate |
| Motion.dev "AI Kit" | Paid | Not used; MIT docs only |
| MotionSites paid prompts | Paid | Not wrapped; free templates usable as inspiration only |

Facts above were verified via the deep-research run (2026-07-22); see `docs/` if a dated brief is kept.
