class_name Gore
extends RefCounted
## Smembramento e reazioni ai colpi. Il server sceglie qui che cosa si stacca e quale animazione parte; HordeView lo disegna.

const STRONG := ["heavy", "homer", "axe", "blast"]      # gli unici colpi che mutilano un colosso ancora vivo
enum {HEAD = 1, ARM_L = 2, ARM_R = 4, FORE_L = 8, FORE_R = 16, LEG_L = 32, LEG_R = 64, SHIN_L = 128, SHIN_R = 256}
const LEFT_ARM := ARM_L | FORE_L
const RIGHT_ARM := ARM_R | FORE_R
const LEFT_LEG := LEG_L | SHIN_L
const RIGHT_LEG := LEG_R | SHIN_R
const LEGS := LEFT_LEG | RIGHT_LEG
## parte -> [primo osso, ultimo osso, osso in punta, raggio, quanto il taglio rientra nel corpo]. Il taglio passa per l'articolazione del primo osso.
const PARTS := {
	HEAD: [6, 11, 8, 0.10, 0.0], ARM_L: [13, 39, 20, 0.05, 0.05], ARM_R: [41, 67, 48, 0.05, 0.05], FORE_L: [14, 39, 20, 0.045, 0.0], FORE_R: [42, 67, 48, 0.045, 0.0],
	LEG_L: [68, 72, 70, 0.08, 0.03], LEG_R: [73, 77, 75, 0.08, 0.03], SHIN_L: [69, 72, 70, 0.06, 0.0], SHIN_R: [74, 77, 75, 0.06, 0.0],
}
const HOWS := ["", "shot", "heavy", "auto", "pellet", "bat", "homer", "axe", "blast"]
## Colpo -> [probabilità se uccide, se non uccide, pesi testa/braccia/gambe, pezzi al massimo]
const CUT := {
	"shot": [0.24, 0.04, [5, 2, 1], 1], "heavy": [0.60, 0.30, [5, 2, 2], 1], "auto": [0.14, 0.008, [2, 3, 2], 1],
	"pellet": [0.50, 0.03, [3, 4, 3], 2], "bat": [0.35, 0.10, [5, 2, 1], 1], "homer": [1.0, 0.6, [1, 0, 0], 1],
	"axe": [0.80, 0.60, [4, 5, 1], 1], "blast": [0.95, 0.30, [2, 3, 4], 3],
}
## Reazioni e morti: l'indice viaggia in rete.
const CLIPS := ["", "hit_left", "hit_right", "hit_chest", "hit_gut", "hit_head", "hit_back", "hit_leg", "hit_blast", "hit_bat_left", "hit_bat_right",
	"lose_arm_left", "lose_arm_right", "lose_leg_left", "lose_leg_right", "death_headless", "death_blast", "death_bat", "death_cut",
	"death_headless_b", "death_blast_b", "death_bat_b", "death_bat_c"]
## Per la revisione: che cosa manca mentre si guarda la clip.
const SHOW := {"lose_arm_left": ARM_L, "lose_arm_right": ARM_R, "lose_leg_left": SHIN_L, "lose_leg_right": SHIN_R, "death_headless": HEAD, "death_headless_b": HEAD}


## Chi striscia, per natura o perché senza una gamba: niente cadute né morti da in piedi.
static func low(type: int, cut: int) -> bool:
	return cut & LEGS != 0 or DB.ZOMBIES[type].id == "crawler"


## Con quello che gli resta può ancora fare la sua azione speciale?
static func able(id: String, cut: int) -> bool:
	if cut & LEGS:
		return false
	match id:
		"janitor", "accountant": return cut == 0
		"guard", "cleaner": return not cut & RIGHT_ARM
		"developer": return not (cut & LEFT_ARM and cut & RIGHT_ARM)
	return true


## Questo personaggio può fare questa clip? L'Amministratore da vivo non si scompone; l'Addetto pulizie solo per colpi pesanti.
static func uses(id: String, clip: String) -> bool:
	if clip.begins_with("death") or not id in ["ceo", "janitor"]:
		return true
	return id == "janitor" and (clip.begins_with("lose") or clip in ["hit_blast", "hit_bat_left", "hit_bat_right"])


## Che tipo di colpo dà quest'arma.
static func how(w: Dictionary) -> String:
	if w.get("mode", "") == "melee":
		return "axe" if w.id == "axe" else ("homer" if w.has("flying") else "bat")
	if w.has("mode") or not w.has("id"):
		return ""
	if w.pellets > 1:
		return "pellet"
	if w.id in ["sniper", "crossbow"]:
		return "heavy"
	return "auto" if w.auto else "shot"


## Decide l'esito di un colpo: {part, clip, secs}. off: di quanto è passato di lato (m, + = destra di chi spara); near: distanza.
static func strike(z: Horde.Z, dir: Vector2, by: Dictionary, dead: bool, rng: RandomNumberGenerator) -> Dictionary:
	var h: String = by.how
	var who: String = DB.ZOMBIES[z.type].id
	if who == "ceo" and not dead:
		return {"part": 0, "clip": "", "secs": 0.0}
	var down := low(z.type, z.cut)
	var c: Array = CUT[h]
	var face := Vector2(sin(z.yaw), cos(z.yaw))
	var behind := face.dot(dir) > 0.4
	var side: float = by.get("off", 0.0) * (1.0 if behind else -1.0)            # + = destra dello zombie
	if absf(side) < 0.06 or h in ["bat", "homer", "axe", "blast"]:
		side = rng.randf_range(-1.0, 1.0)
	var right := side > 0.0
	var odds: float = c[0] if dead else c[1]
	if h == "pellet" and by.get("near", 0.0) > 3.5:                       # da lontano la rosa è larga: ferisce e basta
		odds *= 0.25
	if who == "janitor" and not dead and not h in STRONG:
		odds = 0.0
	var part := 0
	if rng.randf() < odds:
		for n in (rng.randi_range(1, c[3]) if dead else 1):
			part |= _pick(z.cut | part, c[2], right if n == 0 else not right, dead, rng)
	var clip := ""
	var secs := 0.0
	if down:
		pass                                                        # chi striscia continua a strisciare, o muore dov'è
	elif dead:
		if part & HEAD and not h in ["homer", "blast"]:
			clip = ["death_headless", "death_headless_b"][rng.randi() % 2]
		elif h in ["pellet", "blast", "heavy"]:
			clip = ["death_blast", "death_blast_b"][rng.randi() % 2]
		elif h in ["bat", "homer"]:
			clip = ["death_bat", "death_bat_b", "death_bat_c"][rng.randi() % 3]
		elif h == "axe":
			clip = "death_cut"
	elif part & LEGS:
		clip = "lose_leg_right" if part & RIGHT_LEG else "lose_leg_left"
		secs = 1.3
	elif part:
		clip = "lose_arm_right" if part & RIGHT_ARM else "lose_arm_left"
		secs = 1.1
	elif z.react <= 0.0:
		match h:
			"pellet", "blast", "heavy": clip = "hit_blast"; secs = 0.9
			"bat", "homer", "axe": clip = "hit_bat_right" if right else "hit_bat_left"; secs = 0.9
			_:
				secs = 0.4 if h == "auto" else 0.6
				if behind: clip = "hit_back"
				else: clip = ["hit_chest", "hit_gut", "hit_head", "hit_leg", "hit_right" if right else "hit_left", "hit_right" if right else "hit_left"][rng.randi() % 6]
	if clip != "" and not uses(who, clip):
		clip = ""
		secs = 0.0
	return {"part": part, "clip": clip, "secs": secs}


## Una parte che c'è ancora. Da vivo la testa non si perde; il lato è quello colpito.
static func _pick(gone: int, w: Array, right: bool, dead: bool, rng: RandomNumberGenerator) -> int:
	var arm := RIGHT_ARM if right else LEFT_ARM
	var leg := RIGHT_LEG if right else LEFT_LEG
	var ws := [w[0] if dead and not gone & HEAD else 0, 0 if gone & arm else w[1], 0 if gone & (leg if dead else LEGS) else w[2]]
	match rng.rand_weighted(PackedFloat32Array(ws)):
		0: return HEAD if ws[0] > 0 else 0
		1: return (ARM_R if right else ARM_L) if rng.randf() < 0.5 else (FORE_R if right else FORE_L)
		2: return (LEG_R if right else LEG_L) if rng.randf() < 0.35 else (SHIN_R if right else SHIN_L)
	return 0


## Quanto male fa ancora, con quello che gli resta.
static func power(cut: int) -> float:
	var arms := int(cut & LEFT_ARM > 0) + int(cut & RIGHT_ARM > 0)
	return [1.0, 0.7, 0.45][arms] * (0.8 if cut & LEGS else 1.0)


static func list(mask: int) -> Array:
	return PARTS.keys().filter(func(p: int) -> bool: return mask & p != 0)
