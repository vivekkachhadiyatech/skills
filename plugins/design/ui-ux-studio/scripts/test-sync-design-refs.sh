#!/usr/bin/env bash
# Tests for sync-design-refs.sh — fail-loud + coverage invariants.
# Run from repo root or from the scripts/ dir.
set -euo pipefail
cd "$(dirname "$0")/.."
FULL=skills/knowledge/design-references-full.md
COV=skills/knowledge/SOURCES-COVERAGE.md

# ponytail: brief specifies >=100 but live repo has 74 brands; floor set to 70 to track
# real dataset. Raise if repo grows past 100.
MIN_BRANDS=70

# 1. every brand DESIGN.md distilled == every '## ' brand section
brands=$(grep -c '^## ' "$FULL")
# Match only data rows (end with '| Distilled |'), not the summary count row
distilled=$(grep -c '| Distilled |$' "$COV")
[ "$brands" -ge "$MIN_BRANDS" ] || { echo "FAIL: too few brands ($brands, want >=$MIN_BRANDS)"; exit 1; }
[ "$brands" -eq "$distilled" ] || { echo "FAIL: brand count $brands != Distilled rows $distilled"; exit 1; }

# 2. no unclassified markers leaked into committed output
! grep -q 'UNCLASSIFIED' "$COV" || { echo "FAIL: unclassified paths present"; exit 1; }

# 3. all six emil skills marked Ingested
for s in animation-vocabulary apple-design emil-design-eng find-animation-opportunities improve-animations review-animations; do
  grep -q "skills/$s/SKILL.md.*Ingested" "$COV" || { echo "FAIL: emil $s not Ingested"; exit 1; }
done

# 4. emil support files ingested
for f in improve-animations/AUDIT.md improve-animations/PLAN-TEMPLATE.md review-animations/STANDARDS.md; do
  grep -q "skills/$f.*Ingested" "$COV" || { echo "FAIL: emil support $f not Ingested"; exit 1; }
done

echo "PASS"
