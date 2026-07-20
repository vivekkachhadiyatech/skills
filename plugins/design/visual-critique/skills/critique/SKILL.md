---
name: critique
description: "Use to review, audit, or critique a given UI/UX — live URL/localhost, screenshot, source, or Figma — for a prioritized findings table and/or a 12-category /100 score. Contrast and accessibility come from quality-gate (deterministic), only judgment dimensions are model-scored. Not for building UI (use ui-design)."
---

# Visual Critique

Structured audit of any UI input. Rubric and Scorecard live in `../knowledge/ux-rubric.md` — do not answer from memory.

## Input router

Determine input type from the argument and route deterministically:

- **URL** (`http://`, `https://`, `localhost`) → Claude-in-Chrome MCP: call `navigate` then `computer` (screenshot) then `read_page` (computed DOM/styles).
  - If Claude-in-Chrome MCP is unavailable: stop, tell the user, and ask for a screenshot instead. Do not guess from the URL.
- **Image path** (`.png`, `.jpg`, `.jpeg`, `.webp`, `.gif`) → `Read` the image file and critique it visually.
- **Figma URL** (`figma.com`) or file key → Figma MCP: `get_design_context`, `get_screenshot`, `get_variable_defs`.
  - If Figma MCP is unavailable: stop, tell the user, and ask for an exported screenshot + design tokens instead.
- **Code path or directory** → `Read`/`Grep`/`Glob` the component and CSS/styling files to review structure, class usage, and computed token values.
  - **For HTML/CSS source in scored mode:** when deterministic contrast is required, bridge to `quality-gate:gate` via one of two paths:
    1. Serve locally: start `python3 -m http.server <port>` from the source directory, then pass `http://localhost:<port>/<file>.html` to `quality-gate:gate` (Lighthouse audit).
    2. Extract to DESIGN.md: if the source is framework/component code (not directly servable), extract concrete color pairs into a minimal `components` block and gate via `quality-gate:gate` (dmd lint).
  - If neither bridge is possible (no Chrome/MCP for serving AND not extractable to design tokens), mark contrast/accessibility dimensions **UNSCORED** — never model-estimate.

Never fall back silently to a different branch — surface MCP unavailability explicitly.

## Rubric

Read `../knowledge/ux-rubric.md` in full. Evaluate the input against **every dimension** defined there. Do not skip dimensions; mark them N/A only when genuinely inapplicable to the input type.

**Contrast and accessibility dimensions are scored from `quality-gate:gate` output, not estimated by the model — see `## Scored mode` for the full protocol.**

## Output

Produce a findings table sorted descending by severity (Blocker → Major → Minor → Nit), using the scale defined in `../knowledge/ux-rubric.md` `## Severity scale`:

| # | Severity | Dimension | Location | Problem | Fix |
|---|----------|-----------|----------|---------|-----|
| 1 | Blocker | … | … | … | … (specific value/prop, not "improve it") |

Rules for the Fix column: give concrete values, CSS properties, or token names — never vague advice like "improve spacing" or "better contrast". Example: "Change `color: #9ca3af` → `#6b7280` (contrast 4.8:1 on white)" or "Set `gap: 8px` → `gap: 16px`".

Close with a 2–3 line summary naming the top recurring themes across all findings.

## Scored mode

Triggered when the user passes `--score` OR when this skill is invoked as an adversarial grader.

**Behavior:**

1. Read `../knowledge/ux-rubric.md` `## Scorecard` — the single source of truth for the 12 categories, weights, band guide, and pass threshold. Do not restate them here.

2. **Quality-gate protocol (mandatory before scoring):**
   - **For Accessibility (category 4) and Color/contrast (part of category 4, and all contrast findings):** invoke the `quality-gate:gate` skill on the input's design tokens / DESIGN.md, or for a URL its Lighthouse accessibility pass. The model NEVER estimates contrast ratios when `quality-gate:gate` is available.
   - If `quality-gate:gate` is unavailable or returns no result: mark those dimensions **UNSCORED — quality-gate unavailable** and say so explicitly in the scorecard row. Do not substitute a model estimate. (Fail-loud per Rule 12.)
   - Judgment dimensions (Visual Hierarchy, UX Flow, CTA Clarity, Spacing, Typography, Component Consistency, Motion, Responsiveness, Trust, Conversion, Performance) are scored by the model from the input evidence.

3. Score each of the 12 categories 0–100 with a one-line justification. Label any gate-sourced row `[gate]` and any model-scored row `[model]`.

4. Compute the weighted total per the weights defined in the Scorecard.

5. Output the scorecard table, then run the `## Adversarial pass`, then output the findings table.

**Output shape:**

```
| Category | Score | Source | Note |
|----------|-------|--------|------|
| …        | NN    | [gate] / [model] | one-line justification |
… (12 rows) …

**Total: NN/100**  (pass = >=90 and no category <70)
```

Followed by the Adversarial pass (see below), then the findings table from `## Output`.

**READ-ONLY** — no edits are applied in scored mode.

## Adversarial pass

Run after the first scored pass (or after the initial findings table when invoked without `--score`).

**Purpose:** surface false positives and overstated severity before the report is delivered.

**Protocol:**

1. List the top 5 findings (or all Blockers and Majors, whichever is larger).
2. For each finding, take the opposing position: attempt to REFUTE it — argue that the issue is absent, misclassified, or less severe than stated. Use evidence from the input (pixel values, token values, DOM attributes, gate output).
3. Classify each finding as:
   - **Survivor** — refutation failed; finding stands as stated.
   - **Downgraded** — finding is valid but severity was overstated; lower it one level with justification.
   - **Retracted** — refutation succeeded; remove from the report with a one-line explanation.
4. Update the findings table to reflect only survivors and downgraded items. Retracted findings are listed separately under **Retracted findings** with the reason.

**Output shape:**

```
### Adversarial pass

| # | Finding (brief) | Refutation attempt | Verdict |
|---|-----------------|-------------------|---------|
| 1 | … | … | Survivor / Downgraded (→ Major) / Retracted |

**Retracted findings:** [list or "none"]
```

The adversarial pass is non-negotiable — do not skip it even if all findings seem solid.
