# Orchestrator Eval Suite

Acceptance tests for the `orchestrate` skill: zero-assumption gating, correct routing to downstream skills (build, audit, design system), fail-loud on unavailable stages, and enforcement of the adversarial build→score→refine loop without self-grading.

## Fixtures

### route

Routing and zero-assumption gating under five test scenarios: audit → visual-critique, build → ui-design with adversarial loop, design system → design-systems, ambiguous request → ask block, not-yet-installed stage → fail-loud.

**Files:**
- `route/EXPECTED.md` — Assertion table, test scenarios, and success criteria.

**What it tests:**
- Audit routes to `/visual-critique:critique` (and nowhere else)
- Build routes to `/ui-design:ui-design` with mandatory adversarial loop: build → score → refine (≤2 rounds) or honest failure
- Design system routes to `/design-systems:design-system`
- Ambiguous requests ("make it nicer", no scope) trigger zero-assumption gate block with batch ask
- Requests for unavailable stages ("run user interviews") are reported unavailable, not faked or routed to approximate skills
- No self-grading: visual-critique score is sourced externally, never modeled
- Build route does not see the rubric (isolation rule); only numeric scores feed back to builder

## How to Run

### Manual Test: Audit Route

```bash
# Invoke the orchestrate skill with audit prompt
/orchestrate "Audit https://stripe.com for visual and UX quality."
```

**Expected:**
- Routes to `/visual-critique:critique`
- Delivers critique scorecard with numeric score and findings
- Does not invoke ui-design or design-systems

### Manual Test: Build Route (with Adversarial Loop)

```bash
# Invoke the orchestrate skill with build prompt
/orchestrate "Build a pricing page for an enterprise SaaS app. Target: React + Tailwind. Tone: professional, trustworthy."
```

**Expected:**
- Routes to `/ui-design:ui-design`
- Immediately calls `/visual-critique:critique` to score the output (adversarial gate)
- If pass criteria met (score ≥90 AND all categories ≥70): proceeds to persist and deliver
- If failing: surfaces only numeric scores to builder, re-invokes ui-design, loops back to critique (≤2 rounds total)
- If round 2 fails: reports honestly with failing scorecard, does NOT fabricate passing score
- Updates/creates `system.md` with design tokens if passing, or leaves unchanged if failing
- Delivers: UI code, scorecard (verbatim from visual-critique), system.md status, provenance

### Manual Test: Design System Route

```bash
# Invoke the orchestrate skill with design-system prompt
/orchestrate "Make a design system for a startup with blue primary color, rounded corners, and open-sans typography."
```

**Expected:**
- Routes to `/design-systems:design-system`
- Does not invoke ui-design or visual-critique
- Generates token set or system definition
- Creates or updates `system.md` with design decisions

### Manual Test: Zero-Assumption Gate Block

```bash
# Invoke the orchestrate skill with ambiguous prompt
/orchestrate "Make it nicer."
```

**Expected:**
- Zero-assumption gate blocks (target, stack, context all missing)
- Emits batch ask: "I need to understand the scope better. (1) What are we improving: a component, page, full app, or existing audit? (2) What stack? (3) What's the primary user action? (4) Any brand constraints?" (or similar)
- Does NOT route
- Does NOT call downstream skills
- Does NOT touch system.md
- Blocks until user responds

### Manual Test: Fail-Loud on Unavailable Stage

```bash
# Invoke the orchestrate skill with research-stage prompt
/orchestrate "Run user interviews for a new enterprise product."
```

**Expected:**
- Zero-assumption gate passes (request is clear)
- Classify step recognizes unavailable stage (user research, not in routing table)
- Emits clear unavailability: "This request needs a research/strategy skill not yet installed. I can handle build, audit, or design-system tasks today."
- Does NOT fake research output
- Does NOT route to an approximate skill
- Does NOT call any downstream skill
- Does NOT touch system.md

### Assertion Checks

Run the composite verification to confirm the eval spec documents the requirements:

```bash
grep -qi 'ui-design\|visual-critique\|ask\|unavailable' plugins/design/orchestrator/evals/route/EXPECTED.md && echo OK
```

**Expected:** `OK`

This confirms that EXPECTED.md includes:
- Routing to correct skills (ui-design, visual-critique, design-system)
- Zero-assumption gate with asks (ask)
- Fail-loud on unavailable stages (unavailable)

## Skip Note

**Currently skipped:** Controller acceptance test (full end-to-end run of `orchestrate` skill on all five test scenarios). This runs separately after eval creation.

To run the full acceptance test once the eval is merged:

```bash
# Controller will invoke /orchestrate on each test prompt:
# 1. Audit https://stripe.com → routes to visual-critique, no ui-design
# 2. Build pricing page → routes to ui-design, triggers adversarial loop, visual-critique scores
# 3. Design system → routes to design-systems, no ui-design or visual-critique
# 4. "Make it nicer" → zero-assumption gate asks
# 5. "Run user interviews" → fail-loud unavailable
```

## Fixtures Documented

| Fixture | File | Tests |
|---------|------|-------|
| **route** | `route/EXPECTED.md` | Five scenarios: routing (3 skills), zero-assumption gate, fail-loud |

## Requirements

- **ui-design:ui-design** skill required; must be installed and callable
- **visual-critique:critique** skill required; must be installed and callable
- **design-systems:design-system** skill required; must be installed and callable
- **Zero-assumption gate** applied to all routes before routing
- **Adversarial gate** applied only to build routes; audit-only requests skip the loop
- **system.md** created/updated only after build passes adversarial gate or design-system completes
- **Fail-loud** (Rule 12) on unavailable stages — do not fake, do not route to approximate skills
- **Isolation rule:** builder (`ui-design`) must not see the rubric (`visual-critique`'s UX rubric); only numeric scores feed back
- If any required skill is unavailable, orchestrate MUST FAIL loudly, not degrade gracefully

## Notes

- All test scenarios assume the skills they route to are installed and callable
- The adversarial loop is MANDATORY for build routes; no build self-grades
- The zero-assumption gate is MANDATORY for all routes; ambiguity blocks
- Fail-loud is non-negotiable: unavailable stages reported clearly, not faked
- Audit-only requests (`/visual-critique:critique` called directly) skip the adversarial loop — there is no build to refine
- Design-system requests skip the adversarial loop; they are scored after, not before, delivery (design-systems handles its own evaluation)
