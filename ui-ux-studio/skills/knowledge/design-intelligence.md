# Design Intelligence

Component, color, and layout decision reference for `ui-ux-build` stages 5–7. Read alongside `taste-rules.md` (overall aesthetic bias) and `ux-rubric.md` (review checklist).

---

## Index

1. [Color psychology by industry](#color-psychology-by-industry)
2. [Layout patterns](#layout-patterns)
3. [Component intelligence](#component-intelligence)
4. [Illustration strategy](#illustration-strategy)
5. [Design principles](#design-principles)
6. [Sources](#sources)

---

## Color psychology by industry

Pick the hue family first, then tune saturation and lightness to the product's tone (confident vs. clinical vs. premium). The "avoid" column names the most common mistake, not every bad option.

| Industry | Primary hue family | Secondary / accent | Avoid | Trust signal |
|----------|-------------------|--------------------|-------|--------------|
| **Enterprise / SaaS** | Cool blues (210–230°) | Neutral grey, slate | Playful warm palettes; excessive saturation | Stability; users trust calm, consistent interfaces |
| **Healthcare** | Clinical blues (200–215°) + white | Sage / muted teal | Aggressive reds (implies emergency); deep purples | Cleanliness, precision; high-contrast text essential |
| **Fintech** | Deep navy or dark teal (220–185°) | Gold / amber accents | Frivolous pastels; neon greens | Authority, security; dark palette signals weight and trust |
| **Cybersecurity** | Dark backgrounds + cool cyan/green (165–195°) | Amber warnings | Soft pastels; warm oranges as primary | Technical competence; dark-mode-first is expected |
| **Gaming** | Depends on genre — vibrant purples/blues for competitive; earthy tones for RPG | Neon accents, gradients | Muted corporate palettes; plain white bg | Energy and immersion; high-saturation is the norm |
| **Education** | Warm blues (215°) or friendly teals; brighter for K-12, deeper for higher ed | Yellow / green highlights | Cold, clinical whites; overly dark UIs | Approachability and focus; colour signals grade level |
| **Luxury / premium** | Near-blacks, deep charcoal, or crisp whites | Gold, champagne, or restrained jewel tones | Bright primaries; rainbow accents; too much colour | Restraint IS the signal — whitespace and contrast convey premium |
| **Consumer / lifestyle** | Category-dependent warm hues (coral, peach, terracotta) or trend-led palettes | Complementary pastels | Same palette for 3 years; pure primaries | Freshness and personality; seasonal updates expected |

**Calibration notes:**
- Saturation: enterprise 30–50%, consumer 55–75%, gaming up to 90%.
- Semantic colours (success green, error red, warning amber) must not be the brand accent — they'll conflict.
- Dark-mode variants: shift hue ±5–10° warmer at low luminance to maintain perceived saturation.

---

## Layout patterns

Match the pattern to the content's information density and the user's reading goal.

### F-pattern

**Structure.** Eyes sweep horizontally across the top, drop, sweep again (shorter), then scan vertically down the left.

**Use when.** Text-heavy pages: documentation, news articles, blog posts, search results. Users are scanning for relevance, not consuming end-to-end.

**Implication.** Put the most critical content and navigation anchors top-left and along the left rail. Right column gets the least attention — use it for secondary metadata or ads, never primary CTAs.

---

### Z-pattern

**Structure.** Eyes start top-left, scan horizontally to top-right, diagonal down to bottom-left, then sweep to bottom-right.

**Use when.** Low-text, image-forward pages: landing pages, hero sections, onboarding screens, marketing splash. Users read fast and need one clear action.

**Implication.** Logo top-left, supporting info top-right, hook or testimonial bottom-left, primary CTA bottom-right. Works best when whitespace prevents line-by-line reading.

---

### Bento

**Structure.** Mosaic of rectangular cards on a grid — varying sizes communicate priority (large = more important).

**Use when.** Feature showcases, "what's inside" sections, portfolio grids, app landing pages where items are related but independent. Popularised by Apple product pages.

**Implication.** Grid must be tight and consistent (8px gutters, same border-radius family). Size differences must encode real priority — don't make everything the same size or the pattern loses its point.

---

### Split

**Structure.** Two equal (or near-equal) vertical halves. Often text on one side, visual on the other.

**Use when.** Comparison (pricing tiers, before/after), sign-up / marketing combos (form left, illustration right), or hero sections where brand imagery and copy deserve equal billing.

**Implication.** Symmetry implies equivalence — avoid split when one side is more important than the other. On mobile, the visual half collapses below the text.

---

### Magazine

**Structure.** Multi-column editorial grid with varied card heights, dominant headline treatments, and deliberate rhythm breaks.

**Use when.** Content-rich homepages, dashboards with mixed content types, media sites, newsletters with distinct sections.

**Implication.** Requires a strong type hierarchy and a real grid system (12-col). Without discipline it becomes noise. Use whitespace to create breathing room between rhythm breaks.

---

### Asymmetric

**Structure.** Intentionally unequal columns or weights — one large anchor element, one or more smaller supporting elements. Not a mistake; the imbalance is the design.

**Use when.** Brand-forward pages, product showcases, portfolio work, anywhere tension and dynamism serve the aesthetic. Poor fit for data-heavy or task-first UIs.

**Implication.** Asymmetry must feel deliberate. If the user notices the layout before the content, re-examine. Use a hidden structural grid to keep it controlled.

---

## Component intelligence

Signal-to-component decision table. Pick the first component whose "signal" matches. If two match, use the "tiebreaker" context below the table.

| Signal | Component | Notes |
|--------|-----------|-------|
| Independent object with title + 1–3 attributes, scannable in a grid or list | **Card** | Default for entity collections (users, products, articles). Avoid when > 5 attributes — switch to table. |
| ≥ 4 attributes per item; user needs to compare rows; filtering / sorting expected | **Table** | Add sticky headers for > 10 rows. Avoid for mobile-primary; switch to expandable cards. |
| Trend over time, part-to-whole, distribution, comparison across categories | **Chart** | Pick: line (trend), bar (comparison), pie/donut (≤ 5 parts only), scatter (correlation). Never pie for > 5 slices. |
| 2–6 discrete content areas, same cognitive level, user switches between them | **Tabs** | Horizontal tabs for ≤ 6; switch to a sidebar nav or dropdown if more. Don't use for sequential steps — use a stepper instead. |
| Long-form content with optional sections; read in any order; space is constrained | **Accordion** | FAQ, settings panels, legal text. Avoid if most sections will be open — just show the content. |
| ≥ 3 visual items (images, cards, testimonials); user browses sequentially; wide viewport | **Carousel** | Provide prev/next controls + dots. Kill it on mobile with < 3 items — just stack. Never auto-play with < 5s delay. |
| Events or states in sequential order; chronology is the point | **Timeline** | Onboarding steps, version history, activity feeds. Vertical for long histories; horizontal for ≤ 5 steps. |
| Code samples, terminal output, config files, API responses | **Code block** | Syntax highlighting + copy button always. Monospace font, dark bg even in light-mode UIs. |
| Aggregated metrics, status at a glance, multiple data types coexist | **Dashboard** | Build from cards + charts + tables in a grid. Avoid adding > 7 top-level widgets — use drill-down. |
| Simulated CLI / interactive shell output | **Terminal** | Dark background, green/white monospace text. Use for developer-facing products and DevOps tools only. |
| Explanation requires motion or narrative; static image won't convey it | **Video** | Provide controls + captions. Autoplay muted only in hero. Keep explainer videos ≤ 90s or provide chapters. |
| User must touch / configure the product to understand it; static screenshot won't convert | **Interactive demo** | Sandbox, embeddable widget, or live preview. High cost — justify with conversion data. Use product screenshots first. |

**Tiebreaker.** Card vs. table: if users filter, sort, or compare → table. If users browse and click through → card. Chart vs. table: if the pattern matters more than the exact value → chart. Dashboard vs. card: dashboard when ≥ 3 independent data streams must be visible simultaneously.

---

## Illustration strategy

Choose the visual style before production starts. Mixing styles reads as inconsistent. Each style below includes a "skip it when" to short-circuit the wrong default.

### Dashboard / UI mockup screenshot

**When.** SaaS products, internal tools, anything where "here's what you get" is the message. A real (or realistic) product screenshot out-converts an abstract illustration every time.

**Skip it when.** The product has no UI (API-only, hardware, invisible service).

---

### 3D illustration

**When.** Marketing-heavy product pages, consumer apps, or games where premium production value matters and the team has the budget. Works well with dark backgrounds.

**Skip it when.** The product is data-heavy or professional — 3D illustration signals "startup landing page" and can undermine trust in enterprise contexts. Don't use stock 3D blobs.

---

### Icon / icon sets

**When.** Feature lists, navigation, onboarding steps, UI chrome. Icons are a UI element first, an illustration style second. Use a single family throughout (Lucide, Phosphor, Heroicons — pick one).

**Skip it when.** The concept is too abstract for an icon. A 24px icon of "data transformation" tells nobody anything.

---

### Wireframe / blueprint illustration

**When.** Developer-focused products, documentation, architectural diagrams, infrastructure tools. The unfinished aesthetic signals technical depth.

**Skip it when.** The audience is non-technical or the product's appeal is emotional rather than functional.

---

### Photography

**When.** Lifestyle brands, food, fashion, real estate, consumer products where the physical object or person is the point. Professional photography > stock photography.

**Skip it when.** There is no physical object or person to photograph. Abstract conceptual photography (person staring at a laptop) adds no information — use a product screenshot instead.

---

### Product screenshot

**When.** SaaS marketing, documentation, tutorials. A real annotated screenshot builds trust faster than any illustration. Polish with a clean device frame or a subtle drop shadow.

**Skip it when.** The UI is embarrassingly early-stage — use a wireframe or mockup instead, rather than a screenshot that undersells the product.

---

### Animation / Lottie

**When.** Loading states, onboarding illustrations that benefit from motion, success moments, or small looping accents where a static image feels flat. Lottie is lightweight (JSON, not video).

**Skip it when.** The motion doesn't serve a purpose (see motion-and-animation.md frequency gate). Ambient looping animation on a frequent element fatigues users fast. Never use it for marketing pages where `prefers-reduced-motion` users are a real audience.

---

### Video

**When.** Complex product walkthroughs, demos that require seeing the full flow, or editorial brand content. Video converts well for enterprise sales pages with long consideration cycles.

**Skip it when.** The page load cost isn't justified. A 15MB hero video for a developer tool is a conversion killer. Use a muted looping clip only when it adds signal over a static screenshot.

---

**The blob trap.** Abstract geometric blobs (the coloured amorphous shapes common in 2019–2023 SaaS design) signal nothing about the product, age poorly, and are indistinguishable between competitors. Avoid as a default. If you're reaching for a blob, ask: what does this communicate that a screenshot or icon doesn't?

---

## Design principles

Distilled from Apple's eight design principles (WWDC 2026) via the `emilkowalski/skills` apple-design source. Applied to UI/UX in general, not Apple-only products.

### 1. Purpose

Build with intention. Decide what *not* to build. Every feature asks the user for time, attention, and trust — spend that budget only where it earns its place. The best design decision is often the one that removes something.

### 2. Agency

Keep users in control. Offer choices; don't force a single path. Back every action with forgiveness: easy undo for slips, and confirmation dialogs only for genuinely destructive, irreversible actions. Overusing confirmation trains users to click through without reading.

### 3. Responsibility

Act in the user's interest, not the product's. Privacy: request only what's needed, at the moment it's needed, transparently. Safety: anticipate misuse — especially with AI-generated content. Add previews, confirmations, and disclaimers wherever harm is plausible. Cut a feature whose risk outweighs its value.

### 4. Familiarity

Build on what users already know. Use metaphors that are neither too literal nor too abstract. Be consistent: elements that look the same must behave the same and live in the same place. Only break a familiar pattern when you can prove the replacement is better — then test it.

### 5. Flexibility

Design for different contexts, devices, and the full range of abilities. Adapt to the platform (touch → quick interactions, desktop → deep workflows). Design inclusively across age, language, expertise, and accessibility needs. When no single layout fits everyone, let users personalise.

### 6. Simplicity — not minimalism

Strip the unnecessary so the core purpose is obvious. Burying everything in one place looks minimal but isn't simple. Be concise (plain language, fewer steps) and clear (use hierarchy — order, spacing, contrast — so the most important thing is the most obvious). Every element earns its place. Show the common path first; put advanced options one level deeper.

### 7. Craft

Uncompromising attention to detail builds trust. Beautiful typography, colour that adapts to light/dark, clear iconography, and responsive animations that give immediate natural feedback. Nothing is random — every spacing, timing, and alignment value is a deliberate choice you can defend. Jittery scroll, misaligned icons, and broken layouts at rotation read as carelessness, not complexity.

### 8. Delight

The result of getting the other seven right, not confetti tacked on top. Decide the emotion you want users to feel (calm, confident, excited) and reinforce it in every decision. Delight that isn't earned by the other principles is noise.

---

**Tactical corollaries (cross-principle):**

- **Feedback** comes in four kinds: status, completion, warning, error. Confirm meaningful actions, expose ongoing status, warn before problems, validate inline — not on submit.
- **Wayfinding.** Every screen must answer: Where am I? Where can I go? How do I get out? Never trap the user.
- **Grouping & mapping.** Proximity implies relationship. Place a control near what it affects. If you need a label to explain a control's position, the mapping is weak.
- **Direct labels beat generic ones.** "Progress" over "Home." Specificity creates predictability.

---

## Sources

- **emilkowalski/skills** (MIT) — `skills/apple-design/SKILL.md`: fluid interfaces, design foundations (§16), eight principles. Fetched from `github.com/emilkowalski/skills`.
- **VoltAgent/awesome-design-md** (MIT) — curated design principles and heuristics reference; colour and layout guidance.
- **Apple Human Interface Guidelines** — touch targets, platform conventions, typography.
- **Nielsen Norman Group** — F-pattern and Z-pattern eye-tracking research; component usability studies.
