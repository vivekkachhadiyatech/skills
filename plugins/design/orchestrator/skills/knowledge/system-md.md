# system.md — Project Design Persistence Pattern

`system.md` is a project-level file that carries design decisions across sessions so every
design skill starts from the current truth rather than a blank slate.

---

## What it holds

```
# Design System

## Tokens
# Active token values: brand colors, spacing scale, type scale, radius, shadow, motion.
# OKLCH preferred. Match whatever system.md already has.

## Components
# Components shipped: name, variant inventory, key decisions.

## Constraints
# Hard constraints: brand rules, a11y minimums, breakpoints, stack.

## Decisions
# Decisions locked in and why (brief). Don't re-litigate without a reason.

## Open
# Anything still undecided or flagged for review.
```

---

## Read on start

Before any build or audit, the orchestrator:

1. Looks for `system.md` at the project root (or `docs/system.md` as fallback).
2. If found: reads it, surfaces active constraints and tokens to the building skill; the
   building skill conforms to them — it does not re-derive from scratch.
3. If absent: greenfield mode — let `ui-design` and `design-systems` synthesize. They
   will emit the initial decisions; the orchestrator writes `system.md` from those outputs
   at the end of the first build.

Do not invent constraints that aren't in `system.md`. Missing entries = open decision,
not license to assume.

---

## Write/update after a build

After every successful build (post adversarial gate pass):

1. Diff new decisions against the current `system.md`.
2. Add or update only the sections that changed — do not rewrite unchanged entries.
3. Prune stale entries only when the build explicitly replaces them.
4. Write back to `system.md`. If none existed, create it at the project root.

This is drift prevention: the next session, human or agent, reads the same ground truth.

---

## Format rules

- Plain Markdown. No frontmatter needed.
- Tokens: `name: value` pairs under `## Tokens`, one per line.
- Components: `ComponentName — variants, key decision` under `## Components`.
- Decisions: concise rationale. Avoid re-litigating.
- Keep it short. Long `system.md` files rot. If a section exceeds ~20 lines, prune.

---

## Sources

- **Dammyjay93** — re-expressed: the `system.md` as a living design memory that skills
  read before building and update after building, preventing per-session drift.
- **google-labs DESIGN.md** — the DESIGN.md pattern: a compact, structured project file
  that captures the design system state a tool or agent can read and write incrementally.
