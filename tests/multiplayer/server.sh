#!/usr/bin/env bash
# A dedicated server on this computer, for tests: certificates of its own, access code "correct-horse". Usage: server.sh FOLDER PORT [certificate] [more options of the server]
# In FOLDER/conf goes whatever a test wants different, as JSON fields ("max_sessions": 2, ...).
cd "$(dirname "$0")/../.."; source "${ASSET_PIPELINE:-$HOME/Dev/AssetPipeline}/env.sh"
D=$1; P=$2; C=${3:-good}; shift $(($# < 3 ? $# : 3)); mkdir -p "$D/state"; umask 077
[ -f "$D/ca.crt" ] || tests/multiplayer/certs.sh "$D"
echo correct-horse >"$D/access"
cat >"$D/server.json" <<J
{"bind_address": "127.0.0.1", "port": $P, "tls_certificate": "$D/$C.crt", "tls_private_key": "$D/$C.key", "host_access_code_file": "$D/access", "state_directory": "$D/state"$([ -f "$D/conf" ] && echo ", $(cat "$D/conf")")}
J
exec "$GODOT" --headless --path . res://src/net/server.tscn -- --config="$D/server.json" "$@"
