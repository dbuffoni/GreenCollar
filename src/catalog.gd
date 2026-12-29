class_name Catalog
## Codici univoci di personaggi e animazioni: Z04.A32 = Junior developer, salto. Unica fonte: CATALOGO.md si genera da qui (tools/catalogo.gd).
## A01-A29 sono comuni: stesso numero, stesso movimento su tutti. A31 andatura, A32 azione e A33 seconda azione sono solo sue.
## I numeri non si riciclano: un'animazione nuova prende il primo libero, una tolta lascia il buco.

const PEOPLE := {
	"z01_ceo": ["Amministratore", "Uomo imponente, capelli grigi all'indietro, completo gessato nero strappato, cravatta bordeaux. È il capo dei piani 5 e 10: un quarto più alto degli altri, lento da abbattere, addita un giocatore e gli scaglia contro tutta l'orda. Sotto metà vita si infuria e accelera."],
	"z02_director": ["Direttrice", "Donna in tailleur blu, camicia azzurra, caschetto scuro. Fragile ma pericolosa: alza le braccia, urla e fa correre chi le sta vicino."],
	"z03_manager": ["Manager", "Uomo molto grasso e calvo, camicia bianca macchiata, cravatta scura. Lento: vomita una pozza d'acido davanti a sé ed esplode quando muore."],
	"z04_junior": ["Junior developer", "Ragazzo magro, capelli ricci neri, felpa bordeaux, jeans e scarpe da ginnastica. Corre, è fragile, salta scrivanie e barricate basse."],
	"z05_developer": ["Developer", "Donna minuta, caschetto nero, cardigan grigio-verde, jeans strappati. Cerca le trappole, si china e le disattiva."],
	"z06_accountant": ["Contabile", "Donna anziana, capelli grigi raccolti, cardigan prugna, pantaloni neri. Afferra un giocatore e lo trattiene finché qualcuno non le spara."],
	"z07_clerk": ["Impiegato", "Uomo anziano, capelli grigi, maglione marrone sopra la camicia, pantaloni grigi. È lo zombie comune, presente a tutti i piani, in più tinte d'abito. Nessuna azione speciale."],
	"z08_janitor": ["Addetto pulizie", "Uomo enorme e muscoloso, capelli corti, divisa verde oliva. Molto resistente: solleva sedie, vasi, pannelli e schedari e li lancia; sfonda i mobili in fretta."],
	"z09_cleaner": ["Addetta pulizie", "Donna robusta, capelli rossi raccolti, camice azzurro e pantaloni blu. Rovescia acqua: sul bagnato si scivola, ma la corrente ci passa."],
	"z10_guard": ["Guardia", "Uomo atletico, capelli corti scuri, divisa blu notte, pistola nella mano destra. Spara a caso, senza mirare, e colpisce anche gli altri zombie. Dopo otto colpi butta l'arma."],
}
## clip -> [numero, nome, descrizione]
const COMMON := {
	"idle": [1, "Attesa", "Fermo in piedi, curvo, dondola sul posto e respira. È la posa di quando non può avanzare."],
	"walk": [2, "Camminata", "Passo strascicato di base, busto curvo in avanti e braccia davanti al petto."],
	"sprint": [3, "Corsa", "Corsa piena, busto in avanti."],
	"attack": [4, "Colpo base", "Allunga le braccia e colpisce chi ha davanti. Il danno arriva a metà del gesto."],
	"stun": [5, "Stordito", "Accusa il colpo: si piega, barcolla sul posto e scuote la testa."],
	"death": [6, "Morte: crollo lento", "Barcolla, cede e si accascia a terra."],
	"walk_limp": [7, "Camminata zoppa", "Zoppica vistosamente trascinando la gamba destra, braccia penzoloni."],
	"walk_arms": [8, "Camminata a braccia tese", "Avanza barcollando con le braccia protese in avanti, pronte ad afferrare."],
	"walk_lurch": [9, "Camminata sbandata", "Avanza instabile, col busto che oscilla a destra e a sinistra."],
	"run_hunched": [10, "Corsa curva", "Corre molto piegato in avanti, con le mani che artigliano l'aria."],
	"crawl": [11, "Strisciata", "Si trascina a terra con le braccia. È lo zombie strisciante: può essere chiunque sia in servizio a quel piano."],
	"attack_swipe": [12, "Artigliata", "Sferza con entrambe le braccia chi ha davanti."],
	"attack_bite": [13, "Morso", "Si protende, afferra e morde al collo."],
	"bang_fists": [14, "Pugni alla porta", "Martella con i pugni, furioso, la porta o il mobile alto che ha davanti."],
	"bang_claw": [15, "Graffi", "Raspa freneticamente con tutte e due le mani, su una porta o su un mobile basso."],
	"bang_shoulder": [16, "Spallata alla porta", "Si butta di peso contro la porta, più volte."],
	"slam_high": [17, "Pugni al mobile alto", "Vicinissimo a uno schedario o a uno scaffale, lo tempesta di pugni all'altezza del petto."],
	"ram": [18, "Carica di spalla", "Prende la rincorsa indietreggiando e sfonda di spalla; poi ripete."],
	"shove": [19, "Spinta", "Punta le mani a braccia tese e spinge con tutto il corpo inclinato."],
	"slam_low": [20, "Pugni al mobile basso", "Chino, colpisce ripetutamente il piano della scrivania con i due pugni."],
	"reach_over": [21, "Allungo oltre l'ostacolo", "Si sporge sopra il mobile basso e allunga le braccia per prendere chi sta dall'altra parte."],
	"kick": [22, "Calcio", "Prende a calci il mobile con la gamba destra."],
	"trip": [23, "Inciampo", "Inciampa, sbanda in avanti mulinando le braccia e ritrova l'equilibrio."],
	"trip_fall": [24, "Inciampo con caduta", "Inciampa, cade in avanti su mani e ginocchia e si rialza."],
	"shocked": [25, "Folgorato", "Rigido, trema tutto: è attraversato dalla corrente (pavimento elettrico, arma elettrica)."],
	"fallen": [26, "Atterrato", "Sbattuto a terra sulla schiena, poi si rialza (olio, filo teso)."],
	"death_back": [27, "Morte: all'indietro", "Colpito al petto, cade di schiena e resta a terra."],
	"death_crumple": [28, "Morte: gambe che cedono", "Le gambe cedono e si affloscia sul posto."],
	"death_spin": [29, "Morte: giravolta", "Colpito alla spalla, gira su sé stesso e cade su un fianco."],
}
const OWN_N := {"walk_own": 31, "act": 32, "act2": 33}
## corpo -> clip -> [nome, descrizione]
const OWN := {
	"z01_ceo": {"walk_own": ["Passo da capo", "Passi larghi, lenti e pesanti, con le spalle che rollano."],
		"act": ["Sei licenziato", "Si ferma, alza il braccio destro e addita un giocatore. L'effetto arriva al 40%: per 7 secondi l'orda cerca solo lui."],
		"act2": ["Furia", "Si batte il petto e ruggisce verso il soffitto. Succede una volta, a metà vita: da lì è più veloce."]},
	"z02_director": {"walk_own": ["Marcia rigida", "Marcia a scatti, rigida, braccia tese lungo i fianchi."],
		"act": ["Richiamo", "Alza entrambe le braccia sopra la testa e urla. Al 40% chi le sta entro 8 metri comincia a correre."]},
	"z03_manager": {"walk_own": ["Andatura dondolante", "Dondola pesantemente da un lato all'altro, con le braccia staccate dal corpo."],
		"act": ["Vomito acido", "Si inarca all'indietro, poi si piega in avanti e vomita. A metà gesto compare la pozza d'acido."]},
	"z04_junior": {"walk_own": ["Corsa scomposta", "Corre veloce e disordinato, sbilanciato in avanti, braccia sciolte."],
		"act": ["Salto dell'ostacolo", "Stacca, passa sopra la scrivania e atterra dall'altra parte."]},
	"z05_developer": {"walk_own": ["Passo ingobbito", "Cammina ingobbita, collo proteso, avambracci alzati e dita che si muovono come su una tastiera."],
		"act": ["Sabotaggio", "Si accovaccia e strappa freneticamente i cavi della trappola con entrambe le mani. Alla fine la trappola è fuori uso."]},
	"z06_accountant": {"act": ["Presa", "Getta le braccia in avanti e stringe chi ha davanti. Afferra al 60% del gesto."],
		"act2": ["Stretta", "Tiene la vittima fra le braccia, davanti al petto, e la scuote. Dura fino a 4 secondi, o finché non le si spara."]},
	"z07_clerk": {},
	"z08_janitor": {"walk_own": ["Passo da gorilla", "Avanza pesante, spalle curve e braccia piegate, come un gorilla."],
		"act": ["Lancio del mobile", "Raccoglie un mobile da terra, lo alza sopra la testa e lo scaglia con due mani. Parte al 62%."]},
	"z09_cleaner": {"walk_own": ["Passo strascicato", "Trascina i piedi, con la mano destra bassa come se portasse un secchio."],
		"act": ["Secchiata", "Lancia l'acqua in avanti con un ampio gesto delle due braccia. A metà gesto compare la pozza."]},
	"z10_guard": {"walk_own": ["Passo stordito", "Barcolla, braccio destro rigido lungo il fianco con la pistola in mano, testa ciondolante."],
		"act": ["Spari a caso", "Ondeggia e spara fino a tre colpi in direzioni casuali, col braccio che scatta a ogni colpo."],
		"act2": ["Arma scarica", "Scuote la pistola vuota, la guarda, poi abbassa il braccio con rabbia e la butta."]},
}


static func bodies() -> Array:
	return PEOPLE.keys()


static func who(body: String) -> String:
	return body.left(3).to_upper()


## Le animazioni di un corpo, in ordine di numero.
static func clips(body: String) -> Array:
	return COMMON.keys() + OWN[body].keys()


static func code(body: String, clip: String) -> String:
	return "%s.A%02d" % [who(body), OWN_N[clip] if OWN_N.has(clip) else COMMON[clip][0]]


static func title(body: String, clip: String) -> String:
	return OWN[body][clip][0] if OWN_N.has(clip) else COMMON[clip][1]


static func text(body: String, clip: String) -> String:
	return OWN[body][clip][1] if OWN_N.has(clip) else COMMON[clip][2]


## Dal codice al personaggio e all'animazione: [corpo, clip], vuoto se non esiste.
static func find(c: String) -> Array:
	for b: String in PEOPLE:
		for k: String in clips(b):
			if code(b, k) == c.to_upper():
				return [b, k]
	return []


static func type_of(body: String) -> int:
	return DB.ZOMBIES.find_custom(func(d: Dictionary) -> bool: return d.body == body)


## Il gioco la usa davvero per questo personaggio? Chi ha un'andatura sua non usa quelle comuni; l'Amministratore non striscia.
static func used(body: String, clip: String) -> bool:
	if clip in HordeView.WALKS or clip in HordeView.RUNS:
		return not OWN[body].has("walk_own") and (clip in HordeView.RUNS) == (DB.ZOMBIES[type_of(body)].clip == "sprint")
	return clip != "crawl" or type_of(body) != DB.BOSS


## A quale velocità il gioco fa scorrere la clip (secondi di animazione per secondo di gioco), come in HordeView.
static func rate(body: String, clip: String, secs: float, mps: float) -> float:
	var d: Dictionary = DB.ZOMBIES[type_of(body)]
	if clip in ["act", "act2"]:
		return 1.0 if body == "z06_accountant" and clip == "act2" else secs / (d.act[0] if clip == "act" else 1.75)
	if mps > 0.0:
		return clampf((0.9 if clip == "crawl" else d.speed) / (mps * d.scale), 0.5, 2.4)
	if clip.begins_with("attack"):
		return 2.0
	if clip.begins_with("death"):
		return 1.9
	return {"idle": 1.0, "stun": 1.4, "shocked": 1.2, "fallen": 2.2, "trip": 2.2, "trip_fall": 1.4}.get(clip, 1.75)


## Metri percorsi in un secondo di animazione; 0 = resta sul posto.
static func pace(body: String, clip: String, own: float) -> float:
	if not (clip in HordeView.WALKS or clip in HordeView.RUNS or clip in ["walk_own", "crawl"]):
		return 0.0
	return own if own > 0.0 else DB.ZOMBIES[type_of(body)].clip_speed


static func markdown() -> String:
	var s := "# Catalogo di personaggi e animazioni\n\nGenerato da `src/catalog.gd` con `tools/catalogo.gd`: non modificarlo a mano.\n\n"
	s += "Ogni animazione ha un codice univoco, per esempio **Z04.A32** = Junior developer, salto dell'ostacolo. I numeri da A01 a A29 sono comuni:\n"
	s += "stesso numero, stesso movimento su tutti i personaggi. A31 (andatura), A32 (azione) e A33 (seconda azione) sono solo di quel personaggio.\n"
	s += "Per rivederle da vicino: menu, *Modalità sviluppatore*, *Revisione personaggi*.\n\n## Personaggi\n\n| codice | nome | dal piano | descrizione |\n|---|---|---|---|\n"
	for b: String in PEOPLE:
		var l: int = DB.ZOMBIES[type_of(b)].lvl
		s += "| **%s** | %s | %s | %s |\n" % [who(b), PEOPLE[b][0], "5 e 10" if l > DB.LAST_FLOOR else str(l), PEOPLE[b][1]]
	s += "\nLo **strisciante** non è un personaggio a sé: dal piano 2, qualunque zombie in servizio può arrivare strisciando (A11).\n\n"
	s += "## Animazioni comuni\n\nIl codice completo si ottiene col personaggio davanti: Z01.A14, Z07.A14...\n\n| numero | nome | descrizione | chi la usa in gioco |\n|---|---|---|---|\n"
	for c: String in COMMON:
		var on := bodies().filter(func(b: String) -> bool: return used(b, c)).map(who)
		var off := bodies().filter(func(b: String) -> bool: return not used(b, c)).map(who)
		s += "| **A%02d** | %s | %s | %s |\n" % [COMMON[c][0], COMMON[c][1], COMMON[c][2], "tutti" if off.is_empty() else ("nessuno, è di riserva" if on.is_empty() else (", ".join(on) if on.size() < 6 else "tutti tranne " + ", ".join(off)))]
	s += "\n## Animazioni proprie\n\n| codice | personaggio | nome | descrizione |\n|---|---|---|---|\n"
	for b: String in PEOPLE:
		for c: String in OWN[b]:
			s += "| **%s** | %s | %s | %s |\n" % [code(b, c), PEOPLE[b][0], OWN[b][c][0], OWN[b][c][1]]
	s += "\n## Elenco completo dei codici\n"
	for b: String in PEOPLE:
		s += "\n**%s %s**: %s\n" % [who(b), PEOPLE[b][0], ", ".join(clips(b).map(func(c: String) -> String: return "%s %s" % [code(b, c), title(b, c)]))]
	return s
