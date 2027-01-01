#!/usr/bin/env bash
# The door of the server and its rules, every part in a process of its own. Shows what fails; the full logs stay in LOGS if given. Usage: unit.sh [LOGS]
cd "$(dirname "$0")/../.."; source "${ASSET_PIPELINE:-$HOME/Dev/AssetPipeline}/env.sh"
D=$(mktemp -d); trap 'rm -rf "$D"' EXIT; L=${1:-$D/logs}; mkdir -p "$L"; umask 077; rc=0
tests/multiplayer/certs.sh "$D"
for p in words certificates door lobby two_teams shift limits closing; do
  mkdir -p "$D/$p/state"; cp "$D"/*.crt "$D"/*.key "$D/card" "$D/$p/"; echo correct-horse >"$D/$p/access"
  timeout 55 "$GODOT" --headless --path . -s res://tests/multiplayer/test_server.gd -- "$D/$p" $p >"$L/$p" 2>&1 &
done; wait
for p in words certificates door lobby two_teams shift limits closing; do
  grep -q "^SERVER $p OK" "$L/$p" || { rc=1; echo "== $p"; grep -A4 'FAIL\|SCRIPT' "$L/$p" | head -20; tail -3 "$L/$p"; }
done
echo "$(cat "$L"/* | grep -c '^  ok') checks"; [ $rc = 0 ] && echo 'SERVER OK' || { echo 'SERVER FAILED'; exit 1; }
