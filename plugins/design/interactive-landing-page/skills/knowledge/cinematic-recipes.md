# Cinematic Recipes — the "looks expensive" tier

The single most reproducible way a landing page reads as a five-figure agency build (not
AI slop) is a **slow ambient loop behind a restrained glass hero + a display serif on a black
ground**. This file codifies that. Reach for it when the brief wants "premium / cinematic /
expensive / agency / editorial / launch-film" — not the default CSS or Lenis tiers.

The look comes from four levers, not from complexity. Change ONE and it reads as a new studio:
**the loop · the display face · the palette · the copy restraint.**

---

## Recipe A — Video-hero (cinematic loop)

A full-bleed slow loop behind a `.liquid-glass` nav + hero. Proven premium; dead simple.

### Structure
- Section shell: `position: relative; overflow: hidden; background:#000` (black kills the white
  flash before the loop paints — non-negotiable).
- **The loop**, full-bleed `object-cover`, `z-0`, ONE of:
  - **AI video** (preferred for photoreal): `<video autoplay muted loop playsinline>`. All four
    attributes are required or it won't autoplay on mobile. Source via `media-asset:generate`
    (a 5s seamless loop, slow + subtle motion, identical first/last frame → invisible seam).
    Compress (≤2–3 MB, H.264/webm), poster frame for first paint.
  - **Self-contained canvas loop** (preferred for zero-asset / reliability): slow additive
    gradient blobs or a flow-field on black — see the LUMEN proto. No external file, no CORS,
    reduced-motion-safe. Use when the artifact must stand alone or AI-video budget is off.
- **Scrim** over the loop so text stays legible: a radial vignette + bottom `linear-gradient`
  to `#000`. Without it the copy fights the loop.
- **Content layer** `z-2`, centered, minimal: eyebrow (mono/uppercase, wide tracking) → display
  serif headline → one-line sub → glass email-capture or single CTA. Nothing else in the first view.

### The liquid-glass recipe (nav pill, capture, cards)
```css
.glass { position: relative; overflow: hidden; background: rgba(255,255,255,0.02);
  backdrop-filter: blur(6px); -webkit-backdrop-filter: blur(6px);
  box-shadow: inset 0 1px 1px rgba(255,255,255,0.12); border-radius: 999px; }
.glass::before { content:''; position:absolute; inset:0; border-radius:inherit; padding:1.4px;
  background: linear-gradient(180deg, rgba(255,255,255,.5) 0%, rgba(255,255,255,.15) 20%,
    rgba(255,255,255,0) 42%, rgba(255,255,255,0) 60%, rgba(255,255,255,.15) 80%, rgba(255,255,255,.5) 100%);
  -webkit-mask: linear-gradient(#fff 0 0) content-box, linear-gradient(#fff 0 0);
  -webkit-mask-composite: xor; mask-composite: exclude; pointer-events:none; }
```
The `::before` masked gradient border is what makes it read as real glass, not a flat blur.

### Type
Display serif is the premium tell. **Instrument Serif** (free, Google) is the go-to; alternatives:
Fraunces, PP Editorial, GT Sectra, Ogg-like. Body/nav stay a neutral sans (Inter/system). Headline
`font-weight:400`, tight leading (~0.98), one italic word for emphasis (`<em>`). Do NOT set the
headline in the body sans — that alone is what makes most AI output look generic.

### Swap-the-vibe levers (same build, new studio)
1. **The loop** — petals / liquid-light / slow fog / drifting particles / nebula sets the entire mood.
2. **The display face** — a different serif instantly reads as a different brand.
3. **The palette** — text / border / button-fill; restrained (near-mono + one accent) beats rainbow.

### Pre-ship checklist
- [ ] Section bg is black (no white flash before the loop)
- [ ] Video: all four attrs (`autoplay muted loop playsinline`); loop seam invisible; ≤3 MB; poster set
- [ ] Canvas loop: `prefers-reduced-motion` renders a static frame (no RAF)
- [ ] Scrim present — headline passes contrast over the brightest loop frame (delegate to `quality-gate:gate`)
- [ ] Tested on a real phone, not just desktop
- [ ] The hero says ONE thing; no feature-card grid in the first view

---

## Recipe B — Scroll-linked image sequence (the "$5k scroll")

Apple-style: scrolling scrubs a frame-by-frame sequence (product assembles / camera flies). It is a
**canvas painted with pre-rendered stills mapped to scroll position — NOT `<video>` playback** (video
can't scrub reliably). This is a `landing-page` recipe (pre-rendered), distinct from `landing-3d`
(real-time WebGL).

### Pipeline
1. **Generate frames** — AI (via `media-asset:generate`): a start and end frame whose prompts are
   *word-for-word identical except the one thing that changes* (assembled ↔ exploded), so subject,
   camera, and lighting stay locked. Interpolate the in-betweens (Flow "frames-to-video" or similar),
   then export to a numbered image sequence (~30 fps → 60–120 JPGs).
2. **Preload + paint** — load the frames into an array; draw the current one to a `<canvas>`; advance
   only on integer frame change (the `FrameScrubber` pattern). Guard un-loaded frames; show a poster
   until frame 0 is ready.
3. **Drive with scroll** — GSAP `ScrollTrigger` (pin the canvas, `scrub: true`) OR a plain passive
   scroll listener mapping `progress → Math.round(p*(n-1))`. Route the animation judgment through
   `interaction-motion:motion`; pinning uses the Lenis+GSAP tier from `motion-recipes.md`.

### Guardrails
- **Weight**: 60–120 stills, compressed (≤~2 MB total, webp), lazy-decoded — or it tanks LCP.
- **Fallback**: `prefers-reduced-motion` / slow connection → show a single static hero frame + the
  labels, no scrub. Never a blank canvas.
- **Mobile**: fewer frames or a static frame; decode is expensive on low-end devices.
- Frames are pre-rendered assets — do NOT stand up a WebGL canvas for this (that's `landing-3d`, and
  a fixed cinematic that could be a sequence should NOT be real-time 3D).

---

## When NOT to use this tier
- A product UI / dashboard / docs site — cinematic loops there are decoration and hurt usability.
- Anything where the loop would carry no meaning (a loop with no domain link is a trope; ground it in
  the brand's world — see `three-3d-craft.md` § anti-trope for the same discipline).
- If perf budget can't hold the asset weight and there's no reduced-motion/poster fallback.

## Sources
- "Cinematic sites in ten minutes" (@janustiu) — video-hero + liquid-glass + swap-vibe method, re-expressed.
- cindyzhu.com.au "$5k scroll animation" — scroll-linked image-sequence pipeline, re-expressed.
- LUMEN proto (`~/Downloads/cinematic-hero-proto`) — self-contained canvas-loop validation of Recipe A.
- Recipes are technique, not assets: generate/own the loop + frames; never hotlink someone's work.
