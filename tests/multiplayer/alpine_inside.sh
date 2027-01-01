#!/bin/sh
# Runs as root INSIDE a throwaway Alpine: everything deploy/ does, from nothing to nothing. In /t: the package, guests/ (shared with outside).
# Without other users available (rootless container) SINGLE=1: owners are only recorded, and the service stays root.
fails=0
ok() { if eval "$2" >/tmp/out 2>&1; then echo "  ok   $1"; else echo "  FAIL $1"; tail -5 /tmp/out | sed 's/^/         /'; fails=$((fails + 1)); fi; }
P=/t/x; D=/usr/local/sbin; H="/opt/greencollar/current/greencollar-server --health"
mkdir -p /run/openrc; touch /run/openrc/softlevel
if [ "${SINGLE:-}" = 1 ]; then
  apk add --no-progress -q openrc
  mkdir -p /usr/local/bin; printf '#!/bin/sh\necho "$@" >>/tmp/chown.log\n' >/usr/local/bin/chown; chmod +x /usr/local/bin/chown; export PATH=/usr/local/bin:$PATH
  for b in "$(command -v supervise-daemon) --user" "$(find /usr/libexec/rc /lib/rc -name checkpath 2>/dev/null | head -1) -o"; do      # nobody else to become
    opt=${b#* }; b=${b% *}; mv "$b" "$b.real"
    printf '#!/bin/sh\nfor a in "$@"; do shift; [ -n "$skip" ] && { skip=; echo "$a" >/tmp/service_user; continue; }; [ "$a" = %s ] && { skip=1; continue; }; set -- "$@" "$a"; done\nexec %s.real "$@"\n' "$opt" "$b" >"$b"; chmod +x "$b"
  done
fi
mkdir -p $P; tar xzf /t/package.tar.gz -C $P --strip-components=1
T=/etc/greencollar/tls
# the settings are there first, with a free port: installing also starts
mkdir -p /etc/greencollar; apk add --no-progress -q jq openssl; jq '.port = '$PORT' | .bind_address = "127.0.0.1" | .drain_timeout_seconds = 12' /t/server.json >/etc/greencollar/server.json
ok "installs, and starts" "$P/install.sh install && sleep 3 && $H"
[ $fails = 0 ] || { cat /var/log/greencollar/*.log; echo "ALPINE FAILED: $fails"; exit 1; }
cp $T/server.key /tmp/key; cp /etc/greencollar/host_access_code /tmp/code
ok "installs again: same code, same certificate" "$P/install.sh install; cmp /tmp/code /etc/greencollar/host_access_code && cmp /tmp/key $T/server.key"
ok "secrets are not for everybody" '[ "$(stat -c %a /etc/greencollar/host_access_code /etc/greencollar/server.json $T/server.key $T /etc/greencollar | xargs)" = "640 640 640 750 750" ]'
ok "the certificate lasts" "openssl x509 -noout -checkend 788400000 -in $T/server.crt && openssl x509 -noout -checkhost greencollar-server -in $T/server.crt | grep -q 'does match'"
ok "a card, and no private key in it" "$D/greencollar-card localhost >/t/guests/card && grep -qE '^localhost:$PORT#[A-Za-z0-9+/]+=*\$' /t/guests/card && [ \$(wc -l </t/guests/card) = 1 ] && ! $D/greencollar-card 'http://x'"
rc-service greencollar stop >/dev/null 2>&1
ok "a wrong configuration stops the start" "cp -p /etc/greencollar/server.json /tmp/c; echo '{\"port\": 1}' >/etc/greencollar/server.json; ! rc-service greencollar start; cp -p /tmp/c /etc/greencollar/server.json"
ok "so does a missing certificate" "mv $T/server.crt /tmp/crt; ! rc-service greencollar start; mv /tmp/crt $T/server.crt"
echo correct-horse >/etc/greencollar/host_access_code
ok "starts again" "rc-service greencollar start && sleep 3 && $H"
[ "${SINGLE:-}" != 1 ] || ok "as its own user, if there were one" "grep -q greencollar:greencollar /tmp/service_user"
ok "status says how it is" "rc-service greencollar status | grep -q 'certificate_until'"
ok "listens on UDP only" "ss -lun | grep -q 127.0.0.1:$PORT && ! ss -ltn | grep -q :$PORT"
e() { pgrep -f '^/opt/greencollar/.*greencollar-engine' | head -1; }
ok "gets up again after a crash" "a=\$(e); kill -9 \$a; sleep 9; b=\$(e); [ -n \"\$b\" ] && [ \"\$a\" != \"\$b\" ] && $H"
touch /t/guests/go; i=0; while [ $i -lt 40 ] && ! $H | grep -q playing=1; do sleep 0.5; i=$((i + 1)); done
ok "a shift with two players" "$H | grep -q 'playing=1 connections=2'"
# another release, then one that does not start
for v in next broken; do cp -r $P /t/$v; echo 9.9.9-$v >/t/$v/server/VERSION; done
printf '#!/bin/sh\ncase "$*" in *self-test*) echo "floors %s";; *check-config*) exit 0;; *) exit 1;; esac\n' "$(cat $P/server/FLOORS)" >/t/broken/server/greencollar-engine
for v in next broken; do (cd /t/$v && find . -type f ! -name MANIFEST.sha256 | sort | xargs sha256sum >MANIFEST.sha256); done
ok "no update while somebody plays" "! /t/next/install.sh update"
s=$(date +%s); ok "with --drain the shift gets its time, then the new release starts" "/t/next/install.sh update --drain && $H && readlink /opt/greencollar/current | grep -q next"
t=$(($(date +%s) - s)); ok "and the time was bounded ($t s, 12 allowed for the shift)" "[ $t -ge 10 ] && [ $t -le 30 ]"
ok "a release that does not start is undone" "! /t/broken/install.sh update && $H && readlink /opt/greencollar/current | grep -q next"
ok "a damaged package is refused" "cp -r /t/next /t/damaged; echo x >>/t/damaged/server/FLOORS; ! /t/damaged/install.sh update"
ok "back to the first release" "/t/next/install.sh rollback && $H && ! readlink /opt/greencollar/current | grep -q next"
ok "no codes in the logs" "! grep -rE 'correct-horse|GC-|Ann|Bob|127\.0\.0\.1' /var/log/greencollar"
ok "logs rotate" "head -c 6000000 /dev/zero | tr '\\0' 'x' >>/var/log/greencollar/server.log; logrotate /etc/logrotate.d/greencollar && ls /var/log/greencollar/server.log.1.gz && [ \$(stat -c %s /var/log/greencollar/server.log) -lt 100000 ]"
ok "stops at once when nobody plays" "s=\$(date +%s); rc-service greencollar stop; [ \$((\$(date +%s) - s)) -le 8 ] && [ -z \"\$(e)\" ]"
ok "uninstalls, keeping what is yours" "$P/install.sh uninstall && [ ! -e /opt/greencollar ] && [ ! -e /etc/init.d/greencollar ] && [ -s /etc/greencollar/server.json ] && cmp /tmp/key $T/server.key"
ok "uninstalls everything if asked" "$P/install.sh uninstall --purge && [ ! -e /etc/greencollar ] && [ ! -e /var/lib/greencollar ]"
[ "${SINGLE:-}" != 1 ] || echo "  note: owners asked for: $(sort -u /tmp/chown.log | cut -d' ' -f1-2 | sort | uniq -c | xargs)"
echo "ALPINE $([ $fails = 0 ] && echo OK || echo "FAILED: $fails")"; exit $fails
