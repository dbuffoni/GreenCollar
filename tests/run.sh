#!/usr/bin/env bash
# All the tests without graphics, in parallel. Usage: tests/run.sh
cd "$(dirname "$0")/.."; source "${ASSET_PIPELINE:-$HOME/Dev/AssetPipeline}/env.sh"
D=$(mktemp -d); trap 'rm -rf "$D"' EXIT; pids=(); declare -A who
for s in rooms1 rooms2 logic perks chaos; do
  timeout 60 "$GODOT" --headless --path . -s res://tests/test_sim.gd -- $s >"$D/$s" 2>&1 & pids+=($!); who[$!]="$s"
done
tests/test_language.sh >"$D/language" 2>&1 & pids+=($!); who[$!]="language"
for t in locale referee controls kick medic gentle walls profile ammo backpack bombs friendly vouchers career cards hero human run arsenal menu review gait gore boom contact sfx shift fire door; do timeout 60 "$GODOT" --headless --path . -s res://tests/test_$t.gd >"$D/$t" 2>&1 & pids+=($!); who[$!]="$t"; done
for g in "junior janitor manager director ceo" "guard developer accountant cleaner clerk"; do
  timeout 60 "$GODOT" --headless --path . -s res://tests/test_staff.gd -- $g >"$D/staff_${g%% *}" 2>&1 & pids+=($!); who[$!]="staff_${g%% *}"
done
for a in a b c d; do timeout 60 "$GODOT" --headless --path . -s res://tests/test_gadgets.gd -- $a >"$D/gadgets_$a" 2>&1 & pids+=($!); who[$!]="gadgets_$a"; done
for a in formula spawner quiet exit; do timeout 60 "$GODOT" --headless --path . -s res://tests/test_floor.gd -- $a >"$D/floor_$a" 2>&1 & pids+=($!); who[$!]="floor_$a"; done
for a in a b; do timeout 60 "$GODOT" --headless --path . -s res://tests/test_solid.gd -- $a >"$D/solid_$a" 2>&1 & pids+=($!); who[$!]="solid_$a"; done
for g in "desk chair cabinet" "bookshelf copier sofa" "plant partition rack" "counter fridge table canister"; do
  timeout 60 "$GODOT" --headless --fixed-fps 60 --path . -s res://tests/hold_sheet.gd -- x $g >"$D/hold_${g// /_}" 2>&1 & pids+=($!); who[$!]="hold_${g// /_}"
done
timeout 60 "$GODOT" --headless --fixed-fps 60 --path . -s res://tests/test_training.gd >"$D/training" 2>&1 & pids+=($!); who[$!]="training"      # fixed frames: it does not wait for the clock on the wall
timeout 60 "$GODOT" --headless --fixed-fps 60 --path . -s res://tests/test_push.gd >"$D/push" 2>&1 & pids+=($!); who[$!]="push"
rc=0; for p in "${pids[@]}"; do wait "$p" || { echo "FAILED ($?): ${who[$p]}"; rc=1; }; done; pids=()
for h in P01 P02 P03 P04; do                                   # every character: weapons, furniture, feet
  timeout 60 "$GODOT" --headless --fixed-fps 60 --path . -s res://tests/stance_sheet.gd -- hero=$h >"$D/stance_$h" 2>&1 & pids+=($!); who[$!]="stance_$h"
done
for c in marine p02_curling p03_recovery p04_runner; do timeout 60 "$GODOT" --headless --path . -s res://tests/feet_sheet.gd -- $c >"$D/feet_$c" 2>&1 & pids+=($!); who[$!]="feet_$c"; done
for h in P01 P02 P03 P04; do timeout 60 "$GODOT" --headless --fixed-fps 60 --path . -s res://tests/test_skate.gd -- hero=$h >"$D/skate_$h" 2>&1 & pids+=($!); who[$!]="skate_$h"; done
for h in P01 P02 P03 P04; do timeout 60 "$GODOT" --headless --fixed-fps 60 --path . -s res://tests/test_turn.gd -- hero=$h >"$D/turn_$h" 2>&1 & pids+=($!); who[$!]="turn_$h"; done
for p in "${pids[@]}"; do wait "$p" || { echo "FAILED ($?): ${who[$p]}"; rc=1; }; done; pids=()
for h in P02 P03 P04; do for g in "desk chair cabinet" "bookshelf copier sofa" "plant partition rack" "counter fridge table canister"; do
  timeout 60 "$GODOT" --headless --fixed-fps 60 --path . -s res://tests/hold_sheet.gd -- hero=$h x $g >"$D/hold_${h}_${g// /_}" 2>&1 & pids+=($!); who[$!]="hold_${h}_${g// /_}"
done; done
for p in "${pids[@]}"; do wait "$p" || { echo "FAILED ($?): ${who[$p]}"; rc=1; }; done
timeout 60 "$GODOT" --headless --path . -s res://tests/test_sim.gd -- perf >"$D/perf" 2>&1 || rc=1      # on its own: it measures times
cat "$D"/* | grep -v '^Godot Engine\|^$'
if grep -q 'SCRIPT ERROR\|Parse Error\|must be finite\|colinear' "$D"/*; then echo 'FAILED: script errors'; rc=1; fi
[ $rc = 0 ] && echo 'ALL TESTS OK' || echo 'TESTS FAILED'; exit $rc
