class_name Gait
## Andature dell'orda, pseudo-casuali: tutto nasce da seme del piano, numero dello zombie e turno d'umore. Così ogni partita è diversa,
## ma server e computer collegati ottengono gli stessi passi e le stesse animazioni senza dirsi nulla.

## Andature comuni: clip -> velocità naturale in m/s, quella a cui i piedi non pattinano. Aggiungere una riga basta a usarla.
const SPEED := {
	"walk_drag": 0.45, "walk_bent": 0.6, "walk_stiff": 0.75, "walk_limp": 0.8, "walk_slump": 0.9, "walk_arms": 1.01, "walk_lurch": 1.01,
	"walk_twitch": 1.1, "walk": 0.64, "walk_stumble": 1.3, "walk_prowl": 1.45, "walk_four": 1.45, "walk_brisk": 1.7,
	"run_jog": 2.2, "run_limp": 2.4, "run_stagger": 2.7, "run_reach": 3.0, "run_flail": 3.4, "run_hunched": 3.47, "run_fast": 4.2, "sprint": 5.46,
}
const HEAVY := ["ceo", "janitor", "manager"]      # la loro andatura li fa riconoscere: solo quella, e non corrono mai
const RUSH := 1.6                                  # quanto accelera chi scatta (Horde._stagger)
const LOW := 0.8                                   # una clip si può rallentare o accelerare fra questi limiti
const TOP := 1.35


## Numero fra 0 e 1, sempre lo stesso per la stessa domanda.
static func rnd(sd: int, id: int, what: int, turn := 0) -> float:
	return (hash(Vector4i(sd, id, what, turn)) & 0xFFFFF) / 1048576.0


## Quanti impiegati corrono invece di camminare: 5% al primo piano, 15% all'ultimo.
static func runners(level: int) -> float:
	return 0.05 + 0.10 * _climb(level)


static func _climb(level: int) -> float:
	return clampf((level - 1) / 9.0, 0.0, 1.0)


static func _run(level: int, u: float) -> float:
	return lerpf(2.2, lerpf(2.8, 4.2, _climb(level)), u)


## Passo di base in m/s. Gli impiegati coprono tutto l'arco, da chi si trascina a chi corre; gli altri variano intorno al proprio.
static func speed(type: int, id: int, level: int, sd: int) -> float:
	var d: Dictionary = DB.ZOMBIES[type]
	if d.id == "ceo":
		return d.speed
	if d.id != "clerk":
		return d.speed * lerpf(0.65, 1.4, rnd(sd, id, 1))
	if rnd(sd, id, 2) < runners(level):
		return _run(level, rnd(sd, id, 1))
	return lerpf(0.5, 2.0, rnd(sd, id, 1))


## Ogni quanto cambia umore: da 5 a 14 secondi, ognuno coi suoi tempi.
static func turn(id: int, sd: int, t: float) -> int:
	return int(t / lerpf(5.0, 14.0, rnd(sd, id, 3)) + rnd(sd, id, 4))


## Umore del momento: quanto moltiplica il passo di base. Di solito poco; a volte chi corre si stanca e chi cammina ha uno scatto lungo.
static func mood(type: int, id: int, level: int, sd: int, n: int) -> float:
	var d: Dictionary = DB.ZOMBIES[type]
	var u := rnd(sd, id, 5, n)
	if d.id == "ceo":
		return 1.0
	if d.id in HEAVY or d.id == "crawler":
		return lerpf(0.85, 1.15, u)
	var s := speed(type, id, level, sd)
	var odd := rnd(sd, id, 6, n)
	if s > 2.0 and odd < 0.25:
		return lerpf(0.8, 1.5, u) / s
	if s <= 2.0 and odd < runners(level) * 0.4:
		return _run(level, u) / s
	return lerpf(0.75, 1.25, u)


## Una clip comune adatta a quel passo.
static func fit(s: float, u: float) -> String:
	var ok: Array[String] = []
	var best := "walk"
	for c: String in SPEED:
		var r: float = s / SPEED[c]
		if r >= LOW and r <= TOP:
			ok.append(c)
		if absf(log(r)) < absf(log(s / SPEED[best])):
			best = c
	return best if ok.is_empty() else ok[int(u * ok.size())]


## [clip al passo del momento, clip quando scatta]. own: il corpo ha un'andatura sua. k: passo moltiplicato dalla circolare.
static func clips(type: int, id: int, level: int, sd: int, n: int, own: bool, k := 1.0) -> Array[String]:
	var d: Dictionary = DB.ZOMBIES[type]
	if d.id == "crawler":
		return ["crawl", "crawl"]
	if own and d.id in HEAVY:
		return ["walk_own", "walk_own"]
	var s: float = speed(type, id, level, sd) * mood(type, id, level, sd, n) * k / d.scale
	var mine := own and rnd(sd, id, 7, n) < 0.6 and s < maxf(2.0, d.speed * 1.5)      # tre volte su cinque la propria, altrimenti come capita
	return ["walk_own" if mine else fit(s, rnd(sd, id, 8, n)), fit(maxf(s * RUSH, 2.0), rnd(sd, id, 9, n))]
