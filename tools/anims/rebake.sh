#!/usr/bin/env bash
# Ricuoce le pose quando cambiano solo le tabelle o i ritocchi (HordeBaker, HordePose): riusa gli anims.glb già esportati. Senza argomenti: tutti.
G="$(cd "$(dirname "$0")/../.." && pwd)"; source "${ASSET_PIPELINE:-$HOME/Dev/AssetPipeline}/env.sh"; W="$AP_ROOT/work"; cd "$G"
[ $# = 0 ] && set -- $(ls assets/characters/staff/*.res | xargs -n1 basename -s .res)
printf '%s\n' "$@" | xargs -P 4 -I{} sh -c 'timeout 170 "$0" --headless --path . -s res://tools/anims/bake_staff.gd -- {} "$1/{}/model/v1/{}_LOD2.glb" "$1/gc_staff/{}/anims.glb" "$1"/gc_infected/animations "$1"/gc_staff/animations "$1"/gc_gaits/animations "$1"/gc_hits/animations 2>&1 | grep -E "^BAKE|SCRIPT ERROR|Parse Error|at: .*gd"' "$GODOT" "$W"
for c in "$@"; do $KPY -I tools/anims/bleed.py "assets/characters/staff/${c}_albedo.png"; done
"$GODOT" --headless --path . --import >/dev/null 2>&1
