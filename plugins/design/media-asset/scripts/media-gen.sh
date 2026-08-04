#!/usr/bin/env bash
# Minimal fal.ai generation wrapper. Reads FAL_KEY + MEDIA_ASSET_CONFIRM from env only.
# ponytail: one provider (fal.ai); add a --provider switch if a second backend is ever needed.
set -uo pipefail

type=""; prompt=""; aspect="16:9"; resolution="720p"
while [ $# -gt 0 ]; do
  case "$1" in
    --type|--prompt|--aspect|--resolution)
      [ $# -ge 2 ] || { echo "ERROR: $1 requires a value" >&2; exit 4; }
      case "$1" in
        --type) type="$2";;
        --prompt) prompt="$2";;
        --aspect) aspect="$2";;
        --resolution) resolution="$2";;
      esac
      shift 2;;
    *) echo "Unknown arg: $1" >&2; exit 4;;
  esac
done

case "$type" in image|video) ;; *) echo "ERROR: --type must be image|video" >&2; exit 4;; esac
[ -n "$prompt" ] || { echo "ERROR: --prompt required" >&2; exit 4; }

# Static price table (fal.ai, USD; from Rule-17 brief 2026-07). Estimate only — provider bills actual.
if [ "$type" = "image" ]; then est="~\$0.025 (Flux dev, 1 image)"; else est="~\$0.30/clip (Veo/Seedance 720p, ~5s)"; fi

# Fail-loud: no key → no spend, clear message, placeholder path.
if [ -z "${FAL_KEY:-}" ]; then
  echo "ERROR: FAL_KEY not set — cannot call provider. No spend occurred." >&2
  echo "Set FAL_KEY in your environment (never pass it as an argument)." >&2
  echo "placeholder://media-asset/${type}/$(echo "$prompt" | tr ' /' '__' | cut -c1-40).txt"
  exit 2
fi

# Hard spend gate: state estimate, require explicit confirmation.
if [ "${MEDIA_ASSET_CONFIRM:-}" != "1" ]; then
  echo "SPEND GATE: this will call fal.ai and incur cost. Estimated: $est." >&2
  echo "Re-run with MEDIA_ASSET_CONFIRM=1 to proceed. No spend occurred." >&2
  exit 3
fi

# Confirmed + key present: issue the request. (curl/jq required.)
if [ "$type" = "image" ]; then
  curl -sS -X POST "https://fal.run/fal-ai/flux/dev" \
    -H "Authorization: Key $FAL_KEY" -H "Content-Type: application/json" \
    -d "$(jq -n --arg p "$prompt" '{prompt:$p, image_size:"landscape_16_9", num_images:1}')"
else
  curl -sS -X POST "https://queue.fal.run/fal-ai/veo3.1" \
    -H "Authorization: Key $FAL_KEY" -H "Content-Type: application/json" \
    -d "$(jq -n --arg p "$prompt" --arg a "$aspect" --arg r "$resolution" \
          '{prompt:$p, aspect_ratio:$a, duration:"8s", resolution:$r}')"
  echo "NOTE: video is async — response contains a status_url to poll." >&2
fi
