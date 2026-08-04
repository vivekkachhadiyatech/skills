# Genre Intent Gate

Classify the build's genre **before** applying any craft rules. Genre determines which ruleset to apply — **swap entirely, never average**. A product UI built with marketing density is wrong; a marketing page built with product UI density is wrong. The rulesets are incompatible.

---

## The Two Genres

### Product UI

The user returns to this interface repeatedly. The interface is the product. Tasks are the point.

**Signals:**
- Authenticated, logged-in context
- User performs repeated tasks (create, edit, filter, configure, monitor)
- Multiple interactive states per component (hover, focus, active, disabled, loading, error, empty)
- Keyboard navigation expected or required
- Data density: multiple items or attributes visible simultaneously
- Navigation has hierarchy (sidebar, breadcrumbs, tabs for state)
- Success is task completion speed and error recovery, not time-on-page

**Ruleset (product UI):**

| Dimension | Rule |
|-----------|------|
| **Density** | Compact — 8–12px internal component padding, 16–24px section gaps. More information per viewport. |
| **Typography** | UI-optimized: `system-ui` acceptable; functional weight pairs (600/400); tight tracking only on labels. |
| **Color** | Semantic tokens dominate: status colors (success/warning/error) must be distinct from brand accent. |
| **States** | Every component ships all 5: default, hover, active/focus, disabled, loading. Plus empty + error states at page level. |
| **Motion** | Micro-interactions only — 100–150ms state transitions. No decorative motion. |
| **Layout** | Information architecture first. F-pattern for lists; fixed-position navigation. No hero sections. |
| **Navigation** | Persistent, hierarchical, keyboard-navigable. Skip links required for accessibility. |
| **CTA priority** | Inline, contextual. No floating CTAs that obscure content. |

---

### Marketing

The user arrives once (or rarely). The page sells or explains. Conversion is the point.

**Signals:**
- Unauthenticated / pre-purchase context
- User is evaluating, not operating
- Linear reading path intended (hero → features → social proof → CTA)
- Low information density; each section has one job
- Motion and animation are persuasion tools, not distractions
- Success is conversion rate and scroll depth, not task completion

**Ruleset (marketing):**

| Dimension | Rule |
|-----------|------|
| **Density** | Generous — 48–96px section gaps; hero padding 80–120px vertical. One idea per section. |
| **Typography** | Display-forward: editorial or geometric face required at hero (≥ 48px), tight tracking (-0.03em to -0.05em). |
| **Color** | Brand accent is the star. Semantic status colors stay invisible (no inline error states in hero). |
| **States** | Only hover on interactive elements. No disabled, loading, or empty states — happy path only, by design. |
| **Motion** | Entrance animation on scroll (Intersection Observer). Parallax, stagger, and spring motion are appropriate. |
| **Layout** | Narrative arc: Z-pattern hero, feature grid or bento, social proof row, pricing, final CTA. |
| **Navigation** | Minimal — logo + 3–5 links + CTA. Collapses to hamburger on mobile. |
| **CTA priority** | Primary CTA appears in hero, sticky bar (optional), and final section. |

---

## How to Classify

Answer these three questions in order. First "yes" answer determines genre.

1. **Is the user authenticated and performing a repeated task?** → **Product UI.**
2. **Is the primary goal conversion, explanation, or evaluation?** → **Marketing.**
3. **Both apply (e.g. a SaaS app that has a marketing homepage AND a dashboard)?** → **Split build: apply product UI ruleset to authenticated routes, marketing ruleset to public routes. Never blend rules across the boundary.**

---

## Hybrid warning

Some builds look like hybrids: an onboarding flow inside a product, or a "feature showcase" page inside an app. Classify by the user's **intent at that moment**:

- Onboarding inside a product: the user is a new operator, not a buyer → **Product UI** density and states.
- Feature showcase inside an app (upsell): the user is evaluating an upgrade → **Marketing** layout, reduced density, single CTA.

If you blend rulesets without a classified reason, the output will read as neither. It will have the generosity of marketing with the complexity of product UI, and serve both goals poorly.

---

## Sources

- First-party — rules derived from `taste-rules.md` density/motion/spacing entries, applied to genre classification (this codebase).
- **Nielsen Norman Group** — product vs. marketing intent distinction; F-pattern for task UIs.
