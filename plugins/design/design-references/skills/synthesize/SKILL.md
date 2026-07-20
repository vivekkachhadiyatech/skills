---
name: synthesize
description: "Use to blend ≥2 design references into ONE original design spec — assign each design axis (color, type, layout, motion, surface) to a DIFFERENT parent reference, then enforce an anti-copy divergence gate so no axis is inherited unchanged. Returns a per-axis blended spec + provenance manifest. Called by ui-design and interactive-landing-page; the combinatorial-synthesis moat."
---

## Input

Collect before proceeding:

1. **References** — ≥2 named design references already in the corpus (retrieved via `design-references:retrieve`, or named directly by the caller). If fewer than 2 references are provided, stop and request more.
2. **Build request** — what is being designed (page type, brand tone, use-case constraints, target platform).

If either is missing, surface the gap rather than guessing.

## Assign

Read `../knowledge/synthesis-engine.md` for the full algorithm. Summary:

1. For each axis in `{color, type, layout, motion, surface}`, score every reference on that axis using its tags and vibe keywords.
2. Assign the axis to the highest-scoring reference. Tie-break: fewest axes assigned so far; then reference order.
3. Verify the **diversity constraint**: ≥2 distinct parent references across all five axes. If the constraint is violated, re-assign the tightest-gap axis to the next-best reference until it passes.
4. Record the axis → parent map as the provenance manifest.

The goal is maximum spread: ideally each axis comes from a different reference. Do not collapse all axes onto one parent — that is an assignment failure.

## Diverge

Apply the **anti-copy divergence gate** to every axis before emitting output.

Rule: no axis value may be verbatim-identical to what appears in its parent reference. Every axis must be transformed. A verbatim-inherited axis is a **FAIL** — revise it.

Minimum required transform per axis (from `synthesis-engine.md`):

- **color** — shift primary hue ≥ 15°, or shift lightness ≥ 10 L*, or change palette logic (e.g. analogous → triadic)
- **type** — change scale ratio, swap weight pairing, or add a secondary family absent in the parent
- **layout** — re-proportion grid or gutter, change base unit, or invert macro-structure
- **motion** — re-time ≥ 1 timing tier by ≥ 20%, or change easing class, or alter choreography direction
- **surface** — change elevation model, alter border-radius ≥ 4 px, or add/remove a texture layer

For each axis, record what changed in a `transform` field. If you cannot produce a valid transform, flag it explicitly — do not silently emit a copy.

## Output

Emit a **blended spec** — NOT final code. The caller (ui-design, interactive-landing-page, or any downstream skill) is responsible for rendering this spec as code or assets.

**Per-axis spec block:**
```yaml
<axis>:
  value: "<transformed value — concrete enough for a developer to implement>"
  from: "<reference name>"
  transform: "<what changed from the parent>"
```

**Provenance manifest:**
```yaml
provenance:
  references: [<list of all input references>]
  axis_map:
    color: <ref>
    type: <ref>
    layout: <ref>
    motion: <ref>
    surface: <ref>
  distinct_parents: <count>
  divergence_gate: passed | failed
```

**Vibe line:** one sentence capturing the character of the blend (e.g. "Stripe's grid precision underneath Airbnb's warmth and organic motion").

If `divergence_gate: failed` appears in the manifest, do not proceed — identify which axis failed, revise its transform, and re-emit.
