#!/usr/bin/env bash
# Difficulty: many bot games at once, about a minute. How many floors are cleared, and when the others fall.
# Usage: tests/balance.sh [players=1] [floor=1] [leave=1] [games=10] [tuning, e.g. base:7,alive:2.5] [weapon, e.g. sniper]
# leave: seconds of siege after which the bots take the first lit exit (1 = first exit, 111 = second, 191 = open exit)
cd "$(dirname "$0")/.."; source "${ASSET_PIPELINE:-$HOME/Dev/AssetPipeline}/env.sh"
P=${1:-1}; F=${2:-1}; L=${3:-1}; N=${4:-10}; T=${5:-}; W=${6:-}; D=$(mktemp -d); trap 'rm -rf "$D"' EXIT
A=(bot "floor=$F" "leave=$L" speed=6 ${T:+"tune=$T"} ${W:+"weapon=$W"})
for ((i = 1; i <= N; i++)); do
  if [ "$P" = 1 ]; then timeout 59 "$GODOT" --headless --path . -- solo "${A[@]}" quit=340 >"$D/$i" 2>&1 &
  else
    timeout 59 "$GODOT" --headless --path . -- host "port=$((${PORT:-27950} + i))" "${A[@]}" quit=330 >"$D/$i" 2>&1 &
    for ((k = 2; k <= P; k++)); do { sleep 1; timeout 57 "$GODOT" --headless --path . -- join=127.0.0.1 "port=$((${PORT:-27950} + i))" "${A[@]}" quit=324 >/dev/null 2>&1; } & done
  fi
done; wait
grep -hA1 'SCRIPT ERROR' "$D"/* | sort | uniq -c
echo "players=$P floor=$F leave=$L tuning=${T:-none} weapon=${W:-pistol}"
grep -h OUTCOME "$D"/* | awk '{split($3,f,"=");split($5,t,"=");split($6,s,"=");split($7,k,"=");n[f[2]]++;ks[f[2]]+=k[2];if($2=="cleared")c[f[2]]++;else{d[f[2]]=d[f[2]]" "t[2]}}
  END{for(i in n)printf "  floor %2d: cleared %d of %d, killed %d on average, fallen at:%s\n",i,c[i],n[i],ks[i]/n[i],d[i]}' | sort
