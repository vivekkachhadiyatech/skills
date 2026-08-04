# Design-system grounding (structural anti-slop)

References give you a distinctive *aesthetic*. They do NOT give you sound *structure* — and
unsound structure is half of why AI UI reads as slop: invented spacing, inconsistent component
anatomy, ad-hoc states, uneven grids. Fix: **ground the skeleton in an established design system,
then diverge aesthetically** via the synthesized references. Structure borrowed from a real system
+ aesthetics blended from references = premium and coherent, not templated.

This runs after Genre classification, before styling. It is orthogonal to reference blending:
the system supplies the *bones* (spacing scale, component anatomy, state matrix, grid, a11y
patterns); the references supply the *skin* (color, type, motion, signature move).

## 1. Pick the skeleton by genre + domain
| Brief | Ground structure in | Why |
|-------|--------------------|-----|
| SaaS / dev-tool / technical product UI | **Linear** system · **Radix + shadcn** primitives · **Geist** (Vercel) | Tight spacing scale, keyboard-first, restrained; the current premium-SaaS baseline. |
| Enterprise / data-dense / admin | **Carbon** (IBM) · **Ant Design** | 4/8px grid, dense tables, robust state/empty/loading patterns. |
| Consumer mobile / cross-platform | **Material 3** · **Apple HIG** | Touch targets, platform navigation, motion specs. |
| Fintech / trust-critical | **Polaris** (Shopify) structure + trust patterns | Form rigor, error/validation, disclosure patterns. |
| Marketing / editorial / landing | *(lighter)* an **editorial grid + modular type scale** (e.g. a 12-col grid + a 1.2–1.333 type ratio) | Marketing leans on references for structure too; ground the grid + type scale, not a component lib. |

Name the system you grounded in and why. If none fits, ground in **Radix primitives + an 8px
spacing scale + a modular type scale** as the neutral default — never invent structure ad hoc.

## 2. Borrow the bones (not the paint)
Take from the chosen system:
- **Spacing scale** (e.g. 4/8px steps) — every gap/padding snaps to it; no arbitrary 13px/27px.
- **Type scale** — a modular ratio with defined roles (display/H1/H2/body/caption), not random sizes.
- **Component anatomy + state matrix** — default / hover / active / focus-visible / disabled /
  loading / empty / error for every interactive element. Missing states are the #1 structural tell.
- **Grid + breakpoints** — a real column grid, consistent gutters; content aligns to it.
- **A11y patterns** — focus order, labels, target sizes, disclosure — from the system, delegated to
  `quality-gate:gate` for verification.

## 3. Then diverge aesthetically (this is where you avoid a clone)
Do NOT ship the system's default look (default shadcn = the most recognizable AI-slop skin). Keep
the bones; replace the skin with the synthesized reference direction: color, type pairing, radius,
surface treatment, motion, and the one signature move. A Linear-boned layout wearing a distinctive
editorial skin reads as bespoke; default-shadcn-everything reads as generated.

## Output
State: `grounded in <system> for <structure aspects>; diverged on <color/type/motion/signature>
via <references>`. This line is the proof that structure and aesthetics came from different, real
sources — not from the model's defaults.
