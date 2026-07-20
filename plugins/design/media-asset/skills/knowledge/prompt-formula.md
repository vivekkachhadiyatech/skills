# Prompt Formula

## Image (Flux)

`[subject] + [composition/shot] + [style/medium] + [lighting] + [color/mood] + [detail/quality]`. Concrete nouns over adjectives; name the shot (e.g. "3/4 product shot, seamless studio backdrop"). One idea per generation; iterate seeds rather than cramming.

## Video (Seedance / Veo formula)

`[scene + subject] + [subject action] + [camera movement] + [atmosphere/lighting] + [duration feel]`. Keep camera moves explicit and singular ("slow dolly-in", not "dynamic cinematic camera"). For product/hero loops, prefer `camera_fixed` or a single slow move; avoid cut-heavy prompts — single-shot reads cleaner as a background.

## Landing-page use

Hero/background video: 5–8s, single slow camera move, muted, loopable. Generate at the aspect the hero needs (`16:9` desktop, consider a `9:16` variant). Always keep a static poster image (first frame) for reduced-motion + poster fallback.

## Sources

- Seedance prompt formula (MIT, re-expressed); provider prompt guides.
