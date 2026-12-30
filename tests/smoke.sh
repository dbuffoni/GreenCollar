#!/usr/bin/env bash
# A check of a few seconds: does the game start without script errors? Run it before any long test.
cd "$(dirname "$0")/.."; source "${ASSET_PIPELINE:-$HOME/Dev/AssetPipeline}/env.sh"
O=$(timeout 15 "$GODOT" --headless --path . -- solo bot quit=2 2>&1)
if grep -q 'ERROR' <<<"$O" || ! grep -q '^REPORT peer' <<<"$O"; then echo "$O" | head -20; echo 'START FAILED'; exit 1; fi
echo 'START OK'
