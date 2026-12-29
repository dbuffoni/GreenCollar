#!/usr/bin/env bash
# Porta nel gioco uno o più zombie di AssetPipeline: animazioni comuni + sue -> assets/characters/staff/<corpo>.res
# Uso: tools/anims/bake_staff.sh z03_manager [z07_clerk ...]   (il modello deve essere arrivato almeno al passo "lods")
set -euo pipefail
G="$(cd "$(dirname "$0")/../.." && pwd)"; source "${ASSET_PIPELINE:-$HOME/Dev/AssetPipeline}/env.sh"
W="$AP_ROOT/work"
for A in osn_staff osn_infected osn_gaits osn_hits; do CUDA_VISIBLE_DEVICES= $KPY "$AP_ROOT/pipeline/select_anims.py" "$W/$A/animations" >/dev/null; done
for c in "$@"; do
  M="$W/$c/model/v1"; T="$W/osn_staff/$c"; mkdir -p "$T"
  B=("$W/$c"/animations/selected/{idle,walk,sprint,attack,reaction}.bvh "$W/marine/animations/selected/death.bvh")
  while read -r k; do B+=("$W/osn_infected/animations/selected/$k.bvh"); done < <($KPY -c "import json;print(*json.load(open('$W/osn_infected/animations/selection.json')),sep='\n')")
  while read -r k; do B+=("$W/osn_gaits/animations/selected/$k.bvh"); done < <($KPY -c "import json;print(*json.load(open('$W/osn_gaits/animations/selection.json')),sep='\n')")
  if grep -q "^const BODIES.*\"$c\"" "$G/src/gore.gd"; then      # impatti e tagli
    while read -r k; do B+=("$W/osn_hits/animations/selected/$k.bvh"); done < <($KPY -c "import json;print(*json.load(open('$W/osn_hits/animations/selection.json')),sep='\n')")
  fi
  P=$(grep "\"$c\"" "$G/src/horde_baker.gd" | head -1 | grep -o '\["[a-z_]*"' | tr -d '["' || true)
  for k in $P; do B+=("$W/osn_staff/animations/selected/$k.bvh"); done
  cd "$AP_ROOT"; BL="$M/$c.blend"
  "$BLENDER" -b "$BL" -P pipeline/blender/export_character.py -- "$T/anims.glb" Character_Rig "${B[@]}" 2>&1 | grep -E 'EXPORTED|Error' | cut -c1-120
  cd "$G"; "$GODOT" --headless --path . -s res://tools/anims/bake_staff.gd -- "$c" "$M/${c}_LOD2.glb" "$T/anims.glb" "$W/osn_infected/animations" "$W/osn_staff/animations" "$W/osn_gaits/animations" "$W/osn_hits/animations" 2>&1 | grep -E '^BAKE|SCRIPT ERROR'
  $KPY -I tools/anims/bleed.py "assets/characters/staff/${c}_albedo.png"
done
"$GODOT" --headless --path "$G" --import >/dev/null 2>&1
