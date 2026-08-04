# Live, requirement-first reference retrieval

The corpus is a **cache**, not the source. It is thin and skews to 2D product sites, so grounding a
build on it alone is why output reads generic. Ground every build in **current, best-in-class
exemplars chosen for THIS brief** — pulled live — then let the corpus supplement. "No named
reference" must never mean "build from memory."

This runs BEFORE `design-references:retrieve` (corpus) and feeds `design-references:synthesize`.

---

## 1. Infer the brief dimensions (from the prompt, before searching)
Extract, stating assumptions where the prompt is silent:
- **genre** — product-UI / marketing-site / landing / editorial / portfolio / dashboard
- **industry / domain** — fintech, aerospace, dev-tool, fashion, health, AI, …
- **mood** — e.g. quiet-luxury, brutalist, editorial, technical-HUD, playful, retro-futurist
- **motion-depth** — static · subtle reveals · scroll-scrubbed · cinematic loop · real-time 3D
- **era / signature** — 2025 Swiss-minimal, 90s-terminal, Y2K, print-editorial, …
- **layout-family** — split-hero, centered-hero, bento, sidebar-app, full-bleed-media

## 2. Derive 2–3 targeted queries
Combine `{industry} + {mood} + {genre}` with a gallery or a "best … {year}". Examples:
- `aerospace launch site design awwwards 2026`
- `quiet luxury fintech landing page inspiration`
- `brutalist portfolio site godly / land-book`
Good live gallery sources to search or fetch: **Awwwards, Godly, Land-book, Lapa Ninja, Mobbin
(app UI), SiteInspire, Httpster, Minimal.gallery**, plus **named studios** when the mood implies one
(Lusion, Active Theory, Cosmos, Locomotive, Basement, Studio Freight).

## 3. Pull them live (in priority order — do not stop at the first miss)
1. **Named reference in the brief** → `design-references:ingest <url>` (browser MCP) or `WebFetch <url>`.
2. **No name** → `WebSearch` the queries → pick the top 2–3 real exemplars that fit the brief →
   `WebFetch` each and extract per-axis (below). This is the primary path now, not a fallback.
3. **Corpus** → `design-references:retrieve` by the inferred tags to add on-file parents.

## 4. Extract per-axis (what to pull from each exemplar)
For each: **palette** (bg/surface/text/accent, warm/cool, chroma), **type** (families, weights,
display vs body, scale character), **layout/composition**, **imagery treatment** (photo/3D/illustration/
video, duotone, grain), **motion cues**, and the **one signature move** that makes it memorable.
Inspiration only — extract the axes, never clone assets/copy/layout.

## 5. Hand off to synthesize
Feed ≥2 real exemplars (live + optional corpus) to `design-references:synthesize`: each design axis →
a DIFFERENT parent, diverge, never clone. Provenance names which parent informed which axis + how it
diverged. **Fail loud** if you reached zero real references (ingest + WebFetch + WebSearch + corpus all
unavailable) — say so; do not silently build from memory.

## Notes
- Prefer 2–3 *diverse* exemplars over 5 similar ones — synthesis needs tension between parents.
- Record what was live-fetched vs corpus vs (worst case) unverified, so the provenance is honest.
- Placeholder/random stock imagery reads as unfinished — source domain-true imagery, not fillers.
