# Data Visualization Craft

NET-NEW first-party craft reference for `ui-ux-build`. No single upstream source ships these rules in this form. Apply whenever a chart, graph, or data display is part of the build. Read alongside `design-intelligence.md` component intelligence (chart signal row).

---

## Data Shape → Chart Mapping

Identify the data shape first. The chart follows the data — never the reverse.

### Categorical

Data has discrete, unordered groups. Comparison between groups is the point.

| Intent | Chart | Rules |
|--------|-------|-------|
| Compare values across categories | **Bar (vertical)** | ≤ 10 bars; sort descending unless order is nominal; zero baseline mandatory. |
| Compare many categories or long labels | **Bar (horizontal)** | Preferred when category labels exceed 8 characters; still sort descending. |
| Show part-to-whole for ≤ 5 parts | **Donut** | Center label shows total or key metric. No pie — donut preserves center for annotation. |
| Show part-to-whole for > 5 parts | **Stacked bar** | Never pie or donut above 5 — angle comparison fails. |

### Sequential

Data has a natural order that runs in one direction (low → high).

| Intent | Chart | Rules |
|--------|-------|-------|
| Show trend over time | **Line** | Single line: no fill. Multiple lines: ≤ 5; label endpoints directly (no legend). |
| Show area under trend (accumulation matters) | **Area** | Semi-transparent fill (30–50% opacity); never stack > 3 areas. |
| Show distribution of a continuous variable | **Histogram** | Bin width chosen to reveal shape, not noise; never use pie for distribution. |
| Rank items in order | **Ranked bar** | Sorted; delta labels if comparing two time periods. |

### Diverging

Data has a meaningful zero or midpoint; values go both directions (positive/negative, agree/disagree, above/below baseline).

| Intent | Chart | Rules |
|--------|-------|-------|
| Show values above and below zero | **Diverging bar** | Zero line is bold (2px, high contrast). Positive values right or up; negative left or down — never swap. |
| Show survey scale (strongly agree → strongly disagree) | **Diverging stacked bar** | Neutral category centered on zero; label both endpoints. |
| Show correlation between two variables | **Scatter** | Regression line optional; ≤ 500 points before switching to density/hex-bin. |

### Relational

Data expresses relationships between entities (not just comparison or trend).

| Intent | Chart | Rules |
|--------|-------|-------|
| Show correlation / clusters | **Scatter** | Color encodes a third variable; size encodes a fourth only if the encoding is legible at ≥ 8px radius. |
| Show network or flow | **Sankey / force-directed** | Use sparingly — high cognitive load. Sankey for flow with clear source/destination; force-directed only for exploring topology, never for presentation. |
| Show hierarchy (part-of) | **Treemap** | Color = category, area = value. Never use treemap for more than 2 levels of hierarchy. |

### Temporal

Time is an axis, not a category. Order is intrinsic; comparison over time is the point.

| Intent | Chart | Rules |
|--------|-------|-------|
| Single metric over time | **Line** | X-axis is always time, left to right. Gaps for missing data — do not interpolate silently. |
| Multiple metrics over time, same scale | **Multi-line** | ≤ 5 lines; direct label at line end; no legend requiring color-matching. |
| Events on a timeline | **Timeline / Gantt** | Horizontal bars; start/end clearly marked. Use for scheduling or history, not for metric trends. |
| Cyclical patterns (weekly/seasonal) | **Heatmap calendar** | Color encodes intensity; day/week grid structure; colorblind-safe sequential palette required. |

---

## Encoding Channels

Ranked by perceptual accuracy (Cleveland & McGill hierarchy). Use the highest-accuracy channel available for the most important variable.

| Rank | Channel | Accuracy | Use for |
|------|---------|----------|---------|
| 1 | **Position (common scale)** | Highest | Primary quantitative variable — always. |
| 2 | **Position (non-aligned scale)** | High | Secondary quantitative variable (small multiples). |
| 3 | **Length** | High | Bar charts; error bars. |
| 4 | **Angle** | Moderate | Avoid except donut (≤ 5 categories); pie is banned — see chart mapping. |
| 5 | **Area** | Moderate-low | Bubble size — encode a 3rd variable only; never primary. |
| 6 | **Color hue** | Moderate (categorical) | Category membership — up to 8 hues; not for quantitative ordering. |
| 7 | **Color saturation/lightness** | Moderate (sequential) | Quantitative continuous variable (heatmaps, choropleths). |
| 8 | **Shape** | Low | Redundant encoding for accessibility (scatter point types). Use with color, not instead of it. |
| 9 | **Texture / pattern** | Low | Print only; avoid on screen. |

**Rule:** never encode the same variable twice unless one encoding is for accessibility (color + shape together on scatter plots is correct redundant encoding, not waste).

---

## Colorblind-Safe Palettes

These palettes are the only permitted defaults for data visualization. Pick based on data shape.

### Sequential (low → high, one direction)

Blue sequential — default for neutral sequential data:
```
#f7fbff  #deebf7  #c6dbef  #9ecae1  #6baed6  #4292c6  #2171b5  #08519c  #08306b
```

Viridis (perceptually uniform, colorblind-safe across all forms of color vision):
```
#440154  #482878  #3e4a89  #31688e  #26828e  #1f9e89  #35b779  #6ece58  #b5de2b  #fde725
```

### Diverging (two directions from a midpoint)

Red-Blue diverging — use for above/below zero, before/after:
```
#b2182b  #d6604d  #f4a582  #fddbc7  #f7f7f7  #d1e5f0  #92c5de  #4393c3  #2166ac
```
Midpoint (`#f7f7f7`) maps to zero or neutral. Ends are semantically opposite — never swap red/blue for non-semantic reasons.

Orange-Purple diverging — colorblind-safer alternative:
```
#b35806  #e08214  #fdb863  #fee0b6  #f7f7f7  #d8daeb  #b2abd2  #8073ac  #542788
```

### Categorical (unordered groups, up to 8)

Okabe-Ito palette — the standard colorblind-safe categorical palette:
```
#e69f00  #56b4e9  #009e73  #f0e442  #0072b2  #d55e00  #cc79a7  #000000
```
Use in order. If fewer than 8 categories, use the first N colors. Never reorder arbitrarily — the sequence is designed to maximize discrimination.

**Hard rules on palette:**
- Never use pure red (`#ff0000`) and pure green (`#00ff00`) together — fails deuteranopia.
- Never encode meaning in a gradient that goes red → green (e.g. "bad to good") without a colorblind-safe alternative.
- Always provide a shape or pattern redundant encoding for scatter plots when color encodes category.

---

## Axis and Scale Discipline

### Zero baseline

- **Bar charts: zero baseline is mandatory.** Truncating the y-axis on a bar chart is a lie — the length encoding breaks.
- **Line charts: zero baseline is NOT mandatory.** The slope is the signal, not the absolute height. Truncating is acceptable when the range is small relative to the values; label the y-axis min explicitly.
- **Diverging charts: zero must be visible and labeled.** It is the semantic anchor.

### Axis labeling

- Label axes with units: "Revenue ($)" not "Revenue"; "Latency (ms)" not "Latency".
- Rotate x-axis labels only as a last resort; prefer horizontal bar chart over rotated labels.
- Tick density: 5–7 ticks on a continuous axis; fewer on small charts. Never let ticks crowd to < 30px spacing.
- Grid lines: light (`opacity: 0.15`), horizontal only on bar/line charts. No vertical grid lines on bar charts.

### Scale choice

- **Linear scale** for most quantitative data.
- **Log scale** for data spanning multiple orders of magnitude (user counts from 1 to 1,000,000). Label log scale explicitly — it surprises non-technical readers.
- **Normalized / % scale** for part-to-whole; never mix raw counts and percentages on the same axis without a secondary axis, and even then: consider a separate chart.

---

## When NOT to Chart

A chart is not always the answer. Skip the chart when:

| Situation | Use instead |
|-----------|-------------|
| Only 1–3 numbers, no comparison needed | Large stat / metric display (number + label) |
| The table IS the insight (exact values matter more than pattern) | Table with sorted columns |
| Data has too many dimensions for any 2D chart to show | Narrative text + key stats callouts |
| The data is non-existent, synthetic, or too sparse to be meaningful | Prose; don't illustrate noise |
| The chart would require so many footnotes that it misleads without them | Prose + footnotes |
| The audience has < 5 seconds of attention | One bold number wins |

**The chart trap.** Adding a chart because "it looks more data-driven" when a single sentence would communicate the same thing is not data visualization — it's decoration. Every chart earns its space by showing a pattern that words cannot.

---

## Sources

- **First-party** — data-shape mapping, encoding channel hierarchy, axis discipline rules, and "when NOT to chart" defined here for this codebase.
- **Cleveland & McGill (1984)** — perceptual accuracy ranking of graphical encoding channels; the foundational research behind the encoding channel table.
- **Okabe & Ito (2008)** — colorblind-safe categorical palette; the standard in scientific visualization. Palette hex values verified against the original publication.
- **Viridis (Smith & van der Walt, matplotlib)** — perceptually uniform sequential palette; colorblind-safe across protanopia, deuteranopia, and tritanopia.
