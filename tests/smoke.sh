#!/usr/bin/env bash
# Controllo di pochi secondi: il gioco si avvia senza errori di script? Da lanciare prima di ogni prova lunga.
cd "$(dirname "$0")/.."; source "${ASSET_PIPELINE:-$HOME/Dev/AssetPipeline}/env.sh"
O=$(timeout 15 "$GODOT" --headless --path . -- solo bot quit=2 2>&1)
if grep -q 'ERROR' <<<"$O" || ! grep -q '^REPORT peer' <<<"$O"; then echo "$O" | head -20; echo 'AVVIO FALLITO'; exit 1; fi
echo 'AVVIO OK'
