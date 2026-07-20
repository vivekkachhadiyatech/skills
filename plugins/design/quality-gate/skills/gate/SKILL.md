---
name: gate
description: "Use to deterministically check a design's quality — WCAG contrast, lint rules, motion/anti-pattern gates — on a DESIGN.md/token set OR a rendered URL. Returns a machine pass/fail (binary block, no partial credit) with concrete token/value fixes. Called by build/critique/motion/landing skills; contrast is NEVER model-attested. The single source of deterministic truth."
---

This skill is READ-ONLY. It checks; it does not modify files or tokens.

## Input router

Determine input type, then route:

**DESIGN.md or token file (path ending in `.design.md`, `.tokens.json`, or `.md` containing token definitions)**

Run:
```bash
../../scripts/dmd.sh lint <file>
```
Exit codes:
- `0` → lint clean, no contrast violations → continue to grep rules
- `1` → lint findings or contrast violation → FAIL immediately, collect findings from JSON output
- `3` → CLI unavailable

If exit code is `3` (DMD_UNAVAILABLE), **FAIL LOUD**: report "dmd.sh is unavailable — cannot validate contrast or token lint. Install npx / @google/design.md@0.3.0 and retry. Gate did NOT pass." Do not proceed.

**Rendered URL**

Use chrome-devtools MCP `lighthouse_audit` with the a11y category. Check the `color-contrast` audit result — it must score `1` (pass).

If the chrome-devtools MCP tool is unavailable, **FAIL LOUD**: report "chrome-devtools MCP is unavailable — cannot run Lighthouse contrast audit. Gate did NOT pass." Do not proceed.

**Unclear input**

Ask the caller: "Is this a file path or a rendered URL?" Do not guess.

---

## Rules

Read `../knowledge/gate-rules.md`. Apply the **Deterministic** and **Contrast (math)** sections in order. Skip the Judgment section — that is not this gate's job.

**Run these grep checks on the target file(s):**

```bash
# transition-all
grep -E 'transition:\s*all' <file>

# transition-property: all
grep -E 'transition-property:\s*all' <file>

# font-family count — FAIL if > 3 distinct families
grep -oE "font-family:\s*[^;]+" <file> | sort -u | wc -l

# off-scale spacing — any margin/padding px NOT on the 4/8 scale is a FAIL
grep -oE '(margin|padding)(-[a-z]+)?:\s*[0-9]+px' <file> | grep -vE ':\s*(4|8|12|16|24|32|40|48|64|80|96)px'

# overflow-x on body/html
grep -E '\b(body|html)\b[^{]*\{[^}]*overflow-x' <file>

# inline color
grep -E 'style="[^"]*color:' <file>

# inline font-family
grep -E 'style="[^"]*font-family:' <file>

# !important on design properties
grep -E '(color|font|spacing|margin|padding)[^;]*!important' <file>

# high z-index
grep -E 'z-index:\s*[1-9][0-9]{3,}' <file>

# motion: layout props in keyframes (manual check or grep)
grep -E '@keyframes' <file>   # then inspect for width/height/top/left/right/bottom/margin/padding

# motion: prefers-reduced-motion missing
grep -E 'prefers-reduced-motion' <file>  # must exist if @keyframes or transition: present
```

Any grep hit → that rule **FAILS**.

---

## Output

Return a **binary verdict** first, then a findings table.

**PASS format:**
```
GATE: PASS
All deterministic rules clean. No contrast violations. No lint findings.
```

**FAIL format:**
```
GATE: FAIL — blocked

| rule                  | where               | fix (exact value)                        |
|-----------------------|---------------------|------------------------------------------|
| transition-all        | Button.css:14       | transition: color 200ms ease, opacity 200ms ease |
| contrast 3.2:1 < 4.5 | --color-text-muted  | Change to #595959 (ratio 4.6:1 on #fff)  |
| prefers-reduced-motion missing | animations.css | Add @media (prefers-reduced-motion: reduce) { * { animation: none; } } |
```

Rules:
- Any FAIL blocks — do not let the caller proceed.
- Every finding must include the file path + line number (where known) and an exact fix value, not a vague suggestion.
- Do not summarize pass results per rule — only list failures.
- Contrast ratios must be stated numerically. "Low contrast" without a ratio is not a valid finding.
- This gate does not offer partial credit. One failing rule = FAIL.
