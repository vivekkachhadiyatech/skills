# Anti-slop detector — the AI-generated-UI tells

"Feels AI-generated" is not vague — it has recognizable tells. This checklist catches them.
Unlike the adversarial pass (which REFUTES overstated findings), the anti-slop pass HUNTS for
distinctiveness failures the scorecard can miss: work that is technically clean but templated.

Run it as its own pass in `critique`. Each tell present = a finding (Major if it defines the
first viewport; Minor otherwise). A design tripping **3+ tells** should not score above the low-80s
regardless of clean contrast/spacing — it reads as generated.

## Structural / layout tells
- **Hero + 3 feature cards + CTA band + footer** — the default AI page skeleton. One focal idea beats a card grid.
- **Everything centered** — centered hero, centered sections, symmetric everything. No asymmetry, no tension.
- **Uniform section rhythm** — every section same height/padding, same heading size, same 3-column grid.
- **No signature move** — nothing memorable; you couldn't describe it in one sentence to a friend.
- **Bento grid for its own sake** — boxes with no hierarchy, filler stats, icon-label-blurb triplets.

## Composition / art-direction tells (the "clean but not premium" ceiling — see `interactive-landing-page/knowledge/cinematic-art-direction.md`)
- **One-note tone** — a long page where every section is the same luminance (e.g. 11 near-black sections). No tonal rhythm reads as a flat template no matter how good the finish. Premium alternates dark drama with a bright/high-key beat.
- **Uniform section shape** — the same eyebrow→rule→headline→lede→image template repeated every section. A different composition per beat is what separates cinematic from stacked.
- **No signature moment** — on a flagship brief, if nothing scrubs / pins / moves / takes the breath (just fade-ups), it's a brochure. **For a cinematic/flagship brief, absence of a signature moment is a Major finding and caps Craft & Finish.**
- **Image as decoration** — the product photo sits behind text under a scrim, dark-on-dark and murky, not spotlit/separated or composed with the type. The subject must be the lit hero, not wallpaper.

## Color / surface tells
- **Default indigo/violet** (`#6366F1`, `#7C3AED`, `#8B5CF6`, `#2563EB`) as primary/accent — the single most common tell. (Deterministic — `quality-gate:gate` anti-default flags this; cite it.)
- **Purple→blue gradient** on hero text or buttons; generic glassmorphism everywhere.
- **Flat, evenly-lit, no depth** — or the opposite, drop-shadows on everything.

## Type tells
- **Body sans as the display face** — headline set in Inter/Geist at a bigger size, no display type. A distinctive display face (serif or otherwise) is the fastest premium signal.
- **Single family, single weight range** — no pairing, no contrast between display and body.
- **Timid scale** — H1 barely larger than body; no confident large type.

## Content / imagery tells
- **Placeholder / random stock** — picsum, lorem, generic Unsplash "team meeting"; imagery not domain-true.
- **Emoji bullets / emoji section icons**; "Lorem"-flavored marketing copy ("Empower your workflow").
- **Fake logos / generic testimonials** with no specificity.

## Motion tells
- **Everything fades-up-on-scroll** with the same duration/delay; no purpose, no restraint.
- **No motion at all** where the genre expects it, or motion that doesn't reinforce meaning.

## The one-line test
> Could a competent dev produce this from the prompt in 20 minutes with a default component kit?
> If yes → it's slop. What's the ONE thing here that a template can't reproduce?

If there is no answer to the second question, the distinctiveness finding is a **Blocker for a
premium brief** — surface it plainly and point at the fix (a signature move + a display face + a
domain-true palette/imagery, per `interactive-landing-page/knowledge/cinematic-recipes.md` and the
live references).
