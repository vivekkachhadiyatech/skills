---
name: ui-ux-review
description: "Use when reviewing, auditing, or critiquing a given UI/UX and you want structured feedback — a live URL/localhost, a screenshot image, source component/CSS files, or a Figma file. Returns a prioritized findings table (hierarchy, spacing, typography, WCAG contrast, motion, a11y, UX heuristics) with concrete fixes. Read-only unless --fix. Not for building new UI (use ui-ux-build)."
---

# UI/UX Review

Structured audit of any UI input. Substance lives in `../knowledge/ux-rubric.md` — do not answer from memory.

## Input router

Determine input type from the argument passed and route deterministically:

- **URL** (`http://`, `https://`, `localhost`) → Claude-in-Chrome MCP: call `navigate` then `computer` (screenshot) then `read_page` (computed DOM/styles); measure contrast and tap-target sizes from the rendered page.
  - If Claude-in-Chrome MCP is unavailable: stop, tell the user, and ask them to provide a screenshot instead. Do not guess from the URL.
- **Image path** (`.png`, `.jpg`, `.jpeg`, `.webp`, `.gif`) → `Read` the image file and critique it visually.
- **Figma URL** (`figma.com`) or file key → Figma MCP: `get_design_context`, `get_screenshot`, `get_variable_defs`.
  - If Figma MCP is unavailable: stop, tell the user, and ask for an exported screenshot + design tokens instead.
- **Code path or directory** → `Read`/`Grep`/`Glob` the component and CSS/styling files to review structure, class usage, and computed token values.

Never fall back silently to a different branch — surface MCP unavailability explicitly.

## Rubric

Read `../knowledge/ux-rubric.md` in full. Evaluate the input against **every dimension** defined there. Do not skip dimensions; mark them N/A only when genuinely inapplicable to the input type.

## Output

Produce a findings table sorted descending by severity (Blocker → Major → Minor → Nit), using the scale defined in `../knowledge/ux-rubric.md` `## Severity scale`:

| # | Severity | Dimension | Location | Problem | Fix |
|---|----------|-----------|----------|---------|-----|
| 1 | Blocker | … | … | … | … (specific value/prop, not "improve it") |

Rules for the Fix column: give concrete values, CSS properties, or token names — never vague advice like "improve spacing" or "better contrast". Example: "Change `color: #9ca3af` → `#6b7280` (contrast 4.8:1 on white)" or "Set `gap: 8px` → `gap: 16px`".

Close with a 2–3 line summary naming the top recurring themes across all findings.

## --fix mode

Only enter this mode when the user explicitly passes `--fix`.

- Apply the findings as edits to source files in the working tree on the current branch.
- Never auto-commit. Never touch files outside the working tree.
- After applying, output a diff summary: files changed, lines added/removed, findings addressed vs. skipped (with reason for any skip).

## Scored mode

Triggered when the user passes `--score` OR when this skill is invoked as an adversarial grader by `ui-ux-build`.

**Behavior:**

1. Read `../knowledge/ux-rubric.md` `## Scorecard` — the single source of truth for the 12 categories, weights, band guide, and pass threshold. Do not restate them here.
2. Score each of the 12 categories 0–100 with a one-line justification.
3. Compute the weighted total per the weights defined in the Scorecard.
4. Output the scorecard table followed by the standard findings table (same format as `## Output`).

**Output shape:**

```
| Category | Score | Note |
|----------|-------|------|
| …        | NN    | one-line justification |
… (12 rows, one per Scorecard category) …

**Total: NN/100**  (pass = >=90 and no category <70)
```

Followed by the findings table from `## Output`.

**READ-ONLY** — same as default review mode. No edits are applied.
