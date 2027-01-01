# A Green Collar server at home: Proxmox, Alpine, Cloudflare

What you get: an unprivileged container that runs the server, one open UDP port, a name that follows your address, a certificate that renews itself.
Wherever you read `play.example.net`, `192.0.2.10` or `7777`, put your own.

**Before you start**

1. *Can you be reached?* Compare the WAN address shown by your router with the one shown by `curl https://api.ipify.org`. If they differ you are behind CGNAT: ask your provider for a public IPv4, or this will not work.
2. A domain on Cloudflare. The record must be **DNS only** (grey cloud): the proxy does not carry the game. So whoever knows the name can see your address.
3. A separate network (VLAN or bridge) for the container, really routed and filtered. Not the "DMZ host" of the router, which opens everything.

## 1. Container

Proxmox, *Create CT*: name `greencollar-server`, **unprivileged**, newest stable Alpine template (`pveam update; pveam available | grep alpine`), 8 GB disk, 2 processors, 2048 MB memory, 512 MB swap, static address on
the separate network, *Firewall* on. Leave nesting and every other feature off. Options: *Start at boot*. You work from the Proxmox console: no SSH.

## 2. Install

Copy the package and its `.sha256` into the container (from the Proxmox host: `pct push ID FILE /root/FILE`), then:

```sh
apk update && apk upgrade
cd /root && sha256sum -c greencollar-server-*.tar.gz.sha256
tar xzf greencollar-server-*.tar.gz && cd greencollar-server-*/
./install.sh install
cat /etc/greencollar/host_access_code     # for those who may open lobbies
```

| Where | What |
| --- | --- |
| `/opt/greencollar/releases`, `current` | releases, and the one in use |
| `/etc/greencollar/server.json` | settings; `greencollar-server --check-config` explains what is wrong |
| `/etc/greencollar/host_access_code` | the access code: one line, at least 10 characters |
| `/etc/greencollar/tls` | certificate and key |
| `/etc/greencollar/ddns.env`, `cert.env` | Cloudflare tokens, root only |
| `/var/log/greencollar` | log, one JSON object a line, at most seven files of 5 MB |
| `/var/lib/greencollar` | `status.json`, nothing else of value |

## 3. Name and certificate

In Cloudflare create an A record `play`, DNS only, TTL 2 minutes, with any address. Then two API tokens, both limited to this zone: one *DNS: Edit*, one *Zone: Read* and *DNS: Edit*.

```sh
vi /etc/greencollar/ddns.env     # the first token, zone, record
greencollar-ddns; echo $?        # 0: the record now has your address
vi /etc/greencollar/cert.env     # the second token, the name
greencollar-cert                 # rehearsal with the staging authority
```

To find the record identifier without leaving the token in the history of the shell:

```sh
. /etc/greencollar/ddns.env
printf 'header = "Authorization: Bearer %s"' "$CF_API_TOKEN" | curl -s --config - "https://api.cloudflare.com/client/v4/zones/$CF_ZONE_ID/dns_records?type=A" | jq -r '.result[] | .id + " " + .name'
```

If the rehearsal works, set `ACME_SERVER=letsencrypt`, delete `/var/lib/greencollar-acme/certificates` and run `greencollar-cert` again. From then on cron does both things: the address every five minutes, the certificate every hour. A
renewed certificate is used at the next restart, which happens by itself when nobody is in (or in any case three days before the old one expires).

## 4. Start

```sh
rc-service greencollar start
rc-service greencollar status
ss -lun | grep 7777
ps -o user,args | grep greencollar-engine     # not root
```

Reboot the container once and check again.

## 5. Firewall

See [firewall examples](../../deploy/firewall/README.md). In short: the router forwards **only UDP 7777** to the container; the container may reach DNS and HTTPS on the internet, and nothing in your house.

Then try from **another network** (a phone as hotspot): in the game, *Settings > Network*, name and port, *Test the connection*. From inside your house the name must also work: either the router supports
hairpin NAT, or your internal DNS answers `play.example.net` with the private address. Always use the name: the certificate is for that.

## 6. Everyday life

| | |
| --- | --- |
| How is it? | `rc-service greencollar status` |
| New release | unpack it, `./install.sh update` (`--drain` lets a shift in progress finish, for at most `drain_timeout_seconds`). If it does not start, the old one comes back |
| Go back | `./install.sh rollback` |
| New access code | write it in `host_access_code`, restart |
| DNS trouble | `cat /var/lib/greencollar-ddns/failures /var/lib/greencollar-ddns/last_success` |
| Certificate trouble | `/var/lib/greencollar-acme/last.log` |
| Remove | `./install.sh uninstall`; with `--purge` also configuration and certificates |

Back up the container with Proxmox (it contains secrets: encrypt the backups) and try restoring it once. A stop of the service ends the shifts that do not finish in time: nothing survives a restart.

**If something is wrong**: turn off the forwarding rule on the router, stop the service, change access code and Cloudflare tokens, read the logs, reinstall a release you trust.

**What stays open**: somebody with enough bandwidth can still fill your line. No setting here prevents that; changing address and closing the port does.

## Building the package

`.github/workflows/build-server.yml` does it on every tag and by hand. On your own: `deploy/alpine/build-runtime.sh` inside Alpine builds the engine, `deploy/package.sh ENGINE` the package.
The engine is the exact revision of the game (4.8-stable) for musl, with three limits tightened: size of packets, waiting data, and packets small enough for every network.
