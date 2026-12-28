#!/usr/bin/env bash
# Difficoltà: bot da soli e in coppia; stampa l'esito di ogni piano. Uso: tests/balance.sh [secondi_di_resistenza]
cd "$(dirname "$0")/.."; tests/smoke.sh || exit 1
source "${ASSET_PIPELINE:-$HOME/Dev/AssetPipeline}/env.sh"
L=${1:-60}; D=$(mktemp -d); trap 'rm -rf "$D"' EXIT
G() { timeout 58 "$GODOT" --headless --path . -- "$@" speed=4; }
for i in 1 2 3; do G solo bot leave=$L quit=215 >"$D/solo$i" 2>&1 & done
G host port=27951 bot leave=$L quit=215 >"$D/coppia" 2>&1 & sleep 1; G join=127.0.0.1 port=27951 bot leave=$L quit=205 >/dev/null 2>&1 &
wait; for f in "$D"/*; do echo "== $(basename "$f")"; grep -E 'ESITO|SCRIPT' "$f"; done
