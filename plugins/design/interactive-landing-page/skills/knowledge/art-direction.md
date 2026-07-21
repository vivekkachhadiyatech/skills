# Art Direction — the five axes

Commit a DIRECTION before building. A DIRECTION takes a definite position on each axis and states the concrete token consequence. Generic output is what happens when every axis defaults; a distinctive page is a deliberate, coherent set of non-default choices.

## The five axes (pick a position + name the token consequence)
| Axis | Positions | Token consequence |
|------|-----------|--------------------|
| **Chroma** | achromatic ↔ mono-accent ↔ chromatic | how many hues; is color a signal or decoration |
| **Type** | mono-system ↔ mono-accent ↔ pure-sans | font pairing; where monospace appears |
| **Geometry** | sharp (0–2px) ↔ tuned (4–8px) ↔ pill (≥9999px) | radius scale |
| **Depth** | framed (hairline borders, ticks) ↔ flat ↔ floating (soft shadows, glass) | border/shadow language |
| **Temperature** | warm-black ↔ neutral ↔ cool | the exact bg/surface hex bias |

## Anti-default reject-list (do NOT ship these unjustified)
- Primary/accent in the AI-default cluster: `#2563EB`/`#3B82F6` blue, `#6366F1` indigo, `#7C3AED`/`#8B5CF6` purple. (The `quality-gate` anti-default guard flags these.)
- Blue→purple gradient headings. Rounded pills as the default button shape. Centered hero with a right-side UI panel as the *only* composition.
- Color used decoratively everywhere instead of as a restrained signal.

## Committing a DIRECTION
Produce a short DIRECTION artifact: the five axis positions, the resulting token set (bg/surface/text/accent hexes, radius, type pairing), a one-line signature move, and — when a reference was given — the provenance (which parent informed which axis, and how you DIVERGED). Feed the tokens through the anti-default guard before building.

## Worked example (InboxOS — "Signal Terminal")
Chroma: mono-accent (warm near-black + ONE phosphor mint `#6EE7B7`, color as signal). Type: mono-system (Inter headlines + Geist/IBM Plex Mono labels). Geometry: sharp (2px). Depth: framed (hairline borders + L-bracket ticks). Temperature: warm-black (`#0B0B0E`). Signature: mono eyebrow with a leading tick; active workflow node glows mint. Diverged from the reference: mint not the reference's accent, warm-black not pure black, own motif/copy/layout.
