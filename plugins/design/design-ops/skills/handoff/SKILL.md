---
name: handoff
description: "Produce a dev-ready handoff spec for a design input (URL, screenshot, Figma, or source). Covers tokens, component states, breakpoints, and a11y requirements. A scored audit of the design is DELEGATED to visual-critique:critique — never self-scored."
---

# Handoff

Produce a self-contained dev-ready handoff spec an engineer can implement from without follow-up questions. Read `../knowledge/ops-methods.md` `## Handoff specs` in full before acting.

## Step 1: Scored audit (delegated)

Before writing the handoff spec, invoke `visual-critique:critique` on the input with `--score`. This produces the 12-category scorecard and findings table.

**This step is non-negotiable.** design-ops never self-scores. If `visual-critique:critique` is unavailable, stop and tell the user — do not proceed with a self-scored audit.

Capture from the audit output:
- All Blocker and Major findings (these become required fixes in the handoff).
- The scorecard total and any category below 70 (flag these as handoff blockers).

## Step 2: Token inventory

Read the component or Figma frame and extract every design token:
- Colors (background, text, border, shadow)
- Spacing (padding, margin, gap)
- Typography (font-family, size, weight, line-height)
- Radius, elevation, transition

Format per `ops-methods.md` `### 1. Tokens`. Flag any raw value not mapped to a token as `NEW — add to DESIGN.md`.

## Step 3: States

Document every interactive state for the component. Format per `ops-methods.md` `### 2. States`. Mark non-applicable states as N/A — do not omit them silently.

## Step 4: Breakpoints

Extract breakpoint behavior from the design. Format per `ops-methods.md` `### 3. Breakpoints`. If a breakpoint is not specified in the design, flag it as **MISSING — specify or confirm desktop-only**.

## Step 5: Accessibility requirements

Produce the a11y requirements list per `ops-methods.md` `### 4. Accessibility requirements`. Contrast values MUST come from the `visual-critique:critique` audit (which sources from `quality-gate`), never estimated.

## Step 6: Handoff blockers

List any issues from the `visual-critique:critique` audit that must be resolved before engineering begins:
- Any Blocker-severity finding.
- Any scorecard category below 70.
- Any missing breakpoint or state.

Format:

```
## Handoff blockers (resolve before engineering)

| # | Source | Issue | Action |
|---|--------|-------|--------|
| 1 | visual-critique:critique (Blocker) | … | … |
```

If no blockers: state "No handoff blockers — ready for engineering."

## Output shape

```
# Handoff: <Component / Screen name>

## Audit (via visual-critique:critique)
<scorecard total and category-below-70 flags>
<Blocker + Major findings — excerpt>

## Tokens
<token table>

## States
<states table>

## Breakpoints
<breakpoints table>

## Accessibility requirements
<a11y checklist>

## Handoff blockers
<blocker table or "No handoff blockers">
```

**READ-ONLY** — this skill reads and documents; it does not edit design files.
