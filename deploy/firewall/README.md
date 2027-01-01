# Firewall examples

`192.0.2.10` is the container, `192.0.2.1` its resolver, `192.168.0.0/16`, `10.0.0.0/8` and `172.16.0.0/12` the private networks. Replace them with yours. These files are examples: they have not been tried on your network.

- `ID.fw`: for `/etc/pve/firewall/ID.fw` on Proxmox (ID: number of the container). Also turn the firewall on for the datacenter and the node, **after** checking that you can still reach the Proxmox page, and on the network card of the container.
- Router: two rules from the WAN, UDP 7777 to `192.0.2.10:7777` and TCP 80 to `192.0.2.10:80` (only for the certificate). No range, no "DMZ host". The page of the router itself must not be reachable from the WAN.
- IPv6: there is no AAAA record and the rules below let nothing in. Do not add one before testing it.

Check from another network: UDP 7777 answers (the test in the game), nothing else does; TCP 80 is closed except for the seconds of a renewal (`nmap -Pn -p- NAME`, `nmap -Pn -sU -p 53,123,7776-7778 NAME`). From the container: `curl -m 5 https://192.168.1.1` and the Proxmox address on 8006 must fail.
