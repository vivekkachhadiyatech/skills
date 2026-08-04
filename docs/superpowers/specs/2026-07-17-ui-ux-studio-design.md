# UI/UX Studio — Skills Design Spec

**Date:** 2026-07-17
**Branch:** `feat/ui-ux-studio-skills`
**Status:** Approved design → ready for implementation plan

## Problem

Existing installed UI skills (`ui-ux-pro-max`, `frontend-design`) produce boring,
templated output that doesn't track current design. And there is no skill that
takes a *given* UI and returns structured, researcher-grade feedback.

Two net-new skills, delivered as one plugin:

1. **`ui-ux-build`** — a builder whose whole point is escaping the generic/templated
   look: reference-pack grounded + encoded taste rules + optional live trend lookup.
2. **`ui-ux-review`** — a UI/UX researcher/auditor: feed it a UI, get a prioritized
   findings table with concrete fixes. Read-only by default.

## Source material (R&D)

- **`VoltAgent/awesome-design-md`** — 73+ per-brand `DESIGN.md` files (color/type/
  spacing/component tokens for Linear, Stripe, Vercel, Nike, etc). This is *data*, not
  a skill. Used as the builder's reference pack.
- **`emilkowalski/skills`** — six `SKILL.md` skills. The `review-animations` /
  `improve-animations` pattern (scan → prioritized findings table → no edits) is the
  model for `ui-ux-review`, broadened past animation-only. `emil-design-eng` motion
  rules feed the taste/rubric docs.

## Packaging

New plugin `ui-ux-studio`, added as a second entry in `.claude-plugin/marketplace.json`
alongside `system-design-skills`. Its own plugin — thematically separate from
system-design. Matches the repo's existing thin-SKILL-over-shared-knowledge pattern.

```
skills/
  ui-ux-review/SKILL.md        # researcher/auditor
  ui-ux-build/SKILL.md         # anti-boring builder
  knowledge/
    ux-rubric.md               # review dimensions + WCAG + Nielsen + motion rules
    design-references.md       # ~15 distilled brand DESIGN.md + fetch-on-demand pointer
    taste-rules.md             # encoded craft rules for the builder
```

`.claude-plugin/plugin.json` for `ui-ux-studio` lives at plugin root; if the repo
serves multiple plugins from one dir, follow the existing marketplace convention
(resolve during implementation — see Open items).

## Skill 1 — `ui-ux-review` (researcher/auditor)

### Input router (all four supported)

| Input | How it reads it | Tooling |
|---|---|---|
| Live URL | Screenshot + computed styles, WCAG contrast ratios, spacing rhythm, tap-target sizes, console errors | Claude-in-Chrome MCP |
| Screenshot image | Pure visual critique from the image | Read (image) |
| Source code | Read components/CSS → flag markup/style issues, can propose diffs | Read/Grep/Glob |
| Figma file | Read design context, tokens, screenshot | Figma MCP (`get_design_context`, `get_screenshot`, `get_variable_defs`) |

Router logic is deterministic (Rule 5): pick the branch by input type, not by model
guess. URL string → browser; image path → visual; code path/dir → source; figma.com
URL or file key → Figma.

### Rubric (from `ux-rubric.md`)

Fixed dimensions, each with pass/fail heuristics and severity guidance:
visual hierarchy · spacing/rhythm · typography · color + WCAG contrast · layout/
responsive · motion/easing · consistency · content/copy · UX heuristics (Nielsen 10) ·
accessibility (WCAG 2.2 AA basics). Mobile inputs add: touch-target size, platform HIG,
safe-area/notch, thumb-reach.

### Output

Emil's `improve` pattern — a prioritized findings table, no source edits by default:

```
| # | Severity | Dimension | Location | Problem | Fix |
```

- **Read-only by default** (it is research).
- `--fix` flag: after the table, apply the fixes to the working tree (still on a
  feature branch, never auto-commit).

## Skill 2 — `ui-ux-build` (anti-boring builder)

Trigger: build/create/redesign a UI/page/component.

Flow — **pick a vibe → pull reference → apply craft → emit code:**

1. **Vibe → reference.** Pull a concrete brand aesthetic from `design-references.md`
   (Linear/Stripe/Vercel/Notion…). Grounds output in something real, not generic. If
   the requested vibe isn't in the local set, fetch that brand's `DESIGN.md` on demand
   from `raw.githubusercontent.com/VoltAgent/awesome-design-md`.
2. **Craft.** Apply `taste-rules.md`: real type scale, layered shadows/elevation,
   motion + correct easing, spacing system, dark mode, current component patterns.
3. **Trend (optional).** `WebSearch` "latest <thing> UI" for freshness when asked for
   "modern/latest".
4. **Emit** code in the target stack.

### Anti-boring guardrail

Explicit *don't* list baked into the skill (the core fix for "boring/templated"):
default bootstrap look, flat default box-shadows, centered-card-on-gray-bg, unstyled
system fonts, no motion, no dark mode, evenly-gray palettes, etc. The skill must name
which reference + which craft rules it applied, so choices are visible not accidental.

## Reference-pack strategy

Do **not** vendor all 73 `DESIGN.md` files (YAGNI/ponytail). Distill ~15 top brands
into `design-references.md`; fetch the long tail on demand from the upstream repo. Small
local footprint, always-fresh coverage.

## Target stacks

Default coverage: React+Tailwind(+shadcn/ui), plain HTML/CSS, Vue/Svelte, and mobile
(React Native / Flutter / SwiftUI). Web rubric is shared; mobile adds the touch/HIG
dimensions noted above. Build skill emits in whichever stack the user names; defaults
to React+Tailwind for web when unspecified.

## Attribution / licensing

Distilled knowledge docs credit sources. Each of `design-references.md`,
`ux-rubric.md`, `taste-rules.md` carries a `## Sources` note pointing to
`VoltAgent/awesome-design-md` and `emilkowalski/skills`; README lists both. Respects
their licenses (verify each upstream license during implementation — Open items).

## Testing / verification (Rule 9)

- **Review skill:** a fixture with known defects (bad contrast, no hierarchy, tap
  targets < 44px) → assert the findings table flags each expected defect at the right
  severity. One runnable check per input router branch where feasible.
- **Build skill:** golden-vibe check — request "Linear-style dashboard" → assert output
  references the Linear entry and applies ≥N taste rules, and does NOT hit any
  anti-boring guardrail item.
- Follow the repo's existing `evals/` convention for skill evals.

## Open items (resolve during implementation, per Rule 17)

1. Confirm exact multi-plugin layout the repo's marketplace expects (one `plugin.json`
   per plugin dir vs shared) before adding `ui-ux-studio`.
2. Verify upstream licenses of both source repos and word attribution accordingly.
3. Decide the initial ~15 brands for the distilled reference set.
4. Confirm Claude-in-Chrome + Figma MCP are available in the target run environment;
   degrade gracefully (fall back to screenshot/source review) when they're not.

## Out of scope

- Rebuilding or replacing `ui-ux-pro-max` / `frontend-design`.
- Auto-committing fixes.
- Vendoring the full 73-file DESIGN.md set.
