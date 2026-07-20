---
name: ui-design
description: "Use when building or redesigning UI — component or full page — and you want reference-blended, non-templated output. Classifies genre (product UI vs. marketing) and applies the matching ruleset; retrieves ≥2 design references and synthesizes a novel blend; delegates contrast validation to quality-gate:gate and scoring to visual-critique:critique — the skill never self-grades."
---

# UI Design Build

Reference-blended, genre-aware UI generation. Knowledge lives in `../knowledge/` — do not answer from memory.

---

## Zero-assumption gate

Before emitting anything — code, tokens, layout sketch, or plan — assess confidence in the request.

**If <100% confident of the request OR any required detail is missing:** collect all open questions into one batched ask (3–5 fields max). Wait for the answer. Emit nothing until answered.

Common missing details to gate on: target stack (default React + Tailwind if not specified), existing design system or tokens, page/component goal, primary user action, brand vibe or color direction.

- No proceeding on assumptions.
- Applies equally to single components and full-page builds.

---

## Genre

Read `../knowledge/genre.md`. Classify the build's genre **before** applying any craft rules.

**Answer these three questions in order:**

1. Is the user authenticated and performing a repeated task? → **Product UI.**
2. Is the primary goal conversion, explanation, or evaluation? → **Marketing.**
3. Both apply (e.g. dashboard + public homepage)? → **Split build**: product UI ruleset for authenticated routes, marketing ruleset for public routes. Never blend rules across the boundary.

Apply the matching ruleset (density, typography, color, states, motion, layout, navigation, CTA priority) from `../knowledge/genre.md` **in full**. Swap entirely — never average two rulesets.

State the classified genre and the ruleset applied before proceeding.

---

## Retrieve

INVOKE `design-references:retrieve` with the build's genre and tone as tags.

Requirements:
- Retrieve **at least 2** references across distinct sources.
- A single reference is a copy; synthesis requires ≥2 sources of tension (per `../knowledge/synthesis.md`).
- Record each reference: name, source, and the specific axis it will contribute.

If fewer than 2 references are returned, re-invoke `design-references:retrieve` with broadened tags until the ≥2 threshold is met or the tool signals exhaustion — in which case note single-ref mode and apply the fallback procedure in `../knowledge/synthesis.md § When synthesis is blocked`.

---

## Synthesize + emit

Read `../knowledge/taste-rules.md` and `../knowledge/design-intelligence.md` before writing a token.

**Step 1 — Invoke `design-references:synthesize`** with the retrieved references (≥2) and the build request. This skill performs the blending: assigns each design axis to a distinct parent reference, applies the anti-copy divergence gate, and returns a per-axis blended spec + provenance manifest. If the synthesize engine returns `divergence_gate: failed`, identify and revise the failing axis, then re-invoke. (Provenance now comes from synthesize's manifest; no inline blend.)

**Step 2 — Apply genre ruleset + craft rules**: density, type scale, spacing, states, and motion per the classified genre and `../knowledge/taste-rules.md`. Apply the blended spec from synthesize as the design direction foundation.

**Step 3 — Apply anti-boring guardrail**: the synthesized direction must violate at least one pattern from the anti-boring table in `taste-rules.md` (verify this is encoded in synthesize's manifest).

**Step 4 — Emit code** in the target stack (default React + Tailwind):
- Real copy — no lorem ipsum, no placeholder text.
- All states: empty, loading, error, hover, focus, disabled (product UI genre requires all five per component).
- Data visualization components: follow `../knowledge/data-viz.md` when charts or graphs are present.
- No `// TODO` placeholders in emitted output.

---

## Validate (never self-grade)

The skill does NOT read a rubric, compute contrast ratios, or attest its own quality. All validation is external.

**Contrast check — INVOKE `quality-gate:gate`** on the emitted output.
- If `quality-gate:gate` returns a fail on any contrast check: fix the flagged tokens, then re-invoke `quality-gate:gate`. Repeat until pass. Cap at 3 rounds; if still failing after 3 rounds, surface the unresolved findings honestly and stop.

**Score — INVOKE `visual-critique:critique`** in scored mode on the emitted (and contrast-passing) output.
- Record the score and all findings returned.
- Do not argue with, override, or ignore the score.
- Surface every finding in the output contract block.

---

## Output contract

Emit the final UI followed by the provenance + attestation block. **No block = build is incomplete.**

Provenance comes from `design-references:synthesize`'s manifest (per-axis parent reference + transform record). Include it in the block below. Do not re-derive it locally.

```
<!-- synthesis provenance (from design-references:synthesize)
  axis_map: <color/type/layout/motion/surface axis → reference assignment>
  ref-A: <reference name> → <axis> → transform: <what changed>
  ref-B: <reference name> → <axis> → transform: <what changed>
  vibe: <one sentence — character of the blend>
  divergence_gate: passed
  guardrail violated: #<n> — <why this direction avoids that pattern>
-->

<!-- craft attestation
  genre: <product UI | marketing | split>
  vibe: <synthesized direction label>
  craft rules applied: <list from taste-rules.md that apply>
  contrast: quality-gate:gate — <pass | n findings fixed>
  visual-critique score: <score returned by visual-critique:critique>
  critique findings: <findings list — verbatim from visual-critique:critique>
  anti-boring violations: none | <exception + reason>
  anti-copy violations: none | <exception + reason>
-->
```

The provenance block must name ≥2 references and the axis assignment from synthesize (never inline derivation). The attestation block must include the `visual-critique:critique` score (never self-assessed). Zero anti-boring and zero anti-copy violations unless an exception is named and justified.
