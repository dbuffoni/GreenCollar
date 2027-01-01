#!/bin/sh
# Installs, updates, takes back and removes the Green Collar server on Alpine Linux. Root, from inside the unpacked package. Every command can be repeated without harm.
#   ./install.sh install            packages, user, folders, service, schedule, this release
#   ./install.sh update [--drain]   this release instead of the current one; if it does not start, the old one comes back. With people playing it stops, unless --drain
#   ./install.sh rollback           the release before this one
#   ./install.sh uninstall [--purge]  the program; configuration, certificates and data stay, unless --purge
set -eu
here=$(cd "$(dirname "$0")" && pwd)
base=/opt/greencollar; etc=/etc/greencollar; var=/var/lib/greencollar; log=/var/log/greencollar
die() { echo "ERROR: $1" >&2; exit 1; }
[ "$(id -u)" = 0 ] || die "only root can do this"
[ -f /etc/alpine-release ] || die "this script is for Alpine Linux"

verify() {
  (cd "$here" && sha256sum -c -s MANIFEST.sha256) || die "the package is damaged: some file does not match MANIFEST.sha256"
}

place() { # copies this release; prints its folder
  v=$(cat "$here/server/VERSION"); d=$base/releases/$v
  if [ ! -d "$d" ]; then
    mkdir -p "$base/releases"; t=$base/releases/.new; rm -rf "$t"; cp -r "$here/server" "$t"
    chown -R root:root "$t"; find "$t" -type d -exec chmod 0755 {} +; find "$t" -type f -exec chmod 0644 {} +
    chmod 0755 "$t/greencollar-server" "$t/greencollar-engine"
    mv "$t" "$d"
  fi
  [ "$("$d/greencollar-server" --self-test | sed -n 's/^floors //p')" = "$(cat "$here/server/FLOORS")" ] || die "this release does not work on this machine"
  echo "$d"
}

point() { [ ! -L "$base/current" ] || [ "$(readlink "$base/current")" = "$1" ] || readlink "$base/current" >"$base/previous"; ln -sfn "$1" "$base/.next"; mv -fT "$base/.next" "$base/current"; }
running() { rc-service -q greencollar status >/dev/null 2>&1; }
ready() { i=0; while [ $i -lt 20 ]; do "$base/current/greencollar-server" --health >/dev/null 2>&1 && return 0; i=$((i + 1)); sleep 1; done; return 1; }

system_files() {
  s=$here/system
  install -m 0755 "$s/greencollar.initd" /etc/init.d/greencollar
  install -m 0644 "$s/greencollar.logrotate" /etc/logrotate.d/greencollar
  install -d /usr/local/sbin /etc/local.d
  install -m 0755 "$s/greencollar-ddns" "$s/greencollar-cert" /usr/local/sbin/
  printf '#!/bin/sh\n# The address may have changed while the machine was off.\n/usr/local/sbin/greencollar-ddns &\n' >/etc/local.d/greencollar-ddns.start; chmod 0755 /etc/local.d/greencollar-ddns.start
  [ -e /etc/conf.d/greencollar ] || install -m 0644 "$s/greencollar.confd" /etc/conf.d/greencollar
  cron=/etc/crontabs/root; touch "$cron"; sed -i '/greencollar-ddns$/d; /greencollar-cert$/d' "$cron"
  printf '*/5 * * * * /usr/local/sbin/greencollar-ddns\n17 * * * * /usr/local/sbin/greencollar-cert\n' >>"$cron"
  # Alpine rotates once a day: with the limit of 5 MB that is enough for what the server writes
}

case ${1:-} in
  install)
    verify
    apk add --no-progress -q ca-certificates curl jq openssl logrotate iproute2 lego openrc busybox-openrc
    getent group greencollar >/dev/null || addgroup -S greencollar
    getent passwd greencollar >/dev/null || adduser -S -D -H -h "$var" -s /sbin/nologin -G greencollar greencollar
    mkdir -p "$base/releases" "$etc/tls" "$var" "$log"
    chown root:root "$base" "$base/releases"; chmod 0755 "$base" "$base/releases"
    chown greencollar:greencollar "$var" "$log"; chmod 0750 "$var" "$log"
    chown root:greencollar "$etc" "$etc/tls"; chmod 0750 "$etc" "$etc/tls"
    [ -e "$etc/server.json" ] || install -m 0640 "$here/system/server.json" "$etc/server.json"
    chown root:greencollar "$etc/server.json"; chmod 0640 "$etc/server.json"
    for f in ddns cert; do [ -e "$etc/$f.env" ] || install -m 0600 "$here/system/$f.env" "$etc/$f.env"; done
    if [ ! -e "$etc/host_access_code" ]; then
      (umask 077; openssl rand -base64 18 >"$etc/host_access_code")
      echo "A new host access code is in $etc/host_access_code: give it only to those who may open lobbies."
    fi
    chown root:greencollar "$etc/host_access_code"; chmod 0640 "$etc/host_access_code"
    system_files
    r=$(place); [ -L "$base/current" ] || point "$r"
    rc-update -q add greencollar default; rc-update -q add crond default; rc-update -q add local default
    rc-service -q crond start >/dev/null 2>&1 || true
    if [ "$(readlink "$base/current")" != "$r" ]; then echo "Another release is in use: ./install.sh update to change it."; fi
    if [ -e "$etc/tls/fullchain.pem" ]; then
      running || rc-service greencollar start
    else
      echo "Still missing: $etc/cert.env, then greencollar-cert; $etc/ddns.env, then greencollar-ddns; then rc-service greencollar start."
    fi ;;
  update)
    verify; [ -L "$base/current" ] || die "nothing to update: ./install.sh install"
    old=$(readlink "$base/current"); r=$(place)
    [ "$old" != "$r" ] || { echo "Already on $(basename "$r")."; exit 0; }
    "$r/greencollar-server" --config "$etc/server.json" --check-config || die "the configuration does not suit the new release: nothing has changed"
    was=; if running; then
      was=1
      if [ "${2:-}" != --drain ] && ! "$base/current/greencollar-server" --health | grep -q ' sessions=0 '; then die "somebody is in: try later, or --drain to let them finish and close"; fi
      rc-service greencollar stop
    fi
    cp -p "$etc/server.json" "$etc/server.json.before"; before=$(cat "$base/previous" 2>/dev/null || true)
    point "$r"; system_files
    if [ -n "$was" ]; then
      if ! rc-service greencollar start || ! ready; then
        echo "The new release does not start: going back to $(basename "$old")." >&2
        rc-service greencollar stop >/dev/null 2>&1 || true
        point "$old"; cp -p "$etc/server.json.before" "$etc/server.json"; echo "$before" >"$base/previous"; rm -rf "$r"
        rc-service greencollar start && ready || echo "The old one does not start either: see $log" >&2
        exit 1
      fi
    fi
    echo "Now on $(basename "$r")."
    ls -dt "$base"/releases/* | tail -n +4 | while read -r o; do [ "$o" = "$r" ] || [ "$o" = "$old" ] || rm -rf "$o"; done ;;
  rollback)
    [ -n "$(cat "$base/previous" 2>/dev/null)" ] || die "there is no release to go back to"
    p=$(cat "$base/previous"); [ -d "$p" ] || die "$p is no longer there"
    was=; if running; then was=1; rc-service greencollar stop; fi
    point "$p"
    [ -z "$was" ] || { rc-service greencollar start && ready; } || die "it does not start: see $log"
    echo "Back to $(basename "$p")." ;;
  uninstall)
    running && rc-service greencollar stop || true
    rc-update -q del greencollar default 2>/dev/null || true
    rm -f /etc/init.d/greencollar /etc/logrotate.d/greencollar /usr/local/sbin/greencollar-ddns /usr/local/sbin/greencollar-cert /etc/local.d/greencollar-ddns.start
    [ ! -f /etc/crontabs/root ] || sed -i '/greencollar-ddns$/d; /greencollar-cert$/d' /etc/crontabs/root
    rm -rf "$base"
    if [ "${2:-}" = --purge ]; then
      rm -rf "$etc" "$var" "$log" /var/lib/greencollar-ddns /var/lib/greencollar-acme /etc/conf.d/greencollar
      deluser greencollar 2>/dev/null || true; delgroup greencollar 2>/dev/null || true
      echo "Everything is gone."
    else
      echo "Removed. Configuration, certificates and data are still in $etc, $var and $log."
    fi ;;
  *) sed -n '2,7s/^# \{0,1\}//p' "$0"; exit 2 ;;
esac
