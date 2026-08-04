#!/usr/bin/env bash
# Deterministic anti-default palette guard. Flags the AI-default blue/purple cluster used as
# a primary/accent token, and pill radii, unless an `anti-default-ok` justification marker is present.
# exit 0 clean · 1 default cluster is a primary/accent · 2 bad args.
set -uo pipefail

file="${1:-}"
[ -n "$file" ] && [ -f "$file" ] || { echo "usage: anti-default.sh <css|design.md>" >&2; exit 2; }

# Justification override: a build may keep a default color if it explicitly says why.
if grep -qi 'anti-default-ok' "$file"; then
  echo "anti-default: override marker present — skipping (justified)."
  exit 0
fi

python3 - "$file" <<'PY'
import sys, re, colorsys
f = sys.argv[1]
text = open(f, encoding="utf-8", errors="ignore").read()

def hsl(hex6):
    r=int(hex6[0:2],16)/255; g=int(hex6[2:4],16)/255; b=int(hex6[4:6],16)/255
    h,l,s = colorsys.rgb_to_hls(r,g,b)
    return h*360, s, l

# Candidate primary/accent color assignments: --primary/--accent CSS props OR primary:/accent: YAML.
cand = []
for m in re.finditer(r'--(?:primary|accent)[\w-]*\s*:\s*(#[0-9a-fA-F]{6})', text):
    cand.append(m.group(1)[1:])
for m in re.finditer(r'(?:^|\n)\s*(?:primary|accent)\w*\s*:\s*"?(#[0-9a-fA-F]{6})"?', text):
    cand.append(m.group(1)[1:])

flagged = []
for hx in cand:
    h,s,l = hsl(hx)
    # AI-default band: blue→purple hue 205–270, vivid saturation, mid lightness.
    if 205 <= h <= 270 and s >= 0.45 and 0.35 <= l <= 0.72:
        flagged.append(f"#{hx.upper()} (hue {h:.0f}°, sat {s:.2f}, light {l:.2f}) — AI-default blue/purple as primary/accent")

# Pill radii on interactive elements / radius tokens.
pills = re.findall(r'border-radius\s*:\s*(?:9999px|50%|999rem)', text)
radius_pill_tokens = re.findall(r'--radius[\w-]*\s*:\s*9999px', text)

if flagged:
    print("ANTI-DEFAULT: primary/accent uses the generic AI blue/purple cluster:")
    for x in flagged: print("  -", x)
    print("Pick a divergent accent, or add `anti-default-ok: <reason>` if the brand truly mandates it.")
if pills or radius_pill_tokens:
    print(f"NOTE: {len(pills)+len(radius_pill_tokens)} pill-radius (9999px/50%) usage(s) — sharp/tuned corners read less generic.")

sys.exit(1 if flagged else 0)
PY
