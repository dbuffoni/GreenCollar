#!/usr/bin/env bash
# Una partita di rete a 4 bot nello stesso computer; ogni copia controlla di vedere lo stesso mondo di chi ospita. Uso: tests/four.sh [cartella]
cd "$(dirname "$0")/.."; source "${ASSET_PIPELINE:-$HOME/Dev/AssetPipeline}/env.sh"
D=${1:-$(mktemp -d)}; mkdir -p "$D"; G="timeout 70 $GODOT --headless --path . -- bot port=27851 speed=2"
$G host quit=84 >"$D/host" 2>&1 & sleep 2
for i in 1 2 3; do $G join=127.0.0.1 quit=78 >"$D/c$i" 2>&1 & done; wait
grep -h 'ESITO\|SYNC\|REPORT\|ERROR' "$D"/*
