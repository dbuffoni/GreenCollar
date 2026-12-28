# Office Scary Nights

Rogue-lite cooperativo (1-4 giocatori) in un grattacielo di uffici: si spostano i mobili per creare kill zone e si resiste
alle orde; più si resta, migliore è il bottino. Dieci piani da 4-5 stanze, un Direttore da battere ai piani 5 e 10.
Godot 4.8 (GDScript) + Blender. Stato: contenuti completi, **manca l'audio**.

    source ~/Dev/AssetPipeline/env.sh
    $GODOT --path .                      # menu: da solo, ospita, entra (porta UDP 27800)
    tests/run.sh                         # tutti i test senza grafica
    tests/play.sh ; tests/four.sh        # partite di bot in rete: coppie, e quattro giocatori
    tests/balance.sh 60                  # difficoltà: bot che resistono 60 s
    $GODOT --path . -s res://tests/gallery.gd -- foto.png             # foto di armi e trappole
    $GODOT --path . --disable-vsync -- solo bot bench=100 quit=26     # misura degli fps

| comando | tasto |
|---|---|
| muovi / corri / mira e spara | WASD / Shift / mouse (gamepad: levette e grilletto) |
| afferra un mobile o rianima | E |
| ruota (mobile afferrato) o ricarica | R |
| ribalta uno schedario o una libreria | F |
| piazza / cambia trappola | G / T |
| revolver / arma raccolta, vista, zoom | 1 / 2, Q e C, rotella |
| abilità attiva / carta premio | Spazio / 1-3 |
| aiuto, pausa | H, Esc |

## Codice (`src/`)
- `db.gd` dati di armi, trappole, zombie, mobili e bottino: **i contenuti si aggiungono qui**.
- `room.gd` stanza come dati puri (griglia 0,5 m, generazione da seme, percorsi); `horde.gd` simulazione sul server.
- `world.gd` partita e rete: chi ospita decide zombie, mobili, trappole e danni.
- `perks.gd` le 18 carte premio; `save.gd` primati e titolo (solo estetici), in `user://`.
- `horde_view.gd` + `horde.gdshader` orda in un solo MultiMesh, con animazioni cotte in una texture.
- `player.gd`, `aim_modifier.gd`, `room_view.gd`, `fx.gd`, `hud.gd`, `bot.gd`, `main.gd`.

Gli arredi si rigenerano con `$BLENDER -b --factory-startup -P tools/blender/make_props.py -- assets/props [nome ...]`.

Le animazioni nuove nascono in `AssetPipeline/work/osn_infected` e `osn_marine` (Kimodo): si sceglie il campione in
`animations/selection.json` e si importa con `tools/anims/import_anims.sh infected|marine`; `tests/anim_sheet.gd` ne fa il
foglio di controllo. I due pacchetti approvati non vengono toccati.

## Regole di gioco decise
Si parte col revolver (munizioni infinite); si porta una sola altra arma, che si scambia con E e si butta quando è scarica.
Al massimo 3 trappole. Acqua e scossa si sommano, l'olio prende fuoco. Da soli ci si rialza una volta per piano.
