# Quality Gate Evaluations

Fidelity guards (Rule 9) — distilled rules must catch their defects.

## contrast-gate

**What it tests:** The deterministic contrast checker (via `@google/design.md@0.3.0` CLI) catches a known WCAG AA violation.

**Fixtures:**
- `../tests/fixtures/bad-contrast.design.md` — #AAAAAA text on #FFFFFF background (2.32:1 contrast, fails WCAG AA)
- `../tests/fixtures/good-contrast.design.md` — #595959 text on #FFFFFF background (7:1 contrast, passes WCAG AA)

**How to run:**

```bash
# Run gate on bad-contrast fixture → should FAIL with contrast violation named
cd plugins/design/quality-gate
bash scripts/dmd.sh lint tests/fixtures/bad-contrast.design.md

# Exit code 1, JSON output includes:
# "textColor (#aaaaaa) on backgroundColor (#ffffff) has contrast ratio 2.32:1, below WCAG AA minimum of 4.5:1."

# Run gate on good-contrast fixture → should PASS
bash scripts/dmd.sh lint tests/fixtures/good-contrast.design.md

# Exit code 0, no contrast violations in findings
```

**Verify:**

```bash
grep -qi 'FAIL\|PASS' plugins/design/quality-gate/evals/contrast-gate/EXPECTED.md && echo OK
```

**Acceptance (controller runs this separately):**

1. Run gate on both fixtures
2. Confirm bad-contrast returns FAIL (exit code 1) with the contrast rule named + the exact pair (#AAAAAA on #FFFFFF) + a concrete fix value
3. Confirm good-contrast returns PASS (exit code 0)

**SKIP condition:**

If `@google/design.md@0.3.0` CLI is unavailable (no npx or npm), the gate reports DMD_UNAVAILABLE and exits 3. In that case, report SKIP — do not fake the test.

---

## Related

- `../skills/gate/SKILL.md` — the gate skill definition (input router, rules, output format)
- `../scripts/dmd.sh` — thin npx wrapper that runs @google/design.md lint and promotes contrast findings to exit 1
- `EXPECTED.md` (this folder) — expected output for both fixtures (assertion: defect is caught)
