# Gate Rules

Distilled, grep-checkable rules for the `quality-gate:gate` skill. Two categories:
**Deterministic** (code/lint/grep can give a binary answer) and **Judgment** (model needed).
Contrast is always deterministic — never model-attested.

---

## Deterministic (code/lint-checkable)

Rules below produce a binary pass/fail from grep, lint, or math. No model opinion involved.

### Anti-pattern grep rules (CSS/token files)

| Rule | Grep pattern | Fail signal |
|------|-------------|-------------|
| No `transition-all` | `transition:\s*all` | Any match |
| No `transition: all` shorthand | `transition-property:\s*all` | Any match |
| Max 3 font families | count `font-family:` unique values | >3 unique families |
| No arbitrary `px` spacing off-scale | spacing values not in `{4,8,12,16,24,32,40,48,64,80,96}px` | Any off-scale spacing token |
| No `overflow-x` on body/html | `\b(body\|html)\b[^{]*\{[^}]*overflow-x` | Any match |
| No inline color | `style="[^"]*color:` | Any match in rendered HTML |
| No inline font-family | `style="[^"]*font-family:` | Any match in rendered HTML |
| No hardcoded hex/rgb color (non-token) | `color:\s*(#[0-9a-fA-F]{3,8}\|rgb\|rgba)\b` in component CSS/JS, exclude `*tokens*` and `*theme*` files | Any match in component scope |

### AI-tell grep rules (distilled from higgsfield)

These patterns indicate AI-generated content that bypasses the design system and must not appear in production token/component files.

| Rule | Grep pattern | Fail signal |
|------|-------------|-------------|
| No magic numbers as spacing | `(margin\|padding):\s*\d{2,4}px` where value not on 4-pt grid | Any off-grid match |
| No z-index escalation (arbitrary high values) | `z-index:\s*[1-9]\d{3,}` | Any value ≥ 1000 outside a declared z-scale |
| No `!important` on design properties | `(color\|font\|spacing\|margin\|padding)[^;]*!important` | Any match |
| No vendor-prefixed animations without standard | `-webkit-animation` without matching `animation:` on next line | Any match |
| No `calc()` with magic literals | `calc\([^)]*\b\d{2,}px\b` (values not on scale) | Any match |

### Repeated-unit type uniformity (rendered DOM)

Siblings in one repeated set must share a typeface — a single item in a different `font-family` is an instantly visible craft tell (e.g. one stat in mono among display-face stats).

| Rule | Check | Fail signal |
|------|-------|-------------|
| Sibling repeated units share `font-family` | For each repeated set (a stat row, nav, card grid — an element with ≥3 structurally-similar direct-child siblings), sample `getComputedStyle(child).fontFamily` on the primary text node of each. | ≥2 distinct resolved font-families across siblings that are not a deliberate display/label pairing |

Needs computed-style sampling of the rendered DOM (not grep). If neither a browser MCP nor computed styles are available, report this check UNVERIFIED — do not pass it silently.

### Token-file lint (design.md CLI)

Run `../../scripts/dmd.sh lint <file>`. Exit codes:
- `0` → PASS
- `1` → FAIL (lint findings or contrast violations)
- `3` → CLI unavailable → FAIL LOUD (do not pass)

---

## Contrast (math)

Contrast is always deterministic. Model attestation is forbidden.

### Thresholds (WCAG 2.1 AA)

| Context | Minimum ratio | Method |
|---------|--------------|--------|
| Body text (< 18pt / < 14pt bold) | **4.5 : 1** | design.md lint (tokens) or Lighthouse (DOM) |
| Large text (≥ 18pt or ≥ 14pt bold) | **3 : 1** | design.md lint (tokens) or Lighthouse (DOM) |
| UI components and graphical objects | **3 : 1** | Lighthouse a11y audit |
| Decorative elements (non-text graphics only) | exempt | — |

**Text is never decorative for contrast.** Eyebrows, mono micro-labels, stat sublabels, captions, and "kicker" text carry the ≥4.5:1 (or ≥3:1 large) requirement even when they read as ornamental — dim mono labels and gray-on-near-black body are the first thing to fail on dark directions. The `exempt` row covers only non-text graphics (rules, ticks, glows). Check every text-bearing token, not just the body ramp.

### Checking method by input type

| Input | Tool | How |
|-------|------|-----|
| DESIGN.md / token file | `../../scripts/dmd.sh lint <file>` | Promotes contrast findings to exit 1 |
| Rendered URL | chrome-devtools `lighthouse_audit` | a11y category; `color-contrast` audit must score 1.0 |

If either tool is unavailable → **FAIL LOUD**. Do not substitute model judgment.

---

## Motion standards

Distilled from emilkowalski/skills. All rules are grep-checkable on CSS/JS animation files.

| Rule | Grep pattern | Fail signal |
|------|-------------|-------------|
| Only `transform` and `opacity` may animate (no layout props) | `@keyframes[\s\S]*?{[\s\S]*?}` — check animated properties | Any `width`, `height`, `top`, `left`, `right`, `bottom`, `margin`, `padding` inside keyframes |
| `prefers-reduced-motion` required for every animation block | For each `@keyframes` or `transition:`, a `@media (prefers-reduced-motion: reduce)` block must exist in the same file | Missing media query |
| No `animation-duration` under 100ms (imperceptible, wastes paint) | `animation-duration:\s*[0-9]{1,2}ms\b` | Any value < 100ms |
| No `animation-duration` over 600ms for UI feedback | `animation-duration:\s*[6-9]\d{2}ms\|[1-9]\d{3}ms` | Any value > 600ms for interactive feedback |
| `animation-fill-mode` required for persistent state | If `animation:` shorthand or `animation-*` property exists in a rule block, `animation-fill-mode` must be present (manual verification: confirm intent persists after animation ends) | Missing fill-mode on state-dependent animation |
| No `animation: none` override without reduced-motion guard | `animation:\s*none` outside `prefers-reduced-motion` block | Any match |

---

## Judgment (model — NOT this gate)

These are out of scope for `quality-gate:gate`. Route to the appropriate design plugin instead.

- Visual hierarchy and layout balance
- Color palette aesthetics and brand alignment  
- Copy tone and microcopy
- Component-level UX patterns
- Whitespace proportions not captured by scale rules

---

## Sources

- **design.md** (Apache-2.0) — `@google/design.md` CLI; token and contrast linting spec. https://github.com/google-labs-code/design.md
- **higgsfield** (MIT) — AI-tell anti-pattern rules; magic number and !important detection heuristics. https://github.com/higgsfield-ai/skills
- **emil** (MIT) — Motion standards; transform/opacity-only animation, reduced-motion requirement, duration bounds. https://github.com/emilkowalski/skills
