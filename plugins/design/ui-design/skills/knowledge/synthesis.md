# Synthesis — Combinatorial Blend Method

The differentiator that prevents every output from looking like the same reference. Apply this method whenever `design-references` yields 2 or more refs. Read alongside `taste-rules.md` (craft rules) and `genre.md` (intent gate).

---

## The 4-Step Method

### Step 1 — Retrieve

Call `design-references` with the build's genre + tone. Collect **at least 2** distinct references. A single reference is a copy; synthesis requires ≥2 sources of tension.

### Step 2 — Extract one DISTINCT idea per reference

From each reference, extract exactly one dimension. Each extraction must be **axis-specific** — never "overall vibe". Valid axes:

| Axis | What to extract |
|------|----------------|
| **Palette** | Specific hue family, saturation range, or chromatic strategy (e.g. "warm near-blacks with amber accent") |
| **Grid** | Column count, gutter width, asymmetry rule, or bleed strategy |
| **Motion** | Easing curve, duration range, or choreography pattern (stagger vs. simultaneous) |
| **Type** | Typeface category, weight pairing, scale ratio, or tracking strategy |
| **Depth** | Shadow composition, elevation semantics, or blur strategy |
| **Texture** | Noise level, material reference, or surface treatment |

**Rule: one idea, one axis, one reference.** If you extract "palette and type" from the same source, that's two extractions from one source — count it as one ref contributing two ideas only if the second idea is genuinely independent.

### Step 3 — Synthesize a novel blend

Combine the extracted ideas into a design direction that **no single reference would produce on its own**. The synthesis must name:

1. Which ref gave which idea (the provenance manifest — see Step 4).
2. How the extracted ideas create tension or contrast (not just addition).
3. One anti-boring guardrail: the synthesized direction must violate at least one pattern from the anti-boring table in `taste-rules.md`.

**Anti-copy rule.** No single axis may be inherited unchanged from a reference. If ref A uses `oklch(65% 0.22 260)` indigo, your palette must either shift hue, shift lightness, or shift saturation — not copy the value wholesale. The same rule applies to grid, type, and motion. Transformation is mandatory.

**Example synthesis:**

> Ref A (editorial magazine): tight 12-col grid, 8px gutters, editorial rhythm breaks.
> Ref B (cyberpunk dashboard): dark near-black surface, cyan accent, heavy glow shadows.
>
> Extracted: grid system from A → adapt to 10-col (not 12) with asymmetric left-heavy weight. Depth strategy from B → glow-style layered shadow using `oklch` warm cyan shifted to teal.
>
> Blend: editorial-structured layout with a teal-glow depth system. Neither ref would produce this alone. Anti-boring guardrail violated: #3 (no uniform card-on-gray layout — asymmetric grid anchors the composition).

### Step 4 — Emit the provenance manifest

Every synthesized design direction must include a manifest block. Place it inside the craft attestation comment (see `taste-rules.md` Output contract):

```
<!-- synthesis provenance
  ref-A: <reference name> → <axis> extracted: <specific idea>
  ref-B: <reference name> → <axis> extracted: <specific idea>
  blend: <one sentence describing how the two create a direction neither alone would produce>
  anti-copy: ref-A <axis> shifted by <what changed>; ref-B <axis> shifted by <what changed>
  guardrail violated: #<n> — <why this direction avoids that pattern>
-->
```

**No manifest = synthesis did not happen.** A design direction without provenance is an unchecked reference copy.

---

## When synthesis is blocked

Sometimes only one strong reference is available. In that case:

1. Name it explicitly: `<!-- synthesis: single-ref mode — only one reference retrieved -->`.
2. Apply the anti-copy rule anyway: transform at least 2 axes from the single ref.
3. Pull a counter-reference from the anti-boring guardrail table itself — treat each guardrail item as a "negative reference" that defines an axis to avoid.

---

## Sources

- **Hallmark forced-diversification principle** — named principle from github.com/nutlope/hallmark (MIT); distilled here as the ≥2-ref requirement and axis-specificity constraint. The principle: creative outputs improve when inputs are drawn from structurally distinct domains. First-party adaptation for design synthesis.
- **This codebase** — anti-boring guardrail table in `taste-rules.md`; provenance manifest format defined here (first-party).
