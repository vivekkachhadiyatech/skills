#!/usr/bin/env bash
# Install these agent rules into the current repo for a chosen tool (Linux/macOS).
# Enables the Rule 14 commit guard, then COPIES the master RULES.md to the tool's rules
# file (CLAUDE.md for Claude Code; AGENTS.md for Codex/Cursor/Antigravity). If that file
# already exists with different content, you're asked before it is overwritten.
# Usage: ./scripts/install.sh [claude|codex|cursor|antigravity|all]
#        FORCE_OVERWRITE=1 ./scripts/install.sh codex   # non-interactive overwrite
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

if [ ! -f RULES.md ]; then
  echo "✗ RULES.md not found in repo root. Copy the bundle in first:" >&2
  echo "    cp -R RULES.md .githooks scripts docs <this-repo>/" >&2
  exit 1
fi

# 1) Rule 14 commit guard
"$(dirname "$0")/setup-hooks.sh"

# 2) Which tool?
tool="${1:-}"
if [ -z "$tool" ]; then
  echo ""
  echo "Which agent tool? (rules live in RULES.md; it's copied to the tool's file)"
  echo "  1) Claude Code   2) Codex   3) Cursor   4) Antigravity   5) all"
  printf "Choice [5]: "
  read -r choice
  case "${choice:-5}" in
    1) tool=claude ;; 2) tool=codex ;; 3) tool=cursor ;; 4) tool=antigravity ;; *) tool=all ;;
  esac
fi

# Copy RULES.md → the tool's file. If the target exists and differs, confirm before
# overwriting (default: keep existing). Non-interactive: skip unless FORCE_OVERWRITE=1.
copy_tool() {
  local target="$1"
  if [ -e "$target" ]; then
    if cmp -s RULES.md "$target"; then
      echo "  $target already matches RULES.md — nothing to do."
      return
    fi
    local ans
    if [ -t 0 ]; then
      printf "  %s exists and differs from RULES.md. Overwrite it? [y/N]: " "$target"
      read -r ans
    else
      ans="${FORCE_OVERWRITE:-n}"
    fi
    case "$ans" in
      y|Y|yes|1)
        cp RULES.md "$target"
        echo "  $target overwritten from RULES.md" ;;
      *)
        echo "  skipped $target — kept existing content (review and merge manually)" ;;
    esac
  else
    cp RULES.md "$target"
    echo "  $target created from RULES.md"
  fi
}

case "$tool" in
  claude)                    copy_tool CLAUDE.md ;;
  codex|cursor|antigravity)  copy_tool AGENTS.md ;;
  all)                       copy_tool CLAUDE.md; copy_tool AGENTS.md ;;
  *) echo "✗ Unknown tool '$tool' (use: claude|codex|cursor|antigravity|all)" >&2; exit 1 ;;
esac

echo "✓ Installed for: $tool"
echo "  Edit rules in RULES.md, then re-run this script to push changes to the tool file."
echo "  Verify: on main, 'git commit' is blocked; on a feature branch it's allowed."
