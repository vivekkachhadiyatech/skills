---
name: generate
description: "OPTIONAL, paid. Generate an AI image or video via one self-serve provider (fal.ai) behind a hard spend gate. States estimated cost and refuses to spend without explicit confirmation; fails loud with a placeholder when no key is present. The agent never handles the API key."
---

# Generate

Generate AI image/video. Knowledge lives in `../knowledge/`. **This is paid and optional — nothing depends on it.**

**The default premium HERO visual, not just an add-on.** Per `interactive-landing-page/skills/knowledge/asset-pipeline.md`, a generated render is the tier-1 default hero visual for a flagship brief with no real assets — stock reads generic (~12 stock motifs) and shows recognizable faces/watermarks. When a `landing-page`/`landing-3d` build needs a hero image, key-art, texture, or matcap and the spend gate is approved, this is the first choice, ahead of stock. (Spend declined → the build falls back down the asset hierarchy and flags stock as the ceiling.)

**Feeds the cinematic tier.** `interactive-landing-page`'s `cinematic-recipes.md` consumes assets from here: a **5s seamless loop** (slow, subtle, identical first/last frame → invisible seam) for the video-hero, or a **start/end frame pair** (word-for-word identical prompts except the one changing element) to interpolate into the scroll image-sequence. When a landing build asks for a cinematic loop or scroll-sequence and the spend gate is approved, shape the prompt for those constraints. (A self-contained canvas loop is the free fallback when spend is declined.)

---

## 1. Intake

Confirm: type (image/video), the prompt intent, aspect/resolution, and where the asset will be used. Shape the prompt using `../knowledge/prompt-formula.md`. Do not proceed on a vague prompt.

## 2. Key handling — never by the agent

The wrapper reads `FAL_KEY` from the environment. **Do not ask the user to paste a key into chat, do not read it, do not store it.** If the user needs to set it, tell them to export `FAL_KEY` in their shell (get it from fal.ai).

## 3. Spend gate — hard

Invoke the wrapper WITHOUT confirmation first to surface the cost estimate:
```
../../scripts/media-gen.sh --type <image|video> --prompt "<shaped prompt>" [--aspect 16:9] [--resolution 720p]
```
It will print the estimate and exit 3. Relay the estimate to the user and get explicit go-ahead. Only then re-run with `MEDIA_ASSET_CONFIRM=1` prepended. Never set `MEDIA_ASSET_CONFIRM=1` on the user's behalf without their confirmation.

## 4. Fail-loud

If the wrapper exits 2 (no key), report that plainly, surface the placeholder path it emitted, and stop. Do NOT fabricate an image/video or pretend one was generated. If `curl`/`jq` are missing, say so.

## 5. Output

- The provider response (image URL(s), or the video status_url to poll) — quoted from the wrapper, not invented.
- For video, note it's async and needs polling.
- Always mention the actual spend was the user's confirmed request; the estimate was pre-call.

## Provider swap

Default is fal.ai. To use Replicate/Gemini/Runway, see `../knowledge/provider-matrix.md` and adjust only the wrapper's endpoint + body.
