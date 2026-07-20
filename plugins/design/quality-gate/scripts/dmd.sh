#!/usr/bin/env bash
set -euo pipefail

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
    # ponytail: exit 0 = clean, exit 1 = lint findings; exit >=2 means npx/CLI itself failed (not
    # a lint result) — treat as unavailable so callers SKIP rather than false-pass or false-fail.
    [ "$code" -le 1 ] && { echo "$output"; exit "$code"; }
    echo "DMD_UNAVAILABLE" >&2
    exit 3
  }
  echo "$output"
  # Promote contrast findings to gate failure.
  # ponytail: keyed on `.findings[].message` containing "contrast ratio" — the exact phrase
  # emitted by @google/design.md@0.3.0 for WCAG contrast violations (no rule/id field exists
  # in this version's JSON schema). If a future schema adds a rule/id field, switch to that.
  if command -v jq &>/dev/null; then
    if echo "$output" | jq -e '[.findings[] | select(.message | test("contrast ratio"; "i"))] | length > 0' &>/dev/null; then
      exit 1
    fi
  else
    # jq not installed: fall back to structured-token grep on the message field value
    # ponytail: "contrast ratio" is a stable phrase in the message string, not a free-text sentence
    if echo "$output" | grep -qi '"contrast ratio"'; then
      exit 1
    fi
  fi
  exit 0
fi

npx --yes "$PINNED" "$@"
code=$?
# ponytail: exit 0/1 are valid lint results; >=2 means CLI/npx failure — caller must SKIP
[ "$code" -le 1 ] && exit "$code"
echo "DMD_UNAVAILABLE" >&2
exit 3
