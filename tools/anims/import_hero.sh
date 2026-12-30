#!/usr/bin/env bash
# Brings into the game a playable character made with AssetPipeline: full resolution model, its own animations and the ones players share.
# Usage: tools/anims/import_hero.sh p02_curling        (then add it to DB.HEROES)
set -euo pipefail
G="$(cd "$(dirname "$0")/../.." && pwd)"; source "${ASSET_PIPELINE:-$HOME/Dev/AssetPipeline}/env.sh"
C="$1"; M="$AP_ROOT/work/$C/model/v1/$C.glb"; T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
cp "$M" "$G/assets/characters/$C.glb"
L=$($KPY -c "import json,sys;print(','.join(k for k,s in json.load(open(sys.argv[1])).items() if s.get('loop')))" "$AP_ROOT/work/$C/animations/selected/summary.json")
cp "$M" "$T/$C.glb"
(cd "$AP_ROOT" && "$GODOT" --headless --path godot_project -s res://tools/package_godot.gd -- "$T/$C.glb" "$T" "$C" "$L" 2>&1 | grep -E 'PACKAGED|ERROR' || true)
cp "$T/${C}_animations.tres" "$G/assets/characters/"
"$G/tools/anims/import_anims.sh" "$C"
cd "$G"; "$GODOT" --headless --path . --import 2>&1 | grep -E 'ERROR' || true
# 4096 textures compressed for the graphics card (BC7): same look, a quarter of the memory
sed -i 's|^compress/mode=.*|compress/mode=2|; s|^compress/high_quality=.*|compress/high_quality=true|' assets/characters/${C}_*.png.import
sed -i 's|^compress/normal_map=.*|compress/normal_map=1|' assets/characters/${C}_*normal.png.import
rm -f .godot/imported/${C}_*.png-*                 # imported copies: without this Godot sometimes does not redo them
"$GODOT" --headless --path . --import 2>&1 | grep -E 'ERROR' || true
"$GODOT" --headless --path . -s res://tools/anims/ground.gd -- "$C" 2>&1 | grep -E "GROUNDED|ERROR"
ls -la assets/characters/$C*
