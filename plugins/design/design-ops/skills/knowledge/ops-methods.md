# Design Ops Methods

Knowledge base for the `design-ops` plugin. Referenced by `handoff` and `design-debt` skills — read in full before acting; do not answer from memory.

---

## Critique frameworks

A structured critique separates observation from interpretation from recommendation. Never blend them in the same sentence.

**Format for one finding:**

```
Dimension: <category>
Observation: <what is literally present in the artifact>
Interpretation: <why this is a problem — user impact or engineering risk>
Severity: Blocker | Major | Minor | Nit
Recommendation: <concrete value, token, or prop — not "improve it">
```

**Dimensions (mirror visual-critique rubric):**
- Visual hierarchy — size/weight/color differentiation for primary vs. secondary vs. tertiary actions.
- Spacing — consistent scale; 4px or 8px grid adherence.
- Typography — type scale, weight usage, line-height, readability.
- Color & contrast — WCAG AA/AAA; never self-estimate contrast, always gate-sourced.
- Component consistency — token usage, variant coverage, reuse of established patterns.
- Accessibility — labels, focus, ARIA, tap targets.
- States — interactive states defined (default, hover, focus, active, disabled, error, loading).
- Responsiveness — breakpoint behavior specified, content reflow defined.

**Delegation rule:** scored critique (any /100 output) is ALWAYS delegated to `visual-critique:critique`. This skill documents the framework; it does not produce scores.

---

## Handoff specs

A dev-ready handoff spec is a self-contained document an engineer can implement from without follow-up questions.

**Required sections:**

### 1. Tokens
List every design token used in the component. Format:

| Token name | Value | Role |
|------------|-------|------|
| `color-brand-primary` | `#0057FF` | Primary button background |
| `spacing-4` | `16px` | Padding horizontal |

For tokens not yet in the project token set, flag them as `NEW — add to DESIGN.md`.

### 2. States
Document every interactive state the component must implement:

| State | Trigger | Visual change | Token/value |
|-------|---------|---------------|-------------|
| Default | — | Base styles | `color-brand-primary` bg |
| Hover | Cursor over | Darken bg 10% | `color-brand-primary-hover` |
| Focus | Keyboard / Tab | 2px ring, offset 2px | `color-focus-ring` |
| Active | Mousedown | Darken bg 20% | `color-brand-primary-active` |
| Disabled | `disabled` attr | 40% opacity, no pointer events | — |
| Error | Validation fail | Red border + error text | `color-error` |
| Loading | Async op | Spinner, disabled | — |

Only include states that are relevant to the component; mark non-applicable ones N/A.

### 3. Breakpoints
Specify behavior at each breakpoint defined in the project token set or DESIGN.md:

| Breakpoint | Width | Layout change | Notes |
|------------|-------|---------------|-------|
| `sm` | 640px | Stack vertically | — |
| `md` | 768px | Side-by-side | — |
| `lg` | 1024px | Full layout | — |

If no breakpoint behavior is defined in the design, flag it as **MISSING — specify or confirm desktop-only**.

### 4. Accessibility requirements
List the a11y requirements the engineer must implement:

- **Roles / semantics:** `<button>` not `<div role="button">` unless shadow DOM requires it.
- **Labels:** every interactive element has a visible label or `aria-label`. List them explicitly.
- **Focus management:** modal → trap focus; route change → focus `<h1>` or announced landmark.
- **Keyboard:** Tab navigable, Enter/Space activate buttons, Escape closes modals/menus.
- **Contrast:** minimum 4.5:1 for body text, 3:1 for large text and UI components (sourced from quality-gate, never estimated).
- **Motion:** respect `prefers-reduced-motion`; provide static fallback for any animation.
- **Screen reader:** test with VoiceOver (Safari) and NVDA (Chrome); list expected announcements for key interactions.

---

## Design debt

A design-debt ledger tracks divergence from intent: design decisions that were deferred, compromised, or have since been superseded by the system.

**Debt entry format:**

```
ID: DEBT-<NNN>
What: <one-sentence description of the debt>
Where: <file path, component name, or screen>
Severity: Critical | High | Medium | Low
Fix: <concrete action — token replacement, component swap, removal>
Discovered: <ISO date>
Status: Open | In Progress | Resolved
```

**Severity guide:**

| Severity | Meaning |
|----------|---------|
| Critical | Blocks WCAG compliance, breaks a published interface contract, or causes user harm. |
| High | Visible inconsistency or pattern violation that degrades trust or learnability. |
| Medium | Token / style drift that isn't user-visible but creates maintenance burden. |
| Low | Nit-level inconsistency, cosmetic, or aspirational cleanup. |

**Ledger file convention:** `docs/DESIGN-DEBT.md` at repo root. If the file doesn't exist, create it with a header row.

**Harvest process:**
1. Read the component or screen source.
2. Compare against project DESIGN.md / system.md tokens and patterns.
3. For each divergence, create a debt entry.
4. Append to ledger (never overwrite existing entries; new entries append at bottom).
5. Report a summary: total open items, count by severity, top 3 by severity.

---

## Drift detection

Drift is the gap between a design artifact (screen, component, Figma frame) and the project's canonical design system (`DESIGN.md` or `system.md`).

**Deterministic tool:** use `diff` (or `git diff`) against the canonical file. This is the ground truth — never infer drift from memory or model judgment alone when the file is available.

```bash
# compare a component's extracted token values against DESIGN.md
diff <(grep 'color-' component.css | sort) <(grep 'color-' DESIGN.md | sort)
```

**google-labs design.md convention:** the `design.md` file is the single source of truth for a project's token set, type scale, and spacing system. If the project uses this convention, `diff` the component output against it directly.

**Drift categories:**

| Category | Example |
|----------|---------|
| Token substitution | Raw `#0057FF` instead of `var(--color-brand-primary)` |
| Missing state | No `focus` state defined for interactive element |
| Breakpoint gap | `lg` layout missing; component is desktop-only |
| Deprecated pattern | Using an old component variant superseded by the design system |
| Out-of-system value | `margin: 13px` outside the 4px/8px grid |

**Drift report format:**

```
File: <path>
Drift type: <category>
Expected (DESIGN.md): <value>
Found: <value>
Action: <update component | update DESIGN.md if intent changed>
```

When the canonical file is absent (`DESIGN.md` / `system.md` not found), flag it as **NO CANONICAL SOURCE — run `design-systems:design-system` to generate one** and stop drift detection.

---

## Sources

- Pranav Dalal / ui-ux-review v2 — MIT (fail-loud, cross-plugin delegation patterns)
- Owl-Listener / design-handoff-checklist — MIT (handoff categories: tokens, states, breakpoints, a11y)
- google-labs / design.md — Apache 2.0 (drift detection `diff` convention)
- interface-design / deslop tells — re-expressed from first principles (not vendored)
