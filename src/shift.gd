class_name Shift
## Il turno di stanotte: la circolare del piano (un imprevisto), l'obiettivo facoltativo e la serie di uccisioni.
## Circolare e obiettivo dipendono solo da seme e piano: ogni computer li calcola da sé.
const MEMOS: Array[Dictionary] = [
	{"id": "", "name": "", "desc": ""},
	{"id": "blackout", "name": "Risparmio energetico", "desc": "Luci spente. Premi di un livello superiore", "lvl": 2},
	{"id": "rush", "name": "Venerdì corto", "desc": "Zombie più veloci del 30%, ma più fragili", "lvl": 2, "speed": 1.3, "hp": 0.65},
	{"id": "wet", "name": "Pavimento appena lavato", "desc": "Gli zombie scivolano di continuo", "lvl": 2},
	{"id": "stock", "name": "Svendita di magazzino", "desc": "Più armi e trappole in giro, ma l'orda è più fitta", "lvl": 2, "spawn": 1.3},
	{"id": "gas", "name": "Mensa avariata", "desc": "Uno zombie su sei esplode quando muore: attenti a dove li fate cadere", "lvl": 3},
	{"id": "promo", "name": "Promozioni di massa", "desc": "Arrivano più colossi, e ognuno lascia qualcosa", "lvl": 3},
]
const GOALS: Array[Dictionary] = [
	{"id": "combo", "desc": "Serie da %d uccisioni", "n": 20},
	{"id": "trap", "desc": "%d zombie uccisi con le trappole", "n": 6},
	{"id": "crush", "desc": "%d zombie schiacciati ribaltando mobili o distributori", "n": 3},
	{"id": "door", "desc": "Nessuna porta sfondata per %d secondi d'assedio", "n": 9},
	{"id": "safe", "desc": "Nessuno a terra per %d secondi d'assedio", "n": 75},
]
## Premi della serie: [uccisioni, titolo, cosa succede]
const STREAK := [[10, "EFFICIENTE", "+10 salute a tutti"], [25, "SINERGIA!", "Abilità pronta e 5 s di adrenalina"],
	[50, "STRAORDINARIO!", "Rifornimento in arrivo"], [90, "DIPENDENTE DEL MESE", "Onda d'urto per tutta la squadra"]]



static func memo(s: int, lvl: int) -> Dictionary:
	if lvl < 2 or lvl % DB.BOSS_EVERY == 0:            # il primo piano insegna, quello dell'Amministratore basta a sé
		return MEMOS[0]
	var pool := MEMOS.filter(func(m: Dictionary) -> bool: return lvl >= m.get("lvl", 99))
	return pool[absi(hash([s, lvl, "circolare"])) % pool.size()]


## Chi è in servizio stanotte: gli impiegati, sempre chi debutta a questo piano e solo una parte degli altri già incontrati.
## Più si sale, più sono: 1, 2, 2, 3, 3, 4, 4, 5, 5, 6. Lo strisciante non conta: è un collega qualsiasi che non si regge in piedi.
static func roster(s: int, lvl: int) -> Array[int]:
	var out: Array[int] = [0]
	var old: Array[int] = []
	for i in range(1, DB.ZOMBIES.size()):
		var d: Dictionary = DB.ZOMBIES[i]
		if i == DB.BOSS or lvl < d.lvl:
			continue
		if d.lvl == lvl or d.id == "crawler" or d.id == "janitor" and memo(s, lvl).id == "promo":      # la circolare promette colossi
			out.append(i)
		else:
			old.append(i)
	old.sort_custom(func(a: int, b: int) -> bool: return hash([s, lvl, a]) < hash([s, lvl, b]))
	var n := 1 + lvl / 2 - out.filter(func(i: int) -> bool: return i != 0 and DB.ZOMBIES[i].id != "crawler").size()
	out.append_array(old.slice(0, maxi(0, n)))
	return out


static func goal(s: int, lvl: int) -> Dictionary:
	return GOALS[absi(hash([s, lvl, "obiettivo"])) % GOALS.size()]


## Secondi concessi fino alla prossima uccisione: più la serie è lunga, più bisogna correre.
static func window(n: int) -> float:
	return maxf(0.9, 2.8 - n * 0.035)
