#!/usr/bin/env bash
# The package of the server: engine (from deploy/alpine/build-runtime.sh), game, installer, checksums. Usage: deploy/package.sh ENGINE [OUTPUT_FOLDER]
# GODOT must be the editor of the same version; without it, the one of the AssetPipeline folder.
set -euo pipefail
cd "$(dirname "$0")/.."
[ -n "${GODOT:-}" ] || source "${ASSET_PIPELINE:-$HOME/Dev/AssetPipeline}/env.sh"
engine=$1; out=$(mkdir -p "${2:-build}" && cd "${2:-build}" && pwd)
v=$(sed -n 's/^config\/version="\(.*\)"/\1/p' project.godot)
id="$v-$(git rev-parse --short=8 HEAD)$([ -z "$(git status --porcelain --untracked-files=no)" ] || echo -dirty)"
n=greencollar-server-$id-x86_64-musl; w=$(mktemp -d); trap 'rm -rf "$w"' EXIT; p=$w/$n
mkdir -p "$p/server"
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
"$GODOT" --headless --path . --export-pack "Linux Server" "$p/server/greencollar-engine.pck" >"$w/export.log" 2>&1 || { tail -20 "$w/export.log"; exit 1; }
"$GODOT" --headless --path . res://src/net/server.tscn -- --self-test | sed -n 's/^floors //p' >"$p/server/FLOORS"
[ -s "$p/server/greencollar-engine.pck" ] && [ -s "$p/server/FLOORS" ]
install -m 0755 "$engine" "$p/server/greencollar-engine"
install -m 0755 deploy/alpine/greencollar-server "$p/server/"
echo "$id" >"$p/server/VERSION"
cp -r deploy/alpine/system "$p/"; install -m 0755 deploy/alpine/install.sh "$p/"
cp docs/deployment/README.md "$p/"
(cd "$p" && find . -type f ! -name MANIFEST.sha256 | sort | xargs sha256sum >MANIFEST.sha256)
tar -C "$w" --sort=name --owner=0 --group=0 --numeric-owner -czf "$out/$n.tar.gz" "$n"
(cd "$out" && sha256sum "$n.tar.gz" >"$n.tar.gz.sha256")
echo "$out/$n.tar.gz"
