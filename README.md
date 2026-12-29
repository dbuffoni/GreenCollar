# Green Collar

## Descrizione del progetto
Rogue-lite cooperativo per 1-4 giocatori, in isometrica, in un grattacielo di uffici invaso da colleghi zombie. Si spostano i mobili per
barricarsi, si piazzano trappole e si resiste alle orde: più si resta, migliore è il bottino. Dieci piani da 4-5 stanze, dieci personaggi,
16 armi, smembramento, un Amministratore da battere ai piani 5 e 10.

## Istruzioni del progetto (per Claude)
- Rispondi in italiano, diretto; davanti a una scelta dai una raccomandazione motivata.
- **Nel progetto Claude** si ragiona su idee, regole, bilanciamento e codice: niente si può avviare, quindi le proposte vanno dette da provare.
  **Claude Code**, in locale, modifica il codice, lancia i test e produce gli asset. Una decisione pronta si chiude con un blocco da
  passargli: obiettivo, comportamento, valori, file, asset necessari, verifica.
- **AssetPipeline** (modelli, animazioni, suoni) esiste solo in locale: nel progetto Claude non è disponibile e non va sostituita con servizi
  cloud. Se serve un asset, descrivilo: aspetto, movimento, durata, velocità.
- Non inventare funzioni, valori o asset: si parte da `src/db.gd` e `CATALOGO.md` (generato, non si modifica a mano). Per personaggi e
  animazioni usa i codici, per esempio `Z07.A40`. `assets/` non serve nel progetto: per l'aspetto chiedi una foto.
- **Regole decise:** si parte col revolver; massimo 3 trappole; un tipo di zombie nuovo a piano; orde mai all'unisono; armi ben diverse e mazza
  molto forte; la Guardia spara a caso; l'Amministratore perde pezzi solo morendo. Se una proposta le contraddice, dillo.
- **Vincoli:** in rete decide il server; 100 zombie a schermo, con pose già cotte e senza scheletri singoli.
- Il repo è pubblico: mai password, token o dati personali.

## Avvio
Godot 4.8 (GDScript) + Blender. Stato: contenuti e suoni completi. I suoni vengono da AssetPipeline (`work/sfx/gc_armi`, `gc_zombi`, `gc_mondo`, `gc_staff`): dopo `--only package` si copia `packages/sfx/<gruppo>/godot/<gruppo>` in `assets/sfx/`.

    source ~/Dev/AssetPipeline/env.sh
    $GODOT --path .                      # menu: da solo, ospita, entra (porta UDP 27800)
    tests/run.sh                         # tutti i test senza grafica
    $GODOT --fixed-fps 60 --path . -s res://tests/fx_sheet.gd -- foglio.png shotgun boom wreck:desk   # effetti
    $GODOT --fixed-fps 60 --path . -s res://tests/hold_sheet.gd -- foglio.png desk sofa               # prese, con misure
    $GODOT --fixed-fps 60 --path . -s res://tests/siege_sheet.gd -- foglio.png cabinet                # barricate
    tests/play.sh ; tests/four.sh        # partite di bot in rete: coppie, e quattro giocatori
    tests/balance.sh 60                  # difficoltà: bot che resistono 60 s
    $GODOT --path . -s res://tests/gallery.gd -- foto.png             # foto di armi e trappole
    $GODOT --fixed-fps 60 --path . -s res://tests/stance_sheet.gd -- hero=P03 foglio.png              # armi in mano a un personaggio
    $GODOT --path . -- solo hero=P02                                  # parte con quel personaggio
    $GODOT --path . --disable-vsync -- solo bot bench=100 quit=26     # misura degli fps

| comando | tasto |
|---|---|
| muovi / corri / mira e spara | WASD / Shift / mouse (gamepad: levette e grilletto) |
| afferra un mobile o rianima | E |
| ruota (mobile afferrato) o ricarica | R |
| ribalta uno schedario o una libreria | F |
| trappola: tieni premuto per vedere dove va, rilascia per piazzarla / cambia tipo | G / T |
| revolver / arma raccolta, vista, zoom | 1 / 2, Q e C, rotella |
| abilità attiva / carta premio | Spazio / 1-3 |
| aiuto, pausa | H, Esc |

## Personaggi giocabili
| codice | nome | file (`assets/characters/`) | altezza |
|---|---|---|---|
| P01 | Marine | `marine` | 1,80 m |
| P02 | Curling | `p02_curling` | 1,72 m |
| P03 | Recovery | `p03_recovery` | 1,88 m |
| P04 | Runner | `p04_runner` | 1,80 m |

Si scelgono dal menu (*Personaggio*, `picker.gd`); la scelta resta salvata e si vede in rete. Due giocatori possono prendere lo stesso: li
distingue l'anello a terra. **Per ora sono uguali**: le particolarità, quando decise, vanno in `DB.HEROES`.

Un personaggio nuovo: si costruisce in AssetPipeline (`work/<nome>`), poi `tools/anims/import_hero.sh <nome>` porta modello e animazioni,
comprime le texture 4096 e adatta le animazioni alle sue gambe (`ground.gd`: i piedi toccano terra). Mani, armi e mobili si adattano
da soli alle sue misure; lo controllano `stance_sheet.gd` (palmo sull'arma), `hold_sheet.gd` (mobili) e `feet_sheet.gd` (piedi).

## Codice (`src/`)
- `db.gd` dati di armi, trappole, zombie, mobili e bottino: **i contenuti si aggiungono qui**.
- `room.gd` stanza come dati puri (griglia 0,5 m, generazione da seme, percorsi); `horde.gd` simulazione sul server.
- `world.gd` partita e rete: chi ospita decide zombie, mobili, trappole e danni.
- `perks.gd` le 24 carte premio; `save.gd` primati e titolo (solo estetici), in `user://`.
- `horde_view.gd` + `horde.gdshader` orda: un MultiMesh per corpo, con animazioni cotte in una texture (`horde_body.gd`).
- `staff.gd` effetti delle azioni speciali: pozze, mobili lanciati, presa, licenziamento, spari della guardia.
- `grip_modifier.gd` mani sulla presa del mobile (e schiena piegata se serve); `fx.gd` + `debris.gd` effetti e rottami.
- `stance_modifier.gd` impugnatura di ogni arma (`STANCES`): il punto per la mano sinistra si cerca sulla forma dell'arma; `shift.gd` circolari, obiettivi e serie; `sfx.gd` suoni.
- `picker.gd` scelta del personaggio; `player.gd`, `aim_modifier.gd`, `room_view.gd`, `hud.gd`, `bot.gd`, `main.gd`.

Gli arredi si rigenerano con `$BLENDER -b --factory-startup -P tools/blender/make_props.py -- assets/props [nome ...]`.

Le animazioni nuove nascono in `AssetPipeline/work/gc_infected` e `gc_marine` (Kimodo): si sceglie il campione in
`animations/selection.json` e si importa con `tools/anims/import_anims.sh infected|marine`; `tests/anim_sheet.gd` ne fa il
foglio di controllo. I due pacchetti approvati non vengono toccati.

### Zombie (`assets/characters/staff/<corpo>.res`)
Nascono dalle foto `AssetPipeline/input/Z01..Z10`: `build_character.py z03_manager --to lods`, poi `tools/anims/bake_staff.sh z03_manager`
porta nel gioco modello, animazioni comuni e sue. Le sue stanno in `work/gc_staff`, i tagli in `HordeBaker.OWN`, il carattere in
`DB.ZOMBIES`, la logica in `Horde._special`. Prova: `$GODOT --headless --path . -s res://tests/test_staff.gd -- guard`.

**Ritocchi alle pose** (`src/horde_pose.gd`, applicati in cottura, nessuna animazione nuova da generare): la bocca si apre (posizione per volto in
`MOUTH`), i colpi arrivano a filo di porte e mobili (`STRIKE`), ogni corsa porta le braccia a modo suo (`RUN`). Dopo una modifica: alzare `VERSION`,
`tools/anims/rebake.sh` (tutti in ~40 s, senza GPU) e `tests/test_contact.gd`.

**Cose che esplodono** (`boom` in `DB.FURN`, `DB.PILE`; prova: `tests/test_boom.gd`): fotocopiatrice 5 colpi di revolver, server 10 e scoppio più
grande, estintore un colpo solo; gli estintori vicini scoppiano insieme e ognuno aggiunge raggio e danno. Feriscono anche i giocatori.

| codice | zombie | dal piano | azione che fa solo lui |
|---|---|---|---|
| Z07 | Impiegato | 1, sempre | nessuna: è lo zombie comune |
| Z04 | Junior developer | 1 | corre e salta scrivanie e barricate basse |
| Z09 | Addetta pulizie | 2 | bagna il pavimento: si scivola, ma conduce la corrente |
| Z08 | Addetto pulizie | 3 | solleva un mobile e lo lancia |
| Z10 | Guardia | 4 | spara a caso con la pistola, colpendo anche gli altri zombie |
| Z03 | Manager | 5 | vomita acido, ed esplode quando muore |
| Z06 | Contabile | 6 | afferra e trattiene finché non le si spara |
| Z05 | Developer | 7 | disattiva le trappole |
| Z02 | Direttrice | 8 | richiama e aizza chi le sta vicino |
| Z01 | Amministratore | 5 e 10 | licenzia un giocatore: tutta l'orda va su di lui |

Ogni piano fa debuttare un tipo (campo `lvl` in `DB.ZOMBIES`). Chi c'è davvero lo decide `Shift.roster`: gli impiegati, chi debutta
e una parte a sorte degli altri già incontrati (1, 2, 2, 3, 3, 4, 4, 5, 5, 6 tipi speciali dal piano 1 al 10). Dal piano 2 qualcuno striscia.

### Come si muove l'orda (`gait.gd`)
Ventuno andature comuni, da 0,45 a 5,5 m/s (`Gait.SPEED`), più quelle proprie. Il passo di ogni zombie viene da seme del piano, numero e
turno d'umore: ogni 5-14 secondi può rallentare, cambiare andatura, scattare o stancarsi. Server e computer collegati lo calcolano
ognuno per sé e ottengono lo stesso risultato. La clip si sceglie per velocità, così i piedi non pattinano. Gli arrivi vanno a ondate
e a gruppetti (`World._spawner`), con la stessa quantità media di prima. Le clip nascono in `AssetPipeline/work/gc_gaits`; per aggiungerne
una: `selection.json`, `HordeBaker.CLIPS`, `Gait.SPEED`, `Catalog.COMMON`, poi `bake_staff.sh`. Prova: `tests/test_gait.gd`.

### Impatti e smembramento (`gore.gd`)
Il server decide in `Gore.strike` che cosa si stacca e quale reazione parte, secondo arma, distanza, lato e un po' di caso (`Gore.CUT`);
`cl_hurt` lo dice a tutti. Lo shader dell'orda schiaccia la parte persa sull'articolazione, così il moncone si chiude da solo; il pezzo che
vola è la stessa mesh con visibile solo quella parte. Chi perde un braccio fa meno male, chi perde una gamba striscia.
L'Amministratore da vivo non si mutila, l'Addetto pulizie solo coi colpi forti (`Gore.STRONG`), il Manager esplode sempre a pezzi; chi perde l'arto
che gli serve perde anche l'azione speciale (`Gore.able`). Chi striscia muore a terra.
Clip in `AssetPipeline/work/gc_hits` e `HordeBaker.HITS`, codici A60-A81. Per provarlo: *Modalità sviluppatore*, *Prova impatti*, oppure `-- prova=bat`. Prove: `tests/test_gore.gd`, `tests/gore_sheet.gd`.

### Codici e modalità sviluppatore
Ogni personaggio e ogni animazione ha un codice univoco con descrizione, per esempio `Z04.A32`: elenco in `CATALOGO.md`, che si
genera da `src/catalog.gd` con `$GODOT --headless --path . -s res://tools/catalogo.gd` (un test controlla che sia aggiornato).
Menu, *Modalità sviluppatore*, *Revisione personaggi* (`review.gd`): personaggio e animazione da vicino, coi loro oggetti. Il tasto P
fotografa la scena a tutto schermo con codice, istante e data in sovrimpressione, in `Immagini/GreenCollar`.

    $GODOT --path . -- review=Z04.A32@0.43                                     # apre lì, fermo a 0,43 s
    $GODOT --path . -s res://tests/test_review.gd -- /cartella Z04.A32@0.43 foglio=Z07   # foto e foglio completo

## Regole di gioco decise
Si parte col revolver (munizioni infinite); si porta una sola altra arma, che si scambia con E e si butta quando è scarica.
Muri e mobili sono solidi per tutti: si passa solo dalle porte e dai varchi. Gli zombie entrano solo dalle porte; un mobile
subito dietro una porta la fa reggere circa quattro volte tanto. Aggirano i mobili finché esiste un'altra strada, altrimenti li
sfondano (tre zombie: schedario circa 45 s, scrivania 30 s); sedie e vasi li travolgono, inciampando.
Al massimo 3 trappole. Acqua e scossa si sommano, l'olio prende fuoco. Da soli ci si rialza una volta per piano.

Ogni piano ha un obiettivo facoltativo (una carta in più) e, dal secondo, una circolare: un imprevisto che cambia le regole
(luci spente, zombie veloci ma fragili, pavimento bagnato...). Le uccisioni ravvicinate della squadra fanno serie: premi a 10,
25, 50 e 90; più la serie è lunga, meno tempo c'è per la successiva. Dati in `shift.gd`.
Ogni arma ha il suo ritmo (raffica, giri che salgono, colpo singolo: campi `burst`, `gap`, `spin` in `db.gd`); `tests/test_fire.gd`
stampa colpi e danni al secondo. La mischia è a corto raggio ma molto forte: la mazza stende gruppi e ogni terzo colpo di fila vale doppio.
