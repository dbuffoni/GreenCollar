#!/usr/bin/env bash
# Brings one or more AssetPipeline zombies into the game: shared animations + their own -> assets/characters/staff/<body>.res
# Usage: tools/anims/bake_staff.sh z03_manager [z07_clerk ...]   (the model must have reached at least the "lods" step)
set -euo pipefail
G="$(cd "$(dirname "$0")/../.." && pwd)"; source "${ASSET_PIPELINE:-$HOME/Dev/AssetPipeline}/env.sh"
W="$AP_ROOT/work"
for A in gc_staff gc_infected gc_gaits gc_hits; do CUDA_VISIBLE_DEVICES= $KPY "$AP_ROOT/pipeline/select_anims.py" "$W/$A/animations" >/dev/null; done
for c in "$@"; do
  M="$W/$c/model/v1"; T="$W/gc_staff/$c"; mkdir -p "$T"
  B=("$W/$c"/animations/selected/{idle,walk,sprint,attack,reaction}.bvh "$W/marine/animations/selected/death.bvh")
  while read -r k; do B+=("$W/gc_infected/animations/selected/$k.bvh"); done < <($KPY -c "import json;print(*json.load(open('$W/gc_infected/animations/selection.json')),sep='\n')")
  while read -r k; do B+=("$W/gc_gaits/animations/selected/$k.bvh"); done < <($KPY -c "import json;print(*json.load(open('$W/gc_gaits/animations/selection.json')),sep='\n')")
  while read -r k; do B+=("$W/gc_hits/animations/selected/$k.bvh"); done < <($KPY -c "import json;print(*json.load(open('$W/gc_hits/animations/selection.json')),sep='\n')")
  P=$(grep "\"$c\"" "$G/src/horde_baker.gd" | head -1 | grep -o '\["[a-z_]*"' | tr -d '["' || true)
  for k in $P; do B+=("$W/gc_staff/animations/selected/$k.bvh"); done
  cd "$AP_ROOT"; BL="$M/$c.blend"
  "$BLENDER" -b "$BL" -P pipeline/blender/export_character.py -- "$T/anims.glb" Character_Rig "${B[@]}" 2>&1 | grep -E 'EXPORTED|Error' | cut -c1-120
  cd "$G"; timeout 90 "$GODOT" --headless --path . -s res://tools/anims/bake_staff.gd -- "$c" "$M/${c}_LOD2.glb" "$T/anims.glb" "$W/gc_infected/animations" "$W/gc_staff/animations" "$W/gc_gaits/animations" "$W/gc_hits/animations" 2>&1 | grep -E '^BAKE|SCRIPT ERROR'
  $KPY -I tools/anims/bleed.py "assets/characters/staff/${c}_albedo.png"
done
"$GODOT" --headless --path "$G" --import >/dev/null 2>&1
