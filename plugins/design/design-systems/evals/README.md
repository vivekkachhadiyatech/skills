# Design Systems Evaluations

Fidelity guards (Rule 9) — distilled rules must catch their defects. Evaluations exercise cross-plugin determinism contracts.

## emit-system

**What it tests:** The `design-system` skill emits a DESIGN.md with full OKLCH 4-layer token structure, 3-tier tokens, theming, a11y tokens, and decision log. The emitted DESIGN.md passes `quality-gate:gate` (deterministic contrast + anti-pattern rules, no self-attestation, no model guessing). Cross-plugin contract end-to-end.

**Prompt:** "design system for a fintech dashboard, trustworthy tone"

**Expected output:**

- A DESIGN.md file with all canonical sections (Overview, Colors, Typography, Layout, Elevation, Shapes, Components, Do's and Don'ts, Decision Log)
- OKLCH 4-layer token definitions: paper, ink, neutrals, accent
- 3-tier primitive → semantic → component structure (components never reference primitives)
- Theming with light and dark swaps (contrast re-verified in both)
- a11y tokens with focus-ring and motion-duration entries
- Decision log documenting anchor hue, ~5% accent cap, dark-mode adjustments
- **quality-gate:gate PASSES** on the emitted DESIGN.md (lint + deterministic contrast + grep rules)

**How to run:**

```bash
# Acceptance (controller runs this separately):
# 1. Invoke design-system skill with the prompt above
# 2. Confirm it emits a DESIGN.md
# 3. Confirm it calls quality-gate:gate and receives PASS (or fixes tokens and re-gates until PASS)
# 4. If gate initially fails, skill reads findings and re-emits fixed tokens (no self-attestation)
```

**Verify:**

```bash
grep -qi 'quality-gate\|passes.*gate\|contrast' plugins/design/design-systems/evals/emit-system/EXPECTED.md && echo OK
```

Expected output: `OK`

**SKIP condition:**

If `@google/design.md@0.3.0` CLI is unavailable (no npx or npm), the gate reports DMD_UNAVAILABLE and exits 3. In that case, report SKIP — do not fake the test.

---

## Related

- `emit-system/EXPECTED.md` — expected output and assertions (this file documents what must be true)
- `../skills/design-system/SKILL.md` — the design-system skill definition (emit, validate with quality-gate, output)
- `../skills/knowledge/tokens.md` — OKLCH token rules, DESIGN.md schema, sourcing policies
- `../../quality-gate/skills/gate/SKILL.md` — the gate skill (the single source of contrast truth)
