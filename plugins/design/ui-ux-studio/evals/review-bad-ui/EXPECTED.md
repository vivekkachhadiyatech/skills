# Expected findings — review-bad-ui

The `ui-ux-review` skill MUST flag all of the following when run against `index.html`.
Each entry shows: dimension · minimum severity · what to assert.

- **Color & contrast** · blocker — body text (`color: #c8c8c8` on `background: #ffffff`) has a contrast ratio of ~2:1, far below the 4.5:1 WCAG AA threshold for normal text.
- **Visual hierarchy** · major — heading and body copy share the same `font-size: 16px` and `font-weight: normal`; no size or weight differentiation exists anywhere on the page.
- **Accessibility** · major — the email `<input>` has no associated `<label>` (neither `for`/`id` pairing nor `aria-label`), making it inaccessible to screen readers.
- **Accessibility** · major — neither the `<input>` nor the `.btn` has a visible `:focus` style; keyboard users receive no focus indicator.
- **Mobile / Accessibility** · major — the `.btn` button is `height: 30px`, below the 44 × 44 px minimum tap target size required for touch interfaces.
- **Spacing & rhythm** · minor — margins are arbitrary and inconsistent (`32px`, `7px`, `22px`, `11px`, `19px`, `43px`) with no underlying rhythm or grid.
