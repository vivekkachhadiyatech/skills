---
name: orchestrate
description: "Entry point for the design suite. Runs a zero-assumption gate, scans project design context, routes to the right skill (build → ui-design:ui-design, audit/score → visual-critique:critique, design system → design-systems:design-system), enforces the adversarial build→score→refine loop so nothing self-grades, and persists decisions to system.md. Start here for any design request."
---

# Orchestrate

Design-suite entry. Routes, enforces the adversarial gate, persists decisions.
Read `../knowledge/system-md.md` before touching any project file.

---

## Zero-assumption gate

Before routing to any skill — build, audit, or system — assess confidence in the request.

**If <100% confident OR any required detail is missing:** batch all open questions into
one ask (3–5 questions max). Block until answered. Do not route, emit code, or touch
`system.md` until all blockers are resolved.

Common blockers:
- What is the target (component, page, full app, audit of existing UI, design system)?
- Stack / framework (default: React + Tailwind if the project has no `system.md`)?
- Existing design tokens or `system.md`?
- Primary user action / success state?
- Brand constraints (color, type, tone)?

This gate applies to every route — build, audit, and design-system alike.

---

## Design-context scan

After the gate clears:

1. Look for `system.md` at the project root (fallback: `docs/system.md`).
2. Read it following the rules in `../knowledge/system-md.md`.
   - Present: extract active tokens, components, constraints, locked decisions.
     Surface them to the building skill. The building skill conforms; it does not
     re-derive from scratch.
   - Absent: greenfield. Let `/ui-design:ui-design` or `/design-systems:design-system`
     synthesize. Record their output in `system.md` after the build.
3. Never invent constraints not in `system.md`. Missing = open decision.

---

## Classify + route

Classify the request into exactly one of the following routes. If ambiguous, re-ask
(zero-assumption gate) before routing.

| Request type | Route |
|---|---|
| Build or redesign a UI (component, page, app) | `/ui-design:ui-design` |
| Audit, score, or critique an existing UI | `/visual-critique:critique` |
| Create or extend a design system / token set | `/design-systems:design-system` |
| User research, personas, journey mapping, interviews, usability testing | `/design-research:discover` |
| UX strategy, competitive analysis, information architecture, design principles | `/ux-strategy:ux-strategy` |
| Prototyping or interactive mock-up | `/prototyping-testing:prototype` |
| Heuristic evaluation | `/prototyping-testing:heuristic-eval` |
| Motion design or animation | `/interaction-motion:motion` |
| Developer handoff or spec export | `/design-ops:handoff` |
| Design debt audit or clean-up | `/design-ops:design-debt` |
| Design rationale, deck, case study, or UX writing | `/designer-toolkit:toolkit` |
| Premium scroll-motion / interactive landing page | `/interactive-landing-page:landing-page` |
| Real-time 3D / WebGL scroll landing page (Three.js) | `/interactive-landing-page:landing-3d` |
| AI image/video media asset (paid, optional) | `/media-asset:generate` |

**Unroutable requests:** if the request needs a stage not in the table above — say so
clearly and stop. Do not fake the output, do not route to an approximate skill (Rule 12).
Example response: "This request doesn't map to an installed design stage. I can handle
build, audit, design-system, research, strategy, prototyping, motion, handoff, toolkit,
interactive-landing-page, or media-asset tasks."

---

## Adversarial gate

Any UI produced by `/ui-design:ui-design` must be scored by `/visual-critique:critique`
before delivery. The builder never self-grades.

**Isolation rule:** the builder (`ui-design`) must not see the rubric
(`../knowledge/ux-rubric.md` in the `visual-critique` plugin). Do not pass rubric
content into the build prompt. The gate is adversarial; the scorer is independent.

**Pass criteria:** total score ≥ 90/100 AND no individual category < 70.

**Loop (≤ 2 refinement rounds):**

1. Call `/ui-design:ui-design` → produce UI.
2. Call `/visual-critique:critique` on the output → get scorecard.
3. If pass criteria met → proceed to `## Persist`.
4. If not:
   - If rounds < 2: surface specific failures to the builder (score only, no rubric
     wording). Pass ONLY the failing category names and their numeric scores (e.g.,
     `Accessibility: 62, Contrast: fail`) — never any quotes, descriptions, fix-text,
     or wording copied from the rubric document. The builder fixes from the scores;
     it never reads the rubric. Call `/ui-design:ui-design` again with the targeted
     deltas. Go to step 2.
   - If rounds = 2 and still failing: **stop and report honestly.** Deliver the best
     output so far, the scorecard, and the specific categories that did not pass.
     Do not fabricate a passing score.

Audit-only requests (`/visual-critique:critique` called directly) skip this loop —
there is no build to refine, only a report to deliver.

---

## Persist

After a successful build (adversarial gate passed, or design-system skill completed):

1. Diff new decisions against the current `system.md` (per `../knowledge/system-md.md`).
2. Update only the changed sections. Do not rewrite unchanged entries.
3. Prune stale entries only when the build explicitly replaces them.
4. Write back. If `system.md` does not yet exist, create it at the project root.

Do not persist if the adversarial gate loop ended in an honest failure report —
partial, unverified decisions should not enter the ground truth.

---

## Deliver

**Pre-review gate (blocking for any built UI).** Do NOT present a build to the user "for review"
until it has passed **real visual QA** (`quality-gate/knowledge/visual-qa.md`): rendered + captured
on a real browser — static composition at ≥3 widths, every animated beat as a still (via a state
hook, not a frozen rAF-throttled frame), an FPS trace, and the fallback frame. If that could not be
done, deliver an explicit **UNVERIFIED** verdict naming what's unchecked and the user capture needed
— never a silent "looks good." For a premium or 3D/motion build, UNVERIFIED is a blocker: say so.

Return to the user:

1. **UI output** — code, tokens, or design-system file, as appropriate to the route.
   Include the **visual-QA verdict** (PASS with what was captured/measured, or UNVERIFIED + reason).
2. **Provenance** — which skills were called, in order; how many refinement rounds.
3. **Scorecard** — the `/visual-critique:critique` output (categories + total). Include
   even on pass so the user can see the margin.
4. **system.md status** — created / updated / unchanged, and what changed.

For honest-failure reports: include all four points, label the scorecard as failing,
and list which categories did not meet the threshold.
