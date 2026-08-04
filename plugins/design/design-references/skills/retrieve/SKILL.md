---
name: retrieve
description: "Use to pull a relevant shortlist of design references from the corpus for a build — filter by tags (industry, product-type, style, mood, density, motion) then pick the top few to draw ideas from. Returns references across MULTIPLE sources for blending (never a single-brand match). Called by ui-design and interactive-landing-page."
---

Read `../knowledge/references/INDEX.md` (the full distilled corpus is at `../knowledge/references/full.md`).

## Filter

Extract the tag axes from the caller's request (industry, product-type, style, mood, era, motion-intensity, density). Deterministically narrow the corpus: keep only entries whose documented character matches at least one of the caller's tags. If the match set is larger than 8, tighten by requiring 2+ matching axes. If the match set is smaller than 3, relax by dropping the weakest axis. Never filter to a single brand.

Tag reference (from `INDEX.md`):

```
industry: fintech | dev-tool | media | e-commerce | automotive | ai | hospitality | ...
product-type: dashboard | landing | docs | marketplace | player | launcher | ...
style: minimal | editorial | bold | brutalist | glassmorphic | flat | ...
mood: trust | playful | elite | energetic | calm | clinical | warm | ...
era: 2000s | 2010s | 2020s | timeless
motion-intensity: none | subtle | moderate | heavy
density: sparse | comfortable | dense
```

If a tag is absent from the request, skip that axis — don't default-filter on it.

## Select

From the filtered shortlist, use model judgment to pick **3–5 entries across different sources** — never all from the same aesthetic family (e.g., don't return Linear + Vercel + Supabase if all three are dark-minimal dev tools when warmer options exist in the shortlist). Prefer breadth of distinct ideas:

- At least one entry should diverge from the obvious primary match to introduce contrast.
- Diversity across: palette temperature (dark vs. light), density, motion intensity.
- Exclude entries that are near-duplicates of each other in character.

If the filtered set has fewer than 3 options, pull the closest non-matching entries from the full corpus to reach 3, noting why they were added.

## Output

Return a numbered list — one entry per reference — with:

1. **Brand name** — one-line vibe (from the index)
2. **Matched tags** — which axes matched the request
3. **Idea to extract** — the specific design move the caller should borrow from this reference (not the whole aesthetic — one concrete thing: a color pairing, a motion pattern, a density choice, a typographic move)

Example format:

```
1. **Stripe** — Fintech trust, cool white canvas, tight prose
   Matched: industry=fintech, mood=trust, density=comfortable
   Extract: gradient-mesh hero behind white card content; animated gradient on CTA hover

2. **PostHog** — Data-tool playful, cream base, warm dashboard density
   Matched: product-type=dashboard, mood=playful
   Extract: warm off-white surface instead of cold gray to soften data density

3. **Wise** — International fintech, forest green + lime accent, pill CTAs
   Matched: industry=fintech, style=bold
   Extract: pill-shaped CTA in a high-contrast accent color as the single loudest element
```

The caller extracts one distinct idea from each and blends them — the output should make that extraction obvious.
