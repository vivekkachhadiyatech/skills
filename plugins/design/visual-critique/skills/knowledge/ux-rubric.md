# UX Review Rubric

Evaluation dimensions for the `visual-critique` skill. Each dimension supplies: what to check, a pass heuristic, severity guidance, and concrete fix examples.

## Dimension index

1. [Visual hierarchy](#visual-hierarchy)
2. [Spacing & rhythm](#spacing--rhythm)
3. [Typography](#typography)
4. [Color & contrast](#color--contrast)
5. [Layout & responsive](#layout--responsive)
6. [Motion & easing](#motion--easing)
7. [Consistency](#consistency)
8. [Content & copy](#content--copy)
9. [UX heuristics](#ux-heuristics)
10. [Accessibility](#accessibility)
11. [Mobile addendum](#mobile-addendum)
12. [Severity scale](#severity-scale)
13. [Sources](#sources)

---

## Visual hierarchy

**What to check.**
- Can a first-time user identify the primary action within 1 second?
- Are size, weight, and color meaningfully differentiated across heading / body / supporting levels?
- Is attention pulled toward the primary CTA, not scattered across equal-weight elements?

**Pass heuristic.** The single most important action on any view is visually dominant — larger or heavier or more saturated than all siblings. Secondary and tertiary elements are clearly subordinate. A 5-second test with a new observer identifies the right primary action.

**Severity guidance.**
- Blocker: no clear primary action; user must read every element to understand what to do.
- Major: primary action is identifiable but competes with 2+ equally prominent elements.
- Minor: hierarchy exists but a secondary item reads at the same level as the primary.
- Nit: heading weight or size could be more differentiated for faster scanning.

**Fix examples.**
- Increase primary button font-weight to 600, secondary to 400.
- Reduce the visual weight of "Cancel" by switching it from a filled button to a text link.
- Drop body copy to 14px / neutral-500 so the 18px / neutral-900 headline anchors the view.

---

## Spacing & rhythm

**What to check.**
- Does spacing follow a consistent 4px or 8px base grid?
- Are there arbitrary values (13px gap, 22px margin) that break the rhythm?
- Are related elements grouped tighter than unrelated ones (proximity)?
- Is content aligned to an implicit or explicit column grid?

**Pass heuristic.** Every spacing value is a multiple of 4px (4, 8, 12, 16, 24, 32, 48, 64…). Margins between sections are 2× or more the margins within a section. No element bleeds into another's breathing room.

**Severity guidance.**
- Blocker: dense packing with no clear grouping makes content unreadable.
- Major: card/form fields use 3–4 different arbitrary spacing values with no pattern.
- Minor: internal padding is consistent but section gaps break the scale.
- Nit: one-off 10px margin where 8px is the scale unit.

**Fix examples.**
- Replace `gap: 13px` with `gap: 12px` (3 × 4px).
- Use `margin-bottom: 24px` between form groups and `margin-bottom: 8px` between label and input.
- Align card padding to `16px` across all card variants instead of 14/16/18 mix.

---

## Typography

**What to check.**
- Does the type scale use a consistent ratio (≈1.25 "Major Third" or 1.333 "Perfect Fourth")?
- Is body line-height between 1.4 and 1.6?
- Is line length (measure) between 45 and 75 characters per line for body copy?
- Are there ≤2 font families in use?
- Is font-size ≥16px for body on mobile to prevent auto-zoom on iOS?

**Pass heuristic.** Body text at 1.5 line-height, 55–65ch line length, a single editorial face for headings and a single readable face for body. Every heading step is visually distinct (not merely 1–2px bigger).

**Severity guidance.**
- Blocker: body text below 14px or line-height below 1.2 — unreadable.
- Major: lines exceed 90ch (eye fatigue) or drop below 30ch (choppy).
- Minor: 3 font families imported; body line-height is 1.3.
- Nit: type scale skips a ratio step, making two heading levels look the same size.

**Fix examples.**
- Add `line-height: 1.5` to the global body rule.
- Cap prose containers: `max-width: 65ch`.
- Remove the decorative "display" font used only once — fall back to the heading font.
- Set `font-size: 16px` as the mobile body base to prevent iOS zoom on input focus.

---

## Color & contrast

**What to check.**
- Body text (< 18px regular / < 14px bold) meets WCAG 2.2 AA: **≥ 4.5:1** contrast against its background.
- Large text (≥ 18px regular or ≥ 14px bold) and UI components (button borders, input outlines, focus rings): **≥ 3:1**.
- State differences (error, warning, success, info) are distinguishable without relying on color alone — use an icon, label, or pattern in addition.
- Disabled states are intentionally muted; they do not need to meet contrast thresholds but must not read as "active."

**Pass heuristic.** Run the palette through a contrast checker. Every text/background pair passes the ratio for its size tier. Each semantic state uses both color and a secondary signal (icon or label).

**Severity guidance.**
- Blocker: body text contrast below 3:1 — fails WCAG AA for any text size.
- Major: large text or UI components between 2:1 and 3:1.
- Minor: error state communicates only through red color with no icon or label.
- Nit: decorative element (border, divider) reads below 3:1 — acceptable but worth noting.

**Fix examples.**
- Darken `--color-text-muted` from `#9CA3AF` (3.2:1 on white) to `#6B7280` (4.6:1).
- Add a ⚠ icon next to the error message color.
- Increase button border from 1px `#D1D5DB` to `#9CA3AF` to reach 3:1 on white.

---

## Layout & responsive

**What to check.**
- Are defined breakpoints used consistently (no one-off media queries at ad-hoc widths)?
- Does content reflow correctly at 320px minimum viewport width?
- Is there horizontal overflow on any viewport width?
- Do touch and pointer interaction targets adapt (pointer: fine → smaller; pointer: coarse → larger)?
- Is the content order logical in both DOM and visual reading order?

**Pass heuristic.** No horizontal scrollbar on any supported viewport. Content is readable and usable from 320px to 1440px+. Key actions are reachable on both mouse and touch without zooming.

**Severity guidance.**
- Blocker: horizontal overflow at a common viewport (375px, 768px, 1280px) forces unwanted scrolling.
- Major: breakpoint exists in code but navigation or a key content section breaks before it triggers.
- Minor: fixed-px widths on a component prevent it from fitting a narrow viewport.
- Nit: inconsistent breakpoint value used in one component (e.g., `@media (max-width: 767px)` vs. the project standard `768px`).

**Fix examples.**
- Replace `width: 480px` on the modal with `width: min(480px, 100vw - 32px)`.
- Add `overflow-x: hidden` to the root only after confirming no scrollable child needs it.
- Use `@media (pointer: coarse)` to enlarge touch targets in the date picker.

---

## Motion & easing

**What to check.**
- Are transitions in the **150–300ms** range for most UI feedback (shorter for micro-interactions like button press, longer only for complex reveals)?
- Is **linear easing avoided** for UI motion? (Linear feels mechanical; use `ease-out` for things entering, `ease-in` for things leaving, `ease-in-out` for positional shifts.)
- Are layout properties (`width`, `height`, `margin`, `top/left`) avoided in transitions? Animate `transform` and `opacity` instead — they stay on the compositor thread.
- Is `prefers-reduced-motion` respected? All non-essential animation should be disabled or reduced.

**Pass heuristic.** Every transition uses a named ease curve (not `linear`). No transition exceeds 400ms for a routine action. A `@media (prefers-reduced-motion: reduce)` block disables or shortens all decorative motion. No layout thrash in animation paths.

**Severity guidance.**
- Blocker: `prefers-reduced-motion` is not respected — can trigger vestibular disorders.
- Major: transitions animate `height` or `width` on a large element — causes jank.
- Minor: `linear` easing on a slide-in feels robotic.
- Nit: 500ms fade on a tooltip is sluggish; 150ms is sufficient.

**Fix examples.**
- Replace `transition: height 0.3s linear` with `transform: scaleY()` + `transform-origin: top` + `ease-out`.
- Add `@media (prefers-reduced-motion: reduce) { * { transition-duration: 0.01ms !important; } }`.
- Change tooltip fade from `500ms linear` to `150ms ease-out`.

---

## Consistency

**What to check.**
- Do repeated components (buttons, cards, inputs, badges) look and behave identically across the UI?
- Are spacing, color, and typography drawn from a shared token set rather than one-off values?
- Are interaction patterns consistent — same gesture/click for same outcome everywhere?
- Does a component in one flow look like the same component in another flow?

**Pass heuristic.** Any component of the same type (e.g., all primary buttons) shares identical dimensions, padding, color, font, and border-radius. No two components that serve the same role differ visually. Every value in the codebase traces back to a token or design system variable.

**Severity guidance.**
- Blocker: two identical components exhibit contradictory behavior (one closes a dialog, the same-looking element navigates away).
- Major: primary button appears in 3 visual variants with no semantic differentiation.
- Minor: card padding is 16px in the list view but 20px in the detail view with no intentional difference.
- Nit: one icon is filled, its siblings in the same icon set are outlined.

**Fix examples.**
- Extract `--spacing-card-padding: 16px` and apply it uniformly to all card variants.
- Align all primary buttons to `ButtonPrimary` component; retire the one-off styled `<button>` in the checkout flow.
- Audit icon usage and align all icons in the sidebar to the same weight and style.

---

## Content & copy

**What to check.**
- Are button and CTA labels action verbs ("Save changes", "Delete account") rather than nouns ("OK", "Submit")?
- Are error messages actionable — do they say what went wrong and what to do?
- Is there any placeholder/lorem ipsum text in production?
- Is copy in sentence case throughout (except proper nouns and brand names)?
- Are empty states explained with a brief label or prompt — not just a blank area?

**Pass heuristic.** Every button label is a verb phrase. Every error message contains a cause and a next step. No all-caps body copy. Empty states have a heading + one-line description (and optionally an action).

**Severity guidance.**
- Blocker: lorem ipsum in a production view.
- Major: error message says "An error occurred" with no context or recovery path.
- Minor: three buttons labeled "Submit" instead of their specific action ("Send message", "Place order", "Upload file").
- Nit: heading uses Title Case where sentence case is the product standard.

**Fix examples.**
- Change "Submit" → "Create account".
- Change "Error 422" → "Email already in use — try signing in instead."
- Change "OK" / "Cancel" in a destructive-action dialog → "Delete forever" / "Keep it".
- Add an empty state: "No results — try a different keyword or clear the filters."

---

## UX heuristics

Nielsen's 10 heuristics applied as a fast sweep. For each, note: present / partial / absent.

| # | Heuristic | What to check |
|---|-----------|---------------|
| 1 | **Visibility of system status** | Loading states, progress indicators, success/error feedback after every action. |
| 2 | **Match to real world** | Labels, icons, and metaphors match the user's domain vocabulary — not internal system terms. |
| 3 | **User control & freedom** | Undo, back, cancel, or dismiss is always available. Destructive actions are reversible or require confirmation. |
| 4 | **Consistency & standards** | Platform conventions followed (e.g., ⌘Z for undo, swipe-to-dismiss on mobile). |
| 5 | **Error prevention** | Constraints prevent errors before they happen (e.g., disable submit until required fields are filled; date picker prevents invalid dates). |
| 6 | **Recognition over recall** | Options and recent actions are visible; users don't need to memorize state from a prior screen. |
| 7 | **Flexibility & efficiency** | Power-user shortcuts exist (keyboard nav, command palette, bulk actions) without cluttering the novice path. |
| 8 | **Aesthetic & minimalist design** | No irrelevant information competes with the primary content. Every element earns its space. |
| 9 | **Error recovery** | Error messages identify the problem precisely and tell the user how to fix it. |
| 10 | **Help & documentation** | Contextual help is accessible where users are likely to need it; onboarding surfaces just in time. |

**Pass heuristic.** All 10 are at least partially addressed. No heuristic is absent for a core user flow.

**Severity guidance.**
- Blocker: H1 (no status feedback) or H3 (no escape from a modal/flow) absent in a primary flow.
- Major: H9 absent — errors are surfaced with no recovery path.
- Minor: H7 absent — no keyboard shortcut for a frequent action.
- Nit: H8 partially violated — a secondary widget is visible but not disruptive.

---

## Accessibility

**What to check.**
- **Focus visible:** every interactive element has a visible focus ring in keyboard navigation (`:focus-visible` style not suppressed globally).
- **Alt text:** all meaningful images have descriptive `alt`; decorative images have `alt=""`.
- **Form labels:** every `<input>`, `<select>`, and `<textarea>` has an associated `<label>` (or `aria-label` / `aria-labelledby`).
- **Semantic landmarks:** page uses `<header>`, `<nav>`, `<main>`, `<footer>` (or role equivalents) so screen readers can jump.
- **Keyboard navigation:** all interactions achievable by keyboard alone; no keyboard trap (except intentional modal focus lock).
- **Touch target size:** WCAG 2.2 SC 2.5.8 (AA) requires at least **24×24px** with adequate spacing; industry / mobile best practice is **44×44px**.
- **Color contrast:** see [Color & contrast](#color--contrast) above.

**Pass heuristic.** Keyboard-only user can complete every primary flow without a mouse. Screen reader (VoiceOver / NVDA) announces all form fields correctly. Tab order follows visual reading order. Touch targets are ≥44px on mobile.

**Severity guidance.**
- Blocker: keyboard trap with no escape; entire interactive element not reachable by keyboard.
- Blocker: form field with no label — screen reader announces only the field type.
- Major: focus ring suppressed site-wide (`outline: none` with no replacement).
- Major: image that conveys information has no `alt` text.
- Minor: landmark regions missing; screen reader users must navigate element by element.
- Nit: `<div role="button">` where a native `<button>` would do — works but fragile.

**Fix examples.**
- Replace `* { outline: none }` with `:focus-visible { outline: 2px solid var(--color-focus); outline-offset: 2px; }`.
- Add `<label for="email">Email address</label>` above the email input, or `aria-label="Email address"` on the input.
- Add `role="main"` / `<main>` wrapper to the content area.
- Increase icon button tap target: `padding: 10px` on a 24px icon produces a 44px hit area.

---

## Mobile addendum

Supplements [Accessibility](#accessibility) and [Layout & responsive](#layout--responsive) with mobile-specific checks.

**What to check.**
- **Touch target ≥ 44×44px:** Apple HIG minimum; Google Material minimum interactive area. Even if the visual element is smaller, the hit area must be ≥44px via padding or a larger invisible tap region.
- **Thumb reach:** primary and frequent actions in the lower two-thirds of the screen (thumb zone). Destructive actions out of easy reach.
- **Safe area / notch:** content does not sit behind the notch, home indicator bar, or status bar — use `env(safe-area-inset-*)` / `padding: env(safe-area-inset-top)` etc.
- **Platform HIG compliance:** iOS — uses system fonts (SF) or clearly branded alternatives; bottom navigation on iOS not at screen edge (conflicts with swipe-back). Android / Material — FAB, bottom nav, and snackbar placement follow Material 3 guidance.
- **Input zoom prevention:** body `font-size: 16px` on mobile prevents iOS from zooming on input focus.

**Pass heuristic.** Every tappable element registers reliably without precision. No content hidden behind notch or home indicator. Frequent actions reachable one-handed without stretching.

**Severity guidance.**
- Blocker: primary CTA is < 32px tall and cramped — real risk of mis-tap.
- Major: bottom navigation extends into home indicator zone without safe-area padding.
- Minor: thumb zone not considered — frequent "New" button is top-right, opposite the natural thumb anchor.
- Nit: platform font not used; no obvious brand reason.

**Fix examples.**
- Add `min-height: 44px; min-width: 44px` to all icon buttons.
- Add `padding-bottom: env(safe-area-inset-bottom)` to the tab bar container.
- Move the primary floating action to bottom-right (iOS: bottom-center to avoid back-swipe zone).

---

## Severity scale

| Severity | Definition | Example |
|----------|-----------|---------|
| **Blocker** | Ships broken for a class of users; must fix before release. Legal / WCAG compliance risk, or task completion impossible. | Keyboard-only user cannot reach the "Checkout" button. |
| **Major** | Significantly degrades experience or causes frequent user errors; fix before or immediately after release. | Error message gives no recovery path — users get stuck. |
| **Minor** | Noticeable friction; worth a backlog item. Does not block task completion. | Form label is missing on a non-required field; focus visible in most but not all states. |
| **Nit** | Polish item. Noticeable only on close inspection; schedule opportunistically. | One icon is a slightly different stroke weight than its siblings. |

---

## Sources

- **VoltAgent/awesome-design-md** (MIT) — curated design principles and heuristics reference.
- **emilkowalski/skills** (MIT) — motion and easing rules; practical animation guidance.
- **Nielsen Norman Group** — 10 Usability Heuristics for User Interface Design.
- **WCAG 2.2** — W3C Web Content Accessibility Guidelines, success criteria 1.4.3, 1.4.11, 2.5.8.
- **Apple Human Interface Guidelines** and **Google Material Design 3** — platform-specific touch target and safe-area guidance.

---

## Scorecard

Single source of truth for `visual-critique` scored mode. Each category scores 0–100; the total is the weighted mean (weights are equal at `1.0` each and are tunable), rounded to an integer /100.

**Pass threshold (ui-design adversarial gate): total ≥ 90 with no category < 70.**

Cross-references: Motion scoring rows use `motion-and-animation.md` `## Motion standards checklist`; Accessibility scoring rows use the [Accessibility](#accessibility) and [Color & contrast](#color--contrast) dimensions above.

| # | Category | Question scored | Band guide | Weight |
|---|----------|-----------------|------------|--------|
| 1 | **Visual Hierarchy** | Can a first-time user identify the primary action within 1 second, with clear size/weight/color differentiation across heading, body, and supporting levels? | 0–59 fail · 60–79 weak · 80–89 solid · 90–100 excellent | 1.0 |
| 2 | **UX Flow** | Can a user complete the primary task end-to-end without dead ends, missing affordances, or confusing state transitions? | 0–59 fail · 60–79 weak · 80–89 solid · 90–100 excellent | 1.0 |
| 3 | **CTA Clarity** | Are all call-to-action labels action verbs, visually dominant, and unambiguous in outcome — with no competing equal-weight elements? | 0–59 fail · 60–79 weak · 80–89 solid · 90–100 excellent | 1.0 |
| 4 | **Accessibility** | Does the UI meet WCAG 2.2 AA for contrast, keyboard navigation, focus visibility, labels, and touch targets? (See [Accessibility](#accessibility) + [Color & contrast](#color--contrast).) | 0–59 fail · 60–79 weak · 80–89 solid · 90–100 excellent | 1.0 |
| 5 | **Spacing** | Does all spacing follow a consistent 4px/8px base grid with intentional grouping via proximity and no arbitrary values? | 0–59 fail · 60–79 weak · 80–89 solid · 90–100 excellent | 1.0 |
| 6 | **Typography** | Do type scale, line-height (1.4–1.6), line length (45–75ch), and ≤2 font families combine for readable, well-differentiated text? | 0–59 fail · 60–79 weak · 80–89 solid · 90–100 excellent | 1.0 |
| 7 | **Component Consistency** | Do repeated components (buttons, cards, inputs, badges) share identical visual treatment and behavior drawn from a shared token set? | 0–59 fail · 60–79 weak · 80–89 solid · 90–100 excellent | 1.0 |
| 8 | **Motion** | Are transitions 150–300ms, non-linear eased, compositor-friendly (transform/opacity), and fully `prefers-reduced-motion` compliant? (See `motion-and-animation.md` `## Motion standards checklist`.) | 0–59 fail · 60–79 weak · 80–89 solid · 90–100 excellent | 1.0 |
| 9 | **Responsiveness** | Does the layout reflow correctly from 320px to 1440px+ with no horizontal overflow, consistent breakpoints, and adapted touch targets? | 0–59 fail · 60–79 weak · 80–89 solid · 90–100 excellent | 1.0 |
| 10 | **Trust** | Do error messages, empty states, loading indicators, and destructive-action confirmations give users confidence and clear recovery paths? | 0–59 fail · 60–79 weak · 80–89 solid · 90–100 excellent | 1.0 |
| 11 | **Conversion** | Are friction points minimized in the primary conversion flow — short forms, inline validation, progress feedback, and a single dominant CTA per step? | 0–59 fail · 60–79 weak · 80–89 solid · 90–100 excellent | 1.0 |
| 12 | **Performance** | Does the UI avoid layout-thrashing animations, unoptimized assets, and render-blocking patterns that degrade perceived speed? | 0–59 fail · 60–79 weak · 80–89 solid · 90–100 excellent | 1.0 |
| 13 | **Craft & Finish** | Does the UI have the premium finish layer — micro-typography (optimizeLegibility, font-feature-settings, `text-wrap: balance`/`pretty`, tracked caps, no widows), filmic texture (grain over flat dark surfaces, depth-from-light), motion choreography (staggered/split/mask reveals + momentum scroll, not a uniform fade-up), and detail density (all states, custom cursor/tactile hover, considered focus/selection)? Structurally-clean-but-flat caps here. Score from `ui-design/knowledge/premium-finish.md`; this is the "clean vs expensive" dimension. | 0–59 flat/templated · 60–79 clean but default finish · 80–89 crafted · 90–100 agency-grade | 1.0 |

**Scoring formula:** `total = round(mean(category_scores × weights))`. All weights default to `1.0`; adjust per project priority before running a review. **Craft & Finish (13) is model-judged** from `premium-finish.md`; for a premium/luxury/flagship brief it must be ≥80 to pass, and a build that is structurally clean yet trips the finish test (flat surface, uniform fade-up, no momentum, default type rendering) is capped here regardless of its other scores.
