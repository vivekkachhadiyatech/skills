#!/usr/bin/env bash
set -uo pipefail
cd "$(dirname "$0")/.."
bash scripts/dmd.sh lint tests/fixtures/good-contrast.design.md; g=$?
bash scripts/dmd.sh lint tests/fixtures/bad-contrast.design.md; b=$?
if [ "$g" = 3 ] || [ "$b" = 3 ]; then echo "SKIP: @google/design.md CLI unavailable"; exit 0; fi
[ "$g" = 0 ] || { echo "FAIL: good fixture should lint clean"; exit 1; }
[ "$b" != 0 ] || { echo "FAIL: bad-contrast fixture must FAIL lint"; exit 1; }
echo "PASS: contrast gate is deterministic"

# jq-less fallback: simulate no-jq by running the grep branch directly against real CLI output
good_out=$(npx --yes @google/design.md@0.3.0 lint --format=json tests/fixtures/good-contrast.design.md 2>/dev/null || true)
bad_out=$(npx --yes @google/design.md@0.3.0 lint --format=json tests/fixtures/bad-contrast.design.md 2>/dev/null || true)
echo "$good_out" | grep -qi 'contrast ratio' && { echo "FAIL: good fixture triggered fallback contrast grep"; exit 1; }
echo "$bad_out" | grep -qi 'contrast ratio' || { echo "FAIL: bad-contrast fixture not caught by fallback grep"; exit 1; }
echo "PASS: jq-less fallback grep catches bad contrast, ignores good"
