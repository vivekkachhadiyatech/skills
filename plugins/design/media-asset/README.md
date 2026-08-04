# media-asset (OPTIONAL, paid)

AI image/video generation behind one self-serve provider wrapper. **Nothing in the suite depends on this plugin** — it is additive and isolated.

## Skill

- `generate` — intake → hard spend gate (states estimated cost, refuses to spend without `MEDIA_ASSET_CONFIRM=1`) → provider wrapper (fal.ai) → fail-loud + placeholder when `FAL_KEY` is absent.

## Provider

Default: **fal.ai** (`Authorization: Key $FAL_KEY`; Flux image, Veo/Seedance video). Swappable — Replicate / Google Veo-Imagen / Runway shapes documented in `skills/knowledge/provider-matrix.md`.

## Safety

- **No key handling by the agent.** The wrapper reads `FAL_KEY` from the environment. Get your key from the provider; the agent never sees, asks for, or stores it.
- **Hard spend gate.** No paid request fires without a stated cost estimate and explicit `MEDIA_ASSET_CONFIRM=1`.
- **Fail-loud.** No key → no spend, a clear message, and a placeholder path. Never fabricates a result.
