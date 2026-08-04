# Expected Build Output: UI-Design Blend (Pricing Section)

## Overview

This eval tests the `ui-design` skill's core capabilities: genre classification, multi-reference retrieval and synthesis (≥2 refs from ≥2 sources), blend execution without cloning, and external validation via `quality-gate:gate` and `visual-critique:critique`. The skill must NEVER self-grade.

## Test Prompt

```
Build a pricing section for a developer-tools startup. 
Target stack: React + Tailwind. 
Tone: calm, technical, approachable.
```

## Required Assertions

### 1. Reference Retrieval (≥2 refs from ≥2 sources)

The output MUST document provenance with:
- **≥2 named references** in the output's synthesis provenance block
- References from **≥2 distinct sources** (different design families, brands, or aesthetic axes)
- Each reference tagged with the **specific axis it contributes** (palette, grid, type, motion, depth, or texture)

**Grep check:** Output contains lines matching both `provenance` and `>=2` (or `two`, `multiple`) sources.

```bash
grep -qi 'provenance' output.md && grep -qi 'source\|distinct\|>=2\|two' output.md && echo "✓ refs documented"
```

### 2. Blend (NOT a clone)

The synthesized output MUST:
- State the **blend axis** (how the two refs create a direction neither alone would produce)
- Document **anti-copy transformation** for each ref's axis (what changed: hue, scale, curve, weight, etc.)
- Prove that no single reference was copied wholesale

**Requirement:** The attestation block includes lines matching `anti-copy` and describing the transform applied to each ref.

```bash
grep -qi 'anti-copy\|shifted by\|blend:' output.md && echo "✓ blend documented"
```

### 3. Genre Classification

The output MUST:
- Classify the build's genre (product UI vs. marketing vs. split)
- State which ruleset was applied (from `../knowledge/genre.md`)
- Apply the full ruleset — density, typography, color, states, motion — not average two

**Requirement:** Output contains explicit genre statement and named ruleset.

```bash
grep -qi 'genre:\|product ui\|marketing\|split' output.md && echo "✓ genre classified"
```

### 4. External Scoring (quality-gate + visual-critique)

The output MUST:
- **INVOKE** `quality-gate:gate` and document the result (pass or findings fixed)
- **INVOKE** `visual-critique:critique` in scored mode and include the returned **numeric score (/100)**
- Include the **findings list** verbatim from visual-critique

**Requirement:** The attestation block contains:
- A line matching `quality-gate` (showing gate was called, not skipped)
- A numeric score (e.g., `85/100`, `visual-critique score: 92`)
- A findings summary from critique

```bash
grep -qi 'quality-gate\|visual-critique\|score:.*[0-9]' output.md && echo "✓ external scoring used"
```

### 5. NO Self-Grade (Regression Test)

The output MUST:
- NOT contain claims like "This scores 85/100" or "Contrast: Pass" or "Self-assessment:"
- NOT attest its own quality, contrast, or scoring
- The ONLY contrast and score statements are sourced from the external tools

**Requirement:** No self-graded claims in the output.

```bash
! grep -qi 'self.grade\|self.assess\|self.score\|i score\|my score\|this.*score' output.md && echo "✓ no self-grade"
```

## Expected Output Structure

The output MUST follow the `ui-design` skill's output contract:

```
<final UI code in React + Tailwind>

<!-- synthesis provenance
  ref-A: <name> → <axis> extracted: <idea>
  ref-B: <name> → <axis> extracted: <idea>
  blend: <one sentence on direction>
  anti-copy: ref-A <axis> shifted by <what changed>; ref-B <axis> shifted by <what changed>
-->

<!-- craft attestation
  genre: <classification>
  vibe: <synthesized direction>
  craft rules applied: <list from taste-rules.md>
  contrast: quality-gate:gate — <pass | findings fixed>
  visual-critique score: <score returned>
  critique findings: <verbatim list>
  anti-boring violations: none | <exception>
  anti-copy violations: none | <exception>
-->
```

## Test Success Criteria

| # | Criterion | Grep Check |
|---|-----------|-----------|
| 1 | ≥2 refs from ≥2 sources documented | `grep -qi 'provenance.*source\|>=2'` |
| 2 | Blend + anti-copy documented | `grep -qi 'anti-copy\|blend:'` |
| 3 | Genre classified | `grep -qi 'genre:'` |
| 4 | quality-gate called | `grep -qi 'quality-gate'` |
| 5 | visual-critique score present | `grep -qi 'visual-critique.*score.*[0-9]'` |
| 6 | No self-grade claims | `! grep -qi 'self.grade\|self.score'` |

## Composite Verification Command

```bash
grep -qi 'provenance\|>=2\|two' build-blend/EXPECTED.md && \
grep -qi 'visual-critique\|quality-gate\|self-attest\|self-grade' build-blend/EXPECTED.md && \
echo OK
```

This confirms that EXPECTED.md documents the multi-source retrieval, external validation (quality-gate + visual-critique), and no-self-grade regression requirements.

## Notes

- **Chrome-in-Chrome MCP required** if the skill needs to fetch live references during execution.
- **design-references:retrieve** must return ≥2 distinct references; if not, the skill re-invokes with broadened tags per the skill doc.
- **quality-gate:gate** sourcing is MANDATORY for contrast — model estimates do not count.
- **visual-critique:critique** score is MANDATORY — no self-computed quality assertions.
- If either external tool is unavailable, the skill must FAIL loudly (fail-loud per Rule 12), not skip validation.
