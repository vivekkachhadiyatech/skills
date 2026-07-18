# Motion & Animation

Practical rulebook distilled from emilkowalski/skills. Read alongside `taste-rules.md` (Motion & easing section) and `ux-rubric.md` (Motion & easing dimension). This doc is the motion KB — taste-rules and ux-rubric point here for depth.

---

## Section index

1. [Animation vocabulary](#animation-vocabulary)
2. [Easing & timing defaults](#easing--timing-defaults)
3. [Motion standards checklist](#motion-standards-checklist)
4. [Finding & auditing motion](#finding--auditing-motion)
5. [Over-animation guardrail](#over-animation-guardrail)
6. [Sources](#sources)

---

## Animation vocabulary

Precise terms from `animation-vocabulary`. Use these in reviews and plans — don't invent terms.

### Entrances & exits
- **Fade in / Fade out** — opacity change only.
- **Slide in** — translates from off-screen (direction matters: top/bottom/left/right).
- **Scale in** — grows from smaller to full size, typically paired with a fade.
- **Pop in** — scale-in with slight overshoot; bounces into place.
- **Reveal** — content uncovered via `clip-path` or mask animation.
- **Enter / Exit** — the animation an element plays when added to or removed from the DOM.

### Sequencing & timing
- **Stagger** — items animate one after another with a small delay; creates a cascade. 30–80ms between items; never block interaction while it plays.
- **Orchestration** — deliberate multi-animation timing so they read as one coordinated motion.
- **Keyframes** — explicit 0%/50%/100% points the browser fills between.
- **Duration** — how long one animation takes.
- **Delay** — time before the animation starts.
- **Fill mode** — whether an element holds its first/last frame before/after the animation (`forwards`).

### Movement & transforms
- **Translate** — move along X/Y; percentage values are relative to the element's own size (use over hardcoded px).
- **Scale** — grow or shrink; scales children too (font, icons) — useful for press feedback.
- **Rotate** — spin around a point.
- **Transform origin** — anchor point for scale or rotation. Critical for origin-aware animations.
- **Origin-aware animation** — element animates out of its trigger (popover grows from button, not from its own center).
- **3D tilt / Flip** — `rotateX`/`rotateY` + `transform-style: preserve-3d` for depth without JS.

### Transitions between states
- **Layout animation** — element's position or size changes animate to the new state instead of snapping.
- **Shared element transition** — element travels and transforms from one position to another (thumbnail → card).
- **Crossfade** — one element fades out as another fades in, same position.
- **Morph** — one shape smoothly becomes another (e.g., Dynamic Island).
- **Accordion / Collapse** — height expands/collapses smoothly. Use `transform: scaleY()` + `transform-origin: top`, not `height` animation.
- **Direction-aware transition** — content slides one way going forward, opposite going back.
- **Continuity transition** — keeps the user oriented by visually connecting before and after (same element scaled, not swapped).

### Scroll
- **Scroll reveal** — elements fade or slide into view on scroll entry.
- **Scroll-driven animation** — progress tied directly to scroll position (CSS `animation-timeline: scroll()`).
- **Parallax** — background and foreground at different speeds.
- **View transition** — browser morphs between two states or pages, connecting shared elements.

### Feedback & interaction
- **Press / Tap feedback** — `transform: scale(0.97)` on `:active`; makes pressable elements feel physical.
- **Hover effect** — visual change on cursor hover; gate with `@media (hover: hover) and (pointer: fine)` so touch doesn't fire false hovers.
- **Drag** — moving an element by grabbing it; maintain momentum on release.
- **Rubber-banding** — resistance and snap-back when dragging past a boundary.
- **Shake / Wiggle** — quick side-to-side jitter for error or rejected input.
- **Interruptible animation** — smoothly retargets mid-flight; CSS transitions do this, `@keyframes` restart from zero.

### Easing (vocabulary)
- **Ease-out** — starts fast, ends slow. Default for most UI and anything responding to the user.
- **Ease-in** — starts slow, ends fast. Avoid on UI; delays the moment the user is watching.
- **Ease-in-out** — slow → fast → slow. For elements already on screen moving A→B.
- **Linear** — constant speed. Reserve for spinners and marquees only.
- **Cubic-bezier** — custom curve for precise control.
- **Asymmetric easing** — accelerates and decelerates at different rates; feels more alive than symmetric.

### Springs
- **Spring** — physics-based (tension, mass, damping) rather than fixed duration.
- **Stiffness / Tension** — how strongly spring pulls to target. Higher = snappier.
- **Damping** — how quickly spring settles. Lower = more bounce.
- **Bounce** — spring overshoots and settles. Keep subtle (0.1–0.3); reserve for drag-to-dismiss and playful interactions.
- **Interruptible** — springs carry velocity when redirected; keyframes restart from zero.

### Performance terms
- **Compositing** — GPU moves/fades an element on its own layer without redoing layout/paint.
- **Layout thrashing** — animating `width`, `height`, `top`, `left` forces layout recalc every frame → jank.
- **Jank** — visible stutter from dropped frames.
- **`will-change`** — CSS hint to promote element to its own GPU layer ahead of animation.
- **WAAPI** — Web Animations API: JS control with CSS-level performance (hardware-accelerated, interruptible, no library).

### Principles
- **Purposeful animation** — motion serves orientation, feedback, state indication, or explanation. Not decoration.
- **Frequency of use** — the more often seen, the shorter and subtler the animation must be.
- **Spatial consistency** — elements keep their identity across states so users never lose track of where things went.
- **Perceived performance** — the right animation makes an interface feel faster even when it isn't.
- **Reduced motion** — respect `prefers-reduced-motion`; fewer and gentler, not zero.

---

## Easing & timing defaults

Concrete values from `review-animations/STANDARDS.md` and `emil-design-eng/SKILL.md`. Cite these in findings; don't approximate.

### Easing decision order

| Situation | Curve |
|-----------|-------|
| Entering / appearing | `ease-out` |
| Exiting / disappearing | `ease-out` (exits are fast; use shorter duration) |
| Moving / morphing on screen | `ease-in-out` |
| Hover / color change | `ease` (built-in) |
| Constant motion (marquee, progress) | `linear` |
| Default (uncertain) | `ease-out` |

**Hard rule: never `ease-in` on UI.** It starts slow, delaying the exact moment the user is watching. `ease-out` at 200ms *feels* faster than `ease-in` at 200ms.

### Custom curves (built-ins are too weak)

```css
--ease-out:     cubic-bezier(0.23, 1, 0.32, 1);     /* strong ease-out — general UI */
--ease-in-out:  cubic-bezier(0.77, 0, 0.175, 1);    /* strong ease-in-out — on-screen moves */
--ease-drawer:  cubic-bezier(0.32, 0.72, 0, 1);     /* iOS-like drawer / panel */
```

Reference: [easing.dev](https://easing.dev/) or [easings.co](https://easings.co/).

### Duration tiers

| Element | Duration |
|---------|----------|
| Button press / tap feedback | 100–160ms |
| Tooltips, small popovers | 125–200ms |
| Dropdowns, selects | 150–250ms |
| Modals, drawers | 200–500ms |
| Marketing / explanatory | Longer OK |

**Rule: UI animations stay under 300ms.** A 180ms dropdown feels more responsive than a 400ms one.

### Physicality defaults

- **Never `scale(0)`.** Start from `scale(0.93–0.97)` + `opacity: 0`. Nothing in the real world appears from nothing.
- **Button press:** `transform: scale(0.97)` on `:active`, `transition: transform 160ms ease-out`. Range 0.95–0.98; applies to any pressable element.
- **Origin-aware popovers** (Radix / Base UI):
  ```css
  .popover { transform-origin: var(--radix-popover-content-transform-origin); }
  .popover { transform-origin: var(--transform-origin); } /* Base UI */
  ```
- **Modals are exempt** — they appear centered; keep `transform-origin: center`.

### Springs

```js
// Apple-style (recommended — easier to reason about)
{ type: "spring", duration: 0.5, bounce: 0.2 }

// Traditional physics (more control)
{ type: "spring", mass: 1, stiffness: 100, damping: 10 }
```

Keep `bounce` in 0.1–0.3 for most UI. Reserve higher bounce for drag-to-dismiss and playful interactions.

### Stagger

```css
.item { opacity: 0; transform: translateY(8px); animation: fadeIn 300ms ease-out forwards; }
.item:nth-child(2) { animation-delay: 50ms; }
.item:nth-child(3) { animation-delay: 100ms; }
@keyframes fadeIn { to { opacity: 1; transform: translateY(0); } }
```

30–80ms between items. Longer delays feel slow. Stagger is decorative — never block interaction while it plays.

### Interruptibility

CSS transitions retarget mid-animation; `@keyframes` restart from zero. For anything triggered rapidly (toasts, toggles) use transitions.

```css
/* Interruptible — use for dynamic UI */
.toast { transition: transform 400ms ease; }

/* Not interruptible — avoid for dynamic, frequently-triggered UI */
@keyframes slideIn { from { transform: translateY(100%); } to { transform: translateY(0); } }
```

Use `@starting-style` for entry without JS:

```css
.toast {
  opacity: 1; transform: translateY(0);
  transition: opacity 400ms ease, transform 400ms ease;
  @starting-style { opacity: 0; transform: translateY(100%); }
}
```

---

## Motion standards checklist

Pass/fail rules from `review-animations/STANDARDS.md` and `review-animations/SKILL.md`. A review defaults to flagging; approval must be earned.

### Frequency gate (should it animate at all?)

| Frequency | Decision |
|-----------|----------|
| 100+ times/day (keyboard shortcuts, command palette) | **No animation. Ever.** |
| Tens of times/day (hover effects, list navigation) | Remove or drastically reduce |
| Occasional (modals, drawers, toasts) | Standard animation OK |
| Rare / first-time (onboarding, celebrations) | Delight budget applies |

**Never animate keyboard-initiated actions.** Raycast has no open/close animation — correct for something used hundreds of times a day.

### Ten non-negotiable standards

| # | Standard | Pass condition |
|---|----------|----------------|
| 1 | **Justified motion** | Serves a named purpose: spatial consistency, feedback, state indication, preventing jarring change, or explanation. "It looks cool" on a frequent element fails. |
| 2 | **Frequency-appropriate** | High-frequency actions have no or minimal animation (see frequency gate above). |
| 3 | **Responsive easing** | `ease-out` or strong custom curves on entrances. `ease-in` on UI is a **block**. |
| 4 | **Sub-300ms UI** | Most UI animations stay under 300ms. |
| 5 | **Physicality** | No `scale(0)` entrances. Start from `scale(0.93–0.97) + opacity: 0`. Origin-aware popovers scale from trigger. |
| 6 | **Interruptibility** | Gesture-driven / rapidly-triggered motion uses CSS transitions, not keyframes. Springs carry velocity when redirected. |
| 7 | **GPU-only properties** | Animate `transform` and `opacity` only. `padding`, `margin`, `height`, `width`, `top`, `left` = layout thrash = **block**. |
| 8 | **Accessibility** | `prefers-reduced-motion` honored (remove position changes; keep opacity/color). Hover effects gated with `@media (hover: hover) and (pointer: fine)`. |
| 9 | **Asymmetric timing** | Deliberate/press actions slow down; system responses snap. Exits faster than entrances. |
| 10 | **Cohesion** | Motion matches component personality and product context. Playful UI → slightly bouncier. Professional dashboard → crisp and fast. Shared token curves across the system. |

### Escalation triggers (auto-block)

- `transition: all` — animates layout properties, defeats GPU optimization.
- `scale(0)` as a solo entrance — physically impossible, feels artificial.
- `ease-in` on any UI element entrance.
- Animation on keyboard shortcuts or command-palette actions.
- Animating `height`, `width`, `margin`, `padding`, `top`, or `left` on anything.
- Framer Motion shorthands (`x`, `y`, `scale` motion values) on performance-critical paths — they run on the main thread via rAF, not GPU.

### Performance rules

- Only `transform` and `opacity` → compositor thread → no layout or paint.
- Do NOT drive child transforms via a CSS variable on the parent (recalcs all children):
  ```js
  element.style.setProperty('--swipe-amount', `${d}px`); // bad
  element.style.transform = `translateY(${d}px)`;        // good
  ```
- Framer Motion full transform string is GPU-accelerated; shorthands are not:
  ```jsx
  <motion.div animate={{ x: 100 }} />                           // drops frames under load
  <motion.div animate={{ transform: "translateX(100px)" }} />   // GPU-accelerated
  ```
- CSS animations beat JS under load — they run off the main thread.
- WAAPI = JS control + CSS performance (hardware-accelerated, interruptible, no library).

### Accessibility pattern (required)

```css
@media (prefers-reduced-motion: reduce) {
  .element { animation: fade 0.2s ease; } /* keep opacity/color, remove transform-based motion */
}

@media (hover: hover) and (pointer: fine) {
  .element:hover { transform: scale(1.05); } /* gate hover — touch fires false hovers on tap */
}
```

```jsx
const reduce = useReducedMotion();
const closedX = reduce ? 0 : '-100%';
```

Reduced motion = fewer and gentler animations, not zero. Keep transitions that aid comprehension; remove movement/position changes.

---

## Finding & auditing motion

From `find-animation-opportunities/SKILL.md`, `improve-animations/SKILL.md`, `improve-animations/AUDIT.md`, and `improve-animations/PLAN-TEMPLATE.md`.

### Should I add motion? (gate questions)

Run each candidate through these four gates before proposing it:

1. **Frequency** — does this action happen 100+ times/day? If yes: no animation. Tens/day? Drastically reduce.
2. **Purpose** — does it serve feedback, spatial consistency, state indication, preventing jarring change, or explanation? "Looks cool" is not a purpose.
3. **Speed** — will it fit the standard budget for this element type (see duration tiers)?
4. **Function** — is this dense, functional UI where decorative motion hinders rather than helps?

If any gate fails, reject the candidate and document why.

### Hunt targets (where to look for missing motion)

- **Press feedback gaps** — pressable elements with no `:active` scale response.
- **Instant state swaps** — content that snaps to a new state with no transition (e.g., tab content replacing immediately).
- **Missing spatial story** — elements that appear/disappear with no entrance/exit, leaving the user disoriented.
- **Group entrances** — lists or grids that all appear simultaneously with no stagger.
- **Gesture snaps** — drag interactions that teleport to the end state instead of animating with momentum.
- **High-emotion / rare moments** — onboarding completion, first save, empty-to-populated — the only place delight budget applies.

### Audit categories (eight-point sweep)

From `improve-animations/AUDIT.md`. For each category, record findings with exact values (file path, property, current value, target value):

| Category | What to check |
|----------|---------------|
| **Purpose & frequency** | Every animation has a named reason; high-frequency actions are not animated |
| **Easing & duration** | Correct curve family per situation; all UI under 300ms; no `ease-in` on entrances |
| **Physicality & origin** | No `scale(0)` solos; origin-aware popovers; button press feedback present |
| **Interruptibility** | Rapidly-triggered elements use transitions not keyframes; springs for gesture-driven |
| **Performance** | Only `transform`/`opacity` animated; no `transition: all`; no FM shorthands on hot paths |
| **Accessibility** | `prefers-reduced-motion` implemented; hover gated with `hover: hover` |
| **Cohesion & tokens** | Shared curve/duration tokens; motion matches product personality |
| **Missed opportunities** | Jarring state changes, spatially-disconnected elements, unpolished high-emotion moments |

### Severity levels for audit findings

| Severity | Definition | Examples |
|----------|------------|---------|
| **HIGH** | Feel-breaking | Wrong easing on UI entrance, animation on keyboard/high-frequency actions, dropped frames from layout-property animation, missing `prefers-reduced-motion` |
| **MEDIUM** | Noticeably off but recoverable | Missing press feedback, instant state swap that disorients, stagger delay too long |
| **LOW** | Polish refinements | Duration slightly too long, spring bounce too high for the product tone, missing stagger on a list entrance |

### Writing animation plans (`improve-animations/PLAN-TEMPLATE.md` format)

Plans must be self-contained — the executor may have zero context from the audit:

- **Problem statement** — what is wrong and why it matters.
- **Target state** — exact before/after (property, value, file path).
- **Repo conventions** — existing token names, curve variables, library in use.
- **Step-by-step edits** — never "use a nicer easing"; always `cubic-bezier(0.23, 1, 0.32, 1)`.
- **Boundaries** — what NOT to touch.
- **Verification** — feel checks in DevTools at 10% speed, `prefers-reduced-motion` test, typecheck/lint/build.

One plan per finding. Maintain a `plans/README.md` tracking severity and execution order.

---

## Over-animation guardrail

What not to animate, ranked by how often it appears in the wild.

| Anti-pattern | Why it fails |
|--------------|-------------|
| Animating on every keyboard shortcut | Repeats 100+ times/day; makes the interface feel slow and disconnected |
| `transition: all` | Captures layout properties; causes layout thrash and jank |
| `scale(0)` solo entrance | Nothing in the real world appears from nothing; feels artificial |
| Animating `height` or `width` directly | Forces layout recalc every frame; use `transform: scaleY()` instead |
| `ease-in` on any entrance | Delays the moment the user is watching; feels sluggish |
| Stagger delay > 80ms | Individual delays add up; the last item arrives noticeably late |
| Spring `bounce` > 0.3 in professional UI | Feels playful/childish in a dashboard or form context |
| Hover animations on touch UI (ungated) | `@media (hover: hover)` guard missing; touch taps fire false hovers |
| Missing `prefers-reduced-motion` block | Accessibility blocker; can trigger vestibular disorders |
| Framer Motion `x`/`y`/`scale` shorthands on hot paths | Main-thread rAF, not GPU; drops frames under load |
| Decorative ambient motion on frequently-seen elements | Fatiguing; frequency of use demands shorter and subtler |
| Animation that blocks interaction | Stagger, page transitions, etc. must not delay interactivity |

**The lean default:** if in doubt, don't animate. Add motion only when you can name the function it serves.

---

## Sources

All content distilled from **emilkowalski/skills** (MIT license). Files ingested:

- `skills/animation-vocabulary/SKILL.md` — full glossary of motion terms (vocabulary section)
- `skills/emil-design-eng/SKILL.md` — design engineering philosophy and philosophy pointer to animations.dev
- `skills/review-animations/SKILL.md` — ten non-negotiable standards, escalation triggers, review output format
- `skills/review-animations/STANDARDS.md` — concrete easing curves, duration tiers, physicality rules, interruptibility patterns, performance rules, accessibility patterns, stagger values, debugging approach, cohesion principle
- `skills/find-animation-opportunities/SKILL.md` — frequency/purpose/speed/function gate questions, hunt targets, rejected-candidates output format
- `skills/improve-animations/SKILL.md` — four-phase audit workflow, severity levels, invocation variants
- `skills/improve-animations/AUDIT.md` — eight audit categories with specific checks per category
- `skills/improve-animations/PLAN-TEMPLATE.md` — self-contained plan format, feel-check verification protocol

Repository: [github.com/emilkowalski/skills](https://github.com/emilkowalski/skills)
