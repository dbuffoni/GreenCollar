#!/usr/bin/env bash
# A few tests at the same time. Usage: tests/one.sh backpack ammo "gadgets a" ...
cd "$(dirname "$0")/.."; source "${ASSET_PIPELINE:-$HOME/Dev/AssetPipeline}/env.sh"
D=$(mktemp -d); trap 'rm -rf "$D"' EXIT
for t in "$@"; do set -- $t; n=$1; shift; f=tests/test_$n.gd; [ -f "$f" ] || f=tests/$n.gd
  timeout 90 "$GODOT" --headless --fixed-fps 60 --path . -s "res://$f" -- "$@" >"$D/$n$*" 2>&1 & done; wait
for f in "$D"/*; do echo "== $(basename "$f")"; grep -v '^Godot Engine\|^$' "$f" | head -${LINES_EACH:-400}; done
