# Weapons: development plan

Branch `weapons`. The full design, with every number, is the Notion page "Green Collar Weapons"; what is in the code wins once a stage is done.

## Rules of the work

- One stage at a time, one commit per stage, and only with `tests/run.sh` green. A stage that touches the network also needs `tests/play.sh` and `tests/four.sh`.
- Every stage adds its own tests before the next one starts. No existing test is removed: one that checks a rule replaced by the design is rewritten to check the new rule.
- The game stays playable after every stage. `main` is not touched until the end.
- New logic goes in new files, `world.gd` only calls it. Numbers live in data tables, never in the middle of the code.
- The host decides ammo, backpack, vouchers and gadgets. Clients only ask.

## Stages

| # | Stage | What changes | How it is checked |
| --- | --- | --- | --- |
| 1 | Main weapon and ammo | Twelve main weapons unlocked by rank, chosen before the run; new numbers; one ammo box for all; empty = revolver; main weapons gone from rooms and drops | `test_arsenal`, `test_ammo`, network games |
| 2 | Backpack | Three places for bombs, traps and melee; four bombs and the throw; swap with E; new controls and HUD | `test_backpack`, `test_bombs`, network games |
| 3 | Friendly fire | Bullets, blasts and fire hurt team-mates by fixed rules; red aim line | `test_friendly`, network games |
| 4 | Vouchers | One per cleared floor, the screen, gadget levels, final form, refill, late joiners, bots | `test_vouchers`, network games |
| 5 | Gadgets A | Pistol, submachine gun, pump shotgun | `test_gadgets a`, every gadget at both levels |
| 6 | Gadgets B | Crossbow, nail gun, double-barrel | `test_gadgets b` |
| 7 | Gadgets C | Assault rifle, sniper rifle, shock gun | `test_gadgets c` |
| 8 | Gadgets D | Machine gun, flamethrower, grenade launcher | `test_gadgets d` |
| 9 | Look and sound | Bomb, box and voucher models, 48 icons, effects, sounds, final form pieces | photographs, `test_sfx`, frame rate with a full horde |
| 10 | Balance | Seconds of fire per box, damage over time against the design, whole runs with bots | `balance.sh` before and after, README |

## Risks

- **Ammo moves to the host.** Today each computer counts its own. The client keeps predicting, so shooting never waits for the network, and the host corrects it.
- **Endless chains.** Every hit knows whether it comes from a gadget; gadget hits never trigger gadgets.
- **Frame time.** Vortices, pools and spheres go through one shared list with a cap, measured with 220 zombies.
- **Difficulty.** Starting with a real weapon makes the first floor easier: measured after stages 1 and 4, corrected only in stage 10.

## Measured at the end (one bot alone, leaving at the first exit)

All ten stages are done. The horde still has the numbers approved before the weapons (`base` 5, `per_floor` 1.4).

| Where | Cleared |
| --- | --- |
| Floor 1, pistol, submachine gun, pump shotgun | 15 of 16 (7 of 19 after stage 1: since then bombs, and bots no longer upset the paths of the horde) |
| Floor 4 with three vouchers, all twelve weapons | 25 of 60 |
| Floor 5, with the CEO | 0 of 25 |
| Floor 1, pistol, `base` 7 / 8.5 / 10 | 5 of 8 / 2 of 9 / 0 of 10 |
| `base` 7 and `per_floor` 0.9: floor 1, then floor 4 with the submachine gun | 10 of 16, then 2 of 5 |

On floor 4, out of 5 games each: machine gun and shock gun 4; crossbow and rifle 3; pistol, pump shotgun, nail gun, double-barrel and flamethrower 2; submachine
gun 1. Out of 10: grenade launcher 1, sniper rifle 0. Few games per weapon: differences of one or two mean nothing. Bots aim at the nearest zombie, so they waste
weapons that need a line or a crowd.

220 zombies: 4.9 ms per tick, against 4.7 on `main`. In a window, with every kind of patch on the floor, 24.6 ms per frame against 21.4 without.
