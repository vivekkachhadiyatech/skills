---
name: ui-ux-build
description: "Use when building, creating, or redesigning UI — a page, component, screen, or full layout — and you want modern, non-templated output instead of a generic look. Grounds the design in a real brand aesthetic (Linear/Stripe/Vercel/Notion…) plus encoded craft rules (type scale, real shadows, motion, dark mode). Targets React+Tailwind, HTML/CSS, Vue/Svelte, or mobile (RN/Flutter/SwiftUI). Not for reviewing existing UI (use ui-ux-review)."
---

# UI/UX Build

Opinionated UI generation grounded in real brand aesthetics and encoded craft rules. Substance lives in `../knowledge/design-references.md` and `../knowledge/taste-rules.md` — do not answer from memory.

## 1. Pick a vibe → reference

Read `../knowledge/design-references.md` in full. Match the request to the closest brand vibe (Linear, Stripe, Vercel, Notion, etc.) based on tone, domain, and any explicit cues. If the user names a brand, use it directly. If ambiguous, pick the best fit and state it.

**State the chosen vibe** before writing any code: `Vibe: <Brand> — <one-line rationale>`.

If the doc instructs fetching live references on demand, do so.

## 2. Apply craft

Read `../knowledge/taste-rules.md` in full. Apply every applicable craft rule: type scale, spacing rhythm, real shadows (not flat), motion/transition defaults, dark-mode tokens, and any others defined there.

The anti-boring guardrail defined in taste-rules is **mandatory** — check it before emitting code. If a design choice would trigger it, revise until it passes.

## 3. Trend (optional)

When the user says "modern", "latest", or "2026" (or similar recency signals), `WebSearch` for `"latest <thing> UI 2026"` and fold current patterns into the output. Skip this step otherwise.

## 4. Emit code

Output in the stack the user names. Default to **React + Tailwind** for web when unspecified.

Requirements for every emit:
- Real **empty**, **loading**, and **error** states — not `// TODO` placeholders.
- Tokens/values consistent with the chosen vibe and craft rules.
- Dark mode if the stack supports it trivially (Tailwind `dark:` classes, CSS custom properties).
- **Contrast:** every text-bearing token — including accent colors used as numbers, eyebrows, active nav, and status labels — must pass WCAG AA (≥4.5:1 body / ≥3:1 large) on its surface in **every theme you emit**. Compute the ratios; do not assert them. Checking only the neutral text ramp and missing accents-as-text is the common failure.

## Output contract

Close every build response with the craft attestation block defined in `../knowledge/taste-rules.md` `## Output contract`:

```
<!-- craft attestation
  vibe: <chosen reference vibe, e.g. "editorial dark / Fraunces + Geist Mono">
  craft rules applied: typography scale, layered shadows, oklch accent + neutral ramp, 4/8px spacing, ease-out entrance motion, skeleton loading state
  contrast check: every text-bearing token >=4.5:1 body / >=3:1 large on its surface, in every theme
  guardrail check: none of the 12 anti-boring items present
-->
```

If a guardrail item was consciously chosen, add a `guardrail exception:` line as specified there. Do not omit the block — an absent attestation means the build output is incomplete.
