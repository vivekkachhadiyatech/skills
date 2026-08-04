# visual-critique Eval Suite

Acceptance tests for the `critique` skill across input modalities and scoring modes.

## Fixtures

### critique-bad-ui

A minimal signup form with five deliberate defects: light-gray text failing WCAG contrast, no label on the email input, global focus suppression, zero visual hierarchy, and a small tap target.

**Files:**
- `critique-bad-ui/index.html` — 40-line HTML page (standalone, no deps).
- `critique-bad-ui/EXPECTED.md` — Assertion table; requires contrast from `quality-gate:gate`, not model estimate.

## How to Run

### 1. Non-Scored Mode (Findings Table)

Run critique on the fixture to verify all five defects are identified:

```bash
# via critique skill (requires Claude Code)
/critique plugins/design/visual-critique/evals/critique-bad-ui/index.html
```

**Expected:**
- A findings table (severity, dimension, location, problem, fix) sorted by severity.
- All five defects present (Blocker + Blocker + Major + Major + Minor).
- No false positives.

### 2. Scored Mode

Run critique in scored mode to verify quality-gate sourcing and threshold:

```bash
/critique plugins/design/visual-critique/evals/critique-bad-ui/index.html --score
```

**Expected:**
- Scorecard with 12 categories (0–100 each).
- Accessibility category score MUST include `[gate]` label, indicating contrast is from quality-gate (deterministic), not model.
- Total ≤89 (fails pass threshold ≥90) due to multiple Blockers and Majors.
- Findings table and Adversarial pass section follow.

### 3. Quality-Gate Sourcing (Verification)

In scored-mode output, grep for confirmation that contrast comes from the gate:

```bash
grep -i 'quality-gate\|gate\|\[gate\]' <critique-output>
```

**Expected:** A match indicating gate sourcing (e.g., `[gate]` in the Accessibility row or a line naming "quality-gate" as the source).

## Notes

- **Chrome-in-Chrome MCP required** for URL input routing. If unavailable, provide a screenshot of the page instead.
- **quality-gate skill required** for deterministic contrast and accessibility scoring. If unavailable, those dimensions are marked UNSCORED (fail-loud per Rule 12).
- The fixture is designed to fail on multiple safety dimensions — expected and intentional.
