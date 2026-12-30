#!/usr/bin/env bash
# A networked game with 4 bots on one computer; every copy checks that it sees the same world as the host. Usage: tests/four.sh [folder] [port]
cd "$(dirname "$0")/.."; source "${ASSET_PIPELINE:-$HOME/Dev/AssetPipeline}/env.sh"
D=${1:-$(mktemp -d)}; mkdir -p "$D"; G="timeout 70 $GODOT --headless --path . -- bot port=${2:-27851} speed=4 leave=1"
$G host quit=250 >"$D/host" 2>&1 & sleep 1
for i in 1 2 3; do $G join=127.0.0.1 quit=240 >"$D/c$i" 2>&1 & done; wait
grep -h 'OUTCOME\|SYNC\|REPORT\|ERROR\|REFUSED' "$D"/*
! grep -qE 'SCRIPT ERROR|failed=[1-9]|AMMO REFUSED' "$D"/* && grep -q 'SYNC ok=[1-9]' "$D/host" && echo 'FOUR OK' || { echo 'FOUR FAILED'; exit 1; }
