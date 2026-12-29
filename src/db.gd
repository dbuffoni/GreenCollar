class_name DB
## Dati di gioco: aggiungere contenuti = aggiungere righe qui.

enum H { LOW, HIGH }

## size: celle da 0,5 m (larghezza, profondità). push: secondi per spostarlo di una cella. tall: altezza in metri.
## light: si travolge, non sbarra. mat: materiale di schegge e rottami. Presa: d distanza del corpo dalla faccia del mobile,
## hand altezza delle mani, w mezza distanza fra le mani, anim famiglia di animazioni push_/pull_.
## Personaggi giocabili: id = nome dei file in assets/characters. Per ora cambiano solo d'aspetto; le particolarità di ognuno andranno qui.
const HEROES: Array[Dictionary] = [
	{"code": "P01", "id": "marine", "name": "Marine"},
	{"code": "P02", "id": "p02_curling", "name": "Curling"},
	{"code": "P03", "id": "p03_recovery", "name": "Recovery"},
	{"code": "P04", "id": "p04_runner", "name": "Runner"},
]

const FURN := {
	"desk": {"size": Vector2i(3, 2), "h": H.LOW, "tall": 0.75, "push": 0.34, "hp": 420, "topple": false, "mat": "wood", "d": 0.42, "hand": 0.74, "w": 0.30, "anim": "desk"},
	"chair": {"light": true, "size": Vector2i(1, 1), "h": H.LOW, "tall": 0.45, "push": 0.14, "hp": 45, "topple": false, "mat": "plastic", "d": 0.42, "hand": 0.98, "w": 0.17, "anim": "chair"},
	"cabinet": {"size": Vector2i(2, 1), "h": H.HIGH, "tall": 1.8, "push": 0.42, "hp": 620, "topple": true, "mat": "metal", "d": 0.40, "hand": 1.22, "w": 0.24, "anim": "cabinet"},
	"bookshelf": {"size": Vector2i(3, 1), "h": H.HIGH, "tall": 1.9, "push": 0.50, "hp": 520, "topple": true, "mat": "wood", "d": 0.40, "hand": 1.42, "w": 0.34, "anim": "bookshelf"},
	"copier": {"size": Vector2i(2, 2), "h": H.HIGH, "tall": 1.1, "push": 0.55, "hp": 760, "topple": false, "mat": "plastic", "d": 0.42, "hand": 1.02, "w": 0.24, "anim": "copier",
		"boom": {"fuse": 230.0, "r": 2.5, "dmg": 150.0, "hurt": 22.0, "size": 1.0}},
	"sofa": {"size": Vector2i(4, 2), "h": H.LOW, "tall": 0.5, "push": 0.50, "hp": 560, "topple": false, "mat": "cloth", "d": 0.46, "hand": 0.62, "w": 0.34, "anim": "sofa"},
	"plant": {"light": true, "size": Vector2i(1, 1), "h": H.LOW, "tall": 0.4, "push": 0.18, "hp": 30, "topple": false, "mat": "clay", "d": 0.42, "hand": 0.44, "w": 0.15, "anim": "plant"},
	"partition": {"size": Vector2i(3, 1), "h": H.HIGH, "tall": 1.5, "push": 0.20, "hp": 240, "topple": false, "mat": "cloth", "d": 0.36, "hand": 1.12, "w": 0.36, "anim": "partition"},
	"rack": {"size": Vector2i(2, 2), "h": H.HIGH, "tall": 1.9, "push": 0.58, "hp": 900, "topple": true, "mat": "metal", "d": 0.40, "hand": 1.30, "w": 0.30, "anim": "cabinet",
		"boom": {"fuse": 520.0, "r": 3.9, "dmg": 280.0, "hurt": 36.0, "size": 1.7}},
	"canister": {"light": true, "size": Vector2i(1, 1), "h": H.LOW, "tall": 0.4, "push": 0.14, "hp": 60, "topple": false, "mat": "metal", "d": 0.42, "hand": 0.62, "w": 0.13, "anim": "plant",
		"boom": {"fuse": 0.0, "r": 1.9, "dmg": 140.0, "hurt": 12.0, "size": 0.7}},
	"counter": {"size": Vector2i(4, 1), "h": H.LOW, "tall": 0.9, "push": 0.48, "hp": 640, "topple": false, "mat": "wood", "d": 0.42, "hand": 0.86, "w": 0.32, "anim": "desk"},
	"fridge": {"size": Vector2i(2, 2), "h": H.HIGH, "tall": 1.88, "push": 0.50, "hp": 820, "topple": true, "mat": "metal", "d": 0.40, "hand": 1.30, "w": 0.30, "anim": "bookshelf"},
	"table": {"size": Vector2i(5, 2), "h": H.LOW, "tall": 0.75, "push": 0.55, "hp": 600, "topple": false, "mat": "wood", "d": 0.42, "hand": 0.74, "w": 0.36, "anim": "desk"},
}
## boom: esplode sotto i colpi dei giocatori. fuse: danni che regge (0 = basta un colpo), r raggio, dmg agli zombie, hurt ai giocatori.
## Gli estintori (canister) vicini fra loro scoppiano insieme: ognuno in più aggiunge raggio e danno.
const PILE := {"near": 1.15, "r": 0.5, "dmg": 55.0, "hurt": 4.0, "size": 0.22, "max": 7}
const FUSE_TIME := 0.7       # secondi di scintille prima dello scoppio di fotocopiatrici e server
const BREAK_DMG := 0.75      # quanto del danno di uno zombie finisce sul mobile che sbarra la strada
const DOOR_TIME := 3.0       # secondi di assalto prima che cedano le porte: DOOR_TIME + i * DOOR_STEP
const DOOR_STEP := 7.0
const DOOR_HELD := 0.28      # una porta puntellata da un mobile cede a questa velocità
const TOPPLED_HEIGHT := 0.5
const TOPPLED_LEN := 4      # celle occupate da un mobile alto quando è a terra

## La prima è l'arma di partenza: riserva infinita (-1). Le altre si raccolgono, una alla volta, e finiscono.
## lvl: dal piano. mode: assente = proiettile; cone = getto; melee = arco davanti; blast = esplosione; chain = fulmine a catena.
## Ritmo: burst + gap = raffica di n colpi a distanza gap, poi rate di pausa; spin = quante volte più lenta parte, prima di prendere giri.
## homer: ogni n colpi a segno di fila uno vale doppio e lancia via tutti. burn / slow / stun: secondi di effetto. Mischia ed estintore non si ricaricano: il numero è la loro durata.
const WEAPONS: Array[Dictionary] = [
	{"id": "revolver", "name": "Revolver", "dmg": 52.0, "rate": 0.44, "auto": false, "mag": 6, "reload": 1.6, "reserve": -1,
		"pellets": 1, "spread": 1.0, "range": 16.0, "pierce": 0, "kb": 3.2, "muzzle": 0.28, "lvl": 1},
	{"id": "pistol", "name": "Pistola", "dmg": 23.0, "rate": 0.13, "auto": false, "mag": 17, "reload": 1.0, "reserve": 85,
		"pellets": 1, "spread": 1.6, "range": 16.0, "pierce": 0, "kb": 0.9, "muzzle": 0.2, "lvl": 1},
	{"id": "shotgun", "name": "Fucile a pompa", "dmg": 18.0, "rate": 0.9, "auto": false, "mag": 6, "reload": 2.2, "reserve": 24,
		"pellets": 9, "spread": 11.0, "range": 8.0, "pierce": 1, "kb": 4.0, "muzzle": 0.75, "lvl": 1},
	{"id": "rifle", "name": "Fucile d'assalto", "dmg": 30.0, "rate": 0.36, "auto": true, "mag": 30, "reload": 1.8, "reserve": 120,
		"pellets": 1, "spread": 1.6, "range": 18.0, "pierce": 2, "kb": 0.8, "muzzle": 0.68, "lvl": 2, "burst": 3, "gap": 0.065},
	{"id": "smg", "name": "Mitraglietta", "dmg": 10.0, "rate": 0.05, "auto": true, "mag": 45, "reload": 1.4, "reserve": 225,
		"pellets": 1, "spread": 6.5, "range": 11.0, "pierce": 0, "kb": 0.35, "muzzle": 0.32, "lvl": 1},
	{"id": "dbarrel", "name": "Doppietta", "dmg": 19.0, "rate": 0.12, "auto": false, "mag": 2, "reload": 1.5, "reserve": 28,
		"pellets": 12, "spread": 16.0, "range": 6.0, "pierce": 2, "kb": 6.5, "muzzle": 0.56, "lvl": 1},
	{"id": "sniper", "name": "Fucile di precisione", "dmg": 230.0, "rate": 1.3, "auto": false, "mag": 5, "reload": 2.4, "reserve": 20,
		"pellets": 1, "spread": 0.2, "range": 30.0, "pierce": 8, "kb": 6.0, "muzzle": 0.86, "lvl": 2},
	{"id": "lmg", "name": "Mitragliatrice", "dmg": 25.0, "rate": 0.075, "auto": true, "mag": 100, "reload": 4.0, "reserve": 200,
		"pellets": 1, "spread": 4.5, "range": 18.0, "pierce": 1, "kb": 1.8, "muzzle": 0.7, "lvl": 3, "spin": 2.8},
	{"id": "crossbow", "name": "Balestra", "dmg": 120.0, "rate": 0.9, "auto": false, "mag": 1, "reload": 1.0, "reserve": 24,
		"pellets": 1, "spread": 0.4, "range": 20.0, "pierce": 8, "kb": 2.0, "muzzle": 0.48, "lvl": 1},
	{"id": "nailgun", "name": "Sparachiodi", "dmg": 15.0, "rate": 0.105, "auto": true, "mag": 40, "reload": 1.6, "reserve": 160,
		"pellets": 1, "spread": 3.0, "range": 10.0, "pierce": 0, "kb": 0.2, "muzzle": 0.18, "lvl": 1, "slow": 1.6},
	{"id": "flamer", "name": "Lanciafiamme", "dmg": 3.0, "rate": 0.06, "auto": true, "mag": 120, "reload": 2.8, "reserve": 120,
		"pellets": 1, "spread": 1.0, "range": 4.8, "pierce": 0, "kb": 0.0, "muzzle": 0.52, "lvl": 3, "mode": "cone", "arc": 15.0, "burn": 3.5},
	{"id": "launcher", "name": "Lanciagranate", "dmg": 150.0, "rate": 0.8, "auto": false, "mag": 6, "reload": 3.0, "reserve": 12,
		"pellets": 1, "spread": 0.8, "range": 14.0, "pierce": 0, "kb": 8.0, "muzzle": 0.47, "lvl": 4, "mode": "blast", "radius": 2.6},
	{"id": "tesla", "name": "Arma elettrica", "dmg": 30.0, "rate": 0.45, "auto": false, "mag": 12, "reload": 2.0, "reserve": 48,
		"pellets": 1, "spread": 1.0, "range": 9.0, "pierce": 0, "kb": 0.0, "muzzle": 0.46, "lvl": 3, "mode": "chain", "jumps": 6, "as": 6, "stun": 0.7},
	{"id": "extinguisher", "name": "Estintore", "dmg": 2.0, "rate": 0.07, "auto": true, "mag": 160, "reload": 1.0, "reserve": 0,
		"pellets": 1, "spread": 1.0, "range": 4.5, "pierce": 0, "kb": 1.6, "muzzle": 0.3, "lvl": 2, "mode": "cone", "arc": 20.0, "slow": 2.5},
	{"id": "bat", "name": "Mazza chiodata", "dmg": 150.0, "rate": 0.42, "auto": false, "mag": 60, "reload": 0.5, "reserve": 0,
		"pellets": 1, "spread": 1.0, "range": 2.15, "pierce": 0, "kb": 11.0, "muzzle": 0.4, "lvl": 1, "mode": "melee", "arc": 85.0, "stun": 0.9, "homer": 3},
	{"id": "axe", "name": "Ascia antincendio", "dmg": 260.0, "rate": 0.8, "auto": false, "mag": 40, "reload": 0.5, "reserve": 0,
		"pellets": 1, "spread": 1.0, "range": 1.95, "pierce": 0, "kb": 4.0, "muzzle": 0.4, "lvl": 1, "mode": "melee", "arc": 50.0},
]

const MAX_TRAPS := 3        # trappole trasportabili in tutto
## start: quante a inizio partita. charges: quante volte scatta (0 = sempre). kind decide il comportamento in world.gd.
const TRAPS: Array[Dictionary] = [
	{"id": "electric", "kind": "area", "as": 6, "name": "Pavimento elettrico", "size": Vector2i(2, 2), "start": 1, "charges": 14, "period": 0.9, "dmg": 24.0, "stun": 0.8, "lvl": 1},
	{"id": "mine", "kind": "mine", "name": "Mina-graffettatrice", "size": Vector2i(1, 1), "start": 1, "charges": 1, "radius": 2.4, "dmg": 150.0, "kb": 7.0, "lvl": 1},
	{"id": "water", "kind": "area", "name": "Pozza d'acqua", "size": Vector2i(3, 3), "start": 0, "charges": 0, "period": 0.3, "dmg": 0.0, "slow": 0.6, "lvl": 1},
	{"id": "oil", "kind": "area", "as": 7, "name": "Olio per stampanti", "size": Vector2i(3, 3), "start": 0, "charges": 22, "period": 0.8, "dmg": 2.0, "stun": 0.9, "lvl": 1},
	{"id": "tacks", "kind": "area", "name": "Puntine", "size": Vector2i(2, 2), "start": 0, "charges": 45, "period": 0.45, "dmg": 9.0, "slow": 0.9, "lvl": 1},
	{"id": "tripwire", "kind": "area", "as": 7, "name": "Filo teso", "size": Vector2i(3, 1), "start": 0, "charges": 8, "period": 1.2, "dmg": 12.0, "stun": 2.0, "lvl": 1},
	{"id": "copybomb", "kind": "mine", "name": "Fotocopiatrice esplosiva", "size": Vector2i(2, 2), "start": 0, "charges": 1, "radius": 3.6, "dmg": 260.0, "kb": 10.0, "reach": 0.5, "lvl": 3},
	{"id": "vending", "kind": "fall", "name": "Distributore in bilico", "size": Vector2i(2, 2), "start": 0, "charges": 1, "dmg": 320.0, "stun": 1.5, "lvl": 2},
	{"id": "fan", "kind": "area", "name": "Ventilatore a lame", "size": Vector2i(2, 2), "start": 0, "charges": 45, "period": 0.3, "dmg": 16.0, "kb": 5.0, "reach": 0.25, "lvl": 2},
	{"id": "sentry", "kind": "sentry", "name": "Torretta", "size": Vector2i(2, 2), "start": 0, "charges": 1, "time": 40.0, "dmg": 16.0, "lvl": 3},
	{"id": "decoy", "kind": "decoy", "name": "Esca sonora", "size": Vector2i(1, 1), "start": 0, "charges": 0, "hp": 140.0, "lvl": 2, "dmg": 0.0},
	{"id": "laser", "kind": "laser", "name": "Laser", "size": Vector2i(1, 1), "start": 0, "charges": 60, "period": 0.35, "dmg": 18.0, "lvl": 3},
]


## Estrae un'arma (mai il revolver) o una trappola adatta al piano.
static func random_of(list: Array[Dictionary], rng: RandomNumberGenerator, level: int, from := 0) -> int:
	var pool: Array[int] = []
	for i in range(from, list.size()):
		if level >= list[i].lvl:
			pool.append(i)
	return pool[rng.randi_range(0, pool.size() - 1)]


const DROP_CHANCE := 0.03   # probabilità che uno zombie lasci qualcosa

## w: peso di comparsa; lvl: piano del debutto, uno nuovo per piano (chi c'è davvero stanotte lo decide Shift.roster); ramp: peso in più per ogni minuto di assedio. brk: danni ai mobili. kb: quanto viene respinto.
## body: modello in assets/characters/staff. act: [durata, attesa fra due azioni, istante in cui l'azione fa effetto] (vedi Horde._special).
const ZOMBIES: Array[Dictionary] = [
	{"id": "clerk", "body": "z07_clerk", "name": "Impiegato", "hp": 70.0, "speed": 1.25, "dmg": 9.0, "clip": "walk", "clip_speed": 0.75, "scale": 1.0, "w": 10.0, "lvl": 1, "ramp": 0.0},
	{"id": "junior", "body": "z04_junior", "name": "Junior developer", "tip": "salta scrivanie e barricate basse", "act": [0.95, 2.0, 1.0],
		"hp": 45.0, "speed": 3.5, "dmg": 7.0, "clip": "sprint", "clip_speed": 5.0, "scale": 1.0, "w": 0.9, "lvl": 1, "ramp": 2.0},
	{"id": "crawler", "body": "", "name": "Strisciante", "hp": 40.0, "speed": 0.9, "dmg": 8.0, "clip": "walk", "clip_speed": 0.6, "scale": 0.97, "w": 1.0, "lvl": 2, "ramp": 0.0},
	{"id": "janitor", "body": "z08_janitor", "name": "Addetto pulizie", "tip": "solleva i mobili e te li lancia", "act": [2.4, 8.0, 0.62],
		"hp": 420.0, "speed": 1.0, "dmg": 22.0, "clip": "walk", "clip_speed": 0.9, "scale": 1.16, "w": 0.35, "lvl": 3, "ramp": 0.35, "brk": 4.0, "kb": 0.25},
	{"id": "manager", "body": "z03_manager", "name": "Manager", "tip": "vomita acido ed esplode: tienilo lontano", "act": [2.0, 7.0, 0.5],
		"hp": 110.0, "speed": 1.0, "dmg": 8.0, "clip": "walk", "clip_speed": 0.75, "scale": 1.06, "w": 0.7, "lvl": 5, "ramp": 0.4, "boom": 2.3},
	{"id": "director", "body": "z02_director", "name": "Direttrice", "tip": "richiama e aizza chi le sta vicino", "act": [1.9, 8.0, 0.4],
		"hp": 70.0, "speed": 1.4, "dmg": 6.0, "clip": "walk", "clip_speed": 0.75, "scale": 1.0, "w": 0.4, "lvl": 8, "ramp": 0.2},
	{"id": "ceo", "body": "z01_ceo", "name": "Amministratore", "tip": "chi viene licenziato ha addosso tutta l'orda", "act": [2.0, 9.0, 0.4],
		"hp": 2600.0, "speed": 1.7, "dmg": 34.0, "clip": "walk", "clip_speed": 1.1, "scale": 1.42, "w": 0.0, "lvl": 99, "ramp": 0.0, "brk": 8.0, "kb": 0.05},
	{"id": "guard", "body": "z10_guard", "name": "Guardia", "tip": "spara a caso, anche agli altri zombie", "act": [2.1, 3.0, 0.3],
		"hp": 85.0, "speed": 1.1, "dmg": 9.0, "clip": "walk", "clip_speed": 0.9, "scale": 1.0, "w": 0.7, "lvl": 4, "ramp": 0.15},
	{"id": "developer", "body": "z05_developer", "name": "Developer", "tip": "disattiva le trappole: fermala prima", "act": [2.8, 1.0, 1.0],
		"hp": 90.0, "speed": 1.5, "dmg": 7.0, "clip": "walk", "clip_speed": 0.9, "scale": 1.0, "w": 0.5, "lvl": 7, "ramp": 0.15},
	{"id": "accountant", "body": "z06_accountant", "name": "Contabile", "tip": "ti afferra: sparale per liberarti", "act": [0.8, 6.0, 0.6],
		"hp": 120.0, "speed": 1.35, "dmg": 9.0, "clip": "walk", "clip_speed": 0.75, "scale": 1.0, "w": 0.5, "lvl": 6, "ramp": 0.2, "kb": 0.7},
	{"id": "cleaner", "body": "z09_cleaner", "name": "Addetta pulizie", "tip": "bagna il pavimento: si scivola, ma conduce la corrente", "act": [1.6, 9.0, 0.5],
		"hp": 105.0, "speed": 1.1, "dmg": 9.0, "clip": "walk", "clip_speed": 0.75, "scale": 1.0, "w": 0.5, "lvl": 2, "ramp": 0.1},
]
const BOSS := 6
const HOLD := {"secs": 4.0, "dps": 8.0, "grip": 55.0}      # la presa della Contabile: durata, danno al secondo, danno che la spezza
const GUARD_AMMO := 8
const BOSS_EVERY := 5
const LAST_FLOOR := 10      # il tetto
const PICK_TIME := 20.0

const TIERS: Array[Dictionary] = [
	{"name": "Bronzo", "time": 40.0, "color": Color(0.8, 0.5, 0.25)},
	{"name": "Argento", "time": 75.0, "color": Color(0.75, 0.8, 0.88)},
	{"name": "Oro", "time": 115.0, "color": Color(1.0, 0.8, 0.2)},
	{"name": "Platino", "time": 165.0, "color": Color(0.5, 0.95, 1.0)},
]
const PREP_TIME := 40.0

## Temi delle stanze: colore del pavimento, luce, mobili [tipo, quantità]. "desks" = isole di scrivanie.
const THEMES: Array[Dictionary] = [
	{"name": "Open space", "floor": Color(0.10, 0.115, 0.14), "light": Color(1.0, 0.86, 0.66), "desks": true, "items": [["cabinet", 2], ["copier", 1], ["plant", 1]]},
	{"name": "Archivio", "floor": Color(0.115, 0.10, 0.085), "light": Color(0.95, 0.8, 0.5), "desks": false, "items": [["cabinet", 5], ["bookshelf", 4], ["desk", 1], ["chair", 1]]},
	{"name": "Sala relax", "floor": Color(0.13, 0.09, 0.08), "light": Color(1.0, 0.72, 0.45), "desks": false, "items": [["sofa", 3], ["plant", 4], ["bookshelf", 1], ["desk", 1], ["chair", 3]]},
	{"name": "Copisteria", "floor": Color(0.085, 0.12, 0.115), "light": Color(0.75, 0.95, 1.0), "desks": false, "items": [["copier", 4], ["cabinet", 2], ["desk", 2], ["partition", 2]]},
	{"name": "Direzione", "floor": Color(0.12, 0.075, 0.07), "light": Color(1.0, 0.8, 0.55), "desks": false, "items": [["desk", 2], ["chair", 3], ["sofa", 1], ["bookshelf", 3], ["plant", 2]]},
	{"name": "Sala server", "floor": Color(0.07, 0.085, 0.10), "light": Color(0.55, 0.8, 1.0), "desks": false, "items": [["rack", 6], ["desk", 1], ["chair", 1]]},
	{"name": "Mensa", "floor": Color(0.13, 0.13, 0.12), "light": Color(1.0, 0.95, 0.8), "desks": false, "items": [["fridge", 1], ["counter", 2], ["desk", 2], ["chair", 4]]},
	{"name": "Sala riunioni", "floor": Color(0.085, 0.09, 0.12), "light": Color(1.0, 0.9, 0.75), "desks": false, "items": [["table", 1], ["chair", 5], ["cabinet", 2], ["plant", 2], ["partition", 1]]},
]


static func tier_for(t: float) -> int:
	var r := -1
	for i in TIERS.size():
		if t >= TIERS[i].time:
			r = i
	return r


## Indice di un personaggio dal suo id o codice; se non c'è, il primo.
static func hero_of(who: String) -> int:
	return maxi(0, HEROES.find_custom(func(h: Dictionary) -> bool: return who.to_lower() in [h.id, h.code.to_lower()]))
