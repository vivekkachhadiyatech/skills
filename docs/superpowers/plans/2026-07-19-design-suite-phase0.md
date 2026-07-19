# Design Suite — Phase 0 (Foundation Spine) Implementation Plan

> **⚠️ SUPERSEDED — regenerate before executing.** This plan predates the 2026-07-19 repo
> restructure. It assumes a single `design-core` plugin with a `shared/`+sync KB and
> co-located skills. Final architecture is MODULAR: separate plugins under `plugins/design/`
> (`orchestrator`, `design-references`, `ui-design`, `visual-critique`), knowledge owned per
> plugin, cross-plugin **skill calls** (not shared files), no `shared/`, no sync. Regenerate
> from the updated master spec's Packaging + Phase 0 sections. Task *content* (DESIGN.md
> format, design.md lint contrast gate, synthesis, zero-assumption gate, evals) still
> applies — only file paths + plugin boundaries change.

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Ship the design-suite foundation spine — a `design-core` plugin with the orchestrator, the DESIGN.md-format knowledge core, a combinatorial-synthesis build path, an absorbed multi-input scored critique, and the `@google/design.md` CLI wired as the deterministic WCAG-contrast gate — proving the whole risky pattern end-to-end before scaling to all nine stages.

**Architecture:** One `design-core` plugin (co-located to dodge the unverified cross-plugin-invocation risk). An `design-orchestrator` skill routes a request through a zero-assumption gate to two co-located skills: `ui-design` (build via combinatorial synthesis over a DESIGN.md-format reference corpus) and `visual-critique` (absorbed `ui-ux-review`, multi-input + 12-category /100). The `@google/design.md` CLI (`lint`/`export`) is the source of truth for contrast and token export; the build self-check is a fallback only. KB is migrated from the shipped `ui-ux-studio` v2.

**Tech Stack:** Claude Code plugin/skill format (SKILL.md + frontmatter); markdown knowledge docs in the official DESIGN.md format (YAML front-matter tokens + `{path.to.token}` refs + canonical sections); `@google/design.md` npm CLI (Apache-2.0); shell wrapper scripts; no runtime app code.

## Global Constraints

- Branch `feat/design-suite` (already created). Commit messages carry NO AI attribution (Rule 20).
- Spec: `docs/superpowers/specs/2026-07-18-design-suite-master-design.md`. This plan implements its **Phase 0** only.
- Licensing: distill + credit. MIT (Owl-Listener © 2026 MC Dean, emil, VoltAgent), Apache-2.0 (google-labs-code/design.md). `NOTICE` retains every upstream notice; `SOURCES-COVERAGE.md` is the fail-loud attribution ledger.
- Thin-skill pattern: SKILL.md orchestrates + reads `../knowledge/*.md`; frontmatter is EXACTLY `name` + `description`. Knowledge path from a skill is `../knowledge/<doc>.md`.
- **Reference corpus + emitted tokens + `system.md` use the official DESIGN.md format** (YAML front-matter: colors/typography/spacing/components; body sections Overview, Colors, Typography, Layout, Elevation, Shapes, Components, Do's/Don'ts; `{path.to.token}` refs). Each reference entry adds a `tags:` block (industry, product-type, style, mood, era, motion-intensity, density) for retrieval.
- **Contrast is validated by `npx @google/design.md lint`, not model self-attestation** — deterministic gate (Rule 5). Model self-check is a documented fallback only when the CLI is unavailable.
- **Combinatorial synthesis, hard rule:** a build blends ≥2 distinct references and names their provenance; cloning a single reference's look verbatim is a guardrail violation.
- **Zero-assumption gate, hard rule:** when <100% confident or a needed detail is missing, ASK (AskUserQuestion, batched, recommended defaults) and emit nothing until answered; applies to every route.
- Do not modify the shipped `ui-ux-studio` plugin except to add a "superseded by design-suite" note (Task 10). Both must not be the advertised path (Rule 7).

---

### Task 1: `design-core` plugin scaffold + marketplace + NOTICE

**Files:**
- Create: `design-suite/.claude-plugin/marketplace.json`
- Create: `design-suite/design-core/.claude-plugin/plugin.json`
- Create: `design-suite/design-core/NOTICE`
- Create: `design-suite/design-core/README.md`

**Interfaces:**
- Produces: the `design-core` plugin recognized by its own marketplace; skills live under `design-suite/design-core/skills/`.

- [ ] **Step 1: marketplace.json**

`design-suite/.claude-plugin/marketplace.json`:
```json
{
  "name": "design-suite-marketplace",
  "owner": { "name": "Pranav Dalal", "email": "Pdalal@officebeacon.com" },
  "plugins": [
    { "name": "design-core", "source": "./design-core", "description": "Design-suite foundation: orchestrator, DESIGN.md-format knowledge core, combinatorial-synthesis build, multi-input scored critique, and the @google/design.md contrast gate." }
  ]
}
```

- [ ] **Step 2: plugin.json**

`design-suite/design-core/.claude-plugin/plugin.json`:
```json
{
  "name": "design-core",
  "version": "0.1.0",
  "description": "Foundation of the design suite: design-orchestrator routes any design request through a zero-assumption gate to build (combinatorial synthesis over a DESIGN.md-format reference corpus) and critique (multi-input, 12-category /100), with google-labs DESIGN.md lint as the deterministic WCAG-contrast gate.",
  "author": { "name": "Pranav Dalal", "email": "Pdalal@officebeacon.com" },
  "keywords": ["design", "ui", "ux", "design-system", "design.md", "orchestrator", "accessibility", "synthesis"],
  "license": "MIT"
}
```

- [ ] **Step 3: NOTICE (every upstream retained)**

`design-suite/design-core/NOTICE`:
```
This suite distills/adopts material from the following projects.

Owl-Listener/designer-skills — Copyright (c) 2026 MC Dean — MIT
emilkowalski/skills — Copyright (c) 2026 Emil Kowalski — MIT
VoltAgent/awesome-design-md & awesome-claude-design — Copyright (c) 2026 VoltAgent — MIT
google-labs-code/design.md — Copyright (c) 2026 Google LLC — Apache-2.0
  (DESIGN.md format spec + @google/design.md CLI)

Distilled/derived content and adopted formats are used under their respective
licenses; the above notices are retained per their terms.
```

- [ ] **Step 4: README** — `design-suite/design-core/README.md`, ≤60 lines: what design-core is, the orchestrator entry, the DESIGN.md format + `@google/design.md` dependency, a `## Sources` section. Keep additive.

- [ ] **Step 5: Verify**

Run: `python3 -c "import json;json.load(open('design-suite/.claude-plugin/marketplace.json'));json.load(open('design-suite/design-core/.claude-plugin/plugin.json'));print('ok')"`
Expected: `ok`
Run: `grep -c 'Apache-2.0' design-suite/design-core/NOTICE`
Expected: `>=1`

- [ ] **Step 6: Commit**

```bash
git add design-suite/.claude-plugin design-suite/design-core/.claude-plugin design-suite/design-core/NOTICE design-suite/design-core/README.md
git commit -m "feat: scaffold design-core plugin, marketplace, and NOTICE"
```

---

### Task 2: `design.md` CLI wrapper + deterministic contrast-gate test

**Files:**
- Create: `design-suite/design-core/scripts/dmd.sh`
- Create: `design-suite/design-core/scripts/test-dmd.sh`
- Create: `design-suite/design-core/tests/fixtures/bad-contrast.design.md`
- Create: `design-suite/design-core/tests/fixtures/good-contrast.design.md`

**Interfaces:**
- Produces: `dmd.sh lint <file>` (exit 0 pass / non-0 on lint failure incl. WCAG contrast) and `dmd.sh export <file> <format>`. Consumed by the build (Task 5) and critique (Task 6).

- [ ] **Step 1: Wrapper**

`design-suite/design-core/scripts/dmd.sh` (bash, `set -euo pipefail`): thin wrapper over `npx --yes @google/design.md@latest "$@"`. If `npx`/network unavailable, print `DMD_UNAVAILABLE` to stderr and exit 3 (so callers can fall back to model self-check, never silently pass). Subcommands passed through: `lint`, `export`, `diff`, `spec`.

- [ ] **Step 2: Fixtures**

`bad-contrast.design.md` — a minimal valid DESIGN.md whose body text color on background computes < 4.5:1 (e.g. `#AAAAAA` on `#FFFFFF`). `good-contrast.design.md` — same shape, AA-passing (e.g. `#595959` on `#FFFFFF`). Both use the canonical front-matter + sections so `lint` parses them.

- [ ] **Step 3: Test**

`test-dmd.sh` (bash): 
```bash
#!/usr/bin/env bash
set -uo pipefail
cd "$(dirname "$0")/.."
bash scripts/dmd.sh lint tests/fixtures/good-contrast.design.md; good=$?
bash scripts/dmd.sh lint tests/fixtures/bad-contrast.design.md; bad=$?
if [ "$good" = 3 ] || [ "$bad" = 3 ]; then echo "SKIP: @google/design.md CLI unavailable"; exit 0; fi
[ "$good" = 0 ] || { echo "FAIL: good fixture should lint clean"; exit 1; }
[ "$bad" != 0 ] || { echo "FAIL: bad-contrast fixture should FAIL lint"; exit 1; }
echo "PASS: contrast gate is deterministic (good=pass, bad=fail)"
```

- [ ] **Step 4: Run**

Run: `bash design-suite/design-core/scripts/test-dmd.sh`
Expected: `PASS` (or `SKIP` if the CLI can't be fetched in this environment — report which; do not fake a PASS).

- [ ] **Step 5: Commit**

```bash
git add design-suite/design-core/scripts/dmd.sh design-suite/design-core/scripts/test-dmd.sh design-suite/design-core/tests/fixtures
git commit -m "feat: @google/design.md CLI wrapper with deterministic contrast-gate test"
```

---

### Task 3: Migrate KB core to `design-core/knowledge` + seed DESIGN.md reference corpus

**Files:**
- Create: `design-suite/design-core/skills/knowledge/` — copy from shipped v2: `taste-rules.md`, `motion-and-animation.md`, `design-intelligence.md`, `product-and-ux-strategy.md`, `ux-rubric.md`
- Create: `design-suite/design-core/skills/knowledge/landing-craft.md`
- Create: `design-suite/design-core/skills/knowledge/references/` — 8 seed entries in DESIGN.md format
- Create: `design-suite/design-core/skills/knowledge/references/INDEX.md`

**Interfaces:**
- Produces: the KB the build + critique read; the tagged reference corpus the synthesis engine retrieves from.

- [ ] **Step 1: Copy v2 KB docs verbatim**

Copy the five docs from `ui-ux-studio/skills/knowledge/` into `design-core/skills/knowledge/` unchanged (they are already good). Keep their `## Sources`.

- [ ] **Step 2: `landing-craft.md`**

New doc capturing the unitedcarriers decode (from `docs/research/2026-07-18-design-skills-landscape.md` §4): the Lenis + GSAP(ScrollTrigger `.from`/stagger/clip-path) + Barba + Swiper recipe; easings biased to `circ.inOut`/`power3`; required `prefers-reduced-motion` fallback; no-WebGL note. `## Sources` credits the R&D + Lenis/GSAP docs.

- [ ] **Step 3: 8 seed references in DESIGN.md format**

Pick 8 vibe-spread brands already distilled in v2's `design-references-full.md` (e.g. Linear, Stripe, Vercel, Notion, Apple, Spotify, Coinbase, Airbnb). For each, write `references/<brand>.design.md` in the **official DESIGN.md format**: YAML front-matter (colors/typography/spacing/components) + a `tags:` block (industry, product-type, style, mood, era, motion-intensity, density) + canonical body sections. Each MUST `lint` clean via `scripts/dmd.sh lint` (or note SKIP if CLI unavailable).

- [ ] **Step 4: `references/INDEX.md`**

A table: `brand | industry | style | mood | density | motion` (from each entry's tags) so the synthesis engine can filter by tag before reading full entries. State the add-a-reference path: drop a `<name>.design.md` in → re-run the index generator.

- [ ] **Step 5: Verify**

Run: `ls design-suite/design-core/skills/knowledge/references/*.design.md | wc -l`
Expected: `8`
Run: `grep -c 'tags:' design-suite/design-core/skills/knowledge/references/*.design.md | grep -c ':1'` (each has a tags block)
Expected: `8`
Run (lint the corpus, tolerate CLI-absent): `for f in design-suite/design-core/skills/knowledge/references/*.design.md; do bash design-suite/design-core/scripts/dmd.sh lint "$f" || true; done; echo done`
Expected: `done` (report any real lint failures)

- [ ] **Step 6: Commit**

```bash
git add design-suite/design-core/skills/knowledge
git commit -m "feat: migrate KB to design-core and seed 8 DESIGN.md-format references with tags"
```

---

### Task 4: Extend `ux-rubric.md` — make the contrast dimension defer to `design.md lint`

**Files:**
- Modify: `design-suite/design-core/skills/knowledge/ux-rubric.md`

**Interfaces:**
- Produces: a rubric whose contrast scoring is sourced from the deterministic linter, not model judgment.

- [ ] **Step 1: Edit**

In the `## Color & contrast` dimension and the `## Scorecard` Accessibility row, add: "Contrast is scored from `scripts/dmd.sh lint` output (deterministic WCAG). Only when the CLI is unavailable does the reviewer estimate ratios, and it must say so. A build/design that fails `lint` contrast cannot score Accessibility ≥70." Do not otherwise alter existing dimensions.

- [ ] **Step 2: Verify**

Run: `grep -qi 'dmd.sh lint\|design.md lint' design-suite/design-core/skills/knowledge/ux-rubric.md && echo OK`
Expected: `OK`

- [ ] **Step 3: Commit**

```bash
git add design-suite/design-core/skills/knowledge/ux-rubric.md
git commit -m "feat: rubric contrast dimension defers to deterministic design.md lint"
```

---

### Task 5: `ui-design` build skill — combinatorial synthesis over the DESIGN.md corpus

**Files:**
- Create: `design-suite/design-core/skills/ui-design/SKILL.md`
- Create: `design-suite/design-core/skills/knowledge/synthesis.md`

**Interfaces:**
- Consumes: `../knowledge/references/INDEX.md` + entries, `taste-rules.md`, `motion-and-animation.md`, `design-intelligence.md`, `scripts/dmd.sh`.
- Produces: a build behavior that emits a DESIGN.md token set + UI code + a provenance attestation naming ≥2 blended sources.

- [ ] **Step 1: `synthesis.md` KB**

Document the 4-step synthesis method (from the spec): (1) retrieve — filter `references/INDEX.md` by request tags to a shortlist across ALL sources; (2) extract a DISTINCT idea from each of ≥2 chosen refs (palette logic / grid rhythm / motion signature / type pairing); (3) synthesize a novel blend, obey the anti-boring guardrail; (4) trace — emit a provenance block naming which reference gave which idea, ≥2 sources. Include the anti-copy rule: reproducing one source verbatim is a violation.

- [ ] **Step 2: `ui-design/SKILL.md`**

Frontmatter verbatim:
```yaml
---
name: ui-design
description: "Use when building or redesigning UI — page, component, screen, or layout — and you want a modern, ORIGINAL design blended from multiple references (never a single-brand clone). Retrieves relevant references from the DESIGN.md corpus, synthesizes a unique design, emits DESIGN.md tokens, and validates contrast with the design.md linter. Not for auditing existing UI (use visual-critique)."
---
```
Body sections:
- `## Zero-assumption gate` — the hard rule (ask when <100% confident; emit nothing until answered).
- `## 1. Retrieve` — read `../knowledge/synthesis.md`; filter `../knowledge/references/INDEX.md` by request tags; pick ≥2 distinct references.
- `## 2. Synthesize` — extract a distinct idea from each; apply `taste-rules.md` craft + anti-boring guardrail; motion per `motion-and-animation.md`.
- `## 3. Emit` — produce a DESIGN.md token set for the design, then the UI code in the requested stack (default React+Tailwind); real states; responsive; reduced-motion.
- `## 4. Validate` — run `scripts/dmd.sh lint` on the emitted DESIGN.md for deterministic contrast; if it fails, fix tokens and re-lint (CLI-absent → model self-check + say so).
- `## Output contract` — a provenance attestation block naming ≥2 references and which idea each contributed, + confirming zero anti-boring/anti-copy violations.

- [ ] **Step 3: Verify**

Run: `python3 -c "import re;t=open('design-suite/design-core/skills/ui-design/SKILL.md').read();m=re.match(r'^---\n(.*?)\n---',t,re.S);assert m and 'name: ui-design' in m.group(1);print('ok')"`
Expected: `ok`
Run: `grep -E '^## (Zero-assumption gate|1\. Retrieve|2\. Synthesize|3\. Emit|4\. Validate|Output contract)' design-suite/design-core/skills/ui-design/SKILL.md | wc -l`
Expected: `6`
Run: `grep -q 'dmd.sh lint' design-suite/design-core/skills/ui-design/SKILL.md && grep -qi 'provenance\|>=2\|two distinct\|anti-copy' design-suite/design-core/skills/ui-design/SKILL.md && echo OK`
Expected: `OK`

- [ ] **Step 4: Commit**

```bash
git add design-suite/design-core/skills/ui-design design-suite/design-core/skills/knowledge/synthesis.md
git commit -m "feat: ui-design build skill with combinatorial synthesis and design.md contrast validation"
```

---

### Task 6: `visual-critique` skill — absorb `ui-ux-review` (multi-input + scored) + wire lint

**Files:**
- Create: `design-suite/design-core/skills/visual-critique/SKILL.md`

**Interfaces:**
- Consumes: `../knowledge/ux-rubric.md` (+ Scorecard), `scripts/dmd.sh`.
- Produces: multi-input audit (URL/screenshot/source/Figma) → 12-category /100 scorecard + findings; contrast from `dmd.sh lint`.

- [ ] **Step 1: SKILL.md**

Port the shipped `ui-ux-studio/skills/ui-ux-review/SKILL.md` (input router + rubric + output + scored mode) into `visual-critique`. Frontmatter verbatim:
```yaml
---
name: visual-critique
description: "Use when reviewing, auditing, or critiquing a given UI/UX — live URL/localhost, screenshot, source, or Figma — for structured feedback or a 0–100 score. Returns a prioritized findings table (hierarchy, spacing, type, WCAG contrast, motion, a11y, heuristics) and, in scored mode, a 12-category /100 scorecard. Contrast is from the design.md linter. Not for building new UI (use ui-design)."
---
```
Keep the v2 sections (`## Input router`, `## Rubric`, `## Output`, `## --fix mode`, `## Scored mode`). Add: contrast findings/scores come from `scripts/dmd.sh lint` when the input exposes a DESIGN.md/token set or emitted CSS the linter can read; otherwise estimate and say so.

- [ ] **Step 2: Verify**

Run: `python3 -c "import re;t=open('design-suite/design-core/skills/visual-critique/SKILL.md').read();m=re.match(r'^---\n(.*?)\n---',t,re.S);assert m and 'name: visual-critique' in m.group(1);print('ok')"`
Expected: `ok`
Run: `grep -E '^## (Input router|Rubric|Output|Scored mode)' design-suite/design-core/skills/visual-critique/SKILL.md | wc -l`
Expected: `4`

- [ ] **Step 3: Commit**

```bash
git add design-suite/design-core/skills/visual-critique
git commit -m "feat: visual-critique skill (absorb ui-ux-review, contrast via design.md lint)"
```

---

### Task 7: `design-orchestrator` skill — gate, route, adversarial gate, system.md persistence

**Files:**
- Create: `design-suite/design-core/skills/design-orchestrator/SKILL.md`
- Create: `design-suite/design-core/skills/knowledge/system-md.md`

**Interfaces:**
- Consumes: `ui-design`, `visual-critique` (co-located), `scripts/dmd.sh`, the KB.
- Produces: the suite's entry behavior.

- [ ] **Step 1: `system-md.md` KB**

Document the `system.md` persistence pattern (Dammyjay93, in DESIGN.md format): a project-root `system.md` holding the adopted token set; the orchestrator/build reads it on start (conform to it — reuse, don't re-invent) and writes/updates it after a build so decisions persist across sessions (drift prevention). `## Sources` credits Dammyjay93 + google-labs DESIGN.md.

- [ ] **Step 2: `design-orchestrator/SKILL.md`**

Frontmatter verbatim:
```yaml
---
name: design-orchestrator
description: "Main entry for the design suite. Use for any design request — research, strategy, systems, UI build, interaction, prototyping, critique, or an interactive landing page. Runs a zero-assumption gate, then routes to the right stage skill(s), grounds work in a persisted system.md, and scores any built UI with visual-critique before delivering. Start here."
---
```
Body:
- `## Zero-assumption gate` — hard rule (ask when <100% confident; block until answered; applies to every route).
- `## Design-context scan` — read a project `system.md` (per `../knowledge/system-md.md`) + scan for existing tokens; reuse them; greenfield → synthesize.
- `## Classify + route` — map the request to stage(s): build → `ui-design`; audit/score → `visual-critique`. (Other stages arrive in later phases; if a request needs one not yet installed, say so — Rule 12 — don't fake it.) Guided, skippable, confirm-between-steps.
- `## Adversarial gate` — any UI produced by `ui-design` is scored by `visual-critique` scored mode (pass ≥90 & no category <70; contrast via `dmd.sh lint`); refine ≤2 rounds, else report honestly.
- `## Persist` — after a build, update `system.md` with the adopted tokens.
- `## Deliver` — UI + provenance attestation + scorecard.

- [ ] **Step 3: Verify**

Run: `python3 -c "import re;t=open('design-suite/design-core/skills/design-orchestrator/SKILL.md').read();m=re.match(r'^---\n(.*?)\n---',t,re.S);assert m and 'name: design-orchestrator' in m.group(1);print('ok')"`
Expected: `ok`
Run: `grep -E '^## (Zero-assumption gate|Design-context scan|Classify \+ route|Adversarial gate|Persist|Deliver)' design-suite/design-core/skills/design-orchestrator/SKILL.md | wc -l`
Expected: `6`
Run: `grep -q 'visual-critique' design-suite/design-core/skills/design-orchestrator/SKILL.md && grep -q 'ui-design' design-suite/design-core/skills/design-orchestrator/SKILL.md && echo OK`
Expected: `OK`

- [ ] **Step 4: Commit**

```bash
git add design-suite/design-core/skills/design-orchestrator design-suite/design-core/skills/knowledge/system-md.md
git commit -m "feat: design-orchestrator (gate, route, adversarial score, system.md persistence)"
```

---

### Task 8: `SOURCES-COVERAGE.md` manifest + fail-loud check

**Files:**
- Create: `design-suite/design-core/skills/knowledge/SOURCES-COVERAGE.md`
- Create: `design-suite/design-core/scripts/check-coverage.sh`

**Interfaces:**
- Produces: the attribution + coverage ledger; a check that every upstream referenced in NOTICE is classified.

- [ ] **Step 1: Manifest**

`SOURCES-COVERAGE.md` — mirror the master spec's KB-vs-Skill table for what Phase 0 actually landed: each source (Owl-Listener, v2 KB, v2 ui-ux-build→ui-design, v2 ui-ux-review→visual-critique, emil, VoltAgent, google-labs design.md, unitedcarriers decode, Dammyjay93 system.md) → disposition (KB / Skill / Format / Tool) + where. Note deferred sources (jiji262, Anthropic, design-audit, julianoczkowski) as "later phase".

- [ ] **Step 2: Check script**

`check-coverage.sh` (bash): assert every project named in `NOTICE` (Owl-Listener, emil, VoltAgent, google-labs) appears in `SOURCES-COVERAGE.md`; exit non-zero + name any missing (fail loud).

- [ ] **Step 3: Verify**

Run: `bash design-suite/design-core/scripts/check-coverage.sh && echo OK`
Expected: `OK`

- [ ] **Step 4: Commit**

```bash
git add design-suite/design-core/skills/knowledge/SOURCES-COVERAGE.md design-suite/design-core/scripts/check-coverage.sh
git commit -m "feat: sources-coverage manifest with fail-loud attribution check"
```

---

### Task 9: Evals — synthesis, contrast gate, routing, zero-assumption (+ acceptance)

**Files:**
- Create: `design-suite/design-core/evals/synthesis-blend/EXPECTED.md`
- Create: `design-suite/design-core/evals/contrast-gate/EXPECTED.md`
- Create: `design-suite/design-core/evals/orchestrator-route/EXPECTED.md`
- Create: `design-suite/design-core/evals/README.md`

**Interfaces:**
- Consumes: Tasks 5/6/7 + the dmd fixtures. Behavioral tests (Rule 9).

- [ ] **Step 1: synthesis-blend expectation**

Prompt: "build a hero section for a developer-tools startup, calm/technical vibe." Assertions: `ui-design` retrieves ≥2 references from the corpus; output names ≥2 distinct sources in its provenance block with which idea each gave; does NOT reproduce any single reference verbatim; emits a DESIGN.md token set.

- [ ] **Step 2: contrast-gate expectation**

Assertion: a design whose tokens fail WCAG is caught by `scripts/dmd.sh lint` (deterministic) and blocked from Accessibility ≥70 — NOT passed on a model's say-so. References the `bad-contrast.design.md` fixture.

- [ ] **Step 3: orchestrator-route + zero-assumption expectation**

Assertions: (a) "audit https://stripe.com" routes to `visual-critique`; "build a pricing page" routes to `ui-design`; (b) an ambiguous prompt ("make it nicer", no target) → orchestrator ASKS, emits nothing; (c) a request needing a not-yet-installed stage (e.g. "run user interviews") is reported as unavailable, not faked.

- [ ] **Step 4: evals README** — how to run (invoke the skill/orchestrator against each prompt, diff vs EXPECTED). Reference the repo `evals/` convention.

- [ ] **Step 5: Verify fixtures**

Run: `ls design-suite/design-core/evals/*/EXPECTED.md | wc -l`
Expected: `3`
Run: `grep -qi 'provenance\|>=2\|two' design-suite/design-core/evals/synthesis-blend/EXPECTED.md && grep -qi 'lint\|deterministic' design-suite/design-core/evals/contrast-gate/EXPECTED.md && grep -qi 'ask\|clarif' design-suite/design-core/evals/orchestrator-route/EXPECTED.md && echo OK`
Expected: `OK`

- [ ] **Step 6: Acceptance run (controller)**

Invoke `design-orchestrator` on the three eval prompts. Confirm: synthesis blends ≥2 sources w/ provenance (no clone); contrast gate blocks the bad fixture deterministically; routing + zero-assumption behave per EXPECTED. If any fails, fix the relevant skill and re-run (Rule 12).

- [ ] **Step 7: Commit**

```bash
git add design-suite/design-core/evals
git commit -m "test: design-core evals (synthesis blend, deterministic contrast gate, routing, zero-assumption)"
```

---

### Task 10: Docs + v2 superseded note + handoff

**Files:**
- Modify: `ui-ux-studio/README.md` (add a superseded note)
- Modify: `docs/HANDOFF.md`
- Modify: `README.md` (repo root — point to design-suite)

**Interfaces:**
- Consumes: everything above.

- [ ] **Step 1: v2 superseded note**

Add to `ui-ux-studio/README.md` (top, additive): "**Superseded by `design-suite` (design-core)** — ui-ux-build/ui-ux-review and this KB are absorbed there; design-suite is the advertised path. This plugin remains installable during migration." (Rule 7 — one advertised path.)

- [ ] **Step 2: Root README + HANDOFF**

Root `README.md`: short pointer to `design-suite/` and the master spec. `docs/HANDOFF.md`: State (Phase 0 spine built on `feat/design-suite`), Verified (evals/acceptance results), Next (Phases 1–9: remaining stages + split into installable plugins + landing sub-skill; verify cross-plugin invocation before splitting), Resume (branch, spec + this plan paths, how to run evals + `dmd.sh`).

- [ ] **Step 3: Verify + commit**

Run: `grep -qi 'design-suite' README.md && grep -qi 'superseded' ui-ux-studio/README.md && echo OK`
Expected: `OK`
```bash
git add README.md ui-ux-studio/README.md docs/HANDOFF.md
git commit -m "docs: point to design-suite, mark ui-ux-studio superseded, update handoff"
```

---

## Self-Review

**Spec coverage (Phase 0 slice of the master spec):**
- design-core scaffold + modular marketplace seed → Task 1. ✅
- DESIGN.md format adoption (corpus + tokens + system.md) → Tasks 3, 5, 7. ✅
- `@google/design.md` CLI as deterministic contrast gate → Tasks 2, 4, 5, 6. ✅
- Growing corpus + tags + add-a-reference path → Task 3. ✅
- Combinatorial synthesis (≥2 sources, provenance, anti-copy) → Tasks 5, 9. ✅
- Zero-assumption gate → Tasks 5, 7, 9. ✅
- Multi-input scored critique (absorb v2) → Task 6. ✅
- Orchestrator (gate/route/adversarial/persist) + system.md persistence → Task 7. ✅
- Coverage manifest + fail-loud attribution (MIT + Apache) → Tasks 1, 8. ✅
- v2 superseded (Rule 7) → Task 10. ✅
- Deferred to later phases (documented, not silently dropped): the other 8 stage plugins, splitting into separate installable plugins, full 74-brand migration, interactive-landing-page, jiji262/Anthropic/design-audit distills.

**Placeholder scan:** No TBD/TODO. Knowledge/skill tasks give exact frontmatter + section lists + verify greps; the CLI wrapper + fixtures + tests are concrete; CLI-absent paths report SKIP honestly rather than fake a pass.

**Type/name consistency:** skill names (`design-orchestrator`, `ui-design`, `visual-critique`), `scripts/dmd.sh` (`lint`/`export`), the DESIGN.md format, the pass threshold (≥90 & no cat <70), the ≥2-source provenance rule, and `../knowledge/` paths are consistent across Tasks 2–9.

**Network note:** Tasks 2/3/9 use `@google/design.md` via `npx`. If the environment can't fetch it, those steps report `SKIP`/`DMD_UNAVAILABLE` honestly (not a fake pass); the wrapper's exit-3 fallback keeps the model self-check available.
