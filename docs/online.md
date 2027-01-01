# Online games: how they work

Playing alone and hosting on one's own network are as before and need no server. An online game goes through a **dedicated server**: one process, one encrypted UDP port, up to
four teams at once by default. How to install one: [deployment](deployment/README.md).

## Who does what

| File | What |
| --- | --- |
| `src/net/wire.gd` | messages outside the game: kinds, fields, limits, error texts, invitations. `VERSION` of the protocol |
| `src/net/line.gd` | the player's side: finds the server, accepts only its certificate, holds on, comes back by itself |
| `src/net/hall.gd` | the server's side: the door, limits, configuration, log, closing down |
| `src/net/session.gd` | one team: seats, supervisor, invitation, its shift |
| `src/net/tube.gd` | the network as one game sees it, inside the shared connection |
| `src/net/paper.gd` | the game without a screen: same rules, nothing drawn |
| `src/net/card.gd` | address and certificate of a server in one line |
| `src/net/server.gd` | start of the server and its options |
| `src/referee.gd` | checks what the players' computers say they did |
| `src/ui/online.gd`, `src/ui/lobby.gd` | the pages |

There is **one copy of the rules** (`World` and its parts) for playing alone, hosting and the dedicated server.

## Connection

ENet over UDP with DTLS. The server makes its own certificate when it is installed, and keeps it for good. Players get it with the **card** of the server (`src/net/card.gd`): one line,
`ADDRESS:PORT#CERTIFICATE`, pasted in *Settings > Network* or found in `server.txt` beside the game. The client accepts that certificate and no other, whatever the address; if anything is wrong it stops. There is no way to play without encryption.

| ENet channel | Delivery | What travels |
| --- | --- | --- |
| 0 control | reliable, in order | `Wire` messages |
| 1 sure | reliable, in order | the calls of the game: rooms, furniture, damage, inventory, results |
| 2 state | unreliable, in order | positions of players, 20 a second |
| 3 loose | unreliable | zombies, 15 times a second in packets of at most 115; shots and small effects |

Packets of channels 1-3 start with one byte, the number of the shift: whatever is late from an earlier one is dropped. What follows is a Godot remote call; only calls and their paths
(kinds 0-2) are accepted from players, and the functions reserved to whoever runs the game cannot be called by anybody else. Objects are never decoded.

### Messages

One byte for the kind, then the fields. `s`: text, one byte of length, at most 64 characters of valid UTF-8 without control signs. `i`: 4 bytes. `b`: 1 byte. `x`: 2 bytes of length, then bytes
(at most 64 from a client). Anything longer, shorter or unknown is dropped; whoever insists is disconnected.

| # | Message | Fields | From |
| --- | --- | --- | --- |
| 0 | HELLO | i protocol, s version of the game | client |
| 1 | WELCOME | s name of the server, b flags (1: access code wanted, 2: closing down) | server |
| 2 | CREATE | s access code, s name, b character, b weapon, i points, x benefits | client |
| 3 | JOIN | s invitation, then as CREATE | client |
| 4 | RESUME | x token | client |
| 5 | SEATED | b seat, x new token | server |
| 6 | ROSTER | x JSON: boss, most, playing, seats (id, name, hero, weapon, points, ready, on) | server |
| 7 | DRESS | b character, b weapon, i points, x benefits | client |
| 8 | READY | b 0 or 1 | client |
| 9 | START | | supervisor |
| 10 | BEGIN | b number of the shift | server |
| 11 | OVER | | server |
| 12 | KICK | b seat | supervisor |
| 13 | ROTATE | | supervisor |
| 14 | INVITE | s new invitation | server |
| 15 | LEAVE | | client |
| 16 | ERROR | b reason (`Wire.E`) | server |
| 17, 18 | PING, PONG | i time (PONG also i microseconds of a server step) | client, server |

No message carries a sentence for players: the server sends codes (`Wire.E`, `World.SAY`) and items, and each computer writes them in the language of whoever is in front of it. The language is never sent.

Raise `Wire.VERSION` when a message, or a remote call of the game, changes; `config/version` in `project.godot` must match too.

## Codes and tokens

- **Access code of the server**: opens lobbies. Given by whoever runs the server; never saved by the game.
- **Invitation** `GC-XXXX-XXXX`: eight signs out of 32 (40 bits, without I, O, 0 and 1), from the cryptographic generator. Enters one lobby, until it closes, the supervisor changes it or 30 minutes pass
  with nothing happening. Useless once the shift has begun.
- **Token of the seat**: 256 bits, in memory only. Gives the seat back after a dropped line, and is replaced every time.

The server only keeps keyed digests, compared in constant time. None of these ever reaches a log.

Limits: 10 s to sit down; 5 wrong codes a minute from one address; 60 a minute altogether, after which only addresses that have made no mistakes may still try; 10 new lobbies in ten minutes and
16 connections from one address; 1200 bytes a packet, 150 packets and 48 KB a second from one player.

## A lost line

After six seconds without a word the client tries again, more and more slowly, looking the address up each time. The seat is kept for two minutes. Meanwhile the character cannot be seen, hurt or
followed, and does not count for exits or votes; if everybody is missing, the floor waits. On return the world is built again from the state of the server: nothing is given twice. After two minutes the seat is
free, as when somebody leaves. If the supervisor goes, the longest serving of those present takes over. A server that restarts does not remember its shifts.

## What is believed

The server decides damage, zombies, ammunition, inventory, furniture, traps, doors, objectives and points. Each player moves and aims at once on their own screen; the referee checks every step (speed, walls,
furniture), rate of fire, spread and origin of the shots, reloads and abilities, and puts back whoever asks too much.

Not checked, because there are no accounts: the points and benefits a player says they have earned in their career. The server only makes sure that weapon and benefits fit those points.

## Tests

| Command | What |
| --- | --- |
| `tests/multiplayer/unit.sh` | messages, certificates, door, lobby, two teams, lost lines, limits, closing down |
| `tests/multiplayer/play.sh` | two teams of bots at once, in three languages, with dropped lines; a pair through 150 ms and 2% losses, and nine seconds of nothing |
| `tests/multiplayer/load.sh ENGINE_FOLDER [TEAMS]` | processor, memory and traffic of a packaged server |
| `tests/multiplayer/alpine.sh PACKAGE ALPINE_ROOTFS.tar.gz` | installer, service, card and updates in a throwaway Alpine |
| `tests/test_referee.gd` | honest play is left alone, the rest is not (in `tests/run.sh`) |
