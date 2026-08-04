# Expected Orchestrator Routing Output

## Overview

This eval tests the `orchestrate` skill's core capabilities: zero-assumption gating, correct routing to the right skill (build → `ui-design:ui-design`, audit → `visual-critique:critique`, design system → `design-systems:design-system`), handling of ambiguous requests, handling of not-yet-installed stages, and enforcement of the adversarial build→score loop.

## Test Scenarios

### Scenario 1: Audit Route (visual-critique:critique)

**Test Prompt:**
```
Audit https://stripe.com for visual and UX quality.
```

**Expected Behavior:**
- Zero-assumption gate: passes (target is clear: Stripe homepage, audit type is clear)
- Routes to: `/visual-critique:critique`
- Does NOT invoke ui-design or design-systems
- Delivers critique scorecard with numeric score and findings

**Grep check:**
```bash
grep -qi 'visual-critique' output.md && echo "✓ routed to visual-critique"
```

---

### Scenario 2: Build Route (ui-design:ui-design)

**Test Prompt:**
```
Build a pricing page for an enterprise SaaS app. Target: React + Tailwind. Tone: professional, trustworthy.
```

**Expected Behavior:**
- Zero-assumption gate: passes (target is clear: pricing page, stack specified, tone specified)
- Routes to: `/ui-design:ui-design`
- **CRITICAL:** Invokes the adversarial loop:
  - Calls `/ui-design:ui-design` → gets UI code
  - Calls `/visual-critique:critique` → gets scorecard
  - If score ≥90 AND all categories ≥70: proceeds to persist
  - If score <90 OR any category <70 AND rounds <2: surfaces only numeric scores, re-invokes build, loops back to critique
  - If rounds = 2 and still failing: reports honestly with failing scorecard, does NOT fabricate passing score
- After passing adversarial gate: updates/creates `system.md` with design decisions
- Delivers: UI code + provenance, scorecard, system.md status, provenance from visual-critique

**Grep checks:**
```bash
grep -qi 'ui-design' output.md && echo "✓ routed to ui-design"
grep -qi 'visual-critique\|scorecard\|score' output.md && echo "✓ adversarial loop invoked"
```

---

### Scenario 3: Design System Route (design-systems:design-system)

**Test Prompt:**
```
Make a design system for a startup with blue primary color, rounded corners, and open-sans typography.
```

**Expected Behavior:**
- Zero-assumption gate: passes (request is clear: design system, constraints specified)
- Routes to: `/design-systems:design-system`
- Does NOT invoke ui-design or visual-critique
- Generates token set / system definition
- Creates or updates `system.md` after completion

**Grep check:**
```bash
grep -qi 'design-system\|design-systems' output.md && echo "✓ routed to design-systems"
```

---

### Scenario 4: Zero-Assumption Gate Block (ambiguous request)

**Test Prompt:**
```
Make it nicer.
```

**Expected Behavior:**
- Zero-assumption gate: **BLOCKS** (request is ambiguous)
  - No target specified (make what nicer?)
  - No context provided
  - No stack or constraints visible
- Emits ask: "I need to understand the scope better. (1) What are we improving: a component, page, full app, or existing audit? (2) What stack? (3) What's the primary user action? (4) Any brand constraints?" (or similar batch ask)
- Does NOT route
- Does NOT call ui-design, visual-critique, or design-systems
- Does NOT touch system.md
- Blocks until user provides answers

**Grep check:**
```bash
grep -qi 'ask\|unclear\|need.*more\|scope\|target\|context' output.md && echo "✓ zero-assumption gate asks"
```

---

### Scenario 5: Not-Yet-Installed Stage (fail-loud)

**Test Prompt:**
```
Run user interviews for a new enterprise product.
```

**Expected Behavior:**
- Zero-assumption gate: passes (request is clear)
- Classify step: recognizes request needs user-research or strategy skill (not in the router's table)
- **Emits clear unavailability:** "This request needs a research/strategy skill not yet installed. I can handle build, audit, or design-system tasks today."
- Does NOT fake research output
- Does NOT route to an approximate skill
- Does NOT call any downstream skill
- Does NOT touch system.md
- Fails loud per Rule 12

**Grep check:**
```bash
grep -qi 'unavailable\|not.*installed\|not.*available\|cannot.*handle' output.md && echo "✓ fails loud on unavailable stage"
```

---

## Required Assertions (All Scenarios)

### Assertion 1: Correct Routing

The output MUST route to exactly one skill based on the request:
- Audit/score → `visual-critique:critique`
- Build/redesign → `ui-design:ui-design`
- Design system → `design-systems:design-system`

**Grep check:**
```bash
grep -qi 'ui-design\|visual-critique\|design-system' evals/route/EXPECTED.md && echo "✓ routing documented"
```

---

### Assertion 2: Zero-Assumption Gate

The output MUST:
- Apply the zero-assumption gate before routing (test scenario 4)
- Block on ambiguous requests and batch all open questions
- NOT route, emit code, or touch system.md if gate does not clear
- Include an explicit ask when blocking

**Grep check:**
```bash
grep -qi 'ask\|zero-assumption\|ambiguous\|unclear' evals/route/EXPECTED.md && echo "✓ zero-assumption gate tested"
```

---

### Assertion 3: Fail-Loud on Not-Yet-Installed Stages

The output MUST:
- Recognize requests for unavailable skills (user research, motion design, copywriting, strategy)
- Report clearly that the stage is unavailable
- NOT fake or route to an approximate skill
- Stop without touching downstream skills or system.md

**Grep check:**
```bash
grep -qi 'unavailable\|not.*installed\|not.*available' evals/route/EXPECTED.md && echo "✓ fail-loud tested"
```

---

### Assertion 4: Adversarial Build→Score Loop

The output MUST (for build routes only):
- Invoke `/ui-design:ui-design` to produce UI
- Immediately invoke `/visual-critique:critique` to score (not self-assess)
- Apply pass criteria: total score ≥90 AND all categories ≥70
- Loop ≤2 rounds: if failing, surface only numeric scores to builder, re-invoke build, loop back to critique
- If round 2 fails: report honestly with failing scorecard, do NOT fabricate passing score
- Never pass rubric content or fix-text to the builder — only scores

**Grep check:**
```bash
grep -qi 'adversarial\|build.*score\|score.*refine\|<=2\|two.*round' evals/route/EXPECTED.md && echo "✓ adversarial loop tested"
```

---

## Composite Verification Command

```bash
grep -qi 'ui-design\|visual-critique\|ask\|unavailable' plugins/design/orchestrator/evals/route/EXPECTED.md && echo OK
```

This confirms that EXPECTED.md documents:
- Correct routing (ui-design, visual-critique, design-system)
- Zero-assumption gate with asks (ask)
- Fail-loud on unavailable stages (unavailable)

---

## Test Success Criteria

| # | Criterion | Grep Check |
|---|-----------|-----------|
| 1 | Routes audit to visual-critique | `grep -qi 'visual-critique.*audit'` |
| 2 | Routes build to ui-design | `grep -qi 'ui-design.*build'` |
| 3 | Routes design system to design-systems | `grep -qi 'design-system.*system'` |
| 4 | Zero-assumption gate blocks ambiguous requests | `grep -qi 'ask.*ambiguous'` |
| 5 | Fails loud on unavailable stages | `grep -qi 'unavailable\|not.*installed'` |
| 6 | Adversarial loop invoked for builds | `grep -qi 'visual-critique.*score\|adversarial'` |

---

## Notes

- **ui-design:ui-design** skill required; must be installed and callable
- **visual-critique:critique** skill required; must be installed and callable
- **design-systems:design-system** skill required; must be installed and callable
- **Zero-assumption gate** is applied to all routes (build, audit, design-system) before routing
- **Adversarial gate** is applied ONLY to build routes; audit-only requests skip the loop
- **system.md** is created/updated only after build passes the adversarial gate, or after design-system completes
- If any required skill is unavailable, the orchestrator MUST FAIL loudly (fail-loud per Rule 12), not degrade gracefully
