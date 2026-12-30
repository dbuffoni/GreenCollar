#!/usr/bin/env bash
# Automatic games with bots, in parallel: networked pairs (with a sync check) that leave at different exits, and one player alone.
# Usage: tests/play.sh [log_folder]
cd "$(dirname "$0")/.."; source "${ASSET_PIPELINE:-$HOME/Dev/AssetPipeline}/env.sh"
tests/smoke.sh || exit 1
D=${1:-$(mktemp -d)}; mkdir -p "$D"
G() { timeout 58 "$GODOT" --headless --path . -- "$@"; }
L=(0 1 1 111 191)                      # seconds of siege after which each pair takes the first lit exit
for n in 1 2 3 4; do
  G host port=2790$n bot leave=${L[$n]} speed=6 quit=318 >"$D/host$n" 2>&1 &
  { sleep 1; G join=127.0.0.1 port=2790$n bot leave=${L[$n]} speed=6 quit=306 >"$D/client$n" 2>&1; } &
done
for i in 1 2; do G solo bot leave=9999 speed=6 quit=$((290 + i * 15)) >"$D/solo$i" 2>&1 & done
wait
for f in "$D"/*; do echo "== $(basename "$f")"; grep -E 'OUTCOME|REPORT|SYNC|ERROR|REFUSED|at:' "$f" | sort | uniq -c | head -12; done
! grep -qE 'SCRIPT ERROR|failed=[1-9]|AMMO REFUSED' "$D"/* && [ "$(grep -l 'SYNC ok=[1-9]' "$D"/host* | wc -l)" = 4 ] && grep -q 'OUTCOME' "$D"/host* && echo 'GAMES OK' || { echo 'GAMES FAILED'; exit 1; }
