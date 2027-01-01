# A Green Collar server at home: Proxmox, Alpine, and the router

What you get: an unprivileged container that runs the server, one UDP port for the game, a name that follows your address, and a line to give to the players.
Wherever you read `play.example.net`, `192.0.2.10` or `7777`, put your own.

**Before you start**

1. *Can you be reached?* Compare the WAN address shown by your router with the one shown by `curl https://api.ipify.org`. If they differ you are behind CGNAT: ask your provider for a public IPv4, or this will not work.
2. A name that follows your address, kept by the **dynamic DNS service of your router** (usually *DDNS* or *Dynamic DNS* in its pages). Nothing in the container deals with it. Whoever knows the name can see your address.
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
| `/etc/greencollar/tls` | certificate and key of the server: **back them up** |
| `/var/log/greencollar` | log, one JSON object a line, at most seven files of 5 MB |
| `/var/lib/greencollar` | `status.json`, nothing else of value |

## 3. Name and card

Turn on the DDNS of the router and check that `nslookup play.example.net` gives your WAN address. Then print the card of the server:

```sh
greencollar-card play.example.net          # add the port if the one open on the router is not 7777
```

It is one line, `play.example.net:7777#MII...`: the address, and the certificate the server made for itself. Give it to the players, who have two ways to use it:

- paste it in *Settings > Network*, in the first field: the rest fills itself in;
- or find it already there, if you put the line in a file called `server.txt` beside the program of the game before giving them the folder.

There is nothing secret in the card, but it says where your house is on the internet: do not publish it. The `Identity` printed under it must be the one the game shows.

**Keep `/etc/greencollar/tls`.** The game recognises the server by it: if it is lost, or somebody else may have read `server.key`, delete both files, run `./install.sh install` again, and give everybody the new card.

## 4. Check

The installer has already started the service, now and at every boot.

```sh
rc-service greencollar status
ss -lun | grep 7777
ps -o user,args | grep greencollar-engine     # not root
```

Reboot the container once and check again.

## 5. Firewall

See [firewall examples](../../deploy/firewall/README.md). In short: the router forwards **only UDP 7777** to the container; the container may reach DNS and HTTPS on the internet (for the updates of Alpine), and nothing in your house.

Then try from **another network** (a phone as hotspot): in the game, *Settings > Network*, paste the card, *Test the connection*. Inside your house the name may not work (the router
would have to support hairpin NAT): then, after pasting the card, write the private address of the container over the name. The identity stays the same, and that is what counts.

## 6. Everyday life

| | |
| --- | --- |
| How is it? | `rc-service greencollar status` |
| New release | unpack it, `./install.sh update` (`--drain` lets a shift in progress finish, for at most `drain_timeout_seconds`). If it does not start, the old one comes back |
| Go back | `./install.sh rollback` |
| New access code | write it in `host_access_code`, restart |
| Name trouble | the DDNS page of the router; `nslookup play.example.net` must give your WAN address |
| Remove | `./install.sh uninstall`; with `--purge` also configuration and certificates |

Back up the container with Proxmox (it contains secrets: encrypt the backups) and try restoring it once. A stop of the service ends the shifts that do not finish in time: nothing survives a restart.

**If something is wrong**: turn off the forwarding rule on the router, stop the service, change the access code, read the logs, reinstall a release you trust.

**What stays open**: somebody with enough bandwidth can still fill your line. No setting here prevents that; changing address and closing the port does.

## Building the package

`.github/workflows/build-server.yml` does it on every tag and by hand. On your own: `deploy/alpine/build-runtime.sh` inside Alpine builds the engine, `deploy/package.sh ENGINE` the package.
The engine is the exact revision of the game (4.8-stable) for musl, with three limits tightened: size of packets, waiting data, and packets small enough for every network.
