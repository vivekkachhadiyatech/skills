# UI/UX Studio v2 — Planning-First, Design-Aware, Full-KB Design Spec

**Date:** 2026-07-18
**Branch:** `feat/ui-ux-studio-v2`
**Status:** Approved design → ready for implementation plan
**Supersedes:** builds on the shipped v1 (`docs/superpowers/specs/2026-07-17-ui-ux-studio-design.md`)

## Problem

v1 `ui-ux-studio` is a strong **craft + review** engine but jumps straight to
aesthetics. It lacks the **planning-first** front half a senior product team applies:
product understanding, UX strategy, information architecture, conversion reasoning,
trust/psychology, layout/component intelligence, and a scored self-review gate. It also
absorbs only a subset of the two reference repos.

v2 reworks `ui-ux-build` into an **adaptive, planning-first, design-aware** pipeline with
an **adversarial scored gate**, and ingests **the complete contents of both reference
repos** into the knowledge base.

## Decisions (locked during brainstorming)

1. **Adaptive pipeline** — full planning pipeline for pages/products/redesigns;
   auto-skips planning for small/in-project component builds.
2. **Interactive intake with a zero-assumption gate** — the skill MUST clarify, not
   assume. When it is not 100% confident it understands the request, or needs more
   detail, it asks the user (the `AskUserQuestion` pattern — batched questions, each
   carrying an inferred *recommended* default so the user accepts fast or overrides) and
   **waits**. It proceeds only when fully confident. It never fills gaps with assumptions
   and never proceeds past an ambiguity. See **Zero-assumption gate** below.
3. **Adversarial scoring** — after emit, `ui-ux-build` invokes `ui-ux-review` in a new
   **scored mode** (12-category 0–100 scorecard + findings) as an independent grader,
   then fixes findings (≤2 refine rounds).
4. **Design-context scan first** — before any token decision, scan the project for an
   existing design system and **reuse it**; never emit random/ad-hoc tokens when a
   system exists. Design-aware, not arbitrary.
5. **Full KB coverage** — ingest **every file** from both reference repos, with a
   coverage manifest so nothing is silently dropped.

## Source-repo inventory (verified 2026-07-18 via GitHub API — Rule 17)

**`VoltAgent/awesome-design-md`** (MIT):
- **127 brand directories** under `design-md/` (grew from 73). Each contains
  `DESIGN.md` (design system — the KB substance) + a one-line `README.md`.
- Root: `README.md`, `CONTRIBUTING.md`, `LICENSE`, `.github/*`.
- The count is read **live** by the sync script — do not hardcode 127.

**`emilkowalski/skills`** (MIT), 6 skills under `skills/`:
- `animation-vocabulary/SKILL.md`
- `apple-design/SKILL.md`
- `emil-design-eng/SKILL.md`
- `find-animation-opportunities/SKILL.md`
- `improve-animations/SKILL.md` + `AUDIT.md` + `PLAN-TEMPLATE.md`
- `review-animations/SKILL.md` + `STANDARDS.md`
- Root: `README.md`, `LICENSE`, `.gitignore`.

## Coverage manifest (every source file classified — no silent drops)

A generated `ui-ux-studio/knowledge/SOURCES-COVERAGE.md` lists every source file and its
disposition. Rules:

| Source file(s) | Disposition | Reason |
|---|---|---|
| all 127 `design-md/<brand>/DESIGN.md` | **Distilled** → `design-references-full.md` | design substance |
| all 6 emil `SKILL.md` | **Ingested** → KB docs (see mapping) | craft + motion + principles |
| emil `review-animations/STANDARDS.md` | **Ingested** → `ux-rubric.md` motion scoring + `motion-and-animation.md` | the rule set |
| emil `improve-animations/AUDIT.md` + `PLAN-TEMPLATE.md` | **Ingested** → `motion-and-animation.md` (audit heuristics) + informs `ui-ux-review` fix flow | audit/plan method |
| per-brand `README.md` (one-liners) | **Referenced, not separately distilled** | redundant with the DESIGN.md vibe line; noted in manifest |
| repo `LICENSE` | **Retained** in `NOTICE` | MIT attribution |
| repo `README/CONTRIBUTING/.github/.gitignore` | **N/A** (repo meta) | not design knowledge |

The sync script FAILS LOUD if it finds a source file type not in this table (a new file
class must be classified, not ignored).

## Zero-assumption gate (hard, global — applies to BOTH paths)

The skill must never guess its way past missing or ambiguous requirements. It aligns with
Rule 1 but stricter: where Rule 1 says "state assumptions," here the skill **resolves** them
by asking.

- **Confidence test before acting:** at Stage 0 and before each irreversible generation
  step, the skill judges whether it is 100% confident it understands what to build. If not
  — or if a detail it needs is absent — it STOPS and asks.
- **Ask, then wait:** clarify via `AskUserQuestion` (batched, recommended defaults). Do not
  emit code, tokens, or a plan while a clarifying question is open.
- **Applies to small builds too:** e.g. "add a button" in a project with two button
  variants, or with no discoverable token set, is ambiguous → ask which variant / confirm
  the token source before emitting. A small task is not an excuse to assume.
- **No silent-assumption fallback.** If `AskUserQuestion` is unavailable in the harness,
  the skill still surfaces the questions in plain text and **blocks** until answered — it
  does NOT proceed on an assumptions block.
- **Only genuine 100% confidence proceeds** without a question. Recommended defaults reduce
  the *cost* of asking; they never replace asking when confidence is short.

## Architecture

Rework within the existing v1 plugin `ui-ux-studio` (do not fork a new plugin). Match the
thin-SKILL-over-knowledge pattern.

```
ui-ux-studio/
  skills/
    ui-ux-build/SKILL.md        # REWORK → adaptive planning-first orchestrator
    ui-ux-review/SKILL.md       # EXTEND → add scored mode
    knowledge/
      product-and-ux-strategy.md    # NEW
      design-intelligence.md        # NEW
      motion-and-animation.md       # NEW (full emil ingestion)
      design-references.md          # EXTEND → index + fetch logic
      design-references-full.md     # NEW (GENERATED) → all 127 brands distilled
      ux-rubric.md                  # EXTEND → ## Scorecard + emil motion scoring
      taste-rules.md                # EXTEND → responsive note; motion → new doc
      SOURCES-COVERAGE.md           # NEW (GENERATED) → coverage manifest
  scripts/
    sync-design-refs                # NEW → regenerates full brand KB + coverage manifest
  evals/ …                          # EXTEND
  NOTICE                            # EXTEND → credit all ingested emil skills + files
```

## Skill 1 — `ui-ux-build` (adaptive planning-first orchestrator)

### Stage 0 — Classify + design-context scan (ALWAYS)
- **Classify** the request: `small` (single component, tweak, in-project element) vs
  `page` (landing/page/product/redesign).
- **Design-context scan** (both paths, before any token decision): grep the project for
  `tailwind.config.*`, CSS `:root`/`@theme` custom properties, `theme.{ts,js}`, shadcn
  `components.json`, existing component directories, token files.
  - **Found →** conform: reuse those tokens/components; match spacing/radius/color/type
    scales; extend the system, don't reinvent (Rule 8/11).
  - **Greenfield →** synthesize tokens from vibe + `taste-rules`.
  - Never mix ad-hoc tokens into a project that already has a system.

### Small path
Scan → (zero-assumption gate: if the request or the token source is ambiguous, ask first)
→ craft+emit conforming to the found system (or vibe if greenfield) → lightweight
self-check (contrast + states) → attestation. No planning stages, no full adversarial loop.

### Page path — full pipeline (stages map to the 22-point wishlist)
1. **Product understanding** → interactive intake, batched 3–5 questions each with a
   recommended default: category · persona · primary/secondary goal · tone · trust level ·
   B2B/SMB/consumer. [`product-and-ux-strategy.md`]
2. **UX strategy** → user journey, objections, proof required, CTA-first ordering.
3. **Information architecture** → pick a section structure from product-type templates
   (order varies by product; not a fixed list).
4. **Conversion** → assign every section an explicit purpose.
5. **Tokens** → from the Stage-0 scan (reuse) OR synthesize; apply
   color-psychology-by-industry. [`design-intelligence.md`]
6. **Layout pattern** → select per section (F/Z/bento/split/magazine/asymmetric).
7. **Components** → component-intelligence decision (table vs chart vs accordion vs
   timeline …); one consistent set.
8. **Compose/emit** → target stack; real copy (no lorem); all interaction states
   (default/hover/focus/active/disabled/loading/empty/error/skeleton); **responsive
   redesign per breakpoint** (not just shrink); a11y + the v1 contrast self-check.
9. **Adversarial review** → invoke `ui-ux-review` scored mode → 12-category /100 + findings.
10. **Refine** → fix findings, re-score (≤2 rounds; if still failing a hard floor, report
    honestly rather than loop forever — Rule 12).
11. **Deliver** → emitted UI + the product/UX brief + IA/section-purpose map + the
    scorecard + craft attestation.

### Output contract
Extends v1: still the craft attestation block (shared byte-identical with `taste-rules.md`).
For the page path, also deliver the brief, IA map, and the `ui-ux-review` scorecard.

## Skill 2 — `ui-ux-review` (add scored mode)

- Default behavior (v1 findings table) unchanged.
- **Scored mode** (`--score`, and always used when invoked by `ui-ux-build` stage 9):
  produce a **12-category scorecard** — Visual Hierarchy, UX Flow, CTA Clarity,
  Accessibility, Spacing, Typography, Component Consistency, Motion, Responsiveness, Trust,
  Conversion, Performance — each 0–100 with a one-line justification, plus a weighted
  **total /100**, followed by the findings table. Categories, weights, and scoring bands
  live in `ux-rubric.md` `## Scorecard` (single source of truth).

## Knowledge docs (content)

- **`product-and-ux-strategy.md`** — intake question bank (with default-inference
  guidance), journey/objection maps, IA templates by product type, section-purpose &
  conversion logic, content/microcopy patterns, trust-signal catalog, **ethical**
  psychological triggers (with an explicit "no dark patterns" guardrail).
- **`design-intelligence.md`** — color psychology by industry (enterprise, healthcare,
  fintech, cybersecurity, gaming, education, luxury, consumer); layout-pattern selection;
  component-intelligence decision table; illustration strategy; **apple-design principles**
  (distilled from emil).
- **`motion-and-animation.md`** — full emil ingestion: animation vocabulary, easing/timing
  defaults, the `review-animations` STANDARDS checklist, `improve-animations` AUDIT
  heuristics + PLAN-TEMPLATE method, over-animation guardrails.
- **`ux-rubric.md`** — existing dimensions + new `## Scorecard` (12 weighted categories) +
  motion scoring rows sourced from emil STANDARDS.
- **`taste-rules.md`** — existing + responsive-redesign note; motion section points to
  `motion-and-animation.md` (no duplication).
- **`design-references.md` / `design-references-full.md`** — the hand doc becomes the index
  + fetch-on-demand logic; the generated doc holds all 127 distilled brands.

## Sync script

`scripts/sync-design-refs` (bash or python; match repo's `scripts/` conventions):
- Enumerate `design-md/*` from `awesome-design-md` via GitHub tree API (live count).
- Fetch each `DESIGN.md`, distill to the standard entry shape (palette/type/spacing/
  signature/use-when), write `design-references-full.md`.
- Emit `SOURCES-COVERAGE.md` classifying every source file per the manifest table.
- **Fail loud** on an unclassified file type.
- Regenerable, so brand staleness is a re-run, not a manual edit.
- Network-optional: documents that it needs network; the KB it produces is committed so
  builds are offline.

## Scope guards (YAGNI / ponytail)

- **#16 design-system generation** = a consistent component set for THIS build only, not a
  standalone component library (overlaps the user's existing `ui-ux-pro-max` design-system
  skill).
- Intake = ONE batched question set (3–5 fields), not 12 separate prompts.
- Adversarial refine loop capped at 2 rounds.
- Small-path builds never trigger the full pipeline or the 2-skill adversarial loop.

## Attribution / licensing

Both repos MIT. `NOTICE` retains both copyrights and is expanded to name every ingested
emil skill/file. Each distilled/ingested KB doc keeps its `## Sources` note. The coverage
manifest doubles as an attribution ledger.

## Testing / verification (Rule 9)

- **Coverage test:** assert `SOURCES-COVERAGE.md` accounts for every path returned by the
  two repo trees (count of `DESIGN.md` == count of distilled brand entries; all 6 emil
  skills + 3 support files marked Ingested). Fail if any source path is unlisted.
- **Design-context-scan test:** a fixture project with an existing `tailwind.config` +
  CSS `:root` tokens → request a small component → assert output reuses those tokens and
  introduces no new ad-hoc color/spacing values.
- **Planning-pipeline test:** a page prompt → assert the deliverable includes a product
  brief, an IA/section-purpose map, and a `ui-ux-review` scorecard with a total /100.
- **Adversarial round-trip test:** build emits → `ui-ux-review` scored mode returns a
  scorecard → findings drive a refine round → re-score.
- **Adaptive-routing test:** "build me a button" classifies `small` and skips planning.
- **Zero-assumption-gate test:** an ambiguous request (e.g. "add a button" in a fixture
  with two button variants, or a page prompt missing the conversion goal) → assert the
  skill ASKS a clarifying question and emits NO code/tokens/plan until answered. It must
  not proceed on an assumption.
- Follow the repo's `evals/` convention.

## Open items (resolve during implementation — Rule 17)

1. Confirm the exact `design-md/` slug format and that every dir has a `DESIGN.md` at sync
   time (the script handles anomalies by logging them into the coverage manifest, not
   skipping silently).
2. Decide the scorecard category weights (start equal-weight; tune if a category proves
   noisy).
3. Confirm `AskUserQuestion`-style intake is invokable from within a skill's runtime in
   the target harness. Per the zero-assumption gate, the no-`AskUserQuestion` fallback is
   plain-text questions that **block** until answered — never a proceed-on-assumptions
   path. (Resolved: clarify-and-wait, no silent assumptions.)

## Out of scope

- Rebuilding `ui-ux-pro-max` / `frontend-design`.
- A standalone component-library generator.
- Vendoring the brand `preview.html` catalogs (not in the current tree; visual-only).
- Auto-committing generated KB without the coverage test passing.
