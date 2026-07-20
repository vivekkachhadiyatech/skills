#!/usr/bin/env bash
set -uo pipefail

# ponytail: thin npx wrapper; exit 3 = CLI unavailable (caller must SKIP, not treat as pass)
# For `lint`, contrast warnings are promoted to errors (exit 1) so the gate is deterministic.
PINNED="@google/design.md@0.3.0"

if ! command -v npx &>/dev/null; then
  echo "DMD_UNAVAILABLE" >&2
  exit 3
fi

if [ "${1:-}" = "lint" ]; then
  output=$(npx --yes "$PINNED" lint --format=json "${@:2}" 2>/dev/null) || {
    code=$?
    [ "$code" -le 1 ] && { echo "$output"; exit "$code"; }
    echo "DMD_UNAVAILABLE" >&2
    exit 3
  }
  echo "$output"
  # treat contrast warnings as gate failures
  echo "$output" | grep -q 'contrast ratio' && exit 1
  exit 0
fi

npx --yes "$PINNED" "$@"
code=$?
[ "$code" -le 1 ] && exit "$code"
echo "DMD_UNAVAILABLE" >&2
exit 3
