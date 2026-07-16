#!/usr/bin/env bash
# One-time per clone: route git hooks to the tracked .githooks/ dir so the Rule 14
# guard is active. git won't auto-set local config on clone, hence this step.
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"
git config core.hooksPath .githooks
chmod +x .githooks/* 2>/dev/null || true

echo "✓ git hooks enabled (core.hooksPath=.githooks)."
echo "  Commits to main/master now require ALLOW_MAIN_COMMIT=1 (Rule 14)."
