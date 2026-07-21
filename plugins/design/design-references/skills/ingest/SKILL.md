---
name: ingest
description: "Render a reference URL via a browser MCP and extract its aesthetic — computed palette, font-families, border-radii, plus a screenshot — as a corpus-shaped reference entry to feed design-references:synthesize. Inspiration only: extract the aesthetic axes, never copy assets/copy/layout. Fails loud (degrades to corpus-only) when no browser MCP is available."
---

# Ingest

Turn a named reference URL into a structured aesthetic entry `synthesize` can blend. **Inspiration only** — extract palette/type/geometry/motif signals; never reproduce the reference's brand, copy, images, or layout.

## Step 1 — Require a URL + pick a browser MCP

Require a `http(s)://` reference URL. Use `chrome-devtools` (`navigate_page`, `evaluate_script`, `take_screenshot`) or `claude-in-chrome` (`navigate`, `read_page`, `computer`). If NEITHER is available, STOP:
`INGEST: UNAVAILABLE — no browser MCP. Cannot render the reference; proceed with corpus-only grounding (still ≥2 parents) and flag that the named reference was not ingested.`
Do NOT guess the reference's aesthetic from its name or URL.

## Step 2 — Render + extract (computed, not guessed)

From the rendered page, collect:
- **palette** — the dominant background, surface, text, and accent colors from computed styles (sample body/nav/buttons/headings). Note chroma character (achromatic vs chromatic; warm vs cool).
- **fonts** — computed `font-family` on headings vs body (mono vs sans).
- **radii** — computed `border-radius` on buttons/cards (sharp vs pill).
- **signature** — one line on the distinctive move (framing/motif/composition), from the screenshot.
- **screenshot** — save a full-page or hero screenshot; record its path.

## Step 3 — Emit a reference entry
```
name: <ref-domain>
sourceUrl: <url>
palette: [bg, surface, text, accent] with chroma/temperature note
fonts: { heading, body } with mono/sans note
radii: <px> with sharp/pill note
signature: <one line>
screenshotPath: <path>
```

## Step 4 — Hand to synthesize (blend + diverge, never clone)
This entry is ONE parent. `synthesize` requires ≥2 — supply at least one corpus parent via `design-references:retrieve`. The divergence gate ensures no axis is inherited unchanged: the ingested reference informs the *direction*, it is never copied.

## Output contract
Return the entry (or the UNAVAILABLE banner). State plainly that this is inspiration-only extraction, not a clone.
