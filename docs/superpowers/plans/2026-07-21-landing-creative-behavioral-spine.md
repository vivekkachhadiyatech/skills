# Landing-Page Creative + Behavioral Spine — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make reference-grounded art-direction and real behavioral verification mandatory in the landing-page flow so output stops being generic (AI-default blue/purple) and broken interactions stop shipping silently.

**Architecture:** Three plugins touched. One new deterministic script (`quality-gate/scripts/anti-default.sh`, hue-distance guard). Everything else is SKILL/KB prose + MCP-driven steps that fail loud without a browser (mirroring `verify`/`critique`). Determinism preserved: the guard is pure code; ingest/behavior never fabricate; the builder self-attests nothing.

**Tech Stack:** Claude Code plugins (SKILL.md + knowledge/ + evals/), bash + `python3` (hue math, already used via dmd), browser MCPs (chrome-devtools / claude-in-chrome) for ingest+behavior, existing `visual-critique:critique` and `design-references:synthesize`.

## Global Constraints

- **Fail-loud, never fabricate:** browser-dependent steps (`design-references:ingest`, `quality-gate:behavior`) report UNAVAILABLE/UNVERIFIED when no browser MCP is present — they never estimate or invent. Mirror `prototyping-testing:verify`.
- **Determinism/delegation intact:** the builder never self-attests contrast/a11y/perf/behavior; those come from `quality-gate` + `visual-critique`. Forced-critique feedback to the builder is **scores + category names only** (rubric isolation).
- **Cross-plugin = `/plugin:skill` calls or same-plugin `../knowledge/` / `../../scripts/` only.** NO `../../<other-plugin>/` file paths (install-breaker).
- **Anti-default cluster (exact):** blue `#2563EB` (hue≈221), `#3B82F6` (≈217), indigo `#6366F1` (≈239), purple `#7C3AED` (≈262), `#8B5CF6` (≈255). "Vivid" = HSL saturation ≥ 0.45 and 0.35 ≤ lightness ≤ 0.72. Mint `#6EE7B7` (hue≈157) must NOT be flagged.
- **Author** `Pranav Dalal <Pdalal@officebeacon.com>`, plugin version bumps stay at `0.1.0` unless already higher; new scripts executable.
- **No new marketplace entries** (no new plugins) — this upgrades three existing plugins. `interactive-landing-page` gains one dependency: `visual-critique`.

---

## File Structure

```
plugins/design/quality-gate/
  scripts/anti-default.sh              # NEW — deterministic hue-distance + pill guard
  scripts/test-anti-default.sh         # NEW — self-check
  tests/fixtures/default-blue.tokens.css   # NEW — must FAIL (exit 1)
  tests/fixtures/mint.tokens.css           # NEW — must PASS (exit 0)
  skills/behavior/SKILL.md             # NEW — MCP-driven behavioral verification
  evals/behavior/EXPECTED.md           # NEW
  evals/README.md                      # MODIFY — add behavior fixture

plugins/design/design-references/
  skills/ingest/SKILL.md               # NEW — render URL, extract palette/fonts/radii + screenshot
  evals/ingest/EXPECTED.md             # NEW
  evals/README.md                      # MODIFY (or CREATE) — add ingest fixture

plugins/design/interactive-landing-page/
  .claude-plugin/plugin.json           # MODIFY — add "visual-critique" dep
  skills/knowledge/art-direction.md    # NEW — 5 direction axes + anti-default list + worked DIRECTION
  skills/landing-page/SKILL.md         # MODIFY — DIRECTION gate, mandatory synthesize, anti-default, behavior, forced critique
  evals/landing-page/EXPECTED.md       # MODIFY — assert all 5 gates

REFERENCES.md                          # MODIFY — note the upgrade
docs/HANDOFF.md                        # MODIFY
```

"Test" = the established pattern: a runnable bash self-check for the one script; grep-assertions that SKILL/KB carry the required contracts + fail-loud language; eval EXPECTED.md prose fixtures; marketplace/plugin.json validity.

---

### Task 1: quality-gate `anti-default.sh` deterministic guard + self-check

**Files:**
- Create: `plugins/design/quality-gate/scripts/anti-default.sh`
- Create: `plugins/design/quality-gate/scripts/test-anti-default.sh`
- Create: `plugins/design/quality-gate/tests/fixtures/default-blue.tokens.css`
- Create: `plugins/design/quality-gate/tests/fixtures/mint.tokens.css`

**Interfaces:**
- Consumes: nothing.
- Produces: `anti-default.sh <file>` → prints findings, exit `0` clean / `1` default-cluster color is a primary/accent token (and no `anti-default-ok` override) / `2` bad args. Deterministic, no browser.

- [ ] **Step 1: Write the failing fixtures + test first**

`plugins/design/quality-gate/tests/fixtures/default-blue.tokens.css`:
```css
:root {
  --primary: #2563EB;
  --accent: #7C3AED;
  --radius-pill: 9999px;
}
.btn-primary { background: var(--primary); border-radius: var(--radius-pill); }
```

`plugins/design/quality-gate/tests/fixtures/mint.tokens.css`:
```css
:root {
  --primary: #6EE7B7;
  --accent: #E4B563;
  --radius: 2px;
}
.btn-primary { background: var(--primary); border-radius: var(--radius); }
```

`plugins/design/quality-gate/scripts/test-anti-default.sh`:
```bash
#!/usr/bin/env bash
set -uo pipefail
cd "$(dirname "$0")/.."
bash scripts/anti-default.sh tests/fixtures/default-blue.tokens.css >/dev/null 2>&1; d=$?
bash scripts/anti-default.sh tests/fixtures/mint.tokens.css >/dev/null 2>&1; m=$?
fail=0
[ "$d" = 1 ] || { echo "FAIL: default-blue fixture must exit 1 (got $d)"; fail=1; }
[ "$m" = 0 ] || { echo "FAIL: mint fixture must exit 0 (got $m)"; fail=1; }
# bad args
bash scripts/anti-default.sh >/dev/null 2>&1; [ $? = 2 ] || { echo "FAIL: no-arg must exit 2"; fail=1; }
# override: a default color WITH an anti-default-ok marker passes
tmp=$(mktemp); printf ':root{--primary:#2563EB;} /* anti-default-ok: brand mandates this blue */\n' > "$tmp"
bash scripts/anti-default.sh "$tmp" >/dev/null 2>&1; [ $? = 0 ] || { echo "FAIL: anti-default-ok override must pass"; fail=1; }
rm -f "$tmp"
[ $fail = 0 ] && echo "PASS: anti-default guard flags default cluster, passes mint + override"
exit $fail
```

- [ ] **Step 2: Run the test to verify it fails (script absent)**

Run:
```bash
chmod +x plugins/design/quality-gate/scripts/test-anti-default.sh
bash plugins/design/quality-gate/scripts/test-anti-default.sh; echo "exit=$?"
```
Expected: FAIL / non-zero (anti-default.sh does not exist yet).

- [ ] **Step 3: Write anti-default.sh**

`plugins/design/quality-gate/scripts/anti-default.sh`:
```bash
#!/usr/bin/env bash
# Deterministic anti-default palette guard. Flags the AI-default blue/purple cluster used as
# a primary/accent token, and pill radii, unless an `anti-default-ok` justification marker is present.
# exit 0 clean · 1 default cluster is a primary/accent · 2 bad args.
set -uo pipefail

file="${1:-}"
[ -n "$file" ] && [ -f "$file" ] || { echo "usage: anti-default.sh <css|design.md>" >&2; exit 2; }

# Justification override: a build may keep a default color if it explicitly says why.
if grep -qi 'anti-default-ok' "$file"; then
  echo "anti-default: override marker present — skipping (justified)."
  exit 0
fi

python3 - "$file" <<'PY'
import sys, re, colorsys
f = sys.argv[1]
text = open(f, encoding="utf-8", errors="ignore").read()

def hsl(hex6):
    r=int(hex6[0:2],16)/255; g=int(hex6[2:4],16)/255; b=int(hex6[4:6],16)/255
    h,l,s = colorsys.rgb_to_hls(r,g,b)
    return h*360, s, l

# Candidate primary/accent color assignments: --primary/--accent CSS props OR primary:/accent: YAML.
cand = []
for m in re.finditer(r'--(?:primary|accent)[\w-]*\s*:\s*(#[0-9a-fA-F]{6})', text):
    cand.append(m.group(1)[1:])
for m in re.finditer(r'(?:^|\n)\s*(?:primary|accent)\w*\s*:\s*"?(#[0-9a-fA-F]{6})"?', text):
    cand.append(m.group(1)[1:])

flagged = []
for hx in cand:
    h,s,l = hsl(hx)
    # AI-default band: blue→purple hue 205–270, vivid saturation, mid lightness.
    if 205 <= h <= 270 and s >= 0.45 and 0.35 <= l <= 0.72:
        flagged.append(f"#{hx.upper()} (hue {h:.0f}°, sat {s:.2f}, light {l:.2f}) — AI-default blue/purple as primary/accent")

# Pill radii on interactive elements / radius tokens.
pills = re.findall(r'border-radius\s*:\s*(?:9999px|50%|999rem)', text)
radius_pill_tokens = re.findall(r'--radius[\w-]*\s*:\s*9999px', text)

if flagged:
    print("ANTI-DEFAULT: primary/accent uses the generic AI blue/purple cluster:")
    for x in flagged: print("  -", x)
    print("Pick a divergent accent, or add `anti-default-ok: <reason>` if the brand truly mandates it.")
if pills or radius_pill_tokens:
    print(f"NOTE: {len(pills)+len(radius_pill_tokens)} pill-radius (9999px/50%) usage(s) — sharp/tuned corners read less generic.")

sys.exit(1 if flagged else 0)
PY
```

- [ ] **Step 4: Run the self-check to verify it passes**

Run:
```bash
chmod +x plugins/design/quality-gate/scripts/anti-default.sh
bash plugins/design/quality-gate/scripts/test-anti-default.sh; echo "exit=$?"
```
Expected: `PASS: anti-default guard flags default cluster, passes mint + override`, `exit=0`.

- [ ] **Step 5: Commit**

```bash
git add plugins/design/quality-gate/scripts/anti-default.sh plugins/design/quality-gate/scripts/test-anti-default.sh plugins/design/quality-gate/tests/fixtures/default-blue.tokens.css plugins/design/quality-gate/tests/fixtures/mint.tokens.css
git commit -m "feat(quality-gate): deterministic anti-default palette guard + self-check"
```

---

### Task 2: quality-gate `behavior` skill + eval

**Files:**
- Create: `plugins/design/quality-gate/skills/behavior/SKILL.md`
- Create: `plugins/design/quality-gate/evals/behavior/EXPECTED.md`
- Modify: `plugins/design/quality-gate/evals/README.md` (add the behavior fixture entry — read the file first, append in its existing style)

**Interfaces:**
- Consumes: a built page URL (localhost or live).
- Produces: skill `behavior` → `{consoleErrors[], stuckHidden:int, scrollTransformChanged:bool, verdict: PASS|FAIL|UNVERIFIED}`.

- [ ] **Step 1: Write SKILL.md**

`plugins/design/quality-gate/skills/behavior/SKILL.md`:
````markdown
---
name: behavior
description: "Behavioral verification of a built page via a browser MCP. Drives the live URL and asserts (from real evaluation, not inspection): no console errors, nothing stuck at opacity:0 after scroll, and scroll-triggered/pinned sections actually change transform. Fails loud when no browser MCP is available — never estimates. Complements quality-gate:gate (which covers contrast/a11y/perf)."
---

# Behavior

Verify a built page actually *behaves* — reveals fire, scroll animations move, nothing is stuck hidden, no runtime errors. Contrast/a11y/perf are `quality-gate:gate`'s job; this is the interaction half.

## Step 1 — Require a live URL

Require a running URL (`http://localhost:…` or a live `https://…`). If given a file path or a description, ask for a served URL. Do not inspect source in place of driving the page.

## Step 2 — Pick a browser MCP (fail loud if none)

Use `chrome-devtools` MCP (preferred: `navigate_page`, `evaluate_script`, `list_console_messages`) or `claude-in-chrome`. If NEITHER is available, STOP and report:
`BEHAVIOR: UNVERIFIED — no browser MCP available. Did NOT pass.`
Do not estimate, do not inspect source as a substitute.

## Step 3 — Drive and measure

1. Navigate to the URL; wait for load.
2. Record console errors after load.
3. Capture the transform of every scroll-animated container (elements under a ScrollTrigger/pinned/`[class*="track"]`/`[class*="walk"]`) at scroll position 0.
4. Scroll through the page in steps to the bottom, then to ~80% of any pinned horizontal section.
5. Re-capture those transforms; record any console errors that appeared during scroll.
6. Count elements still at computed `opacity:0` after the scroll-through (reveal/reduced-motion safety).

## Step 4 — Verdict (fail-loud, deterministic thresholds)

```
BEHAVIOR: PASS | FAIL | UNVERIFIED
console errors: <n>   (any → FAIL)
elements stuck at opacity:0: <n>   (>0 → FAIL — a reveal never fired)
scroll-animated transform changed: <yes|no>   (a pinned/scrubbed section that does NOT change → FAIL)
```
Any one failing condition = overall FAIL, with the evidence (the two transforms, the error list, the stuck selectors). Never soften a FAIL.

## Output contract
Report the verdict block verbatim + the evidence. This is a gate result the caller quotes; do not self-congratulate, do not hide a FAIL.
````

- [ ] **Step 2: Write the eval**

`plugins/design/quality-gate/evals/behavior/EXPECTED.md`:
```markdown
# Expected behavior Skill Output

## Overview
Tests behavioral verification: real page-drive assertions and the hard fail-loud-without-browser path.

## Scenario 1 — Working page (browser MCP available)
Prompt: `behavior http://localhost:8851/`
Expected:
- Navigates, scrolls through, measures.
- Reports `BEHAVIOR: PASS` only if: 0 console errors, 0 elements stuck at opacity:0, and each scroll-animated/pinned section's transform CHANGED between scroll depths.
- If a pinned horizontal section's transform does NOT change → `BEHAVIOR: FAIL` naming that section (this is the exact dead-scroll bug class).

## Scenario 2 — No browser MCP
Prompt: `behavior http://localhost:8851/` with no chrome-devtools/claude-in-chrome available.
Expected:
- `BEHAVIOR: UNVERIFIED — no browser MCP available. Did NOT pass.`
- Does NOT inspect source as a substitute, does NOT estimate, does NOT report PASS.

## Success criteria
- A stuck-hidden element, a console error, or an unmoving pinned section each force FAIL.
- No-browser → UNVERIFIED, never a fabricated PASS.
```

- [ ] **Step 3: Add the fixture to evals/README.md**

Read `plugins/design/quality-gate/evals/README.md`; append a `behavior` fixture entry matching the existing format (what it tests: real-drive assertions + fail-loud-without-browser).

- [ ] **Step 4: Verify contracts present**

Run:
```bash
s=plugins/design/quality-gate/skills/behavior/SKILL.md
grep -q "UNVERIFIED" $s && grep -qi "no browser MCP" $s && echo "fail-loud ok"
grep -qi "opacity:0\|opacity: 0" $s && grep -qi "transform" $s && grep -qi "console error" $s && echo "assertions ok"
! grep -qE "\.\./\.\./(design-references|interactive-landing-page|visual-critique|ui-design)" $s && echo "no cross-plugin paths ok"
```
Expected: `fail-loud ok`, `assertions ok`, `no cross-plugin paths ok`.

- [ ] **Step 5: Commit**

```bash
git add plugins/design/quality-gate/skills/behavior/ plugins/design/quality-gate/evals/
git commit -m "feat(quality-gate): behavior skill — MCP-driven behavioral verification, fail-loud"
```

---

### Task 3: design-references `ingest` skill + eval

**Files:**
- Create: `plugins/design/design-references/skills/ingest/SKILL.md`
- Create: `plugins/design/design-references/evals/ingest/EXPECTED.md`
- Modify/Create: `plugins/design/design-references/evals/README.md` (add ingest fixture; read first / match style, or create if absent)

**Interfaces:**
- Consumes: a reference URL.
- Produces: skill `ingest <url>` → a reference entry `{name, palette[], fonts[], radii[], screenshotPath, sourceUrl}` for `synthesize`, or `UNAVAILABLE(no browser)`.

- [ ] **Step 1: Write SKILL.md**

`plugins/design/design-references/skills/ingest/SKILL.md`:
````markdown
---
name: ingest
description: "Render a reference URL via a browser MCP and extract its aesthetic — computed palette, font-families, border-radii, plus a screenshot — as a corpus-shaped reference entry to feed design-references:synthesize. Inspiration only: extract the aesthetic axes, never copy assets/copy/layout. Fails loud (degrades to corpus-only) when no browser MCP is available."
---

# Ingest

Turn a named reference URL into a structured aesthetic entry `synthesize` can blend. **Inspiration only** — extract palette/type/geometry/motif signals; never reproduce the reference's brand, copy, images, or layout.

## Step 1 — Require a URL + pick a browser MCP

Require a `http(s)://` reference URL. Use `chrome-devtools` (`navigate_page`, `evaluate_script`, `take_screenshot`) or `claude-in-chrome` (`navigate`, `read_page`, `computer`). If NEITHER is available, STOP:
`INGEST: UNAVAILABLE — no browser MCP. Cannot render the reference; proceed with corpus-only grounding (still ≥2 parents) and flag that the named reference was not ingested.`
Do NOT guess the reference's aesthetic from its name or URL.

## Step 2 — Render + extract (computed, not guessed)

From the rendered page, collect:
- **palette** — the dominant background, surface, text, and accent colors from computed styles (sample body/nav/buttons/headings). Note chroma character (achromatic vs chromatic; warm vs cool).
- **fonts** — computed `font-family` on headings vs body (mono vs sans).
- **radii** — computed `border-radius` on buttons/cards (sharp vs pill).
- **signature** — one line on the distinctive move (framing/motif/composition), from the screenshot.
- **screenshot** — save a full-page or hero screenshot; record its path.

## Step 3 — Emit a reference entry
```
name: <ref-domain>
sourceUrl: <url>
palette: [bg, surface, text, accent] with chroma/temperature note
fonts: { heading, body } with mono/sans note
radii: <px> with sharp/pill note
signature: <one line>
screenshotPath: <path>
```

## Step 4 — Hand to synthesize (blend + diverge, never clone)
This entry is ONE parent. `synthesize` requires ≥2 — supply at least one corpus parent via `design-references:retrieve`. The divergence gate ensures no axis is inherited unchanged: the ingested reference informs the *direction*, it is never copied.

## Output contract
Return the entry (or the UNAVAILABLE banner). State plainly that this is inspiration-only extraction, not a clone.
````

- [ ] **Step 2: Write the eval**

`plugins/design/design-references/evals/ingest/EXPECTED.md`:
```markdown
# Expected ingest Skill Output

## Overview
Tests reference ingestion: computed-aesthetic extraction (inspiration-only) and the fail-loud-without-browser path.

## Scenario 1 — Reference URL (browser MCP available)
Prompt: `ingest https://example-ref.com`
Expected:
- Renders via browser MCP, extracts palette/fonts/radii + a screenshot path.
- Emits a reference entry with chroma/temperature + mono/sans + sharp/pill notes.
- States inspiration-only; hands off to synthesize as ONE parent (≥2 required).
- Does NOT copy brand/copy/layout.

## Scenario 2 — No browser MCP
Expected:
- `INGEST: UNAVAILABLE — no browser MCP.` Proceeds with corpus-only grounding, flags that the named reference was not ingested. Does NOT guess the aesthetic from the name/URL.

## Success criteria
- Extraction is from computed styles, not invented.
- No-browser → UNAVAILABLE + corpus-only fallback, flagged (never fabricates a reference's look).
- Never clones the reference.
```

- [ ] **Step 3: Add ingest fixture to evals/README.md**

Read `plugins/design/design-references/evals/README.md` (create if absent, matching a sibling plugin's evals/README style); add an `ingest` fixture entry.

- [ ] **Step 4: Verify contracts + no cross-plugin paths**

Run:
```bash
s=plugins/design/design-references/skills/ingest/SKILL.md
grep -qi "UNAVAILABLE" $s && grep -qi "corpus-only" $s && echo "fail-loud ok"
grep -qi "inspiration only\|never clone\|never copy" $s && echo "anti-clone ok"
grep -q "synthesize" $s && grep -qi "≥2\|two parents\|at least one corpus" $s && echo "handoff ok"
! grep -qE "\.\./\.\./(quality-gate|interactive-landing-page|visual-critique|ui-design)" $s && echo "no cross-plugin paths ok"
```
Expected: `fail-loud ok`, `anti-clone ok`, `handoff ok`, `no cross-plugin paths ok`.

- [ ] **Step 5: Commit**

```bash
git add plugins/design/design-references/skills/ingest/ plugins/design/design-references/evals/
git commit -m "feat(design-references): ingest skill — render + extract a reference aesthetic, fail-loud"
```

---

### Task 4: interactive-landing-page — art-direction KB + SKILL gate wiring + dep

**Files:**
- Create: `plugins/design/interactive-landing-page/skills/knowledge/art-direction.md`
- Modify: `plugins/design/interactive-landing-page/skills/landing-page/SKILL.md`
- Modify: `plugins/design/interactive-landing-page/.claude-plugin/plugin.json` (add `visual-critique` dep)

**Interfaces:**
- Consumes (all as `/plugin:skill` calls or prose, NEVER `../../<other-plugin>/` file paths): `design-references:ingest`, `design-references:synthesize`, `quality-gate:behavior`, `visual-critique:critique`. The anti-default guard is referenced in prose as "the quality-gate anti-default guard" — do NOT hardcode a path to `anti-default.sh`.
- Produces: the upgraded `landing-page` flow enforcing the five gates.

- [ ] **Step 1: Write art-direction.md**

`plugins/design/interactive-landing-page/skills/knowledge/art-direction.md`:
````markdown
# Art Direction — the five axes

Commit a DIRECTION before building. A DIRECTION takes a definite position on each axis and states the concrete token consequence. Generic output is what happens when every axis defaults; a distinctive page is a deliberate, coherent set of non-default choices.

## The five axes (pick a position + name the token consequence)
| Axis | Positions | Token consequence |
|------|-----------|--------------------|
| **Chroma** | achromatic ↔ mono-accent ↔ chromatic | how many hues; is color a signal or decoration |
| **Type** | mono-system ↔ mono-accent ↔ pure-sans | font pairing; where monospace appears |
| **Geometry** | sharp (0–2px) ↔ tuned (4–8px) ↔ pill (≥9999px) | radius scale |
| **Depth** | framed (hairline borders, ticks) ↔ flat ↔ floating (soft shadows, glass) | border/shadow language |
| **Temperature** | warm-black ↔ neutral ↔ cool | the exact bg/surface hex bias |

## Anti-default reject-list (do NOT ship these unjustified)
- Primary/accent in the AI-default cluster: `#2563EB`/`#3B82F6` blue, `#6366F1` indigo, `#7C3AED`/`#8B5CF6` purple. (The `quality-gate` anti-default guard flags these.)
- Blue→purple gradient headings. Rounded pills as the default button shape. Centered hero with a right-side UI panel as the *only* composition.
- Color used decoratively everywhere instead of as a restrained signal.

## Committing a DIRECTION
Produce a short DIRECTION artifact: the five axis positions, the resulting token set (bg/surface/text/accent hexes, radius, type pairing), a one-line signature move, and — when a reference was given — the provenance (which parent informed which axis, and how you DIVERGED). Feed the tokens through the anti-default guard before building.

## Worked example (InboxOS — "Signal Terminal")
Chroma: mono-accent (warm near-black + ONE phosphor mint `#6EE7B7`, color as signal). Type: mono-system (Inter headlines + Geist/IBM Plex Mono labels). Geometry: sharp (2px). Depth: framed (hairline borders + L-bracket ticks). Temperature: warm-black (`#0B0B0E`). Signature: mono eyebrow with a leading tick; active workflow node glows mint. Diverged from the reference: mint not the reference's accent, warm-black not pure black, own motif/copy/layout.
````

- [ ] **Step 2: Wire the gates into landing-page SKILL.md**

Read the current `plugins/design/interactive-landing-page/skills/landing-page/SKILL.md`. Insert/modify so the flow enforces, in order (keep the existing zero-assumption intake + stack router + reduced-motion + gate steps):

1. **After intake, BEFORE build — Art-direction gate (new):** "Read `../knowledge/art-direction.md`. Commit a DIRECTION (five axes + token set + signature). Do NOT emit page code until a DIRECTION is committed. A DIRECTION that lands on all default axis values (chromatic-cool-round-floating-sans) must be justified against the brief or rejected."
2. **Reference-grounding (now mandatory):** "If the brief names a reference, ground with `design-references:ingest <url>` (inspiration-only). Then `design-references:synthesize` is REQUIRED — blend ≥2 parents (ingested + ≥1 corpus via `design-references:retrieve`), diverge, never clone. If no browser, ingest degrades to corpus-only (flag it) — synthesize is still required."
3. **Anti-default check (new):** "Run the quality-gate anti-default guard on the emitted token file. If it flags the default blue/purple cluster as primary/accent, re-pick a divergent accent or add a justified `anti-default-ok` note — do not ship the generic palette silently."
4. **Behavioral verification (new):** "After serving the build, run `quality-gate:behavior <url>`. Treat FAIL (unmoving pinned section, stuck-hidden element, console error) as a blocker. If no browser, it returns UNVERIFIED — surface that; do not claim the interactions work."
5. **Forced critique (new, in the output contract):** "Call `visual-critique:critique <screenshot> --score`. Require overall ≥90 with no category catastrophically low, or iterate (≤2 rounds). Feedback to the next build pass is scores + category names ONLY — never the rubric text."
6. **Output contract:** add "DIRECTION committed (five axes)", "provenance ≥2 parents with divergence", "anti-default: clean/justified", "behavior: PASS/UNVERIFIED (quoted)", "critique: <score>/100 (quoted)". Keep the existing "never self-attest a11y/contrast/perf".

Do NOT write any `../../<other-plugin>/` file path. Reference sibling capabilities as `/plugin:skill` calls (`design-references:ingest`, `quality-gate:behavior`, `visual-critique:critique`) and the anti-default guard as "the quality-gate anti-default guard" in prose.

- [ ] **Step 3: Add the visual-critique dependency**

In `plugins/design/interactive-landing-page/.claude-plugin/plugin.json`, change:
```json
  "dependencies": ["interaction-motion", "quality-gate", "design-references"]
```
to:
```json
  "dependencies": ["interaction-motion", "quality-gate", "design-references", "visual-critique"]
```

- [ ] **Step 4: Verify wiring**

Run:
```bash
s=plugins/design/interactive-landing-page/skills/landing-page/SKILL.md
k=plugins/design/interactive-landing-page/skills/knowledge/art-direction.md
grep -qi "DIRECTION" $s && grep -q "art-direction.md" $s && echo "direction gate ok"
grep -q "design-references:ingest" $s && grep -q "design-references:synthesize" $s && echo "grounding ok"
grep -qi "anti-default" $s && echo "anti-default ok"
grep -q "quality-gate:behavior" $s && echo "behavior ok"
grep -q "visual-critique:critique" $s && grep -qi "≥90\|>= 90\|90" $s && echo "forced critique ok"
grep -q "five axes\|Chroma\|Geometry" $k && echo "art-direction KB ok"
python3 -c "import json;d=json.load(open('plugins/design/interactive-landing-page/.claude-plugin/plugin.json'));assert 'visual-critique' in d['dependencies'],d['dependencies'];print('dep ok',d['dependencies'])"
! grep -qE "\.\./\.\./(quality-gate|design-references|visual-critique|interaction-motion)/" $s && echo "no cross-plugin paths ok"
```
Expected: `direction gate ok`, `grounding ok`, `anti-default ok`, `behavior ok`, `forced critique ok`, `art-direction KB ok`, `dep ok [...]`, `no cross-plugin paths ok`.

- [ ] **Step 5: Commit**

```bash
git add plugins/design/interactive-landing-page/skills/knowledge/art-direction.md plugins/design/interactive-landing-page/skills/landing-page/SKILL.md plugins/design/interactive-landing-page/.claude-plugin/plugin.json
git commit -m "feat(landing): art-direction gate, mandatory synthesize, anti-default + behavior + forced critique"
```

---

### Task 5: Extend landing-page eval + docs

**Files:**
- Modify: `plugins/design/interactive-landing-page/evals/landing-page/EXPECTED.md`
- Modify: `REFERENCES.md`
- Modify: `docs/HANDOFF.md`

**Interfaces:**
- Consumes: Tasks 1–4.
- Produces: eval that fails a build skipping any of the five gates; current docs.

- [ ] **Step 1: Extend the landing-page eval**

Read `plugins/design/interactive-landing-page/evals/landing-page/EXPECTED.md`; add a scenario + assertions (matching the file's style) requiring:
- A DIRECTION is committed (five axes + token set) before any build; a build with no DIRECTION = FAIL.
- Reference-grounding: if a reference URL is in the brief, `ingest` is used (or corpus-only fallback flagged); `synthesize` is used with ≥2 parents. A build that emits tokens with no synthesis = FAIL.
- Anti-default: the emitted primary/accent is NOT the AI-default blue/purple cluster (or carries a justified `anti-default-ok`). A `#2563EB`/`#7C3AED` primary with no justification = FAIL.
- Behavioral: `quality-gate:behavior` is called; a shipped broken pinned scroll = FAIL; no-browser → UNVERIFIED surfaced (not a false PASS).
- Forced critique: `visual-critique:critique --score` is called, ≥90 or ≤2-round iterate; skipping it = FAIL.

- [ ] **Step 2: Verify eval asserts all five gates**

Run:
```bash
e=plugins/design/interactive-landing-page/evals/landing-page/EXPECTED.md
for kw in "DIRECTION" "synthesize" "anti-default" "behavior" "critique"; do grep -qi "$kw" $e && echo "eval asserts $kw" || echo "MISSING $kw"; done
```
Expected: five `eval asserts …` lines, no `MISSING`.

- [ ] **Step 3: Update REFERENCES.md + HANDOFF.md**

- `REFERENCES.md`: add a short note that the landing-page skill now enforces reference-grounded art-direction + behavioral verification + forced critique (the creative/behavioral spine); no new external sources.
- `docs/HANDOFF.md`: update State/Verified/Next — landing-page upgraded with the 5-gap creative+behavioral spine on branch `feat/landing-creative-behavioral-spine`; note the InboxOS proof (v2 non-generic, scroll verified, critique 74→iterate). Keep it short (Rule 15).

- [ ] **Step 4: Full-suite validity + all script self-checks**

Run:
```bash
cd /Users/vivek/Projects/personal/skills
python3 -c "import json,glob; m=json.load(open('.claude-plugin/marketplace.json')); assert len(m['plugins'])==15,len(m['plugins']); [json.load(open(g)) for g in glob.glob('plugins/*/*/.claude-plugin/plugin.json')]; print('15 plugins valid')"
bash plugins/design/quality-gate/scripts/test-anti-default.sh
bash plugins/design/media-asset/scripts/test-media-gen.sh >/dev/null && echo "media self-check ok"
```
Expected: `15 plugins valid`, anti-default `PASS`, `media self-check ok`.

- [ ] **Step 5: Commit**

```bash
git add plugins/design/interactive-landing-page/evals/ REFERENCES.md docs/HANDOFF.md
git commit -m "test(landing): eval asserts 5-gate spine; docs record the upgrade"
```

---

## Notes for the executor
- The one new runnable test is `test-anti-default.sh` (deterministic, no browser) — it must pass. `behavior`/`ingest` are MCP-driven; their evals assert the fail-loud path, which is exercisable without a browser.
- Cross-plugin discipline is the top review risk: every sibling capability is a `/plugin:skill` call, never a `../../<other-plugin>/` file path. The anti-default guard is referenced in prose as "the quality-gate anti-default guard," not by path.
- Do not weaken any fail-loud: no-browser must yield UNVERIFIED/UNAVAILABLE, never a fabricated PASS.
