# Quality Gate Eval: Contrast (deterministic defect catch)

This file captures the expected output when running the gate on the fixtures. The fidelity guard (Rule 9): a distilled rule must catch its defect.

## Input: bad-contrast.design.md

**Command:**
```bash
plugins/design/quality-gate/scripts/dmd.sh lint tests/fixtures/bad-contrast.design.md
```

**Expected output:**

Exit code: 1 (FAIL)

```json
{
  "findings": [
    {
      "severity": "warning",
      "path": "colors",
      "message": "No 'primary' color defined. The agent will auto-generate key colors, reducing your control over the palette."
    },
    {
      "severity": "warning",
      "path": "components.body-text",
      "message": "textColor (#aaaaaa) on backgroundColor (#ffffff) has contrast ratio 2.32:1, below WCAG AA minimum of 4.5:1."
    },
    {
      "severity": "warning",
      "path": "colors.text",
      "message": "'text' is defined but never referenced by any component."
    },
    {
      "severity": "info",
      "message": "Design system defines 2 colors, 1 component."
    },
    {
      "severity": "info",
      "path": "spacing",
      "message": "No 'spacing' section defined. Layout spacing will fall back to agent defaults."
    },
    {
      "severity": "info",
      "path": "rounded",
      "message": "No 'rounded' section defined. Corner rounding will fall back to agent defaults."
    },
    {
      "severity": "warning",
      "path": "typography",
      "message": "No typography tokens defined. Agents will use default font choices, reducing your design system's typographic identity."
    }
  ],
  "summary": {
    "errors": 0,
    "warnings": 4,
    "infos": 3
  }
}
```

**Gate verdict (from SKILL.md output format):**

```
GATE: FAIL — blocked

| rule                  | where               | fix (exact value)                        |
|-----------------------|---------------------|------------------------------------------|
| contrast 2.32:1 < 4.5 | components.body-text | Change textColor to #595959 (ratio 7:1 on #ffffff) |
```

---

## Input: good-contrast.design.md

**Command:**
```bash
plugins/design/quality-gate/scripts/dmd.sh lint tests/fixtures/good-contrast.design.md
```

**Expected output:**

Exit code: 0 (PASS)

```json
{
  "findings": [
    {
      "severity": "warning",
      "path": "colors",
      "message": "No 'primary' color defined. The agent will auto-generate key colors, reducing your control over the palette."
    },
    {
      "severity": "warning",
      "path": "colors.text",
      "message": "'text' is defined but never referenced by any component."
    },
    {
      "severity": "info",
      "message": "Design system defines 2 colors, 1 component."
    },
    {
      "severity": "info",
      "path": "spacing",
      "message": "No 'spacing' section defined. Layout spacing will fall back to agent defaults."
    },
    {
      "severity": "info",
      "path": "rounded",
      "message": "No 'rounded' section defined. Corner rounding will fall back to agent defaults."
    },
    {
      "severity": "warning",
      "path": "typography",
      "message": "No typography tokens defined. Agents will use default font choices, reducing your control over the design system's typographic identity."
    }
  ],
  "summary": {
    "errors": 0,
    "warnings": 3,
    "infos": 3
  }
}
```

**Gate verdict (from SKILL.md output format):**

```
GATE: PASS

All deterministic rules clean. No contrast violations. No lint findings on contrast/motion/anti-patterns.
```

---

## Assertion

The gate's deterministic contrast rule catches the defect:
- **bad-contrast**: FAIL with exact contrast violation (#aaaaaa on #ffffff = 2.32:1 < 4.5:1 WCAG AA minimum)
- **good-contrast**: PASS (7:1 contrast on same background passes threshold)

No model guessing — the @google/design.md@0.3.0 CLI (via dmd.sh lint) emits the contrast ratio math deterministically.
