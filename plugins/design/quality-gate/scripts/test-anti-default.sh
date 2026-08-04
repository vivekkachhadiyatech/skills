#!/usr/bin/env bash
set -uo pipefail
cd "$(dirname "$0")/.."
bash scripts/anti-default.sh tests/fixtures/default-blue.tokens.css >/dev/null 2>&1; d=$?
bash scripts/anti-default.sh tests/fixtures/mint.tokens.css >/dev/null 2>&1; m=$?
fail=0
[ "$d" = 1 ] || { echo "FAIL: default-blue fixture must exit 1 (got $d)"; fail=1; }
[ "$m" = 0 ] || { echo "FAIL: mint fixture must exit 0 (got $m)"; fail=1; }
# bad args
bash scripts/anti-default.sh >/dev/null 2>&1; [ $? = 2 ] || { echo "FAIL: no-arg must exit 2"; fail=1; }
# override: a default color WITH an anti-default-ok marker passes
tmp=$(mktemp); printf ':root{--primary:#2563EB;} /* anti-default-ok: brand mandates this blue */\n' > "$tmp"
bash scripts/anti-default.sh "$tmp" >/dev/null 2>&1; [ $? = 0 ] || { echo "FAIL: anti-default-ok override must pass"; fail=1; }
rm -f "$tmp"
[ $fail = 0 ] && echo "PASS: anti-default guard flags default cluster, passes mint + override"
exit $fail
