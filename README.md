# Green Collar

## What it is
A cooperative rogue-lite for 1-4 players, seen from an isometric camera, in an office tower overrun by zombie colleagues. HR's newest interns
drag furniture into barricades, place traps and hold out against endless hordes: the longer they stay, the better they get paid.
Ten floors of 4-5 rooms, ten zombie characters, 16 weapons, dismemberment, and a CEO to deal with on floors 5 and 10.

## Project instructions (for Claude)
- **Language, permanent rule:** talk to the project owner in Italian. The software itself is written in English, with British spelling: code, comments, tests, logs, file names,
  documentation, commit messages and the original of every game text. Translations live only in `localization/`: `tests/test_language.sh` fails if Italian appears anywhere else.
- Be direct; when there is a choice, give one reasoned recommendation. Game texts use dry corporate humour.
- **In the Claude project** we discuss ideas, rules, balance and code: nothing can run there, so proposals must be marked as untested.
  **Claude Code**, on the local machine, changes the code, runs the tests and produces assets. A finished decision ends with a block to hand over:
  goal, behaviour, values, files, assets needed, checks.
- **AssetPipeline** (models, animations, sounds) exists only on the local machine: it is not available in the Claude project and must not be replaced by
  cloud services. If an asset is needed, describe it: look, movement, length, speed.
- Do not invent functions, values or assets: start from `src/balance.gd`, `src/db.gd` and `CATALOG.md` (generated, never edited by hand). Use codes for
  characters and animations, for example `Z07.A40`. `assets/` is not needed in the Claude project: ask for a picture instead.
- **Decided:** one main weapon per run, chosen before it, plus the revolver; at most 3 traps; one new zombie type per floor; hordes never in unison; weapons that feel very different and a very
  strong bat; the Security Guard shoots at random; the CEO loses pieces only when he dies. If a proposal contradicts this, say so.
- **Limits:** the server decides everything online; up to 220 zombies alive, with baked poses and no individual skeletons.
- The repository is public: never commit passwords, tokens or personal data.

## Running it
Godot 4.8 (GDScript) + Blender.

    source ~/Dev/AssetPipeline/env.sh
    $GODOT --path .                      # menu: play alone, host, join (UDP port 27800), or online through a server
    tests/run.sh                         # all the tests without graphics, in parallel
    tests/one.sh kick medic "gadgets a"  # only these
    tests/play.sh ; tests/four.sh        # network games played by bots: pairs, and four players
    tests/multiplayer/unit.sh ; tests/multiplayer/play.sh    # dedicated server: its rules, then bots on it (docs/online.md has the others)
    tests/balance.sh 1 1 1 10            # difficulty: players, floor, seconds of siege before leaving, games
    tests/balance.sh 1 5 1 10 "" sniper  # the same with a weapon; from floor 2 on bots start with the vouchers of the floors below
    tests/balance.sh 1 1 1 10 base:7,alive:2.5      # the same with other horde numbers, without touching the files
    $GODOT --path . -- solo hero=P02     # start with that character
    $GODOT --path . --disable-vsync -- solo bot bench=100 quit=26     # measure the frame rate

Check sheets, saved as pictures:

    $GODOT --path . --windowed --disable-vsync --resolution 1280x720 -s res://tests/ui_sheet.gd -- FOLDER             # every screen of the interface
    $GODOT --fixed-fps 60 --path . -s res://tests/fx_sheet.gd -- sheet.png shotgun boom wreck:desk    # effects
    $GODOT --fixed-fps 60 --path . -s res://tests/hold_sheet.gd -- sheet.png desk sofa                # hands on furniture, with measures
    $GODOT --fixed-fps 60 --path . -s res://tests/siege_sheet.gd -- sheet.png cabinet                 # barricades
    $GODOT --fixed-fps 60 --path . -s res://tests/stance_sheet.gd -- hero=P03 sheet.png               # weapons in a character's hands
    $GODOT --windowed --disable-vsync --resolution 1280x720 --path . -s res://tests/gadget_sheet.gd -- FOLDER forms|effects   # gadgets
    $GODOT --fixed-fps 60 --windowed --disable-vsync --resolution 1280x720 --path . -s res://tests/act_sheet.gd -- sheet.png kick|self|mate   # kick and first aid on every character
    $GODOT --path . -s res://tests/gallery.gd -- picture.png                                          # weapons and traps
    $GODOT --path . -s res://tests/staff_group.gd -- sheet.png                                        # all the zombies in a row

The standard keys; every one can be changed in *Settings*, and the hints on screen, the handbook and the training always show the ones in use.

| action | keyboard and mouse | controller (Action / Classic where it differs) |
|---|---|---|
| move / run / aim and shoot | WASD or arrows / Shift / mouse | left stick / LB (L3) / right stick and RT |
| grab or release furniture, exchange an item, revive (hold) | E | A |
| reload, or rotate the furniture held | R | X |
| kick: push a small zombie back, topple a cabinet, bookshelf, fridge or server | F | B (Y) |
| backpack item: hold to aim, release to use / cancel | right button or G / Esc | LT / B |
| next item / slots 1, 2 and 3 | T / 1, 2, 3 | Y (D-pad down) |
| active ability / choose a card | Space / 1-3 | RB (L3 is run, R3 the ability) |
| turn the view / zoom | Q and C / wheel | D-pad (LB and RB) |
| signal: tap to mark, hold for the wheel / team status | middle button / Tab | hold View / tap View |
| done barricading | Enter | R3 (D-pad left) |
| controls, pause: alone, both stop the game | H or F1, Esc | Menu |

F3 frame rate, F12 a picture in `user://screenshots`. With `-- dev` also F4 network, F5 simulation, F6 grid and paths.

## Rules
The numbers behind phases, horde, exit, points, career and benefits are all in **`src/balance.gd`**.

**A floor.** 45 s to barricade (it ends early if everyone is ready), then the siege:

| phase | length | leave? | cards shown face up | points per kill |
|---|---|---|---|---|
| Regular shift | 90 s | no | | 1 |
| First exit | 20 s | yes | 0 of 3 | 1 |
| Tier-one overtime | 60 s | no | | 1.5 |
| Second exit | 20 s | yes | 1 of 3 | 1.5 |
| Tier-two overtime | 45 s | no | | 2 |
| Open exit | no limit | always | 2 of 3 | 3 |

In the last 10 s of a shift and while the exit is open for 20 s nobody new comes in and doors take no damage. To leave, the whole team stands in the lit
square for 3 s; anyone down must be revived first. On floors 5 and 10 the exit stays closed while the CEO is alive.

**The horde.** Arrivals every 10 s = `(5 + 1.4 * floor + s / 15) * team`, where `s` counts the seconds of shift on this floor (exits excluded) and
`team = 1 + 0.9 * (players - 1)`. At most `3 * arrivals` alive together, never more than 220. Six zombies wait outside each door. Health grows by 12% per floor.
Arrivals come in waves and small groups whose average is the formula.

**Cards** (`perks.gd`). After each floor every player takes one of three, from a personal deck of 68 copies (4 of each common card, 2 rare, 1 epic).
A face-down card shows only its category. Passive cards add up; only one active card can be carried. In a team, whoever has not chosen after 30 s
gets one at random. Cards last for one run.

**Points and career.** Kills are worth points for the whole team; the floor objective adds 20%. Points are divided among the players when the floor is
cleared and are lost if the team falls. They build a career of seven ranks; every promotion gives one small benefit, redistributed freely from the profile.

**Staff archive** (`save.gd`, `register.gd`, `profile.gd`). Up to four people on one computer, each with a name, language, career, choices and record of service. The first
start asks for a language and a name, then shows the orientation film and offers the training; with several people the game asks who is clocking in. It is a small database in `user://save_staff.cfg`, on this computer only: every
write goes to a new file that then takes the place of the old one, which stays as a copy and is used if the file is damaged. Online, colleagues see the name only.
`Save.newcomer()` is true until somebody has finished a run or cleared a floor. The film (`src/ui/film.gd`) is `assets/film/intro.ogv` (Ogg Theora, the only video Godot plays): it is **not in the repository**, and without it the same
story is told on a page. Its captions are English: for the other languages `film.gd` lays translated ones over them, at the same seconds. A film of its own for a language is `intro.it.ogv` or `intro.fr.ogv`, captions included. What must be shown once (film, training) goes in `Save.ONCE`: ask
with `Save.due(id)`, then `Save.mark(id)`, whether it was watched or skipped.

**Objectives, memos, streaks** (`shift.gd`). Every floor has an optional objective and, from the second, an internal memo that changes the rules (lights off,
faster but weaker zombies, wet floor...). Team kills close together build a streak: rewards at 10, 25, 50 and 90. None of them ever adds cards.

**Doors wear out.** Whoever waits outside cracks the glass of a closed door, then knocks it out piece by piece (`DB.GLASS_TIME`, `glass.gdshader`). For show only:
the door itself holds exactly as long as before.

**Moving furniture.** One cell at a time on the server, but each step is accepted just before the previous one ends (`World.LEAD`), so it runs without stopping.
Furniture shoves whatever furniture it meets, in a row or branching out (`Room.train`); a wall, a player in the way or a piece somebody else is moving
stops the whole row. The pace is `Balance.HAUL`, 20% above the times in `DB.FURN`, and every further piece takes 20% off (`HAUL_MORE`).
Feet really step (`step_modifier.gd`): the one on the floor stays where it landed, at any speed and in any direction (`tests/test_skate.gd`).
Aiming while standing works the same way: the torso follows the aim, the feet stay put and step round only past a certain twist (`tests/test_turn.gd`).
Diagonals are real steps, a piece pushed against a wall next to a doorway slips into it, and a turn asked for while it moves waits for the end of the step.

**Solid world.** Walls and furniture are solid for everyone. Zombies come in only through doors; furniture right behind a door makes it hold about four times
longer. They walk around furniture while there is another way, otherwise they break it; chairs and plants get trampled, with a stumble.

**Weapons and traps.** The main weapon is chosen before the run among those the career has unlocked, and stays for the whole run;
the revolver has infinite ammo, takes over by itself when the other is empty and goes back as soon as there are rounds: no key changes weapon. The host counts the rounds
(`arsenal.gd`), players predict them. Ordinary ammunition comes only from the **cabinet** of the floor (`dispenser.gd`, `Room.depot`): one box at a time, the next after
`Balance.REFILL` seconds of siege (40 alone, 15 with four). The **backpack** (`backpack.gd`) has three fixed places for bombs, traps, first aid kits and what breaks (bat, axe, extinguisher); equal items
take one place each, nothing ever shifts, and every item has a number, so the host knows exactly which one is used or exchanged. Bombs (`bombs.gd`) leave patches on the floor (`zones.gd`).
Every floor cleared pays a stationery voucher (`shop.gd`): gadgets for the main weapon (`gadgets.gd`, all 48 in one table; `src/kits/` has one file per weapon with what they do, on the host only; `gadget_fx.gd` and
`final_form.gd` what is seen), their second level, the final form, or a refill. What a gadget does never triggers another gadget. Every weapon has its
own rhythm (`burst`, `gap`, `spin` in `db.gd`; `tests/test_fire.gd` prints shots and damage per second). Melee has a short reach but is very strong: every
third bat hit in a row counts double. Water carries shocks, oil catches fire. Alone, you get back up once per floor.

**The kick** (`kick.gd`, `Balance.KICK`): no damage, one target, 1.2 m, one a second. Small zombies (`"kick"` in `DB.ZOMBIES`) go back 2 m unless something is in the way, medium ones stagger, heavy ones do not move.
The host decides at the moment of impact. Colleagues are never moved. **First aid kits** (`medic.gd`, `Balance.AID`): one per player on every floor; 30 health in 2.5 s, to oneself or to somebody within 1.5 m.
A blow, the distance or the cancel key interrupt the treatment, and the kit is used up only at the end. **Signals** (`pings.gd`): a mark for five seconds, one a second per player.

**Training** (`training.gd`, `induction.gd`): seven modules on a floor that is always the same (`Training.SEED`), with the real game and `World.drill` on: no clock, no arrivals, nothing reaches the career.
Newcomers are invited after the film; who stops halfway goes on from that module, who finishes or skips is not asked again until `Save.EDITION` is raised. It is always in the portal and the handbook.
A module is a list of steps (what to say, when it is done): `tests/test_training.gd` plays them all.

**Things that explode** (`boom` in `DB.FURN`, `DB.PILE`; `tests/test_boom.gd`): a copier takes 5 revolver shots, a server 10 with a bigger blast, an
extinguisher one. Extinguishers close together go off together and add up. They hurt players too.

## Online

A dedicated server (`src/net/`, entry `src/net/server.tscn`) runs the same `World` without a screen (`world.paper`), several teams at once behind one encrypted UDP port. Protocol, limits, codes and what is
checked: [docs/online.md](docs/online.md). Installing one on Alpine: [docs/deployment](docs/deployment/README.md), files in `deploy/`.
Rules to keep: a client asks and the host decides, also about positions (`sv_state`, `referee.gd`); whoever has lost the connection is in `world.absent` and nothing may happen to them; what
happens when they come back is in `sv_ready`, so **new state of a floor must be sent there too**; nothing in the rules may read the screen unless `src/net/paper.gd` has its counterpart; raise `Wire.VERSION`
when a remote call changes. A server on this computer: `tests/multiplayer/server.sh FOLDER PORT` (access code `correct-horse`), then `guest=create|join` as in `tests/multiplayer/guest.gd`.

## Playable characters
| code | name | background | advantage | files (`assets/characters/`) | height |
|---|---|---|---|---|---|
| P01 | Intern 03 | Ex-special forces | Reload 10% faster | `marine` | 1.80 m |
| P02 | Intern 04 | Former curling champion | Move furniture 20% faster | `p02_curling` | 1.72 m |
| P04 | Intern 05 | Ex-warehouse runner | +6% speed | `p04_runner` | 1.80 m |
| P03 | Intern 06 | Ex-convict, second-chance programme | +15 maximum health | `p03_recovery` | 1.88 m |

Chosen from the menu (`picker.gd`), saved, and visible online. Two players can take the same one: the ring on the floor tells them apart. Data in `DB.HEROES`.

A new character is built in AssetPipeline (`work/<name>`); then `tools/anims/import_hero.sh <name>` brings in model and animations, compresses the 4096
textures and fits the animations to its legs (`ground.gd`). Hands, weapons and furniture adapt to its size by themselves; `stance_sheet.gd` (palm on the
weapon), `hold_sheet.gd` (furniture) and `feet_sheet.gd` (feet) check it.

## Zombies
| code | zombie | from floor | what only they do |
|---|---|---|---|
| Z07 | Clerk | 1, always | nothing: the common zombie |
| Z04 | Junior Developer | 1 | runs and jumps over desks and low barricades |
| Z09 | Cleaner | 2 | wets the floor: slippery, and it conducts electricity |
| Z08 | Janitor | 3 | lifts furniture and throws it |
| Z10 | Security Guard | 4 | shoots at random, other zombies included |
| Z03 | Manager | 5 | vomits acid, and explodes when he dies |
| Z06 | Accountant | 6 | grabs and holds until somebody shoots her |
| Z05 | Developer | 7 | disarms traps |
| Z02 | Director | 8 | calls and enrages everyone nearby |
| Z01 | CEO | 5 and 10 | fires a player: the whole horde goes after them |

Each floor introduces one type (`lvl` in `DB.ZOMBIES`). `Shift.roster` decides who is really in: clerks, the debut, and a random part of those already met
(1, 2, 2, 3, 3, 4, 4, 5, 5, 6 special types from floor 1 to 10). From floor 2 some of them crawl.

They start from the pictures `AssetPipeline/input/Z01..Z10`: `build_character.py z03_manager --to lods`, then `tools/anims/bake_staff.sh z03_manager` brings the
model, the shared animations and its own into `assets/characters/staff/<body>.res`. Its own clips are in `work/gc_staff`, their cuts in `HordeBaker.OWN`, the
character in `DB.ZOMBIES`, the logic in `Horde._special`. Try one: `$GODOT --headless --path . -s res://tests/test_staff.gd -- guard`.

**Pose touch-ups** (`horde_pose.gd`, applied while baking): the mouth opens (`MOUTH`), hits reach the surface of doors and furniture (`STRIKE`), every run
carries the arms in its own way (`RUN`). After a change: raise `VERSION`, run `tools/anims/rebake.sh` (all in about 40 s, no GPU) and `tests/test_contact.gd`.

**How the horde moves** (`gait.gd`): 21 shared gaits from 0.45 to 5.5 m/s (`Gait.SPEED`), plus the personal ones. Every zombie's pace comes from the floor
seed, its number and its mood turn: every 5-14 seconds it may slow down, change gait, sprint or tire. Server and clients work it out separately and get the
same result. Clips are chosen by speed, so feet do not slide. To add one: `selection.json` in `AssetPipeline/work/gc_gaits`, `HordeBaker.CLIPS`, `Gait.SPEED`,
`Catalog.COMMON`, then `bake_staff.sh`. Test: `tests/test_gait.gd`.

**Non-violent mode** (Settings, `Fx.gentle`): no blood, wounds or lost parts, milder sounds and words, and whoever falls disappears in a puff of paper. It only changes
what this computer shows: rules and network stay the same, so players in one game can choose differently. New blood or gore must respect it: shaders read the global
`gentle`, texts pass through `Fx.mild`, sounds through `Sfx.MILD`. Test: `tests/test_gentle.gd`.

**Impacts and dismemberment** (`gore.gd`): the server decides in `Gore.strike` what comes off and which reaction plays, by weapon, distance, side and some
chance (`Gore.CUT`); `cl_hurt` tells everyone. The shader squashes the lost part onto the joint; the flying piece is the same mesh with only that part visible.
Losing an arm means less damage, losing a leg means crawling, losing the limb it needs means no special action (`Gore.able`). The Janitor is maimed only by
strong hits (`Gore.STRONG`), the Manager always bursts. Clips in `AssetPipeline/work/gc_hits` and `HordeBaker.HITS`, codes A60-A81. Tests: `tests/test_gore.gd`,
`tests/gore_sheet.gd`.

## Codes and developer mode
Every character and animation has a unique code with a description, for example `Z04.A32`: the list is `CATALOG.md`, generated from `src/catalog.gd` with
`$GODOT --headless --path . -s res://tools/catalog.gd` (a test checks that it is up to date). *Developer mode* is in the menu only when the game starts with `-- dev`: *Character review* shows a character and an
animation up close with their props, and P photographs the scene into `GreenCollar` in the system pictures folder; *Hit test* is a room to try weapons in.

    $GODOT --path . -- review=Z04.A32@0.43                                                # opens there, stopped at 0.43 s
    $GODOT --path . -- trial=bat                                                          # hit test with that weapon
    $GODOT --path . -s res://tests/test_review.gd -- /folder Z04.A32@0.43 sheet=Z07       # photos and a full sheet

## Languages
English, Italian and French. The language belongs to the person, not to the computer or the team: it is chosen on the employment contract, and changed in the personnel file. Online, everybody reads their own.

- Every text is a row of `localization/strings.csv` (key, English, Italian, French). In the code: `L10n.text("hud.waiting", {"n": 1, "of": 4})`, `L10n.plural("unit.points", n)`, `L10n.of("weapon", id)`; numbers through
  `L10n.num`, `percent`, `seconds`. **Never write a text for players in the code.** After changing the file: `$GODOT --headless --path . --import`.
- A new weapon, card or zombie needs its rows: `tests/test_locale.gd` lists what is missing, and also texts left in the code, empty placeholders, rows nobody reads, and anything that falls off the screen.
- Names and tone: `localization/glossary.md`. Still English on purpose: developer mode, logs, what is painted on walls, objects and in the film.
- `$GODOT --path . -- lang=it` shows a language without touching the save; `lang=pseudo` makes every text a third longer.

## Code (`src/`)
- `balance.gd` every formula and pacing number; `db.gd` weapons, traps, zombies, furniture, characters and loot: **content is added here**.
- `room.gd` a floor as pure data (0.5 m grid, generated from a seed, paths); `horde.gd` the simulation, on the server.
- `world.gd` the game and the network: the host decides zombies, furniture, traps, damage, points and cards.
- `locale.gd` (`L10n`) the languages.
- `perks.gd` the 24 cards and the deck; `shift.gd` memos, objectives and streaks; `save.gd` profile, records and options in `user://save.cfg`.
- `horde_view.gd` + `horde.gdshader` one MultiMesh per body, with animations baked into a texture (`horde_body.gd`, `horde_baker.gd`).
- `staff.gd` effects of the special actions: pools, thrown furniture, grabs, firings, the guard's shots.
- `arsenal.gd` main weapons and ammo; `locker.gd` the catalogue and their choice in the menu.
- `controls.gd` every command: keys of both devices, contexts, conflicts, names on screen. Nothing else reads a key of the game: ask `Controls.just("kick")`, write `Ui.key("kick")`. `src/ui/bindings.gd` is its page in the settings.
- `kick.gd`, `medic.gd`, `dispenser.gd`, `pings.gd`, `training.gd`; `marker.gd` the sign under what the hints talk about.
- `backpack.gd`, `bombs.gd`, `zones.gd`, `friendly.gd` (what players do to each other).
- `player.gd`, `bot.gd`; `aim_modifier.gd`, `grip_modifier.gd` (hands on furniture), `stance_modifier.gd` (how each weapon is held).
- `walls.gd`, `wall.gdshader`, `floor.gdshader` finish of each room (`low`, `high`, `finish`, `cover`, `rug` in `DB.THEMES`), what hangs on the walls (`wall_*` in `make_props.py`) and the map of their damage. Damage is looks only: walls always stop everyone. Pictures: `tests/test_walls.gd -- FOLDER`, with a window.
- `room_view.gd`, `fx.gd`, `debris.gd`, `sfx.gd` what is seen and heard; `hud.gd`, `main.gd`, `picker.gd`, `profile.gd`, `review.gd` the interface.
- `src/ui/` the look (`ui.gd`: colours, font, theme and the pieces of every page) and the pages: `portal.gd` main menu, `team.gd`, `handbook.gd`, `settings.gd`, `break.gd` pause, `film.gd`, `directory.gd`
  (the zombies, one record at a time as their floor is reached), `showcase.gd` (one 3D model on a small stage), `thumb.gd` (a photo of one),
  `results.gd` (floor cleared and cards), `verdict.gd` (end of a run; alone it waits for a choice, online the next run starts after `Balance.ENDING_SECS`). `hud.gd` is only
  what is on screen during a shift; its hints follow the hands in use (`Ui.pad`, `Ui.key`). `wheel.gd` the wheel of signals, `status.gd` the team. "Reduce flashes" is `Fx.calm`.
  A page has a `closed` signal and opens with `Main._open`. While a menu is open `World.hushed()` keeps commands from the character.
  Font: Lato, SIL Open Font License (`assets/fonts/OFL.txt`).

## Assets from AssetPipeline
- **Breaking glass, office equipment, kicks, first aid and the ammunition cabinet** (`assets/sfx/gc_own`): `$KPY -I tools/make_sounds.py assets/sfx/gc_own`, synthesised, no samples.
- **Gadget icons** (`assets/gadgets.png`): `$KPY -I tools/make_icons.py assets/gadgets.png`, one white drawing per gadget, coloured by the interface.
- **Furniture:** `$BLENDER -b --factory-startup -P tools/blender/make_props.py -- assets/props [name ...]`. Outer sizes must not change (hands, collisions and toppling use them). `desk_b`, `bookshelf_b` and `partition_b` are second versions of the same size (`RoomView.TWIN`).
- **Weapons, traps, bombs, ammo and the parts gained with the fourth gadget:** `$BLENDER -b --factory-startup -P tools/blender/make_gear.py -- assets/props [name ...]`. Shapes and materials are in `gearlib.py`; every object gets its own baked texture. In the `.import` file of a new one set `gltf/embedded_image_handling=2`, so the texture stays inside the model and compressed. To look at them up close: `tests/gear_sheet.gd`.
- **Animations** (Kimodo): choose the sample in `animations/selection.json`. Players start in `work/gc_marine` and are imported with
  `tools/anims/import_anims.sh marine|p02_curling|...` (`tests/anim_sheet.gd` makes the check sheet). After importing, `ground.gd`, and for the kick `tools/anims/plant.gd`, which keeps the standing foot still; zombies start in `work/gc_infected`, `gc_staff`, `gc_gaits`
  and `gc_hits` and are baked with `tools/anims/bake_staff.sh`. Approved packages are never touched.
- **Sounds** are built there with `--only package`, then the folder inside each group's `godot/` is copied into `assets/sfx/` under the name used here:
  `packages/sfx/gc_armi` → `gc_weapons`, `packages/sfx/gc_zombi` → `gc_zombies`, `packages/sfx/gc_mondo` → `gc_world`, `packages/sfx/gc_staff` → `gc_staff`.
  After copying, replace the old folder name inside its `.tres` and `.import` files.
