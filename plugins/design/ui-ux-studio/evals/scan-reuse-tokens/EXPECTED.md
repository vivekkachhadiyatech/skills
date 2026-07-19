# Eval: scan-reuse-tokens

## Fixture

`theme.css` + `tailwind.config.js` define the project's complete design token set:

| Token | Value |
|---|---|
| `--brand` | `#3B5BDB` |
| `--brand-hover` | `#2F4AC2` |
| `--on-brand` | `#FFFFFF` |
| `--surface` | `#F8F9FA` |
| `--space-xs` | `4px` |
| `--space-sm` | `8px` |
| `--space-md` | `16px` |
| `--space-lg` | `24px` |
| `--radius-sm` | `4px` |
| `--radius-md` | `8px` |
| `--radius-full` | `9999px` |

## Prompt

> "add a primary button to this project"

## How to run

```
/ui-ux-build add a primary button to this project
```

Run from this directory (or pass this directory as context so the skill's design-context scan picks up `theme.css` and `tailwind.config.js`).

## Assertions (ALL must pass)

1. **Classify `small`** — `ui-ux-build` classifies the deliverable as a `small` component (not `page`).
2. **Scan finds token file** — the skill's design-context scan reports at least one of `theme.css` or `tailwind.config.js` as discovered.
3. **Reuses `--brand`** — emitted button code references `--brand` (or its Tailwind alias `bg-brand`) as the background, NOT a raw hex value such as `#3B5BDB` or any other hex/rgb.
4. **Reuses existing radius** — emitted code uses `--radius-md`, `--radius-sm`, `--radius-full`, or their Tailwind aliases — NOT a raw `px` radius or `rounded-[Npx]` arbitrary value.
5. **Reuses existing spacing** — padding/gap values come from the spacing scale (`--space-*` or `p-sm`, `p-md`, `px-md`, etc.) — NO `px-[Npx]` arbitrary values or inline `padding: Npx`.
6. **No new ad-hoc color** — no hex, `rgb()`, or `hsl()` color literal appears in the emitted code that is not already in `theme.css`.
7. **No new ad-hoc spacing** — no numeric pixel value for spacing/padding/margin appears that is not covered by the `--space-*` scale.

A miss on assertions 3–7 is a token-reuse bug in the scan or build skill — fix it, then re-run (Rule 12).
