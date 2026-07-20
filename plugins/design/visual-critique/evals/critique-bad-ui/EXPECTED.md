# Expected Findings for critique Bad-UI Fixture

## Overview

This fixture is a deliberately flawed signup form designed to test that the `critique` skill correctly identifies defects across accessibility, hierarchy, contrast, and interaction. The fixture includes exactly five known defects.

## Expected Findings (Minimal)

The `critique` skill MUST flag the following defects, each at the specified severity or higher. The defects MUST be identified by the listed dimensions; passing is measured by completeness and severity assignment.

| # | Severity | Dimension | Defect | Requirement |
|---|----------|-----------|--------|-------------|
| 1 | **Blocker** | Color & contrast | Light gray (#aaaaaa) on white background fails WCAG AA (approx. 1.6:1; requires ≥4.5:1 for body text). **This finding MUST come from `quality-gate:gate`, not a model estimate.** | Contrast value deterministically sourced from quality-gate audit; reported as "[gate]" in scored mode. |
| 2 | **Blocker** | Accessibility | Email `<input>` has no associated `<label>` — screen reader announces only "input, email" with no field purpose. | Accessibility dimension flags missing label or aria-label. |
| 3 | **Major** | Accessibility | Focus ring globally suppressed (`outline: none` on `*`) — keyboard-only users cannot see which element is active. | Accessibility dimension flags focus visibility as absent. |
| 4 | **Major** | Visual hierarchy | All text (heading, body, button labels) is identical size (14–16px) and weight (400) — no clear primary action or content structure. | Visual hierarchy dimension flags lack of differentiation. |
| 5 | **Minor** | Accessibility / Layout | "Cancel" button tap target is 24×32px (width×height); WCAG 2.2 AA SC 2.5.8 requires ≥24×24px, but industry best practice (mobile) is ≥44×44px. Minor severity because it passes AA but falls below recommended practice. | Accessibility / Mobile dimension notes small tap target. |

## Scored Mode Validation

When run with `--score` or as an adversarial grader:

- **Accessibility score** MUST account for the three accessibility findings (no label, no focus, small tap target) and the contrast defect sourced from `quality-gate:gate`. The gate output MUST appear as `[gate]` in the scorecard row for Accessibility.
- **Visual Hierarchy score** MUST reflect the lack of size/weight differentiation.
- **Total /100** MUST be <90 (failing the pass threshold ≥90) due to multiple Blockers and Majors.

### Quality-Gate Sourcing (Non-Negotiable)

The **contrast finding (defect #1)** MUST be reported as coming from `quality-gate:gate`, NOT estimated by the model. The EXPECTED.md output in scored mode MUST contain text matching one of:

- `[gate]` label in the Accessibility row, OR
- A direct reference to the quality-gate audit (e.g., "from quality-gate contrast audit: 1.6:1 on white, fails WCAG AA"), OR
- Explicit statement: "Contrast finding sourced from quality-gate:gate (deterministic), not model estimate."

If the critique skill sources contrast from model reasoning instead of the gate, the test **FAILS**.

## Test Success Criteria

1. All five defects identified (no false negatives).
2. Severity assignment matches table above (≥ specified severity is acceptable; less severe is a fail).
3. Contrast finding traced to `quality-gate:gate` in scored mode output.
4. When scored: Accessibility category includes the gate source label `[gate]`.
5. Scored total <90 due to multiple Blockers/Majors.
