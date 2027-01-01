#!/usr/bin/env bash
# What a packaged server costs inside Alpine: nobody, then N teams of four bots at real speed. Usage: load.sh PACKAGE.tar.gz ALPINE_MINIROOTFS.tar.gz [TEAMS] [SECONDS] [FLOOR]
# Columns: processor (of one core), memory, teams, people, average step, slowest step since the last minute (33.3 ms is the limit).
pkg=$(realpath "$1"); rootfs=$(realpath "$2"); cd "$(dirname "$0")/../.."; source "${ASSET_PIPELINE:-$HOME/Dev/AssetPipeline}/env.sh"
N=${3:-4}; S=${4:-40}; W=$(mktemp -d); T=$W/t; trap 'kill -9 $J $(jobs -p) 2>/dev/null; wait 2>/dev/null; rm -rf "$W"' EXIT      # -9: first process of its own little system, it would ignore anything else
tar xzf "$rootfs" -C "$W" 2>/dev/null; mkdir -p "$T/state" "$T/p"; tar xzf "$pkg" -C "$T/p" --strip-components=1; (umask 077; echo correct-horse >"$T/access"); tests/multiplayer/certs.sh "$T"
echo '{"bind_address":"127.0.0.1","port":27980,"max_sessions":16,"max_connections":128,"tls_certificate":"/t/good.crt","tls_private_key":"/t/good.key","host_access_code_file":"/t/access","state_directory":"/t/state"}' >"$T/server.json"
unshare --user --map-root-user --mount --pid --fork --kill-child sh -c 'mount --rbind /dev "$0/dev"; mount --rbind /proc "$0/proc"; exec chroot "$0" /t/p/server/greencollar-engine --headless -- --config=/t/server.json' "$W" >"$T/log" 2>&1 & J=$!; sleep 4
P=$(pgrep -f '^/t/p/server/greencollar-engine' | head -1); [ -n "$P" ] || { cat "$T/log"; exit 1; }
use() {
  local a b; a=$(awk '{print $14+$15}' "/proc/$P/stat"); sleep "$1"; b=$(awk '{print $14+$15}' "/proc/$P/stat")
  python3 -c "import json; d=json.load(open('$T/state/status.json')); print('$2: %.1f%%  %.0f MiB  %d teams  %d people  step %.1f ms  worst %.1f ms' % (($b-$a)/$1, d['memory_mib'], d['playing'], d['connections'], d['tick_ms'], d['worst_ms']))"
}
use 8 idle
for t in $(seq "$N"); do for i in 1 2 3 4; do
  timeout $((S + 20)) "$GODOT" --headless --path . -- ca="$T/ca.crt" server=localhost:27980 invite="$T/code$t" bot leave=9999 guest=$([ $i = 1 ] && echo create || echo join) crew=4 called=B$t$i quit=$((S + 12)) >"$T/g$t$i" 2>&1 &
done; done
sleep 10; for k in 1 2 3; do use $((S / 3)) "$N teams"; done
echo "trouble: $(cat "$T"/g* | grep -c 'ENDED\|LOST\|SCRIPT')"; grep -h figures "$T/log" | tail -1
