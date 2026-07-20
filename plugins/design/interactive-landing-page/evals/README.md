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
