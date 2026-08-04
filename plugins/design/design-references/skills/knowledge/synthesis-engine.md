# Synthesis Engine

The combinatorial-synthesis engine for `design-references:synthesize`. It takes ≥2 design references and a build request and produces a blended per-axis spec — NOT an average and NOT a copy of any one parent.

---

## Axes

Each axis is assigned to exactly ONE parent reference. Five axes; ≥2 distinct parent references required across the set.

| Axis | What it covers |
|------|---------------|
| **color** | Hue family, palette logic (analogous / complementary / triadic), saturation range, token names |
| **type** | Type family (serif / sans / mono / display), scale ratio (e.g. 1.25 Major Third vs 1.333 Perfect Fourth), weight pairing |
| **layout** | Grid (columns, gutters, margins), spatial rhythm (8px / 4px base unit), macro-structure (hero → content → footer flow) |
| **motion** | Easing signature (ease-in-out vs spring vs linear), timing scale (100 ms micro / 300 ms medium / 600 ms macro), entry/exit choreography |
| **surface** | Depth / elevation system (flat / soft-shadow / glassmorphism / neumorphism), border treatment, fill textures |

---

## Assignment

**Goal:** maximize reference diversity — every axis should come from a different parent. Minimum: ≥2 distinct parent references across the full axis set.

**Algorithm:**

1. List the provided references R₁, R₂, … Rₙ (n ≥ 2).
2. For each axis A ∈ {color, type, layout, motion, surface}:
   a. Score each reference on axis A by counting how many of its tags / vibe keywords map to that axis.
   b. Assign A to the reference with the highest score for that axis.
   c. Tie-break: if two references score equally, prefer the one assigned to fewer axes so far (spread first). Second tie-break: the reference listed first in the request.
3. After assigning all five axes, verify the diversity constraint: count distinct assigned parents. If all five axes map to a single parent, re-assign the axis with the smallest score gap to the next-best reference until ≥2 distinct parents appear.
4. Record the axis → parent map as the **provenance manifest**.

**Example (2 references):**

```
R1: Stripe — tags: clean, monochrome, grid-focused, subtle-motion
R2: Duolingo — tags: vibrant-color, playful-type, bouncy-motion, illustrated-surface

color  → R2 (vibrant-color)
type   → R1 (clean, systematic)
layout → R1 (grid-focused)
motion → R2 (bouncy-motion)
surface → R2 (illustrated-surface)

Distinct parents: R1, R2 ✓ (constraint satisfied)
```

---

## Divergence gate (anti-copy)

**Hard rule:** no axis value emitted in the output may be verbatim-identical to what appears in the parent reference. Every axis must be *transformed* before emission. A build where any axis is copied unchanged **FAILS** the gate and must be revised.

**Required minimum transforms per axis:**

| Axis | Minimum transform |
|------|------------------|
| color | Shift primary hue ≥ 15° on the color wheel, or shift lightness ≥ 10 L* (OKLCH), or swap palette logic (e.g. analogous → split-complementary) |
| type | Change scale ratio (e.g. 1.25 → 1.333), swap weight pairing, or introduce a secondary family not in the parent |
| layout | Re-proportion column count or gutter, change base unit, or invert the macro-structure order |
| motion | Re-time at least one timing tier by ≥ 20%, or change easing class (ease-in-out → spring), or alter choreography direction |
| surface | Change elevation model (flat → soft-shadow), alter border-radius by ≥ 4 px, or add/remove a texture layer |

**Pass / fail example:**

```
Parent (R2 / Duolingo color): hsl(210, 90%, 55%) — vibrant blue, analogous palette

FAIL: color: hsl(210, 90%, 55%), analogous palette   ← verbatim copy, gate fails
PASS: color: hsl(228, 85%, 60%), triadic palette     ← hue shifted +18°, palette logic changed
```

If any axis fails the gate, revise the transform until the minimum delta is met. Document what changed in the `transform` field.

## Verification ceiling

The divergence gate is currently **self-reported**: it verifies the `transform:` field is present, non-empty, and does not use copy-language ("inherited", "copied", "unchanged", "verbatim", "same", "none"), and that ≥2 distinct parents are used — all mechanically checkable. However, it does NOT yet compute the actual per-axis delta between the emitted value and the corpus parent value, so a fabricated transform (e.g., claiming "hue shifted +18°" when the value is unchanged) could pass the gate.

**Upgrade path** (named follow-up task): a deterministic `divergence-check` that extracts the parent axis values from the corpus `DESIGN.md` entry + the emitted values from the spec and computes each delta (hue °, timing %, radius px, type-scale ratio) against the stated minimums — mechanical pass/fail, not author-attested.

Until then, callers must treat the gate as **good-faith** and **MUST NOT fabricate transforms**. Actual divergence is the caller's responsibility.

---

## Output

The synthesis engine emits a **blended spec** — not code. The caller (`ui-design`, `interactive-landing-page`, or any downstream skill) is responsible for rendering the spec as code or assets.

**Spec shape (per axis):**

```yaml
color:
  value: "hsl(228, 85%, 60%) — triadic palette with muted secondary"
  from: R2 (Duolingo)
  transform: "hue shifted +18° (210→228), analogous→triadic palette logic"

type:
  value: "Inter (sans) / 1.333 Perfect Fourth scale / weight pairing: 400 + 700"
  from: R1 (Stripe)
  transform: "scale ratio bumped 1.25→1.333; added bold 700 weight pairing absent in parent"

layout:
  value: "12-col grid, 24 px gutters, 8 px base unit, hero-last (content → hero → footer)"
  from: R1 (Stripe)
  transform: "inverted macro-structure (hero-first → hero-last); gutter widened 16→24 px"

motion:
  value: "spring easing (tension 200, friction 20); micro 80 ms / medium 240 ms / macro 480 ms"
  from: R2 (Duolingo)
  transform: "easing changed ease-in-out→spring; all timing tiers reduced 20% (100→80, 300→240, 600→480 ms) for snappier feel"

surface:
  value: "soft-shadow elevation (0 2px 8px rgba(0,0,0,0.12)); 8 px border-radius; no texture"
  from: R2 (Duolingo)
  transform: "elevation model flat→soft-shadow; border-radius reduced 12→8 px; texture removed"
```

**Provenance manifest** — emitted alongside the spec:

```yaml
provenance:
  references: [R1, R2]
  axis_map:
    color: R2
    type: R1
    layout: R1
    motion: R2
    surface: R2
  distinct_parents: 2
  divergence_gate: passed
```

**Vibe line** — one sentence capturing the blend:

> "Stripe's disciplined grid and type system stretched over Duolingo's saturated palette and springy motion, with softened shadows and a neutral surface."

---

## Sources

- **Hallmark forced-diversification principle** (MIT): combinatorial assignment to maximize cross-source coverage, originally described in recommendation-diversity research; applied here to design axes rather than item sets.
- **First-party synthesis rules**: axis taxonomy, divergence gate thresholds, and provenance manifest format defined by the `design-references` plugin for this codebase.
