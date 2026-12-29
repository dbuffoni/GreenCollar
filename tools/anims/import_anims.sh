#!/usr/bin/env bash
# Brings into the game the Kimodo animations chosen in work/gc_<name>/animations/selection.json.
# Usage: tools/anims/import_anims.sh infected|marine|p02_curling|p03_recovery|p04_runner     (does not touch approved packages)
# Players use all the clips of gc_marine, exported again on each one's skeleton.
set -euo pipefail
G="$(cd "$(dirname "$0")/../.." && pwd)"; source "${ASSET_PIPELINE:-$HOME/Dev/AssetPipeline}/env.sh"
case "$1" in infected) PKG=fast_infected; SRC=infected ;; marine|p0*) PKG=$1; SRC=marine ;; *) echo "infected|marine|p0…"; exit 1 ;; esac
W="$AP_ROOT/work/gc_$SRC"; A="$W/animations"; BLEND="packages/$PKG/source/$PKG.blend"
cd "$AP_ROOT"; CUDA_VISIBLE_DEVICES= $KPY pipeline/select_anims.py "$A" >/dev/null
mapfile -t B < <($KPY -c "import json,sys;[print(sys.argv[1]+'/selected/'+k+'.bvh') for k in json.load(open(sys.argv[1]+'/selection.json'))]" "$A")
[ -f "$BLEND" ] || BLEND="work/$PKG/model/v1/$PKG.blend"      # before approval: the model in progress
"$BLENDER" -b "$BLEND" -P pipeline/blender/export_character.py -- "$W/$1_anims.glb" Character_Rig "${B[@]}" 2>&1 | grep -E 'EXPORTED|Error'
cd "$G"; "$GODOT" --headless --path . -s res://tools/anims/extract.gd -- "$W/$1_anims.glb" "$A" "res://assets/characters/$1_extra.res" 2>&1 | grep -E '^LIB|SCRIPT|res://'
