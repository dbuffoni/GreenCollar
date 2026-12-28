#!/usr/bin/env bash
# Partite automatiche con i bot, in parallelo: 2 giocatori in rete (con controllo di sincronia) e resistenza da soli.
# Uso: tests/play.sh [cartella_log]
cd "$(dirname "$0")/.."; source "${ASSET_PIPELINE:-$HOME/Dev/AssetPipeline}/env.sh"
tests/smoke.sh || exit 1
D=${1:-$(mktemp -d)}; mkdir -p "$D"
G() { timeout 55 "$GODOT" --headless --path . -- "$@"; }
for n in 1 2 3 4; do
  G host port=2790$n bot leave=$((35 + n * 10)) speed=3 quit=132 >"$D/host$n" 2>&1 &
  { sleep 1.5; G join=127.0.0.1 port=2790$n bot leave=$((35 + n * 10)) speed=3 quit=124 >"$D/client$n" 2>&1; } &
done
for i in 1 2; do G solo bot leave=999 speed=3 quit=$((90 + i * 15)) >"$D/solo$i" 2>&1 & done
wait
for f in "$D"/*; do echo "== $(basename "$f")"; grep -E 'REPORT|SYNC|ERROR|at:' "$f" | sort | uniq -c | head -12; done
! grep -qE 'SCRIPT ERROR|falliti=[1-9]' "$D"/* && grep -q 'SYNC ok=[1-9]' "$D/host1" && echo 'PARTITE OK' || { echo 'PARTITE FALLITE'; exit 1; }
