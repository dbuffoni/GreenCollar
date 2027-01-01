#!/usr/bin/env bash
# Bots through a dedicated server, about a minute: two teams at once with lines that drop (also while the floor changes), and a pair on a bad network. Usage: play.sh [LOGS]
cd "$(dirname "$0")/../.."; source "${ASSET_PIPELINE:-$HOME/Dev/AssetPipeline}/env.sh"
D=${1:-$(mktemp -d)}; mkdir -p "$D"; T=$(mktemp -d); trap 'rm -rf "$T"' EXIT; mkdir "$T/fast" "$T/bad"
tests/multiplayer/certs.sh "$T/fast"; cp "$T"/fast/*.{crt,key} "$T/bad/"
timeout 56 tests/multiplayer/server.sh "$T/fast" 27910 good --test-bots --test-speed=4 >"$D/server_fast" 2>&1 &
timeout 56 tests/multiplayer/server.sh "$T/bad" 27920 good --test-bots >"$D/server_bad" 2>&1 &
sleep 3
G() { timeout 52 "$GODOT" --headless --path . -- "$@"; }
for t in a b; do
  f=(ca="$T/fast/ca.crt" server=localhost:27910 invite="$T/code_$t" bot leave=1 speed=4)
  G "${f[@]}" guest=create crew=2 lang=it called=Ann_$t drop=12 quit=184 >"$D/ann_$t" 2>&1 &
  G "${f[@]}" guest=join lang=fr called=Joe_$t drop=20,22,30 quit=180 >"$D/joe_$t" 2>&1 &
done
python3 tests/multiplayer/bad_line.py 27921 27920 75 15 2 51 27 36 >"$D/line" 2>&1 &
b=(ca="$T/bad/ca.crt" server=localhost:27921 invite="$T/code_bad" bot leave=9999 quit=46)
G "${b[@]}" guest=create crew=2 called=Ann >"$D/ann_bad" 2>&1 & G "${b[@]}" guest=join lang=fr called=Joe >"$D/joe_bad" 2>&1 & wait
rc=0; no() { echo "FAILED: $1"; rc=1; }
grep -lE 'SCRIPT ERROR|sync_failed":[1-9]|SYNC mismatch|AMMO REFUSED' "$D"/* && no 'errors in the logs above'
grep -l 'localization:' "$D"/* && no 'texts missing in the logs above'          # Ann reads Italian or English, Joe French, the server English
[ "$(grep -c seat_resumed "$D/server_fast")" -ge 6 ] || no 'some dropped line did not come back'
[ "$(grep -c seat_resumed "$D/server_bad")" = 2 ] || no 'nine seconds of darkness were too many'
[ "$(grep -c '^OUTCOME' "$D/server_fast")" -ge 2 ] || no 'the two teams did not finish a floor each'
[ "$(grep -l '^REPORT peer' "$D"/ann_bad "$D"/joe_bad | wc -l)" = 2 ] || no 'the pair on the bad network did not finish'
grep -h 'shift_over\|^OUTCOME\|^LINE packets\|^REPORT' "$D"/* | cut -c1-200
[ $rc = 0 ] && echo 'ONLINE GAMES OK' || { echo 'ONLINE GAMES FAILED'; exit 1; }
