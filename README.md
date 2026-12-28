# Office Scary Nights

Rogue-lite cooperativo (1-4 giocatori) in un grattacielo di uffici: si spostano i mobili per creare kill zone e si resiste
alle orde; più si resta, migliore è il bottino. Godot 4.8 (GDScript) + Blender. Stato: **fase 1, prototipo**.

    source ~/Dev/AssetPipeline/env.sh
    $GODOT --path .                      # menu: da solo, ospita, entra (porta UDP 27800)
    tests/run.sh                         # test della simulazione, senza grafica
    tests/play.sh                        # partite automatiche con bot, in rete e da soli
    $GODOT --path . --disable-vsync -- solo bot bench=100 quit=26     # misura degli fps

| comando | tasto |
|---|---|
| muovi / corri / mira e spara | WASD / Shift / mouse (gamepad: levette e grilletto) |
| afferra un mobile o rianima | E |
| ruota (mobile afferrato) o ricarica | R |
| ribalta uno schedario o una libreria | F |
| piazza / cambia trappola | G / T |
| revolver / arma raccolta, vista, zoom | 1 / 2, Q e C, rotella |
| aiuto in gioco | H |

## Codice (`src/`)
- `db.gd` dati di armi, trappole, zombie, mobili e bottino: **i contenuti si aggiungono qui**.
- `room.gd` stanza come dati puri (griglia 0,5 m, generazione da seme, percorsi); `horde.gd` simulazione sul server.
- `world.gd` partita e rete: chi ospita decide zombie, mobili, trappole e danni.
- `horde_view.gd` + `horde.gdshader` orda in un solo MultiMesh, con animazioni cotte in una texture.
- `player.gd`, `aim_modifier.gd`, `room_view.gd`, `fx.gd`, `hud.gd`, `bot.gd`, `main.gd`.

Gli arredi si rigenerano con `$BLENDER -b --factory-startup -P tools/blender/make_props.py -- assets/props [nome ...]`.
