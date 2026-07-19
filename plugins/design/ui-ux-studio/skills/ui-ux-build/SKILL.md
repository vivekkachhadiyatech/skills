---
name: ui-ux-build
description: "Use when building, creating, or redesigning UI — a component or full page — and you want modern, non-templated output instead of a generic look. Adaptive pipeline: small components emit immediately after a design-context scan; pages run a planning-first 11-stage process (product understanding → UX strategy → IA → conversion planning → tokens → layout → components → compose → adversarial review → refine → deliver). Design-context-aware: reuses existing tokens/components from the project; adversarially scored by ui-ux-review before delivery. Not for reviewing existing UI (use ui-ux-review)."
---

# UI/UX Build

Adaptive, planning-first UI generation. Knowledge lives in `../knowledge/` — do not answer from memory.

---

## Zero-assumption gate

Before emitting anything (code, tokens, plan, or layout sketch), assess confidence in the request.

**If <100% confident of the request OR any required detail is missing:** use `AskUserQuestion` (batched — collect all open questions into one call, 3–5 fields max) with recommended defaults sourced from `../knowledge/product-and-ux-strategy.md`. Wait for the answer. Emit nothing until answered.

- No proceeding on assumptions.
- Applies equally to small component builds and full page builds.
- If `AskUserQuestion` is unavailable, ask all questions in plain text and block until the user responds.

Common missing details to gate on: target stack, existing design system (or none), page/component goal, primary user action, brand vibe (if not inferable).

---

## Stage 0 — classify + design-context scan

**Classify** the request as `small` (single component, widget, or isolated UI element) or `page` (full screen, view, or multi-section layout).

**Scan the project** for an existing design system before writing a single token:

- `tailwind.config.*` — custom theme extensions
- CSS `:root` / `@theme` custom properties
- `theme.{ts,js}` token files
- `components.json` (shadcn/ui config)
- Component directories (`components/`, `ui/`, `src/components/`)
- Any token files (`tokens.*`, `design-tokens.*`)

**If a design system is found:** reuse its tokens, color ramps, spacing scale, and existing components. NEVER emit ad-hoc or random tokens over an existing system — every value must trace to the found system or an explicit, justified extension.

**If greenfield (nothing found):** synthesize tokens from the request vibe using `../knowledge/taste-rules.md` craft rules and brand references. Prefer the offline full brand set at `../knowledge/design-references-full.md`; fall back to `../knowledge/design-references.md` (fetch-on-demand) only if a brand is absent there.

After the scan, state which path is taken and what was found (or "greenfield").

---

## Small path

1. **Scan** — Stage 0 design-context scan (above).
2. **Gate** — Zero-assumption gate: resolve any missing detail before continuing.
3. **Craft + emit** — Read `../knowledge/taste-rules.md` and brand references (`../knowledge/design-references.md` for the small path). Apply all applicable craft rules. Emit conforming code in the requested stack (default: React + Tailwind). Include real empty, loading, and error states — no `// TODO` placeholders.
4. **Self-check** — Verify contrast (every text-bearing token ≥4.5:1 body / ≥3:1 large on its surface, in every theme). Verify all states are present. Verify zero anti-boring guardrail items triggered.
5. **Attestation** — Close with the Output contract block (see `## Output contract`).

No planning stages. No adversarial loop.

---

## Page path

Run these 11 stages in order. Each stage is one focused step; reference the KB doc named.

1. **Product understanding (intake)** — establish goal, user, and success metric via the intake framework in `../knowledge/product-and-ux-strategy.md`.
2. **UX strategy** — define primary user action, trust signals, and persuasion layer per `../knowledge/product-and-ux-strategy.md`.
3. **IA (information architecture)** — map sections and content hierarchy; establish page spine per `../knowledge/product-and-ux-strategy.md`.
4. **Conversion + section-purpose map** — assign each section a conversion role and CTA intent per `../knowledge/product-and-ux-strategy.md`.
5. **Tokens + color psychology** — define semantic token set (color ramp, type scale, spacing) with color psychology rationale per `../knowledge/design-intelligence.md`. For brand vibe selection, prefer `../knowledge/design-references-full.md` (offline complete set); fall back to `../knowledge/design-references.md` only if the brand is absent there.
6. **Layout pattern** — select and justify the layout grid, density, and breakpoint strategy per `../knowledge/design-intelligence.md`.
7. **Component inventory** — enumerate components needed; reuse any found in Stage 0 scan; design new ones per `../knowledge/design-intelligence.md`.
8. **Compose + emit** — assemble and output the full page: real copy (no lorem ipsum), ALL states (empty/loading/error), responsive redesign per breakpoint (not shrink), a11y + contrast self-check computed (not asserted), motion applied per `../knowledge/motion-and-animation.md`.
9. **Adversarial review** — invoke `ui-ux-review` with `--score` on the emitted output; record the score and all findings.
10. **Refine** — fix every finding from stage 9, then re-score with `ui-ux-review --score`. Cap at 2 refine rounds; if score does not converge, report the delta and remaining issues honestly rather than iterating further.
11. **Deliver** — emit final UI + the page brief + IA/section-purpose map + scorecard (score before and after refinement) + attestation block. The page brief must cover at minimum: product category, target persona, primary goal, and tone/trust signal. See `../knowledge/product-and-ux-strategy.md` `## Product understanding` for the full field list.

---

## Scope guards

- Design-system output is a consistent component set for **this build only** — not a standalone component library. Do not refactor or restyle adjacent/unrelated code (Rule 3).
- Intake is batched: collect all open questions in one call (3–5 fields max). Never ask one question at a time.
- Adversarial refine loop is capped at ≤ 2 rounds (Stage 10). If score does not converge, report the delta honestly and stop.

---

## Output contract

Close every build response with the craft attestation block. For the page path, also deliver: the page brief, the IA/section-purpose map, and the scorecard (pre- and post-refine scores).

```
<!-- craft attestation
  vibe: <chosen reference vibe, e.g. "editorial dark / Fraunces + Geist Mono">
  craft rules applied: typography scale, layered shadows, oklch accent + neutral ramp, 4/8px spacing, ease-out entrance motion, skeleton loading state
  contrast check: every text-bearing token >=4.5:1 body / >=3:1 large on its surface, in every theme
  guardrail check: none of the 12 anti-boring items present
-->
```

If a guardrail item was consciously chosen (e.g., purple gradient because the brand spec requires it), note the exception explicitly:

```
  guardrail exception: #9 — gradient retained, brand spec mandates it
```

No attestation block = the build output is incomplete.
