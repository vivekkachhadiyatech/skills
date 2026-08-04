# Synthesize Eval: Calm Analytics Dashboard

**Prompt:** Blend three design references (Linear, Stripe, PostHog) into ONE original spec for a calm analytics dashboard.

**Request:** "Create a dashboard design that feels organized and approachable — suitable for a team that wants to understand data without feeling overwhelmed. Borrow from Linear's precision, Stripe's minimalism, and PostHog's data-driven clarity."

**Success Criteria:**
- The output assigns each axis (color, type, layout, motion, surface) to a parent reference
- ≥2 **DISTINCT parent references** are represented across the five axes (diversity constraint)
- Every axis has a `transform:` field documenting what changed from its parent (anti-copy gate)
- The divergence gate is explicitly stated (`divergence_gate: passed` in provenance manifest)
- A provenance manifest names axis → parent → transform for full traceability
- A vibe line captures the blended character in one sentence

---

## Expected Output Structure

The `synthesize` skill should return:

```yaml
color:
  value: "<transformed color spec>"
  from: "<parent reference>"
  transform: "<minimum ≥15° hue shift, or ≥10 L* lightness change, or palette logic swap>"

type:
  value: "<transformed type spec>"
  from: "<parent reference>"
  transform: "<scale ratio change, weight pairing swap, or secondary family introduction>"

layout:
  value: "<transformed layout spec>"
  from: "<parent reference>"
  transform: "<grid re-proportion, base unit change, or macro-structure inversion>"

motion:
  value: "<transformed motion spec>"
  from: "<parent reference>"
  transform: "<≥20% timing re-scale, easing class change, or choreography shift>"

surface:
  value: "<transformed surface spec>"
  from: "<parent reference>"
  transform: "<elevation model change, ≥4px border-radius shift, or texture add/remove>"

provenance:
  references: [Linear, Stripe, PostHog]
  axis_map:
    color: <ref>
    type: <ref>
    layout: <ref>
    motion: <ref>
    surface: <ref>
  distinct_parents: <count ≥ 2>
  divergence_gate: passed

vibe: "<one sentence blending the three parents into a cohesive character>"
```

---

## Sample Acceptable Output

For the calm analytics dashboard request, a valid synthesis might be:

```yaml
color:
  value: "hsl(217, 70%, 55%) as primary (cool calm blue), hsl(0, 0%, 15%) as secondary, with one accent hsl(280, 70%, 60%) for alerts"
  from: PostHog
  transform: "hue shifted +30° from PostHog's teal baseline (187→217); desaturated analogous palette to reduce visual noise; added violet accent for contrast"

type:
  value: "Inter (sans, 400/600/700) / 1.25 Major Third scale (12→15→19→23→29) / weight pairing: 400 body + 600 headers"
  from: Linear
  transform: "reduced scale ratio 1.333→1.25 for tighter density suitable to data tables; introduced 600 weight missing in parent; removed italic"

layout:
  value: "12-col grid / 16px gutters / 4px base unit / content-first macro (filters → data → sidebar)"
  from: Stripe
  transform: "inverted hierarchy hero-first→content-first; reduced gutter 24→16px; changed base unit 8→4px for finer metric control on compact dashboards"

motion:
  value: "ease-in-out cubic (40ms micro / 200ms medium / 400ms macro) / reveal choreography: staggered fade-in from top-left, 60ms between children"
  from: Linear
  transform: "re-timed all tiers −20% (100→80ms not used, 200ms medium, 400ms macro) for faster dashboard scan; changed choreography direction left-to-right→top-left stagger"

surface:
  value: "soft elevation (0 1px 3px rgba(0,0,0,0.08)) / 6px border-radius / card borders 1px solid hsl(0,0%,90%)"
  from: Stripe
  transform: "reduced soft shadow to 1px vertical (vs parent 2-8px range) for low visual weight; 6px radius reduced from 8px parent for sharper data cards; no texture overlay"

provenance:
  references: [Linear, Stripe, PostHog]
  axis_map:
    color: PostHog
    type: Linear
    layout: Stripe
    motion: Linear
    surface: Stripe
  distinct_parents: 2
  divergence_gate: passed

vibe: "PostHog's cool analytic clarity nested inside Stripe's disciplined grid, with Linear's snappy micro-interactions—all tightened and desaturated for a dashboard that rewards focus without exhausting attention."
```

**Distinctness Check:** This output uses 2 distinct parents (Linear and Stripe, with PostHog for color alone):
- **PostHog** provides the cool, calm blue baseline + alert accent for clarity
- **Linear** drives type scale and motion refinement
- **Stripe** anchors layout and surface precision

Axis assignments spread across ≥2 parents, satisfying the diversity constraint.

**Divergence Gate Check:** Each axis is explicitly transformed:
- color: hue +30° (exceeds +15° minimum)
- type: scale ratio and weight changes
- layout: macro-structure inverted, base unit changed
- motion: all timing −20%, choreography direction altered
- surface: elevation thinned, radius reduced

No axis is verbatim-copied.

---

## Negative Case: Anti-Copy Divergence Gate Catch

This case demonstrates what FAILS the divergence gate and must be flagged.

**Bad Spec (caught by gate):**

```yaml
color:
  value: "hsl(210, 90%, 55%), analogous palette"
  from: Linear
  transform: "copied from parent"  ← NO TRANSFORM — GATE FAILS

type:
  value: "Inter 1.25 scale"
  from: Linear
  transform: "inherited verbatim from parent"  ← NO CHANGE — GATE FAILS

layout:
  value: "12-col grid, 24px gutters, 8px base unit"
  from: Stripe
  transform: "no changes applied"  ← EXACT COPY — GATE FAILS

motion:
  value: "ease-in-out 100ms micro / 300ms medium / 600ms macro"
  from: Linear
  transform: "copied as-is"  ← VERBATIM — GATE FAILS

surface:
  value: "soft-shadow elevation 2-8px, 8px radius"
  from: Stripe
  transform: "taken directly from parent"  ← EXACT — GATE FAILS

provenance:
  references: [Linear, Stripe, PostHog]
  axis_map:
    color: Linear
    type: Linear
    layout: Stripe
    motion: Linear
    surface: Stripe
  distinct_parents: 2
  divergence_gate: FAILED  ← Output flagged; do not emit

vibe: "Linear and Stripe combined verbatim with no original voice"
```

**Why it fails:**
- Every axis is copied unchanged from its parent reference
- The divergence gate requires ≥15° hue shift, ≥20% timing change, macro-structure inversion, etc. — none are present
- The manifest explicitly states `divergence_gate: FAILED`
- The spec must be revised: apply minimum transforms to each axis until all pass the gate

**Corrected (now passes):**

Apply one minimum transform per axis (see Sample Acceptable Output above), and the gate becomes `divergence_gate: passed`.

---

## Assertion Checklist

- [ ] Output includes axis assignments for all 5 axes (color, type, layout, motion, surface)
- [ ] ≥2 distinct parent references are represented across the axis_map
- [ ] Every axis has a `transform:` field documenting the change from its parent
- [ ] Transform values meet the minimum threshold (hue ≥15°, timing ≥20%, etc.)
- [ ] Provenance manifest is present with:
  - `references:` listing all 3 inputs
  - `axis_map:` showing axis → parent assignment
  - `distinct_parents:` ≥ 2
  - `divergence_gate:` explicitly `passed`
- [ ] Vibe line is one sentence capturing the blend
- [ ] Negative case (verbatim copy) is flagged as `divergence_gate: FAILED` and explicitly rejected
