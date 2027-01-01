#!/usr/bin/env bash
# Installer, service, card and updates in a throwaway Alpine, without being root. Usage: alpine.sh PACKAGE.tar.gz ALPINE_MINIROOTFS.tar.gz
# Needs unprivileged user namespaces and the network (Alpine packages). Everything happens in a temporary folder.
set -u
pkg=$(realpath "$1"); rootfs=$(realpath "$2"); cd "$(dirname "$0")/../.."; source "${ASSET_PIPELINE:-$HOME/Dev/AssetPipeline}/env.sh"
W=$(mktemp -d); kids=()
trap 'for k in "${kids[@]}"; do kill "$k" 2>/dev/null; done; rm -rf "$W"' EXIT
inside() { # root of the system, command
  local r=$1; shift
  timeout 170 unshare --user --map-root-user --mount --pid --fork --kill-child sh -c 'mount --rbind /dev "$0/dev" && mount -t proc proc "$0/proc" 2>/dev/null || mount --rbind /proc "$0/proc"
    exec chroot "$0" /usr/bin/env -i PATH=/usr/sbin:/usr/bin:/sbin:/bin HOME=/root "$@"' "$r" "$@"
}
r=$W/r t=$W/r/t; mkdir -p "$r"; tar xzf "$rootfs" -C "$r" 2>/dev/null; cp /etc/resolv.conf "$r/etc/"; mkdir -p "$t/guests"
cp "$pkg" "$t/package.tar.gz"; cp deploy/alpine/system/server.json tests/multiplayer/alpine_inside.sh "$t/"
# two players who only have the card printed by the installed server
(for _ in $(seq 300); do [ -e "$t/guests/go" ] && break; sleep 0.3; done; [ -e "$t/guests/go" ] || exit
 G=("$GODOT" --headless --path . -- "card=$t/guests/card" "invite=$t/guests/code" bot leave=9999 quit=45)
 timeout 50 "${G[@]}" guest=create crew=2 called=Ann >"$t/guests/ann" 2>&1 & timeout 50 "${G[@]}" guest=join called=Bob >"$t/guests/bob" 2>&1; wait) & kids+=($!)
inside "$r" /usr/bin/env SINGLE=1 PORT=27960 sh /t/alpine_inside.sh >"$W/out.txt" 2>&1
cat "$W/out.txt"; grep -q '^ALPINE OK' "$W/out.txt" && echo 'DEPLOYMENT OK' || { echo 'DEPLOYMENT FAILED'; exit 1; }
