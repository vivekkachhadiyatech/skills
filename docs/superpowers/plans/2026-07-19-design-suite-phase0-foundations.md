# Design Suite — Phase 0 (Foundations) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the three foundation plugins every other design-suite plugin calls — `quality-gate` (the only home of deterministic checking), `design-references` (the growing corpus + retrieval), and `design-systems` (the DESIGN.md token artifact) — reusing v2's corpus/sync as-is and depending on the `@google/design.md` CLI + chrome-devtools Lighthouse for determinism.

**Architecture:** Three self-contained plugins under `plugins/design/`, registered in the root marketplace. Each has `skills/<name>/SKILL.md` + its own `knowledge/`. Cross-plugin needs use skill calls, never shared files. `quality-gate` wraps the pinned `@google/design.md` CLI (static-token contrast + lint) and describes the chrome-devtools Lighthouse path (rendered-DOM a11y); `design-systems` delegates all contrast to `quality-gate`. Knowledge is DISTILLED into our docs (transcribe concrete rules), never vendored; tools/libs are depended on directly.

**Tech Stack:** Claude Code plugin/skill format; markdown knowledge in the official DESIGN.md schema; `@google/design.md` npm CLI (Apache-2.0, pinned); chrome-devtools MCP `lighthouse_audit` (env tool); bash wrappers; no runtime app code.

## Global Constraints

- Branch `feat/design-suite-replan` (already created). Commit messages carry NO AI attribution (Rule 20).
- Spec: `docs/superpowers/specs/2026-07-19-design-suite-master-v2.md`. This plan implements its **Phase 0** (quality-gate → design-references → design-systems).
- **Sourcing policy (spec, locked):** distill knowledge (transcribe concrete rules into our docs + credit), depend on tools/libs directly, NO vendored upstream files. wonjyou = re-express only; VoltAgent = link-only.
- **Determinism contract:** contrast/a11y is computed by `quality-gate` (design.md lint for tokens; Lighthouse for rendered DOM) — never model self-attestation. Other plugins CALL `quality-gate:gate`.
- Plugins live at `plugins/design/{quality-gate,design-references,design-systems}/`; each has `.claude-plugin/plugin.json`; register each in root `.claude-plugin/marketplace.json` (pluginRoot `./plugins`).
- Thin-skill: `SKILL.md` frontmatter is EXACTLY `name` + `description`; skills read `../knowledge/*.md`.
- Licensing: `NOTICE` per plugin retains upstream notices (Apache design.md, MIT emil/higgsfield/ours). Each distilled doc has `## Sources`.
- `@google/design.md` is ALPHA → wrap behind `dmd.sh`, pin a version, own the contract. CLI/MCP unavailable → report SKIP honestly, never fake a pass.

---

### Task 1: `quality-gate` scaffold + marketplace registration

**Files:**
- Create: `plugins/design/quality-gate/.claude-plugin/plugin.json`
- Create: `plugins/design/quality-gate/NOTICE`
- Create: `plugins/design/quality-gate/README.md`
- Modify: `.claude-plugin/marketplace.json`

**Interfaces:**
- Produces: the `quality-gate` plugin registered; skills under `plugins/design/quality-gate/skills/`.

- [ ] **Step 1: plugin.json**
```json
{
  "name": "quality-gate",
  "version": "0.1.0",
  "description": "Deterministic design quality gate for the design suite: WCAG contrast + design.md lint on tokens, rendered-DOM a11y via chrome-devtools Lighthouse, plus grep-checkable anti-pattern rules. The single home of deterministic checking — other plugins call it; nothing self-attests.",
  "author": { "name": "Pranav Dalal", "email": "Pdalal@officebeacon.com" },
  "keywords": ["design", "accessibility", "wcag", "contrast", "lint", "design.md"],
  "license": "MIT"
}
```

- [ ] **Step 2: NOTICE**
```
quality-gate depends on / distills from:
google-labs-code/design.md — Copyright (c) 2026 Google LLC — Apache-2.0 (CLI dependency)
higgsfield-ai/skills — MIT (AI-tell grep rules, distilled)
emilkowalski/skills — MIT (motion standards, distilled)
Notices retained per their licenses; upstream files are not vendored.
```

- [ ] **Step 3: README** — ≤50 lines: what quality-gate is, the `gate` skill, the design.md CLI + Lighthouse dependency, `## Sources`.

- [ ] **Step 4: register in marketplace** — add to `plugins` array (after existing entries, do not modify them):
```json
    { "name": "quality-gate", "source": "./plugins/design/quality-gate", "description": "Deterministic WCAG/contrast + design.md lint + Lighthouse a11y gate. Callable by other design plugins; nothing self-attests." }
```

- [ ] **Step 5: Verify**

Run: `python3 -c "import json;json.load(open('.claude-plugin/marketplace.json'));json.load(open('plugins/design/quality-gate/.claude-plugin/plugin.json'));print('ok')"`
Expected: `ok`

- [ ] **Step 6: Commit**
```bash
git add plugins/design/quality-gate/.claude-plugin plugins/design/quality-gate/NOTICE plugins/design/quality-gate/README.md .claude-plugin/marketplace.json
git commit -m "feat: scaffold quality-gate plugin and register in marketplace"
```

---

### Task 2: `dmd.sh` CLI wrapper + deterministic contrast-gate test

**Files:**
- Create: `plugins/design/quality-gate/scripts/dmd.sh`
- Create: `plugins/design/quality-gate/scripts/test-dmd.sh`
- Create: `plugins/design/quality-gate/tests/fixtures/bad-contrast.design.md`
- Create: `plugins/design/quality-gate/tests/fixtures/good-contrast.design.md`

**Interfaces:**
- Produces: `dmd.sh lint <file>` (exit 0 pass / non-0 lint fail incl. contrast / exit 3 = CLI unavailable) and `dmd.sh export|diff|spec`. Consumed by Task 3 (gate skill) and design-systems.

- [ ] **Step 1: Wrapper** — `dmd.sh` (bash, `set -euo pipefail`): thin wrapper over a PINNED CLI: `npx --yes @google/design.md@<pin> "$@"`. If `npx`/network unavailable, print `DMD_UNAVAILABLE` to stderr, exit 3. Pass through `lint|export|diff|spec`.

- [ ] **Step 2: Fixtures** — `bad-contrast.design.md`: minimal valid DESIGN.md (canonical front-matter + sections) with body text `#AAAAAA` on `#FFFFFF` (~1.6:1, fails). `good-contrast.design.md`: `#595959` on `#FFFFFF` (~7:1, passes). Both parseable by `lint`.

- [ ] **Step 3: Test** — `test-dmd.sh`:
```bash
#!/usr/bin/env bash
set -uo pipefail
cd "$(dirname "$0")/.."
bash scripts/dmd.sh lint tests/fixtures/good-contrast.design.md; g=$?
bash scripts/dmd.sh lint tests/fixtures/bad-contrast.design.md; b=$?
[ "$g" = 3 ] || [ "$b" = 3 ] && { echo "SKIP: @google/design.md CLI unavailable"; exit 0; }
[ "$g" = 0 ] || { echo "FAIL: good fixture should lint clean"; exit 1; }
[ "$b" != 0 ] || { echo "FAIL: bad-contrast fixture must FAIL lint"; exit 1; }
echo "PASS: contrast gate is deterministic"
```

- [ ] **Step 4: Run** — `bash plugins/design/quality-gate/scripts/test-dmd.sh` → `PASS` (or `SKIP` if CLI unfetchable — report which, don't fake).

- [ ] **Step 5: Commit**
```bash
git add plugins/design/quality-gate/scripts plugins/design/quality-gate/tests
git commit -m "feat: dmd.sh CLI wrapper with deterministic contrast-gate test"
```

---

### Task 3: `quality-gate` knowledge (grep rules) + `gate` skill

**Files:**
- Create: `plugins/design/quality-gate/skills/knowledge/gate-rules.md`
- Create: `plugins/design/quality-gate/skills/gate/SKILL.md`

**Interfaces:**
- Consumes: `../../scripts/dmd.sh`, `../knowledge/gate-rules.md`, chrome-devtools MCP `lighthouse_audit`.
- Produces: the `quality-gate:gate` skill — input tokens OR a URL → deterministic pass/fail + concrete fixes.

- [ ] **Step 1: `gate-rules.md`** — DISTILLED, concrete, grep-checkable rules with the deterministic-vs-judgment split (Hallmark model): a `## Deterministic (code/lint-checkable)` table (e.g. `transition-all`, >3 font-families, arbitrary `px` spacing not on scale, `overflow-x` on body, inline color/font, AI-tell greps distilled from higgsfield), a `## Contrast (math)` section (design.md lint for tokens; Lighthouse/axe for rendered DOM; thresholds 4.5:1 body / 3:1 large), a `## Motion standards` grep list (transform/opacity only, reduced-motion required — distilled from emil). `## Sources`: design.md (Apache), higgsfield (MIT), emil (MIT).

- [ ] **Step 2: `gate/SKILL.md`** — frontmatter verbatim:
```yaml
---
name: gate
description: "Use to deterministically check a design's quality — WCAG contrast, lint rules, motion/anti-pattern gates — on a DESIGN.md/token set OR a rendered URL. Returns a machine pass/fail (binary block, no partial credit) with concrete token/value fixes. Called by build/critique/motion/landing skills; contrast is NEVER model-attested. The single source of deterministic truth."
---
```
Body: `## Input router` (DESIGN.md/token file → `../../scripts/dmd.sh lint`; rendered URL → chrome-devtools `lighthouse_audit` for a11y/contrast; if a tool is unavailable, say so and DO NOT pass — fail-loud). `## Rules` (read `../knowledge/gate-rules.md`, run the grep-checkable rules). `## Output` (binary PASS/FAIL + a table of `rule | where | fix (exact value)`; any FAIL blocks). State it is READ-ONLY.

- [ ] **Step 3: Verify**

Run: `python3 -c "import re;t=open('plugins/design/quality-gate/skills/gate/SKILL.md').read();assert re.match(r'^---\n(.*?)\n---',t,re.S).group(1).count('name: gate');print('ok')"`
Expected: `ok`
Run: `grep -E '^## (Input router|Rules|Output)' plugins/design/quality-gate/skills/gate/SKILL.md | wc -l`
Expected: `3`
Run: `grep -qi 'dmd.sh\|design.md' plugins/design/quality-gate/skills/gate/SKILL.md && grep -qi 'lighthouse' plugins/design/quality-gate/skills/gate/SKILL.md && echo OK`
Expected: `OK`

- [ ] **Step 4: Commit**
```bash
git add plugins/design/quality-gate/skills
git commit -m "feat: quality-gate gate skill + distilled grep/contrast rules"
```

---

### Task 4: `quality-gate` eval — known defect trips the gate

**Files:**
- Create: `plugins/design/quality-gate/evals/contrast-gate/EXPECTED.md`
- Create: `plugins/design/quality-gate/evals/README.md`

**Interfaces:**
- Consumes: Task 2 fixtures + Task 3 skill. The fidelity guard (Rule 9) — a distilled rule must catch its defect.

- [ ] **Step 1: EXPECTED.md** — assertion: running `gate` on `tests/fixtures/bad-contrast.design.md` returns FAIL with the contrast rule named + the exact failing pair (`#AAAAAA on #FFFFFF`) + a concrete fix value; running it on `good-contrast.design.md` returns PASS. Deterministic (via `dmd.sh lint`), NOT a model guess.

- [ ] **Step 2: README** — how to run the eval (invoke `gate` on each fixture, diff vs EXPECTED); note SKIP if CLI/MCP absent.

- [ ] **Step 3: Verify + acceptance**

Run: `grep -qi 'FAIL\|PASS' plugins/design/quality-gate/evals/contrast-gate/EXPECTED.md && echo OK` → `OK`
Acceptance (controller): invoke `gate` on both fixtures; confirm bad→FAIL (contrast named), good→PASS. If the CLI is unavailable, report SKIP; do not fake.

- [ ] **Step 4: Commit**
```bash
git add plugins/design/quality-gate/evals
git commit -m "test: quality-gate contrast-gate eval (deterministic defect catch)"
```

---

### Task 5: `design-references` scaffold + register

**Files:**
- Create: `plugins/design/design-references/.claude-plugin/plugin.json`
- Create: `plugins/design/design-references/NOTICE`
- Create: `plugins/design/design-references/README.md`
- Modify: `.claude-plugin/marketplace.json`

- [ ] **Step 1: plugin.json**
```json
{
  "name": "design-references",
  "version": "0.1.0",
  "description": "The growing design reference corpus + retrieval for the design suite. Owns a tag-indexed DESIGN.md-format corpus (add a .design.md → re-index) and a retrieve skill that returns a relevant shortlist across ALL references for downstream blending. Combinatorial synthesis lands in a later phase.",
  "author": { "name": "Pranav Dalal", "email": "Pdalal@officebeacon.com" },
  "keywords": ["design", "design.md", "reference", "corpus", "tokens"],
  "license": "MIT"
}
```

- [ ] **Step 2: NOTICE**
```
design-references reuses our own v2 corpus + sync tooling (MIT) and adopts the
google-labs-code/design.md entry schema (Apache-2.0). VoltAgent brand DESIGN.md are
referenced by link only (not vendored). Notices retained per their licenses.
```

- [ ] **Step 3: README** — ≤50 lines: the corpus, the add-a-reference path, `retrieve` skill, DESIGN.md schema, VoltAgent link-only note, `## Sources`.

- [ ] **Step 4: register in marketplace**
```json
    { "name": "design-references", "source": "./plugins/design/design-references", "description": "Growing DESIGN.md reference corpus + retrieve skill; the single owner of the corpus other design plugins blend from." }
```

- [ ] **Step 5: Verify + Commit**

Run: `python3 -c "import json;json.load(open('.claude-plugin/marketplace.json'));json.load(open('plugins/design/design-references/.claude-plugin/plugin.json'));print('ok')"` → `ok`
```bash
git add plugins/design/design-references/.claude-plugin plugins/design/design-references/NOTICE plugins/design/design-references/README.md .claude-plugin/marketplace.json
git commit -m "feat: scaffold design-references plugin and register"
```

---

### Task 6: Migrate v2 corpus + sync into `design-references` (VoltAgent → link-only)

**Files:**
- Move: `plugins/design/ui-ux-studio/skills/knowledge/design-references.md` → `plugins/design/design-references/skills/knowledge/references/INDEX.md` (adapt)
- Move: `plugins/design/ui-ux-studio/skills/knowledge/design-references-full.md` → `plugins/design/design-references/skills/knowledge/references/full.md`
- Move: `plugins/design/ui-ux-studio/scripts/sync-design-refs.sh` → `plugins/design/design-references/scripts/sync-refs.sh`
- Modify: the moved sync script (VoltAgent link-only)

**Interfaces:**
- Produces: the tag-indexed corpus + `sync-refs.sh` that regenerates it.

- [ ] **Step 1: git mv the three files** (preserve history) into the new locations above. Create parent dirs first.

- [ ] **Step 2: adapt `sync-refs.sh`** — change VoltAgent handling from distill-into-full to **link-only**: emit a `source:` URL per brand into `references/full.md` WITHOUT vendoring the extracted palette body (respect the link-only policy), OR keep our own already-distilled entries and add a header note that new VoltAgent brands are referenced by link. Keep the fail-loud coverage manifest behavior.

- [ ] **Step 3: add a `tags:` header convention** — document in `references/INDEX.md` the per-entry `tags:` block (industry, product-type, style, mood, era, motion-intensity, density) used for retrieval, and the add-a-reference path (drop a `<name>.design.md` → re-run `sync-refs.sh`).

- [ ] **Step 4: Verify**

Run: `ls plugins/design/design-references/skills/knowledge/references/{INDEX.md,full.md} plugins/design/design-references/scripts/sync-refs.sh` → all listed.
Run: `grep -qi 'tags:' plugins/design/design-references/skills/knowledge/references/INDEX.md && grep -qi 'link-only\|source:' plugins/design/design-references/scripts/sync-refs.sh && echo OK` → `OK`

- [ ] **Step 5: Commit**
```bash
git add plugins/design/design-references plugins/design/ui-ux-studio
git commit -m "feat: migrate v2 corpus + sync into design-references (VoltAgent link-only)"
```

---

### Task 7: `retrieve` skill (tag-filter → shortlist)

**Files:**
- Create: `plugins/design/design-references/skills/retrieve/SKILL.md`

**Interfaces:**
- Consumes: `../knowledge/references/INDEX.md` + entries.
- Produces: `design-references:retrieve` — request tags → a relevant shortlist across ALL references (for downstream synthesis).

- [ ] **Step 1: SKILL.md** — frontmatter verbatim:
```yaml
---
name: retrieve
description: "Use to pull a relevant shortlist of design references from the corpus for a build — filter by tags (industry, product-type, style, mood, density, motion) then pick the top few to draw ideas from. Returns references across MULTIPLE sources for blending (never a single-brand match). Called by ui-design and interactive-landing-page."
---
```
Body: `## Filter` (read `../knowledge/references/INDEX.md`; filter by the request's tags to a shortlist). `## Select` (model judgment picks the top ~3-5 across DIFFERENT sources — never one). `## Output` (the chosen entries + why each, so the caller can extract a distinct idea from each). Deterministic filter first (Rule 5), model judgment for the final pick.

- [ ] **Step 2: Verify**

Run: `python3 -c "import re;t=open('plugins/design/design-references/skills/retrieve/SKILL.md').read();assert 'name: retrieve' in re.match(r'^---\n(.*?)\n---',t,re.S).group(1);print('ok')"` → `ok`
Run: `grep -E '^## (Filter|Select|Output)' plugins/design/design-references/skills/retrieve/SKILL.md | wc -l` → `3`

- [ ] **Step 3: Commit**
```bash
git add plugins/design/design-references/skills/retrieve
git commit -m "feat: design-references retrieve skill (tag-filter shortlist across sources)"
```

---

### Task 8: `design-references` eval — retrieve returns a multi-source shortlist

**Files:**
- Create: `plugins/design/design-references/evals/retrieve/EXPECTED.md`
- Create: `plugins/design/design-references/evals/README.md`

- [ ] **Step 1: EXPECTED.md** — prompt: "developer-tools startup, calm/technical vibe." Assertions: `retrieve` returns ≥3 references, from ≥2 distinct sources (not all one brand), each tagged relevant to dev-tool/calm; output states why each was chosen. Also: the add-a-reference path (drop a `.design.md` → re-index) is documented and a new entry shows up in the INDEX.

- [ ] **Step 2: README** — how to run.

- [ ] **Step 3: Verify + acceptance**

Run: `grep -qi 'source\|distinct\|>=3\|multiple' plugins/design/design-references/evals/retrieve/EXPECTED.md && echo OK` → `OK`
Acceptance (controller): invoke `retrieve` on the prompt; confirm ≥3 refs from ≥2 sources with rationale.

- [ ] **Step 4: Commit**
```bash
git add plugins/design/design-references/evals
git commit -m "test: design-references retrieve eval (multi-source shortlist)"
```

---

### Task 9: `design-systems` scaffold + register

**Files:**
- Create: `plugins/design/design-systems/.claude-plugin/plugin.json`
- Create: `plugins/design/design-systems/NOTICE`
- Create: `plugins/design/design-systems/README.md`
- Modify: `.claude-plugin/marketplace.json`

- [ ] **Step 1: plugin.json**
```json
{
  "name": "design-systems",
  "version": "0.1.0",
  "description": "Emit and maintain a project design system as a DESIGN.md artifact: 3-tier token schema, theming, accessibility-as-tokens, and a decision log. Contrast is validated by the quality-gate plugin, never self-attested.",
  "author": { "name": "Pranav Dalal", "email": "Pdalal@officebeacon.com" },
  "keywords": ["design-system", "design.md", "tokens", "theming", "oklch"],
  "license": "MIT"
}
```

- [ ] **Step 2: NOTICE**
```
design-systems adopts the google-labs-code/design.md format + CLI (Apache-2.0) and distills
token/theming rules from Hallmark (MIT, OKLCH 4-layer) and julianoczkowski (Apache-2.0).
VoltAgent framing is format-reference only. Notices retained; upstream files not vendored.
```

- [ ] **Step 3: README** + Step 4 register:
```json
    { "name": "design-systems", "source": "./plugins/design/design-systems", "description": "Emit a project DESIGN.md (3-tier tokens, theming, a11y-as-tokens); contrast validated by quality-gate." }
```

- [ ] **Step 5: Verify + Commit**

Run: `python3 -c "import json;json.load(open('.claude-plugin/marketplace.json'));json.load(open('plugins/design/design-systems/.claude-plugin/plugin.json'));print('ok')"` → `ok`
```bash
git add plugins/design/design-systems/.claude-plugin plugins/design/design-systems/NOTICE plugins/design/design-systems/README.md .claude-plugin/marketplace.json
git commit -m "feat: scaffold design-systems plugin and register"
```

---

### Task 10: `design-systems` knowledge + `design-system` skill

**Files:**
- Create: `plugins/design/design-systems/skills/knowledge/tokens.md`
- Create: `plugins/design/design-systems/skills/design-system/SKILL.md`

**Interfaces:**
- Consumes: `../knowledge/tokens.md`; calls `quality-gate:gate` for contrast.
- Produces: `design-systems:design-system` — emit a DESIGN.md for a project.

- [ ] **Step 1: `tokens.md`** — DISTILLED: the DESIGN.md schema (YAML front-matter tokens + `{path.to.token}` refs + canonical sections Overview/Colors/Typography/Layout/Elevation/Shapes/Components/Do's-Don'ts), the **OKLCH 4-layer token system** (paper/ink/neutrals/accent, anchor-hue-tinted neutrals, ~5% accent cap — transcribed from Hallmark, MIT), a 3-tier token structure (primitive→semantic→component), theming (light/dark via token swaps), a11y-as-tokens (focus-visible, reduced-motion), and a decision-log convention. `## Sources`: design.md (Apache), Hallmark (MIT), julianoczkowski (Apache).

- [ ] **Step 2: `design-system/SKILL.md`** — frontmatter verbatim:
```yaml
---
name: design-system
description: "Use to create or extend a project's design system as a DESIGN.md file — OKLCH token layers, 3-tier token schema, theming, accessibility tokens, and a decision log. Emits a validated DESIGN.md other design skills consume. Contrast is checked by quality-gate, not self-attested."
---
```
Body: `## Scan` (reuse existing tokens if present — conform, don't reinvent). `## Emit` (produce a DESIGN.md per `../knowledge/tokens.md`: OKLCH 4-layer, 3-tier tokens, theming, a11y tokens, decision log). `## Validate` (call `quality-gate:gate` on the emitted DESIGN.md; if it FAILs contrast, fix tokens and re-gate — never self-attest). `## Output` (the DESIGN.md + a one-line decision note).

- [ ] **Step 3: Verify**

Run: `python3 -c "import re;t=open('plugins/design/design-systems/skills/design-system/SKILL.md').read();assert 'name: design-system' in re.match(r'^---\n(.*?)\n---',t,re.S).group(1);print('ok')"` → `ok`
Run: `grep -E '^## (Scan|Emit|Validate|Output)' plugins/design/design-systems/skills/design-system/SKILL.md | wc -l` → `4`
Run: `grep -q 'quality-gate' plugins/design/design-systems/skills/design-system/SKILL.md && grep -qi 'oklch' plugins/design/design-systems/skills/knowledge/tokens.md && echo OK` → `OK`

- [ ] **Step 4: Commit**
```bash
git add plugins/design/design-systems/skills
git commit -m "feat: design-system skill + distilled DESIGN.md/OKLCH token knowledge"
```

---

### Task 11: `design-systems` eval — emitted DESIGN.md passes quality-gate

**Files:**
- Create: `plugins/design/design-systems/evals/emit-system/EXPECTED.md`
- Create: `plugins/design/design-systems/evals/README.md`

- [ ] **Step 1: EXPECTED.md** — prompt: "design system for a fintech dashboard, trustworthy tone." Assertions: emits a DESIGN.md with OKLCH 4-layer tokens + 3-tier structure + theming + a11y tokens + decision log; **the emitted DESIGN.md passes `quality-gate:gate` (deterministic contrast)** — and if it initially fails, the skill fixed tokens and re-gated (no self-attestation). Cross-plugin call to quality-gate is exercised.

- [ ] **Step 2: README** — how to run; note SKIP if quality-gate CLI unavailable.

- [ ] **Step 3: Verify + acceptance**

Run: `grep -qi 'quality-gate\|passes.*gate\|contrast' plugins/design/design-systems/evals/emit-system/EXPECTED.md && echo OK` → `OK`
Acceptance (controller): invoke `design-system` on the prompt; confirm it emits a DESIGN.md AND calls `quality-gate:gate` which passes (or fixes+re-gates). This proves the cross-plugin determinism contract end-to-end.

- [ ] **Step 4: Commit**
```bash
git add plugins/design/design-systems/evals
git commit -m "test: design-systems eval (emitted DESIGN.md passes quality-gate)"
```

---

### Task 12: Docs — README, coverage, handoff

**Files:**
- Modify: `README.md` (root — note the 3 foundation plugins)
- Modify: `REFERENCES.md` (update the "Used in" paths to the new plugins)
- Modify: `docs/HANDOFF.md`

- [ ] **Step 1: Root README** — short section: design-suite Phase 0 shipped `quality-gate`, `design-references`, `design-systems`; link the v2 master spec. Additive (Rule 3).

- [ ] **Step 2: REFERENCES.md** — update the "Used in" column for design.md, Hallmark, emil, higgsfield, our v2 corpus to the new plugin paths (`plugins/design/{quality-gate,design-references,design-systems}`). Keep the ledger accurate.

- [ ] **Step 3: HANDOFF.md** — State (Phase 0 foundations built on `feat/design-suite-replan`), Verified (eval/acceptance results incl. the deterministic contrast gate + the design-systems→quality-gate cross-plugin call), Next (Phase 1: visual-critique → ui-design → orchestrator, absorbing v2's two skills; then retire ui-ux-studio), Resume (branch, v2 master spec + this plan paths, how to run evals + `dmd.sh`).

- [ ] **Step 4: Verify + commit**

Run: `grep -qi 'quality-gate\|design-references\|design-systems' README.md && echo OK` → `OK`
```bash
git add README.md REFERENCES.md docs/HANDOFF.md
git commit -m "docs: document Phase 0 foundation plugins; update references ledger and handoff"
```

---

## Self-Review

**Spec coverage (Phase 0 of v2 master spec):**
- quality-gate (deterministic WCAG + lint + Lighthouse, callable, nothing self-attests) → Tasks 1–4. ✅
- design-references (growing corpus + retrieve, VoltAgent link-only, reuse v2 sync) → Tasks 5–8. ✅
- design-systems (DESIGN.md artifact, OKLCH tokens, delegates contrast) → Tasks 9–11. ✅
- Sourcing policy (distill + credit, depend on design.md CLI, no vendored files) → Global Constraints + NOTICEs + `## Sources`. ✅
- Determinism contract (cross-plugin call, no self-attestation) → Task 10/11 (design-systems calls quality-gate). ✅
- Fidelity guard evals → Tasks 4, 8, 11. ✅
- Deferred to later phases (documented): synthesis (P2), visual-critique/ui-design/orchestrator (P1), motion/landing/method plugins, retiring ui-ux-studio.

**Placeholder scan:** No TBD/TODO. Exact frontmatter + section lists + verify greps; CLI/MCP-absent paths report SKIP honestly. Knowledge tasks specify concrete content (OKLCH 4-layer, DESIGN.md sections, the deterministic-vs-judgment split) to transcribe, not vague summaries.

**Type/name consistency:** plugin names (`quality-gate`, `design-references`, `design-systems`), skill names (`gate`, `retrieve`, `design-system`), `dmd.sh` (`lint`/`export`), the cross-plugin call `quality-gate:gate`, DESIGN.md schema, and `../knowledge/` paths are consistent across Tasks 2–11.

**Network note:** Tasks 2/4/11 use the `@google/design.md` CLI via `npx`; Task 3/11 reference chrome-devtools Lighthouse. Unavailable → SKIP honestly (never a fake pass); the wrapper's exit-3 fallback is the signal.
