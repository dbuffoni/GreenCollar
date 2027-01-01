#!/bin/sh
# Runs as root INSIDE a throwaway Alpine: everything deploy/ does, from nothing to nothing. In /t: the package, the test certificates, guests/ (shared with outside).
# PART=service: release, crash, shift, updates. PART=cert: certificates from an authority. PORT to PORT+5 are used.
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
ok "installs" "$P/install.sh install"
ok "installs again without harm" "cp -p /etc/greencollar/host_access_code /tmp/code; $P/install.sh install; cmp /tmp/code /etc/greencollar/host_access_code"
ok "secrets are not for everybody" '[ "$(stat -c %a /etc/greencollar/host_access_code /etc/greencollar/server.json /etc/greencollar/cert.env /etc/greencollar | xargs)" = "640 640 600 750" ]'
ok "one job in cron, once" '[ "$(grep -c greencollar /etc/crontabs/root)" = 1 ]'
ok "does not start without a certificate" '! rc-service greencollar start'
echo correct-horse >/etc/greencollar/host_access_code
jq '.port = '$PORT' | .bind_address = "127.0.0.1" | .drain_timeout_seconds = 12' /t/server.json >/etc/greencollar/server.json; chmod 640 /etc/greencollar/server.json
sed -i 's/^DOMAIN=.*/DOMAIN=localhost/' /etc/greencollar/cert.env
ok "refuses a certificate for another name" "! CERT_SAY=1 $D/greencollar-cert --install /t/wrong.crt /t/wrong.key"
ok "refuses an expired one" "! CERT_SAY=1 $D/greencollar-cert --install /t/old.crt /t/old.key"
ok "refuses a key that does not belong" "! CERT_SAY=1 $D/greencollar-cert --install /t/good.crt /t/wrong.key"
ok "puts the right one in place" "CERT_SAY=1 $D/greencollar-cert --install /t/good.crt /t/good.key && [ -s /etc/greencollar/tls/fullchain.pem ]"
ok "a wrong configuration stops the start" "cp -p /etc/greencollar/server.json /tmp/c; echo '{\"port\": 1}' >/etc/greencollar/server.json; ! rc-service greencollar start; cp -p /tmp/c /etc/greencollar/server.json"
ok "starts" "rc-service greencollar start && sleep 3 && $H"
[ $fails = 0 ] || { cat /var/log/greencollar/*.log; echo "ALPINE FAILED: $fails"; exit 1; }
[ "${SINGLE:-}" != 1 ] || ok "as its own user, if there were one" "grep -q greencollar:greencollar /tmp/service_user"
ok "status says how it is" "rc-service greencollar status | grep -q 'certificate_until'"
ok "listens on UDP only" "ss -lun | grep -q 127.0.0.1:$PORT && ! ss -ltn | grep -q :$PORT"
e() { pgrep -f '^/opt/greencollar/.*greencollar-engine' | head -1; }
if [ "$PART" = service ]; then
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
else
# a real authority for tests (Pebble), which really calls on HTTP, here on port PORT+2 instead of 80
apk add --no-progress -q pebble openssl; mkdir -p /t/acme; cd /t/acme
openssl req -x509 -newkey rsa:2048 -nodes -days 2 -subj /CN=localhost -addext subjectAltName=DNS:localhost -keyout k.pem -out c.pem 2>/dev/null
echo '{"pebble":{"listenAddress":"127.0.0.1:'$((PORT + 1))'","managementListenAddress":"127.0.0.1:'$((PORT + 3))'","certificate":"/t/acme/c.pem","privateKey":"/t/acme/k.pem","httpPort":'$((PORT + 2))',"tlsPort":'$((PORT + 4))',"ocspResponderURL":"","externalAccountBindingRequired":false}}' >conf.json
PEBBLE_VA_NOSLEEP=1 PEBBLE_WFE_NONCEREJECT=0 pebble -config conf.json >pebble.log 2>&1 & authority=$!; sleep 2
sed -i "s|^ACME_SERVER=.*|ACME_SERVER=https://localhost:$((PORT + 1))/dir|" /etc/greencollar/cert.env
export LEGO_CA_CERTIFICATES=/t/acme/c.pem LEGO_NO_RANDOM_SLEEP=true CERT_SAY=1; L=/etc/greencollar/tls/fullchain.pem; C="$D/greencollar-cert"
ok "the authority cannot call: the old certificate stays" "! LEGO_HTTP_ADDRESS=127.0.0.1:$((PORT + 5)) $C && cmp /t/good.crt $L"
export LEGO_HTTP_ADDRESS=127.0.0.1:$((PORT + 2))
a=$(e); ok "a certificate from the authority, and a restart when nobody is in" "$C && ! cmp -s /t/good.crt $L && openssl x509 -noout -issuer -in $L | grep -qi pebble && sleep 3 && $H && [ \$(e) != $a ]"
ok "the game does not keep the lock" "flock -n /var/lib/greencollar-acme/lock true"
a=$(e); cp $L /tmp/first; ok "nothing due, nothing done" "$C && cmp /tmp/first $L && [ \$(e) = $a ]"
ok "nobody listens afterwards" "! ss -ltn | grep -q :$((PORT + 2))"
a=$(e); ok "a renewal, and a restart" "LEGO_RENEW_FORCE=true $C && ! cmp -s /tmp/first $L && sleep 3 && $H && [ \$(e) != $a ]"
cp $L /tmp/first; kill $authority; sleep 1; ok "the authority is away: the old certificate stays" "! LEGO_RENEW_FORCE=true $C && cmp /tmp/first $L && $H"
ok "with none it asks nobody" "sed -i 's/^ACME_SERVER=.*/ACME_SERVER=none/' /etc/greencollar/cert.env; $C && cmp /tmp/first $L"
ok "no name, no request" "cp -p /etc/greencollar/cert.env /tmp/ce; sed -i 's/^DOMAIN=.*/DOMAIN=/' /etc/greencollar/cert.env; ! $C; cp -p /tmp/ce /etc/greencollar/cert.env"
ok "settings open to everybody are refused" "chmod 644 /etc/greencollar/cert.env; ! $C; chmod 600 /etc/greencollar/cert.env"
cd /
fi
ok "stops at once when nobody plays" "s=\$(date +%s); rc-service greencollar stop; [ \$((\$(date +%s) - s)) -le 8 ] && [ -z \"\$(e)\" ]"
ok "uninstalls, keeping what is yours" "$P/install.sh uninstall && [ ! -e /opt/greencollar ] && [ ! -e /etc/init.d/greencollar ] && [ -s /etc/greencollar/server.json ] && ! grep -q greencollar /etc/crontabs/root"
ok "uninstalls everything if asked" "$P/install.sh uninstall --purge && [ ! -e /etc/greencollar ] && [ ! -e /var/lib/greencollar ]"
[ "${SINGLE:-}" != 1 ] || echo "  note: owners asked for: $(sort -u /tmp/chown.log | cut -d' ' -f1-2 | sort | uniq -c | xargs)"
echo "ALPINE $([ $fails = 0 ] && echo OK || echo "FAILED: $fails")"; exit $fails
