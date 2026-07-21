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

## behavior

**What it tests:** Real-drive behavioral verification: browser MCP drives the live URL and asserts no console errors, no elements stuck at `opacity:0` after scroll, and each scroll-animated/pinned section's transform actually changes between scroll depths. Also tests the fail-loud-without-browser path.

**Fixtures:**
- `behavior/EXPECTED.md` — two scenarios: working page (PASS/FAIL conditions) and no browser MCP available (must report UNVERIFIED, never PASS)

**How to run:**

```bash
# Scenario 1: browser MCP available, page served at localhost:8851
# Invoke quality-gate:behavior http://localhost:8851/
# → BEHAVIOR: PASS if 0 console errors, 0 stuck-hidden elements, transforms changed
# → BEHAVIOR: FAIL if any condition violated, with evidence named

# Scenario 2: no browser MCP available
# → BEHAVIOR: UNVERIFIED — no browser MCP available. Did NOT pass.
```

**Verify:**

```bash
grep -q "UNVERIFIED" plugins/design/quality-gate/skills/behavior/SKILL.md && echo "fail-loud ok"
```

**Acceptance:**

1. With a browser MCP: navigate, scroll, measure — FAIL if any console error, stuck-hidden element, or unmoving pinned section; PASS only when all three assertions hold.
2. Without a browser MCP: report UNVERIFIED immediately; do not inspect source as a substitute, do not estimate.

**SKIP condition:**

If no browser MCP is configured (`chrome-devtools` or `claude-in-chrome`), the skill reports `BEHAVIOR: UNVERIFIED — no browser MCP available. Did NOT pass.` and exits. In that case, report SKIP — do not fake the test.

---

## Related

- `../skills/gate/SKILL.md` — the gate skill definition (input router, rules, output format)
- `../skills/behavior/SKILL.md` — the behavior skill definition (browser MCP, scroll assertions, fail-loud)
- `../scripts/dmd.sh` — thin npx wrapper that runs @google/design.md lint and promotes contrast findings to exit 1
- `EXPECTED.md` (this folder) — expected output for both fixtures (assertion: defect is caught)
