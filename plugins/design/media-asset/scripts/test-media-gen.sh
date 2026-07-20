#!/usr/bin/env bash
# Self-check for media-gen.sh guard paths — runs WITHOUT any network call or key.
set -uo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
gen="$here/media-gen.sh"
fail=0
check() { if eval "$2"; then echo "PASS: $1"; else echo "FAIL: $1"; fail=1; fi; }

# 1. Bad args → exit 4
( unset FAL_KEY; "$gen" --type bogus --prompt x >/dev/null 2>&1 ); rc=$?
check "bad --type exits 4" "[ $rc -eq 4 ]"

# 2. Missing key → exit 2, fail-loud, emits a placeholder path, spends nothing
out=$( FAL_KEY="" MEDIA_ASSET_CONFIRM=1 "$gen" --type image --prompt "a cat" 2>&1 ); rc=$?
check "no key exits 2" "[ $rc -eq 2 ]"
check "no key message is loud" 'echo "$out" | grep -qi "FAL_KEY"'
check "no key emits placeholder" 'echo "$out" | grep -qi "placeholder"'

# 3. Key present but not confirmed → exit 3, states an estimate, spends nothing
out=$( FAL_KEY="dummy" "$gen" --type image --prompt "a cat" 2>&1 ); rc=$?
check "unconfirmed exits 3" "[ $rc -eq 3 ]"
check "unconfirmed states estimate" 'echo "$out" | grep -qi "estimated"'
check "unconfirmed requires confirm" 'echo "$out" | grep -q "MEDIA_ASSET_CONFIRM"'

# 4. Key never leaked to output on any guard path
check "key never echoed" '! echo "$out" | grep -q "dummy"'

# 5. Trailing flag with no value → exit 4, does not hang (10s timeout guard)
if command -v timeout >/dev/null 2>&1; then TO="timeout 10"; else TO=""; fi
( unset FAL_KEY; $TO "$gen" --type >/dev/null 2>&1 ); rc=$?
check "trailing flag no value exits 4 (no hang)" "[ $rc -eq 4 ]"

exit $fail
