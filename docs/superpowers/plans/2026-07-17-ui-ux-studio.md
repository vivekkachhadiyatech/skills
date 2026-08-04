# UI/UX Studio Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Ship a `ui-ux-studio` plugin with two skills — `ui-ux-build` (reference-grounded, anti-boring UI builder) and `ui-ux-review` (multi-input UI/UX auditor) — plus a shared knowledge base, matching this repo's existing thin-SKILL-over-knowledge pattern.

**Architecture:** A new self-contained subdir plugin at `ui-ux-studio/`, registered as a second entry in the root `.claude-plugin/marketplace.json`. Two skills read from three shared knowledge docs (`ux-rubric.md`, `taste-rules.md`, `design-references.md`). Skills are markdown; behavior is verified by eval fixtures, not unit tests. Deterministic input-routing and reference-lookup in prose (Rule 5), model reasoning reserved for the critique/generation judgment.

**Tech Stack:** Claude Code plugin/skill format (SKILL.md + frontmatter), Claude-in-Chrome MCP (URL review), Figma MCP (Figma review), WebSearch/WebFetch (trend + on-demand DESIGN.md fetch). No runtime code/deps.

## Global Constraints

- Both source repos (`VoltAgent/awesome-design-md`, `emilkowalski/skills`) are **MIT** — every distilled knowledge doc carries a `## Sources` note; plugin ships a `NOTICE` file retaining both MIT copyright lines.
- New plugin lives at `ui-ux-studio/` with its own `.claude-plugin/plugin.json`; root `marketplace.json` gets a second entry `source: "./ui-ux-studio"`. Do NOT touch the existing `system-design-skills` plugin entry (source `.`).
- SKILL.md frontmatter is exactly `name` + `description` (match existing skills like `skills/how-it-works/SKILL.md`). No other frontmatter keys.
- Thin-SKILL pattern: SKILL.md stays short and reads the relevant `knowledge/*.md` on invocation. Substance lives in knowledge docs.
- Do NOT vendor all 73 DESIGN.md files. Distilled set = 15 brands; long tail fetched on demand.
- Default stacks: React+Tailwind(+shadcn/ui), plain HTML/CSS, Vue/Svelte, mobile (React Native/Flutter/SwiftUI). Web unspecified → default React+Tailwind.
- Rule 14: all work on branch `feat/ui-ux-studio-skills` (already created). Rule 20: commit messages carry no AI attribution.

---

### Task 1: Plugin scaffold + marketplace registration

**Files:**
- Create: `ui-ux-studio/.claude-plugin/plugin.json`
- Create: `ui-ux-studio/NOTICE`
- Create: `ui-ux-studio/README.md`
- Modify: `.claude-plugin/marketplace.json` (add second plugins[] entry)

**Interfaces:**
- Produces: plugin dir `ui-ux-studio/` recognized by the marketplace; skills will be discovered under `ui-ux-studio/skills/`.

- [ ] **Step 1: Create the plugin manifest**

`ui-ux-studio/.claude-plugin/plugin.json`:
```json
{
  "name": "ui-ux-studio",
  "version": "0.1.0",
  "description": "Two UI/UX skills: ui-ux-build grounds output in real brand design systems plus encoded craft rules to escape templated/boring output; ui-ux-review audits a given UI (live URL, screenshot, source code, or Figma) and returns a prioritized findings table with concrete fixes.",
  "author": {
    "name": "Pranav Dalal",
    "email": "Pdalal@officebeacon.com"
  },
  "keywords": ["ui", "ux", "design", "design-system", "accessibility", "frontend", "design-review", "tailwind"],
  "license": "MIT"
}
```

- [ ] **Step 2: Create the NOTICE file retaining upstream MIT notices**

`ui-ux-studio/NOTICE`:
```
This plugin distills reference material from two MIT-licensed projects.

awesome-design-md — Copyright (c) 2026 VoltAgent — MIT License
  https://github.com/VoltAgent/awesome-design-md
skills (design engineering) — Copyright (c) 2026 Emil Kowalski — MIT License
  https://github.com/emilkowalski/skills

Distilled/derived content in knowledge/*.md is used under the MIT License;
the above copyright notices are retained per its terms.
```

- [ ] **Step 3: Create the README**

`ui-ux-studio/README.md` — one short intro paragraph, a table of the two skills (name + one-line purpose), a "Sources" section linking both upstream repos, and a note that DESIGN.md long-tail is fetched on demand. Keep under 60 lines.

- [ ] **Step 4: Register the plugin in the marketplace**

Modify `.claude-plugin/marketplace.json` — add to the `plugins` array (after the existing `system-design-skills` entry, do not modify it):
```json
    {
      "name": "ui-ux-studio",
      "source": "./ui-ux-studio",
      "description": "UI/UX build + review skills. ui-ux-build produces reference-grounded, non-templated UI; ui-ux-review audits a given UI (URL, screenshot, code, Figma) into a prioritized fix list."
    }
```

- [ ] **Step 5: Verify manifests are valid JSON and the entry is present**

Run: `python3 -c "import json;json.load(open('.claude-plugin/marketplace.json'));json.load(open('ui-ux-studio/.claude-plugin/plugin.json'));print('ok')"`
Expected: `ok`
Run: `grep -c ui-ux-studio .claude-plugin/marketplace.json`
Expected: `>=1`

- [ ] **Step 6: Commit**

```bash
git add ui-ux-studio/.claude-plugin/plugin.json ui-ux-studio/NOTICE ui-ux-studio/README.md .claude-plugin/marketplace.json
git commit -m "feat: scaffold ui-ux-studio plugin and register in marketplace"
```

---

### Task 2: `ux-rubric.md` knowledge doc (review dimensions)

**Files:**
- Create: `ui-ux-studio/skills/knowledge/ux-rubric.md`

**Interfaces:**
- Produces: the rubric `ui-ux-review/SKILL.md` reads. Must contain a `## Dimension index` and one `##` section per dimension so a skill can jump to a section (mirrors `skills/knowledge/how-it-works.md` structure).

- [ ] **Step 1: Write the rubric doc**

Structure (fill each dimension with: *what to check* → *pass heuristic* → *severity guidance* → *concrete fix examples*):

- Opening `## Dimension index` listing all dimensions.
- `## Visual hierarchy` — is the primary action obvious in <1s; size/weight/color contrast between levels.
- `## Spacing & rhythm` — consistent spacing scale (4/8px), no arbitrary gaps, alignment to a grid.
- `## Typography` — type scale ratio, line-height 1.4–1.6 body, max line length 45–75ch, ≤2 families.
- `## Color & contrast` — WCAG 2.2: body text ≥4.5:1, large/UI ≥3:1; state colors distinguishable without color alone.
- `## Layout & responsive` — breakpoints, no overflow, touch vs pointer, content reflow.
- `## Motion & easing` — Emil's rules: no linear easing for UI, 150–300ms for most transitions, respect `prefers-reduced-motion`, transform/opacity over layout props.
- `## Consistency` — repeated components look/behave identically; tokens not one-off values.
- `## Content & copy` — button labels are verbs, error messages are actionable, no lorem, sentence case.
- `## UX heuristics` — Nielsen's 10 (visibility of status, match to real world, user control, consistency, error prevention, recognition over recall, flexibility, minimalist, error recovery, help).
- `## Accessibility` — focus visible, alt text, form labels, semantic landmarks, keyboard nav, target size ≥24px (WCAG 2.2) / ≥44px mobile.
- `## Mobile addendum` — touch target ≥44px, thumb reach, safe-area/notch, platform HIG (iOS/Android/Material).
- `## Severity scale` — define blocker / major / minor / nit with one example each.
- `## Sources` — credit awesome-design-md and emilkowalski/skills (MIT).

- [ ] **Step 2: Verify required sections exist**

Run: `grep -c '^## ' ui-ux-studio/skills/knowledge/ux-rubric.md`
Expected: `>=13`
Run: `grep -E '^## (Severity scale|Sources|Accessibility)' ui-ux-studio/skills/knowledge/ux-rubric.md | wc -l`
Expected: `3`

- [ ] **Step 3: Commit**

```bash
git add ui-ux-studio/skills/knowledge/ux-rubric.md
git commit -m "feat: add ux-rubric knowledge doc for ui-ux-review"
```

---

### Task 3: `taste-rules.md` knowledge doc (builder craft + anti-boring list)

**Files:**
- Create: `ui-ux-studio/skills/knowledge/taste-rules.md`

**Interfaces:**
- Produces: craft rules `ui-ux-build/SKILL.md` applies in its "apply craft" step. Must contain a `## Anti-boring guardrail` section (explicit don't-list) and a `## Craft rules` section.

- [ ] **Step 1: Write the taste-rules doc**

Sections:
- `## Craft rules` — concrete positives:
  - Type: modular scale (e.g. 1.25 ratio), a real display face for headings, tight heading tracking.
  - Depth: layered/soft shadows (multi-stop), not the default 1px flat shadow; use elevation consistently.
  - Color: a saturated accent + neutral ramp; avoid evenly-gray palettes; ship dark mode.
  - Spacing: 4/8px system, generous whitespace, deliberate density per product type.
  - Motion: entrance/hover/press micro-interactions with correct easing (see rubric), `prefers-reduced-motion` fallback.
  - Components: real empty/loading/error states, not just the happy path.
- `## Anti-boring guardrail` — explicit **don't** list (this is the core fix for templated output): default Bootstrap look; flat single default `box-shadow`; centered card on a gray background; unstyled system-font stack when a product face is warranted; zero motion; no dark mode; evenly-gray palette with no accent; symmetric 3-feature-card rows as the only layout; purple-blue gradient cliché unless the vibe calls for it.
- `## Output contract` — the build skill MUST state, in its output, which reference vibe and which craft rules it applied, and confirm it hit none of the guardrail items.
- `## Sources` — credit emilkowalski/skills + awesome-design-md (MIT).

- [ ] **Step 2: Verify guardrail + contract sections exist**

Run: `grep -E '^## (Craft rules|Anti-boring guardrail|Output contract|Sources)' ui-ux-studio/skills/knowledge/taste-rules.md | wc -l`
Expected: `4`

- [ ] **Step 3: Commit**

```bash
git add ui-ux-studio/skills/knowledge/taste-rules.md
git commit -m "feat: add taste-rules knowledge doc for ui-ux-build"
```

---

### Task 4: `design-references.md` knowledge doc (distilled brand pack + fetch-on-demand)

**Files:**
- Create: `ui-ux-studio/skills/knowledge/design-references.md`

**Interfaces:**
- Produces: the vibe catalog `ui-ux-build/SKILL.md` reads. Must contain a `## Reference index` (brand → one-line vibe) and a `## Fetch on demand` section with the exact raw URL pattern.

- [ ] **Step 1: Write the reference doc**

- `## Reference index` — table of the 15 distilled brands with a one-line vibe each. Initial 15: Linear, Stripe, Vercel, Notion, Figma, Supabase, Raycast, Cal.com, Framer, PostHog, Coinbase, Wise, Airbnb, Apple, Spotify. (These span dev-tool minimal, fintech-trust, consumer-warm, media-bold — enough spread to cover most requests.)
- One `## <Brand>` section per brand distilling its DESIGN.md into: palette (hex roles), type (families + scale), spacing/radius, signature move (what makes it recognizable), and one-line "use when". Keep each ~8–12 lines — distilled, not copied wholesale.
- `## Fetch on demand` — when a requested vibe is not in the index, fetch upstream:
  `https://raw.githubusercontent.com/VoltAgent/awesome-design-md/main/<brand>/DESIGN.md`
  (state: list dirs via the repo's GitHub API/tree if the brand slug is unknown; degrade to WebSearch if fetch fails).
- `## Sources` — credit VoltAgent/awesome-design-md (MIT), note distillation.

- [ ] **Step 2: Verify index + fetch section**

Run: `grep -c '^## ' ui-ux-studio/skills/knowledge/design-references.md`
Expected: `>=17`
Run: `grep -F 'raw.githubusercontent.com/VoltAgent/awesome-design-md' ui-ux-studio/skills/knowledge/design-references.md | wc -l`
Expected: `>=1`

- [ ] **Step 3: Commit**

```bash
git add ui-ux-studio/skills/knowledge/design-references.md
git commit -m "feat: add design-references knowledge doc (15 distilled brands + fetch-on-demand)"
```

---

### Task 5: `ui-ux-review` skill

**Files:**
- Create: `ui-ux-studio/skills/ui-ux-review/SKILL.md`

**Interfaces:**
- Consumes: `../knowledge/ux-rubric.md`.
- Produces: user-facing findings table `| # | Severity | Dimension | Location | Problem | Fix |`; read-only unless `--fix`.

- [ ] **Step 1: Write the skill with exact frontmatter**

Frontmatter (verbatim):
```yaml
---
name: ui-ux-review
description: "Use when reviewing, auditing, or critiquing a given UI/UX and you want structured feedback — a live URL/localhost, a screenshot image, source component/CSS files, or a Figma file. Returns a prioritized findings table (hierarchy, spacing, typography, WCAG contrast, motion, a11y, UX heuristics) with concrete fixes. Read-only unless --fix. Not for building new UI (use ui-ux-build)."
---
```

Body must specify:
1. `## Input router` — deterministic branch by input type (Rule 5):
   - URL / `localhost` / `http(s)://` → Claude-in-Chrome MCP: navigate, screenshot, read computed styles + console; measure contrast and tap-target sizes.
   - image path (`.png/.jpg/.webp`) → Read the image, critique visually.
   - code path or dir → Read/Grep/Glob the components/CSS.
   - `figma.com` URL or file key → Figma MCP `get_design_context` / `get_screenshot` / `get_variable_defs`.
   - Graceful degrade: MCP unavailable → ask for a screenshot instead; say so explicitly (Rule 12).
2. `## Rubric` — "Read `../knowledge/ux-rubric.md` and evaluate against every dimension."
3. `## Output` — the findings table format above, sorted by severity; each row's Fix is concrete (values/props, not "improve spacing"). End with a 2–3 line summary of top themes.
4. `## --fix mode` — only when the user passes `--fix`: apply edits to the working tree on the current branch, never auto-commit, show a diff summary.

- [ ] **Step 2: Verify frontmatter and required sections**

Run: `python3 -c "import re,sys;t=open('ui-ux-studio/skills/ui-ux-review/SKILL.md').read();m=re.match(r'^---\n(.*?)\n---',t,re.S);assert m and 'name: ui-ux-review' in m.group(1);print('frontmatter ok')"`
Expected: `frontmatter ok`
Run: `grep -E '^## (Input router|Rubric|Output)' ui-ux-studio/skills/ui-ux-review/SKILL.md | wc -l`
Expected: `3`

- [ ] **Step 3: Commit**

```bash
git add ui-ux-studio/skills/ui-ux-review/SKILL.md
git commit -m "feat: add ui-ux-review skill"
```

---

### Task 6: `ui-ux-build` skill

**Files:**
- Create: `ui-ux-studio/skills/ui-ux-build/SKILL.md`

**Interfaces:**
- Consumes: `../knowledge/design-references.md`, `../knowledge/taste-rules.md`.
- Produces: UI code in the requested stack + a stated "vibe + craft applied" note (the Output contract from taste-rules).

- [ ] **Step 1: Write the skill with exact frontmatter**

Frontmatter (verbatim):
```yaml
---
name: ui-ux-build
description: "Use when building, creating, or redesigning UI — a page, component, screen, or full layout — and you want modern, non-templated output instead of a generic look. Grounds the design in a real brand aesthetic (Linear/Stripe/Vercel/Notion…) plus encoded craft rules (type scale, real shadows, motion, dark mode). Targets React+Tailwind, HTML/CSS, Vue/Svelte, or mobile (RN/Flutter/SwiftUI). Not for reviewing existing UI (use ui-ux-review)."
---
```

Body must specify the flow:
1. `## 1. Pick a vibe → reference` — read `../knowledge/design-references.md`; match the request to a brand vibe (or fetch on demand per that doc). State the chosen vibe.
2. `## 2. Apply craft` — read `../knowledge/taste-rules.md`; apply the craft rules; obey the anti-boring guardrail.
3. `## 3. Trend (optional)` — when the user says "modern/latest/2026", `WebSearch` "latest <thing> UI" and fold in current patterns.
4. `## 4. Emit code` — in the named stack; default React+Tailwind for web when unspecified. Include real empty/loading/error states.
5. `## Output contract` — end output by naming the reference vibe + craft rules applied and confirming zero anti-boring guardrail hits (per taste-rules).

- [ ] **Step 2: Verify frontmatter and flow sections**

Run: `python3 -c "import re;t=open('ui-ux-studio/skills/ui-ux-build/SKILL.md').read();m=re.match(r'^---\n(.*?)\n---',t,re.S);assert m and 'name: ui-ux-build' in m.group(1);print('frontmatter ok')"`
Expected: `frontmatter ok`
Run: `grep -Ec '^## ' ui-ux-studio/skills/ui-ux-build/SKILL.md`
Expected: `>=5`

- [ ] **Step 3: Commit**

```bash
git add ui-ux-studio/skills/ui-ux-build/SKILL.md
git commit -m "feat: add ui-ux-build skill"
```

---

### Task 7: Eval fixtures (behavioral verification)

**Files:**
- Create: `ui-ux-studio/evals/review-bad-ui/index.html` (fixture with known defects)
- Create: `ui-ux-studio/evals/review-bad-ui/EXPECTED.md` (defects the review must catch)
- Create: `ui-ux-studio/evals/build-vibe/EXPECTED.md` (golden-vibe build assertions)
- Create: `ui-ux-studio/evals/README.md` (how to run these evals)

**Interfaces:**
- Consumes: both skills. This is the real behavioral test per Rule 9 (verifies intent, not just structure).

- [ ] **Step 1: Write a deliberately bad UI fixture**

`ui-ux-studio/evals/review-bad-ui/index.html` — a small page that deliberately violates known rubric dimensions: light-gray text on white (contrast ~2:1), no visual hierarchy (all text same size/weight), inconsistent spacing (random margins), a 30px-tall tap "button", no focus styles, an unlabeled form input. Keep it ~40 lines.

- [ ] **Step 2: Write the expected-findings file**

`ui-ux-studio/evals/review-bad-ui/EXPECTED.md` — bullet list of defects the review MUST flag, each tagged with the dimension + minimum severity:
- Color & contrast — body text below 4.5:1 → blocker
- Visual hierarchy — no size/weight differentiation → major
- Accessibility — input has no label → major
- Accessibility — no visible focus style → major
- Mobile/Accessibility — tap target < 44px → major
- Spacing & rhythm — inconsistent margins → minor

- [ ] **Step 3: Write the build-vibe expectation**

`ui-ux-studio/evals/build-vibe/EXPECTED.md` — prompt: "Build a Linear-style dashboard header in React+Tailwind." Assertions the output must satisfy:
- Names "Linear" as the chosen reference vibe.
- Applies ≥3 craft rules (e.g. modular type scale, layered shadow, dark mode, accent color).
- States it hit zero anti-boring guardrail items.
- Emits React+Tailwind (not plain HTML) since the stack was named.

- [ ] **Step 4: Write the evals README**

`ui-ux-studio/evals/README.md` — explain these are manual/agent-run behavioral checks (not automated unit tests): to run, invoke each skill against the fixture and diff the result against `EXPECTED.md`. Reference the repo's top-level `evals/` convention.

- [ ] **Step 5: Verify fixtures exist and are self-consistent**

Run: `ls ui-ux-studio/evals/review-bad-ui/index.html ui-ux-studio/evals/review-bad-ui/EXPECTED.md ui-ux-studio/evals/build-vibe/EXPECTED.md ui-ux-studio/evals/README.md`
Expected: all four paths listed, no error.
Run: `grep -Eic 'contrast|focus|label|tap|target' ui-ux-studio/evals/review-bad-ui/EXPECTED.md`
Expected: `>=4`

- [ ] **Step 6: Run the review skill against the fixture (acceptance)**

Invoke `ui-ux-review` on `ui-ux-studio/evals/review-bad-ui/index.html`. Confirm every defect in `EXPECTED.md` appears in the findings table at ≥ the stated severity. If any is missed, fix the rubric/skill (Tasks 2/5) and re-run — do not mark complete with a miss (Rule 12).

- [ ] **Step 7: Commit**

```bash
git add ui-ux-studio/evals
git commit -m "test: add eval fixtures for ui-ux-review and ui-ux-build"
```

---

### Task 8: Wire into repo docs + handoff

**Files:**
- Modify: `README.md` (repo root — add a short UI/UX Studio section/pointer)
- Modify: `docs/HANDOFF.md` (create if absent — Rule 15)

**Interfaces:**
- Consumes: everything above.

- [ ] **Step 1: Add a pointer in the root README**

Add a brief section to `README.md` noting the second plugin `ui-ux-studio` and its two skills, linking `ui-ux-studio/README.md`. Match the existing README's tone/format. Do not restructure existing content (Rule 3).

- [ ] **Step 2: Update the project handoff**

Update `docs/HANDOFF.md` with State / Verified / Next / Resume for this work (branch, how to run the evals, spec + plan paths). Per Rule 15, keep it short and current.

- [ ] **Step 3: Verify and commit**

Run: `grep -c ui-ux-studio README.md`
Expected: `>=1`
```bash
git add README.md docs/HANDOFF.md
git commit -m "docs: reference ui-ux-studio plugin and update handoff"
```

---

## Self-Review

**Spec coverage:**
- Packaging (subdir plugin + marketplace) → Task 1. ✅
- `ux-rubric.md` / `taste-rules.md` / `design-references.md` → Tasks 2/3/4. ✅
- `ui-ux-review` 4-input router + findings table + `--fix` → Task 5. ✅
- `ui-ux-build` vibe→reference→craft→emit + anti-boring guardrail → Task 6. ✅
- Reference-pack strategy (15 distilled + fetch-on-demand) → Task 4. ✅
- Target stacks (web + mobile) → Global Constraints + Tasks 5/6. ✅
- Attribution/MIT → Global Constraints + NOTICE (Task 1) + `## Sources` in each knowledge doc. ✅
- Testing (defect fixture + golden-vibe) → Task 7. ✅
- Open items resolved: plugin layout (subdir) + licenses (MIT) settled before planning; remaining runtime-MCP-availability handled via graceful degrade in Task 5.

**Placeholder scan:** No "TBD/TODO". Knowledge-doc tasks specify exact section lists + verify greps rather than full prose (prose is the writing act; structure and required content are pinned). Frontmatter given verbatim where it drives triggering.

**Type consistency:** Skill names (`ui-ux-build`, `ui-ux-review`), knowledge paths (`../knowledge/*.md`), the findings-table columns, and the Output-contract requirement are consistent across Tasks 3/5/6/7.
