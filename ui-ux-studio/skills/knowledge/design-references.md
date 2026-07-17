# Design References

Distilled vibe catalog for the `ui-ux-build` skill. Each brand entry supplies the palette, type, spacing, and signature move needed to ground generated UI in a real aesthetic — not generic output. Keep entries here; expand via `## Fetch on demand` for brands not yet indexed.

---

## Reference index

| Brand | One-line vibe |
|-------|---------------|
| Linear | Dev-tool minimal — near-black surfaces, electric violet accent, tight mono labels, surgical motion |
| Stripe | Fintech trust — cool white canvas, indigo/gradient CTAs, tight prose type, no-noise density |
| Vercel | Deploy-speed dark — pure black bg, white text, zero decoration, monospace precision |
| Notion | Document neutral — off-white canvas, sepia-gray text, generous line height, block-editor calm |
| Figma | Tool rainbow minimal — clean white, multi-hue accents used sparingly, Figma brand purple for CTAs |
| Supabase | Open-source bold — dark green accent on near-black, mono code blocks prominent, high contrast |
| Raycast | macOS launcher elite — frosted dark glass, neon accents, SF-style labels, instant-response feel |
| Cal.com | Scheduling trust — neutral white/gray, emerald accent, readable density, open-source warmth |
| Framer | Motion-first editorial — black hero, gradient text, kinetic sections, Inter tight headings |
| PostHog | Data-tool playful — hedgehog-orange accent, cream/sand base, quirky but readable dashboard density |
| Coinbase | Crypto institutional — navy-to-white, blue accent, high contrast, Bloomberg-meets-consumer clarity |
| Wise | International fintech — forest green primary, clean white, readable body, friendlier than banks |
| Airbnb | Warm hospitality — Rausch coral/red accent, warm grays, large photography, humanist type |
| Apple | Platform premium — pure white or pure black, SF Pro, surgical spacing, restraint as personality |
| Spotify | Media bold — black canvas, Spotify green, album-art color-pop, circular thumbnails, heavy type |

---

## Linear

**Palette.** `#0F0F10` near-black bg · `#1C1C1F` surface · `#5E5CE6` violet accent · `#EBEBEF` primary text · `#6B6B6B` muted text · `#2A2A2D` border.

**Type.** Inter · display 24–48px / weight 600–700 / tracking -0.03em · body 14px / 400 / 1.5 · mono labels (e.g. `font-feature-settings: "tnum"`) for metadata.

**Spacing/radius.** 4/8px base · 4px corner radius on chips · 8px on cards · zero radius on full-bleed panels.

**Signature move.** Keyboard-first UX surfaced visually: `⌘K` command palette hint in header; issue identifiers in mono with muted color; micro-animations at 100–150ms with spring easing on state changes.

**Use when.** Building dev tools, project trackers, or any product that signals "engineers made this for engineers."

---

## Stripe

**Palette.** `#FFFFFF` canvas · `#F6F9FC` section bg · `#635BFF` indigo CTA · `#0A2540` dark text · `#425466` body text · `#E6EBF1` border.

**Type.** Söhne (fallback: Inter) · display 40–64px / 700 / tracking -0.02em · body 18px / 400 / 1.6 · tight UI labels 13px / 500.

**Spacing/radius.** 8px base · 6px on inputs/badges · 12px on cards · generous 80–120px section padding.

**Signature move.** Gradient-mesh hero (purple→teal→blue) behind white card content; subtle drop shadow on documentation cards; animated gradient on CTAs on hover.

**Use when.** Payment flows, API documentation, B2B SaaS landing pages, anything where trust and premium clarity are the message.

---

## Vercel

**Palette.** `#000000` bg · `#111111` surface · `#FFFFFF` primary text · `#888888` muted · `#333333` border · `#FFFFFF` as the only "accent" (inverted button).

**Type.** Geist (sans + mono) · display 48–72px / 700 / tracking -0.04em · body 16px / 400 / 1.5 · mono for CLI snippets and file paths.

**Spacing/radius.** Tight 4/8px ramp · 4–6px radius on inputs · zero radius on full-bleed dark panels.

**Signature move.** Monochrome absolutism: no color except white/gray/black; depth through subtle border + shadow on dark surfaces rather than color; "Deploy" button as the only high-contrast element on the page.

**Use when.** CLI tools, deploy dashboards, infrastructure products — any "serious infra" product where color would feel frivolous.

---

## Notion

**Palette.** `#FFFFFF` canvas (light) · `#191919` bg (dark) · `#37352F` primary text · `#787774` muted text · `#E3E2E0` border · `#2EAADC` blue accent (used sparingly).

**Type.** ui-sans-serif (system stack) / display uses a heavier system weight · body 16px / 400 / 1.6 · line-height is the craft signal — never cramped.

**Spacing/radius.** 4/8px base · 3px radius on inline code · 8px on popovers · generous 32–48px page margins.

**Signature move.** Block-editor metaphor bleeds into the chrome: `/` command hint, drag handles, inline toolbars — the product is the document canvas with minimal persistent navigation.

**Use when.** Knowledge bases, wikis, content-heavy dashboards, or any product that wants "document calm" rather than "app density."

---

## Figma

**Palette.** `#FFFFFF` app bg · `#1E1E1E` canvas (dark mode) · `#7B61FF` brand purple CTA · `#F24E1E` component red · `#A259FF` prototype purple · `#1ABCFE` frame blue — multi-hue but used at token roles, not freely.

**Type.** Inter · UI labels 12–13px / 500 · panel headings 11px / 700 / UPPERCASE / tracking +0.08em · editor body 14px.

**Spacing/radius.** Dense 4px base · 2px radius on toolbar chips · 6px on panels · 0 on the infinite canvas.

**Signature move.** Toolbar-first layout: everything lives in a persistent side panel or floating toolbar; the main canvas is sacred whitespace; color is used to distinguish component type (frame/component/prototype), not for decoration.

**Use when.** Design tool UIs, creative apps, canvas-based products, or any multi-panel workspace.

---

## Supabase

**Palette.** `#0F0F10` bg · `#1C1C1C` surface · `#3ECF8E` green accent · `#F0F0F0` text · `#6E6E6E` muted · `#2A2A2A` border.

**Type.** Custom "Supabase" sans (fallback: Inter) · headings 32–48px / 700 / -0.02em · body 16px / 1.6 · mono for SQL snippets (prominent, always syntax-highlighted).

**Spacing/radius.** 8px base · 4px on badges · 8px on cards · 0px on full-width table rows.

**Signature move.** Green-on-dark status indicators everywhere (connected ●, healthy ●); SQL/code blocks as first-class UI citizens — wider than body text, always in a distinct surface; open-source contribution badge in footer.

**Use when.** Developer backends, database UIs, open-source SaaS, or any product signaling "real engineers use this."

---

## Raycast

**Palette.** `#1C1C1E` dark bg · `#2C2C2E` surface · `#FF6363` red/coral accent (icon) · `#FFFFFF` primary text · `#98989E` muted · gradient overlays on active items.

**Type.** SF Pro Display (fallback: system-ui) · launcher items 15px / 500 · metadata 12px / 400 / muted · zero-padding, extreme density.

**Spacing/radius.** 2/4px micro-ramp · 10px radius on the launcher window · 6px on action buttons · hard shadow on the floating window.

**Signature move.** Frosted glass launcher: backdrop-filter blur + translucent dark surface + macOS vibrancy feel; instant keyboard search with no loading state; keyboard shortcut badges on every action item.

**Use when.** Launcher UIs, command palettes, spotlight-style tools, or macOS-native-feeling desktop apps.

---

## Cal.com

**Palette.** `#FFFFFF` bg · `#101010` text · `#111827` dark surface · `#10B981` emerald accent · `#6B7280` muted · `#E5E7EB` border.

**Type.** Cal Sans (display) + Inter (body) · headings 36–56px / 700 / tight tracking · body 16px / 400 / 1.6 · CTA labels 15px / 600.

**Spacing/radius.** 8px base · 8px on input fields · 12px on cards · 4px on time-slot chips.

**Signature move.** Time-slot grid as hero element — the product's primary affordance is the booking calendar, always shown above the fold with clear green "available" state; open-source credibility call-out ("open-source Calendly") in hero copy.

**Use when.** Scheduling tools, booking flows, calendar integrations, or any "alternative to [big SaaS]" open-source positioning.

---

## Framer

**Palette.** `#0A0A0A` hero bg · `#FFFFFF` canvas/text · `#0099FF` blue accent · gradient text (blue→purple) on display headings · `#1A1A1A` card surface.

**Type.** Inter · display 56–96px / 800–900 / tracking -0.05em · body 18px / 400 / 1.6 · gradient text via `background-clip: text` on hero headings.

**Spacing/radius.** 8px base · 12px on cards · 24px+ hero vertical padding · kinetic section transitions replace static spacing signals.

**Signature move.** Motion as the actual product demo: hero sections animate on scroll; component examples run live; the marketing site is built in Framer and shows it — motion is not decoration, it IS the message.

**Use when.** Motion-first landing pages, portfolio sites, creative tool marketing, or any product where the "wow" moment is the UI itself moving.

---

## PostHog

**Palette.** `#FFFBF5` cream bg · `#1D1D1D` text · `#F54E00` hedgehog-orange accent · `#FFF1E7` accent-subtle · `#E5E0D8` border · `#2C2C2C` dark surface.

**Type.** MatterSQ (display, fallback: system-ui) + mono for code · headings 32–56px / 700 · body 16px / 1.6 · dashboard labels 13px / 500 / mono.

**Spacing/radius.** 8px base · 8px on chart cards · 4px on filter chips · warm off-white surfaces instead of pure grays.

**Signature move.** Hedgehog mascot integration kept functional, not precious — it appears in empty states and error pages, never in the data path; dashboard cards use warm cream surfaces instead of cold gray, making data density feel less oppressive.

**Use when.** Analytics dashboards, product-analytics tools, developer-facing data products that want personality without sacrificing density.

---

## Coinbase

**Palette.** `#FFFFFF` bg (consumer) · `#001A35` navy dark surface · `#0052FF` blue accent · `#05B169` green (positive) · `#F05B4F` red (negative) · `#98A1C0` muted text.

**Type.** Coinbase Display (fallback: Inter) · display 40–64px / 700 / tight · body 16px / 400 · financial data: mono, tabular nums (`font-variant-numeric: tabular-nums`).

**Spacing/radius.** 8px base · 8px on price cards · 16px on wallet panels · 4px on micro-badges.

**Signature move.** Finance data grid discipline: every price column is right-aligned, monospace, tabular-nums; green/red semantic color for delta; trust signals (security badges, regulatory copy) always visible without hunting.

**Use when.** Crypto/fintech dashboards, trading UIs, any product displaying financial data that needs institutional credibility without being intimidating.

---

## Wise

**Palette.** `#FFFFFF` bg · `#163300` dark forest green (brand) · `#9FE870` lime green accent · `#37474F` body text · `#F0F2F0` section bg · `#DDE8D0` subtle border.

**Type.** "Wise" (custom, fallback: Inter) · display 40–64px / 700 · body 18px / 400 / 1.6 · CTA labels 16px / 600.

**Spacing/radius.** 8px base · 12px on form cards · 24px on section gaps · 100px radius on pill CTAs (distinctive pill shape).

**Signature move.** Dark forest green + lime green accent pair — unusual in fintech, intentionally friendly; pill-shaped CTAs in lime green are the highest-contrast element on every page; exchange rate display always prominent (the core value prop, never buried).

**Use when.** International money transfer UIs, multi-currency wallets, fintech products that want to feel friendlier and more human than a bank.

---

## Airbnb

**Palette.** `#FFFFFF` bg · `#FF5A5F` Rausch coral/red accent · `#484848` primary text · `#767676` muted · `#F7F7F7` section bg · `#EIEEEE` border.

**Type.** Cereal (custom, fallback: system-ui) · display 32–56px / 600 · body 16px / 400 / 1.5 · listing price: 22px / 600.

**Spacing/radius.** 8px base · 12px on listing cards · 16px on search inputs · 8px on all cards (warm, approachable, not sharp).

**Signature move.** Photography-led layout: images always fill their container to the edge with no inset gap; text floats over photo with a subtle gradient scrim; the search bar is the hero — always prominent, full-width on mobile, centered on desktop.

**Use when.** Marketplace UIs, hospitality/travel booking, photo-heavy listings, consumer products that lead with place, people, or experience.

---

## Apple

**Palette.** `#FFFFFF` bg (light) · `#000000` bg (dark) · `#0071E3` blue accent · `#1D1D1F` primary text · `#6E6E73` muted · `#D2D2D7` border.

**Type.** SF Pro Display / SF Pro Text (fallback: system-ui) · display 56–96px / 700 / tracking -0.03em · body 17–19px / 400 / 1.5 · feature callout: 48px / 600, center-aligned.

**Spacing/radius.** 8px base · 18px on cards · generous 96–128px hero vertical padding · 18px on interactive elements.

**Signature move.** Restraint as personality: a single product hero shot on pure white or pure black; one clear headline; one CTA; every pixel of whitespace is intentional. No decoration that doesn't serve the product. Sticky navigation with blur backdrop.

**Use when.** Premium product landing pages, hardware/consumer electronics UIs, any product that communicates quality through what it leaves out.

---

## Spotify

**Palette.** `#121212` bg · `#1DB954` Spotify green accent · `#FFFFFF` primary text · `#B3B3B3` muted · `#282828` card surface · `#3E3E3E` border.

**Type.** Circular (fallback: system-ui) · display 48–72px / 900 · playlist/album title 24px / 700 · metadata 12px / 400 / muted.

**Spacing/radius.** 8px base · 4px on track rows · 8px on album art cards · circular (50%) on avatar/artist thumbnails.

**Signature move.** Album-art color-pop: dominant color extracted from current playing album art used as the dynamic background tint; black canvas makes any album art color read vibrant; circular thumbnails for artists, square for albums — shape encodes content type.

**Use when.** Music/media players, content libraries, dark-mode consumer apps, any product where the content art IS the UI.

---

## Fetch on demand

When a requested vibe is not in the index above, fetch the upstream design doc directly:

```
https://raw.githubusercontent.com/VoltAgent/awesome-design-md/main/<brand>/DESIGN.md
```

Replace `<brand>` with the lowercase brand slug (e.g. `linear`, `stripe`, `airbnb`).

If the brand slug is unknown, list available brands by querying the GitHub tree API:

```
https://api.github.com/repos/VoltAgent/awesome-design-md/git/trees/main?recursive=1
```

Filter the response for entries with `type: "tree"` at depth 1 to get the directory list.

Degrade to `WebSearch` with query `"<Brand> design system tokens palette typography"` if the raw fetch fails (e.g., brand not yet in the upstream repo).

---

## Sources

- **VoltAgent/awesome-design-md** (MIT) — upstream curated design-system docs. Entries above are distilled summaries (~8–12 lines each); they do not reproduce the upstream docs wholesale.
- Brand palette values are representative of each brand's public design language. Where exact hex values are not published, values are close approximations consistent with the brand's documented aesthetic character. Accuracy of the character (dark/minimal, fintech-trust, consumer-warm) is prioritized over pixel-exact hex.
