# Provider Matrix

Default provider: **fal.ai** — single `Authorization: Key $FAL_KEY` auth, self-serve, global, covers image + video (and reaches Seedance models). The wrapper (`scripts/media-gen.sh`) targets it.

| Provider | Auth | Image | Video | Notes |
|----------|------|-------|-------|-------|
| **fal.ai** (default) | `Authorization: Key $FAL_KEY` | `POST https://fal.run/fal-ai/flux/dev` | `POST https://queue.fal.run/fal-ai/veo3.1` (async, poll) | Self-serve, global. **Seedance 2.0** (ByteDance text-to-video) reachable here: `fal-ai/bytedance/seedance-2.0/text-to-video` (verified 2026, fal.ai model page) — set as the wrapper's video model when a Seedance look is wanted. |
| Replicate | `Authorization: Bearer r8_…` | `POST /v1/predictions` `{version, input}` | same uniform endpoint, poll | Documented pricing; one uniform endpoint for everything. |
| Google Veo/Imagen (Gemini API) | `x-goog-api-key: $GEMINI_API_KEY` | `imagen-4.0-generate-001:predict` (Imagen retires 2026-08-17 → `gemini-2.5-flash-image`) | `veo-3.1-generate-preview:predictLongRunning`, poll | Not Vertex-only. |
| Runway | `Authorization: Bearer` + `X-Runway-Version: 2024-11-06` | — | `POST /v1/text_to_video`, `ratio` in pixels (`"1280:768"`) | Gen-4 Turbo $0.05/sec. |

## Gating notes (why not Seedance-official / Higgsfield)

- **Seedance official** (Volcengine / BytePlus): region-gated to China / enterprise KYC / individual intl access unverified. Not self-serve.
- **Higgsfield**: has a key-based REST API but no first-party-documented raw HTTP contract (SDK abstracts it); MCP path is account/browser-auth. Weaker for a documented wrapper — reach Higgsfield-style camera-motion video via fal.ai/Replicate models instead unless the user specifically has Higgsfield access.
- **Pre-rendered scroll video** (the `scroll-world` / "cinematic scroll" pattern): generate the clip HERE (fal.ai/Seedance/Veo), then hand the video file to `interactive-landing-page:landing-page` to scrub on scroll. Do NOT stand up a WebGL canvas for it — that's `landing-3d`, which is real-time only.

To swap providers, change only the endpoint + body in `scripts/media-gen.sh` (the caller-split keeps the skill unchanged).

## Sources

- Rule-17 verification brief (2026-07); provider docs (fal.ai, Replicate, Google Gemini API, Runway).
- Seedance 2.0 on fal.ai: [fal.ai/models/bytedance/seedance-2.0/text-to-video/api](https://fal.ai/models/bytedance/seedance-2.0/text-to-video/api) (verified 2026).
- oso95/scroll-world (MIT) — swappable-backend caller-split; pre-rendered scroll-video pattern.
