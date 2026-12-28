class_name Perks
## Carte premio. rar: 0 comune, 1 rara, 2 epica. mod: somma per copia. active: abilità con tasto (se ne porta una).
const LIST: Array[Dictionary] = [
	{"id": "dmg", "name": "Occhio clinico", "desc": "+15% danni", "rar": 0, "max": 5, "mod": {"dmg": 0.15}},
	{"id": "rate", "name": "Dito nervoso", "desc": "+12% cadenza di tiro", "rar": 0, "max": 5, "mod": {"rate": 0.12}},
	{"id": "reload", "name": "Dattilografia", "desc": "Ricarica 25% più veloce", "rar": 0, "max": 4, "mod": {"reload": 0.25}},
	{"id": "mag", "name": "Tasche capienti", "desc": "+30% caricatore", "rar": 0, "max": 4, "mod": {"mag": 0.3}},
	{"id": "speed", "name": "Scarpe comode", "desc": "+8% velocità", "rar": 0, "max": 4, "mod": {"speed": 0.08}},
	{"id": "hp", "name": "Assicurazione sanitaria", "desc": "+25 salute massima", "rar": 0, "max": 4, "mod": {"hp": 25.0}},
	{"id": "push", "name": "Traslocatore", "desc": "Sposti i mobili 40% più in fretta", "rar": 0, "max": 2, "mod": {"push": 0.4}},
	{"id": "kb", "name": "Spinta motivazionale", "desc": "+50% contraccolpo sugli zombie", "rar": 0, "max": 3, "mod": {"kb": 0.5}},
	{"id": "trap", "name": "Manuale tecnico", "desc": "Le tue trappole fanno +40% danni", "rar": 1, "max": 3, "mod": {"trap": 0.4}},
	{"id": "leech", "name": "Pausa caffè", "desc": "Ogni 10 uccisioni recuperi 6 salute", "rar": 1, "max": 3, "mod": {"leech": 6.0}},
	{"id": "crit", "name": "Colpo da ufficio", "desc": "12% di colpi critici (danni x2,5)", "rar": 1, "max": 3, "mod": {"crit": 0.12}},
	{"id": "thorns", "name": "Reclamo formale", "desc": "Chi ti morde viene ferito e respinto", "rar": 1, "max": 2, "mod": {"thorns": 1.0}},
	{"id": "tough", "name": "Ferramenta", "desc": "I mobili di tutta la squadra subiscono il 25% di danni in meno", "rar": 0, "max": 2, "mod": {"tough": 0.25}},
	{"id": "combo", "name": "Multitasking", "desc": "Le serie della squadra concedono 0,6 s in più", "rar": 0, "max": 2, "mod": {"combo": 0.6}},
	{"id": "crush", "name": "Ribaltamento dei ruoli", "desc": "I mobili che ribalti schiacciano con danni x3", "rar": 1, "max": 1, "mod": {"crush": 2.0}},
	{"id": "rage", "name": "Straordinari non pagati", "desc": "+50% danni quando hai meno di 40 salute", "rar": 1, "max": 2, "mod": {"rage": 0.5}},
	{"id": "intern", "name": "Vendetta dello stagista", "desc": "Il revolver fa +60% danni", "rar": 1, "max": 2, "mod": {"intern": 0.6}},
	{"id": "pierce", "name": "Fermacarte al tungsteno", "desc": "I colpi attraversano 1 zombie in più", "rar": 2, "max": 2, "mod": {"pierce": 1.0}},
	{"id": "dash", "name": "Scatto felino", "desc": "SPAZIO: scatto rapido. Ricarica 3 s", "rar": 0, "active": true, "cd": 3.0},
	{"id": "shock", "name": "Riunione urgente", "desc": "SPAZIO: onda d'urto che respinge e stordisce. 14 s", "rar": 1, "active": true, "cd": 14.0},
	{"id": "heal", "name": "Kit aziendale", "desc": "SPAZIO: +40 salute a chi è vicino. 30 s", "rar": 1, "active": true, "cd": 30.0},
	{"id": "adren", "name": "Triplo espresso", "desc": "SPAZIO: 6 s di velocità e cadenza. 22 s", "rar": 1, "active": true, "cd": 22.0},
	{"id": "wall", "name": "Archivio istantaneo", "desc": "SPAZIO: fa apparire uno schedario davanti a te. 16 s", "rar": 1, "active": true, "cd": 16.0},
	{"id": "turret", "name": "Stagista armato", "desc": "SPAZIO: torretta automatica per 15 s. 35 s", "rar": 2, "active": true, "cd": 35.0},
]
const RARITY: Array[Color] = [Color(0.75, 0.8, 0.85), Color(0.35, 0.7, 1.0), Color(1.0, 0.65, 0.2)]
## Peso di comune / rara / epica per livello di bottino (bronzo ... platino).
const WEIGHTS := [[10, 2, 0], [8, 5, 1], [5, 7, 3], [2, 7, 6]]


const NONE: Array[int] = []


static func offer(rng: RandomNumberGenerator, tier: int, owned: Dictionary, active: int, n := 3) -> Array[int]:
	var out: Array[int] = []
	while out.size() < n:
		var pool: Array[int] = []
		var tot := 0
		for i in LIST.size():
			if out.has(i) or i == active or owned.get(i, 0) >= LIST[i].get("max", 1):
				continue
			pool.append(i)
			tot += WEIGHTS[tier][LIST[i].rar]
		if pool.is_empty() or tot == 0:
			break
		var r := rng.randi_range(1, tot)
		for i in pool:
			r -= WEIGHTS[tier][LIST[i].rar]
			if r <= 0:
				out.append(i)
				break
	return out
