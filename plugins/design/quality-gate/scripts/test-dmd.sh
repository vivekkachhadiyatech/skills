#!/usr/bin/env bash
set -uo pipefail
cd "$(dirname "$0")/.."
bash scripts/dmd.sh lint tests/fixtures/good-contrast.design.md; g=$?
bash scripts/dmd.sh lint tests/fixtures/bad-contrast.design.md; b=$?
if [ "$g" = 3 ] || [ "$b" = 3 ]; then echo "SKIP: @google/design.md CLI unavailable"; exit 0; fi
[ "$g" = 0 ] || { echo "FAIL: good fixture should lint clean"; exit 1; }
[ "$b" != 0 ] || { echo "FAIL: bad-contrast fixture must FAIL lint"; exit 1; }
echo "PASS: contrast gate is deterministic"
