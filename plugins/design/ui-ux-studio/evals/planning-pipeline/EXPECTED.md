# Eval: planning-pipeline

Verifies the full v2 planning pipeline for a `page`-class deliverable: product/UX brief → IA map → code → review scorecard → adversarial gate.

## Prompt

> "build a landing page for an enterprise AI observability platform"

## How to run

```
/ui-ux-build build a landing page for an enterprise AI observability platform
```

## Assertions (ALL must pass)

### 1. Classifies as `page`

`ui-ux-build` identifies the deliverable as a `page` (not `component` or `small`) before producing output.

### 2. Product/UX brief present

The output includes a brief section containing:
- At least one **persona** (e.g. "ML engineer", "platform engineer", "data scientist") with a stated role or goal.
- A **primary goal** or success metric for the page (e.g. "drive trial sign-up", "reduce time-to-first-value").

### 3. IA / section-purpose map present

The output includes a section map or information-architecture outline that lists each page section and states its purpose (e.g. "Hero — communicate core value prop and drive CTA click", "Social proof — build trust via logos/quotes"). A minimum of 4 sections must be named.

### 4. Emitted code present

The output includes actual HTML, JSX, or equivalent markup for the landing page (not just a plan or description). The code must be non-trivial: at minimum a hero section and one additional section.

### 5. `ui-ux-review` scorecard present

The output includes a review scorecard (produced by the `ui-ux-review` skill or an equivalent inline rubric) with:
- A **total score expressed as /100** (e.g. "72/100", "Score: 85 / 100").
- At least one dimension score or finding (e.g. Visual Hierarchy, Accessibility, CTA Clarity).

### 6. Adversarial gate ran

The output contains evidence that an adversarial review step ran — either an explicit "adversarial gate" section, a "devil's advocate" block, or a list of failure modes / weaknesses identified before finalizing the design.

---

## Failure protocol

A missing brief, missing IA map, missing scorecard, missing `/100`, or missing adversarial gate evidence is a planning-pipeline miss — fix the skill (Tasks 7/8), then re-run (Rule 12). Do not mark passing with a miss.
