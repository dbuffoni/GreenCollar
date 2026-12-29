class_name Catalog
## Codici univoci di personaggi e animazioni: Z04.A32 = Junior developer, salto. Unica fonte: CATALOGO.md si genera da qui (tools/catalogo.gd).
## A01-A29 e da A40 in su sono comuni: stesso numero, stesso movimento su tutti. A31 andatura, A32 azione e A33 seconda azione sono solo sue.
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
	"run_hunched": [10, "Corsa curva", "Corre molto piegato in avanti, con le braccia tese all'indietro."],
	"crawl": [11, "Strisciata", "Si trascina a terra con le braccia. È lo zombie strisciante: può essere chiunque sia in servizio a quel piano."],
	"attack_swipe": [12, "Artigliata", "Sferza con entrambe le braccia chi ha davanti."],
	"attack_bite": [13, "Morso", "Spalanca la bocca, afferra per le spalle, azzanna al collo e strappa."],
	"bang_fists": [14, "Pugni alla porta", "Martella la porta o il mobile alto con un pugno dopo l'altro."],
	"bang_claw": [15, "Graffi", "Chino, graffia una mano dopo l'altra la faccia di un bancone, di un divano o di un mobile ribaltato."],
	"bang_shoulder": [16, "Spallata alla porta", "Si butta di peso contro la porta, più volte."],
	"slam_high": [17, "Pugni al mobile alto", "Alza i due pugni sopra la testa e li abbatte insieme sul mobile alto o sulla porta."],
	"ram": [18, "Carica di spalla", "Prende la rincorsa indietreggiando e sfonda di spalla; poi ripete."],
	"shove": [19, "Spinta", "Punta le mani a braccia tese e spinge con tutto il corpo inclinato."],
	"slam_low": [20, "Pugni al mobile basso", "Chino, colpisce ripetutamente il piano della scrivania con i due pugni."],
	"reach_over": [21, "Allungo oltre l'ostacolo", "Una mano puntata sul piano, l'altra che si allunga per prendere chi sta dall'altra parte."],
	"kick": [22, "Calcio", "Prende a calci il mobile con la gamba destra."],
	"trip": [23, "Inciampo", "Inciampa, sbanda in avanti mulinando le braccia e ritrova l'equilibrio."],
	"trip_fall": [24, "Inciampo con caduta", "Inciampa, cade in avanti su mani e ginocchia e si rialza."],
	"shocked": [25, "Folgorato", "Rigido, trema tutto: è attraversato dalla corrente (pavimento elettrico, arma elettrica)."],
	"fallen": [26, "Atterrato", "Sbattuto a terra sulla schiena, poi si rialza (olio, filo teso)."],
	"death_back": [27, "Morte: all'indietro", "Colpito al petto, cade di schiena e resta a terra."],
	"death_crumple": [28, "Morte: gambe che cedono", "Le gambe cedono e si affloscia sul posto."],
	"death_spin": [29, "Morte: giravolta", "Colpito alla spalla, gira su sé stesso e cade su un fianco."],
	"walk_drag": [40, "Camminata trascinata", "Lentissima: i piedi non si staccano quasi da terra, testa bassa, braccia inerti."],
	"walk_bent": [41, "Camminata accartocciata", "Lenta, quasi piegato in due, ginocchia flesse e mani raccolte davanti al viso."],
	"walk_stiff": [42, "Camminata rigida", "Passo legnoso, busto inclinato in avanti e braccia quasi ferme."],
	"walk_slump": [43, "Camminata gobba", "Schiena molto curva, braccia che ciondolano davanti alle ginocchia."],
	"walk_twitch": [44, "Camminata a scatti", "Passo nervoso, con testa e spalle che scattano."],
	"walk_stumble": [45, "Camminata inciampata", "Svelta e malferma: sembra cadere a ogni passo."],
	"walk_prowl": [46, "Passo da predatore", "Svelto, ginocchia piegate, braccia a mezz'aria pronte ad afferrare."],
	"walk_brisk": [47, "Passo deciso", "Veloce e determinato, sbilanciato in avanti."],
	"walk_four": [48, "A quattro zampe", "Avanza svelta su mani e ginocchia, come un animale."],
	"run_jog": [50, "Corsetta goffa", "Trotto pesante e irregolare, braccia che penzolano morte lungo i fianchi."],
	"run_limp": [51, "Corsa zoppa", "Corre zoppicando, una mano sulla pancia e l'altra larga per tenersi in equilibrio."],
	"run_stagger": [52, "Corsa sbandata", "Corre sbilanciato, braccia spalancate che salgono e scendono."],
	"run_reach": [53, "Corsa a mani avanti", "Insegue con le braccia tese in avanti e le dita ad artiglio."],
	"run_flail": [54, "Corsa agitata", "Corre scomposto, sbracciando sopra la testa."],
	"run_fast": [55, "Scatto", "Corsa a tutta velocità, pugni chiusi che pompano come un velocista."],
}
## Reazioni ai colpi e morti per arma.
const HITS := {
	"hit_left": [60, "Colpo alla spalla sinistra", "La spalla sinistra scatta indietro. Revolver, pistola e armi automatiche, quando il colpo passa da quel lato."],
	"hit_right": [61, "Colpo alla spalla destra", "La spalla destra scatta indietro. Revolver, pistola e armi automatiche, quando il colpo passa da quel lato."],
	"hit_chest": [62, "Colpo al petto", "Incassa col busto, si chiude in avanti e fa un passo indietro. Revolver, pistola e armi automatiche."],
	"hit_gut": [63, "Colpo allo stomaco", "Si piega in due e si rialza. Revolver, pistola e armi automatiche."],
	"hit_head": [64, "Colpo al volto", "La testa scatta indietro. Revolver, pistola e armi automatiche."],
	"hit_back": [65, "Colpo alla schiena", "Preso da dietro, è spinto in avanti."],
	"hit_leg": [66, "Colpo al ginocchio", "Una gamba cede, poi si rialza. Revolver, pistola e armi automatiche."],
	"hit_blast": [67, "Rosata in pieno", "Barcolla all'indietro. Fucile a pompa, doppietta, fucile di precisione, balestra ed esplosioni."],
	"hit_bat_left": [68, "Mazzata da sinistra", "Il corpo intero frusta verso destra. Mazza e ascia, se sopravvive."],
	"hit_bat_right": [69, "Mazzata da destra", "Il corpo intero frusta verso sinistra. Mazza e ascia, se sopravvive."],
	"lose_arm_left": [70, "Perde il braccio sinistro", "Il braccio si stacca e il corpo gira su se stesso."],
	"lose_arm_right": [71, "Perde il braccio destro", "Il braccio si stacca e il corpo gira su se stesso."],
	"lose_leg_left": [72, "Perde la gamba sinistra", "Cade a terra; da lì in poi striscia."],
	"lose_leg_right": [73, "Perde la gamba destra", "Cade a terra; da lì in poi striscia."],
	"death_headless": [74, "Morte senza testa", "Il corpo decapitato resta in piedi un attimo, poi crolla."],
	"death_blast": [75, "Morte per rosata", "Sbalzato all'indietro. Fucile a pompa, doppietta, fucile di precisione, balestra ed esplosioni."],
	"death_bat": [76, "Morte per mazzata", "Vola via e si schianta a terra."],
	"death_cut": [77, "Morte per ascia", "Resta immobile, poi si accascia."],
	"death_headless_b": [78, "Morte senza testa, seconda", "Il corpo decapitato fa ancora qualche passo cieco, poi cade."],
	"death_blast_b": [79, "Morte per rosata, seconda", "Perde l'appoggio e finisce di schiena, gambe all'aria."],
	"death_bat_b": [80, "Morte per mazzata, seconda", "Gira su se stesso a braccia larghe e crolla su un fianco."],
	"death_bat_c": [81, "Morte per mazzata, terza", "Piegato in avanti dal colpo, cade di faccia."],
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
	return COMMON.keys() + OWN[body].keys() + HITS.keys()


static func code(body: String, clip: String) -> String:
	return "%s.A%02d" % [who(body), OWN_N[clip] if OWN_N.has(clip) else (HITS.get(clip, COMMON.get(clip)))[0]]


static func title(body: String, clip: String) -> String:
	return OWN[body][clip][0] if OWN_N.has(clip) else HITS.get(clip, COMMON.get(clip))[1]


static func text(body: String, clip: String) -> String:
	return OWN[body][clip][1] if OWN_N.has(clip) else HITS.get(clip, COMMON.get(clip))[2]


## Dal codice al personaggio e all'animazione: [corpo, clip], vuoto se non esiste.
static func find(c: String) -> Array:
	for b: String in PEOPLE:
		for k: String in clips(b):
			if code(b, k) == c.to_upper():
				return [b, k]
	return []


static func type_of(body: String) -> int:
	return DB.ZOMBIES.find_custom(func(d: Dictionary) -> bool: return d.body == body)


static var _gaits := {}

## Il gioco la usa davvero per questo personaggio? Per le andature si chiede a Gait su un campione largo; l'Amministratore non striscia.
static func used(body: String, clip: String) -> bool:
	if Gait.SPEED.has(clip):
		if not _gaits.has(body):
			var got := {}
			for id in 1500:
				for c in Gait.clips(type_of(body), id, 1 + id % DB.LAST_FLOOR, 7, id % 5, OWN[body].has("walk_own")):
					got[c] = true
			_gaits[body] = got
		return _gaits[body].has(clip)
	if HITS.has(clip):
		return Gore.uses(DB.ZOMBIES[type_of(body)].id, clip)
	return clip != "crawl" or type_of(body) != DB.BOSS


## A quale velocità il gioco fa scorrere la clip (secondi di animazione per secondo di gioco), come in HordeView.
static func rate(body: String, clip: String, secs: float, mps: float) -> float:
	var d: Dictionary = DB.ZOMBIES[type_of(body)]
	if clip in ["act", "act2"]:
		return 1.0 if body == "z06_accountant" and clip == "act2" else secs / (d.act[0] if clip == "act" else 1.75)
	if Gait.SPEED.has(clip):
		return 1.0                                    # alla sua velocità naturale
	if HITS.has(clip):
		return 1.3 if clip.begins_with("death") else secs / (1.3 if "leg_" in clip else 1.1 if clip.begins_with("lose") else 0.9 if "bat" in clip or "blast" in clip else 0.6)
	if mps > 0.0:
		return clampf((0.9 if clip == "crawl" else d.speed) / (mps * d.scale), 0.5, 2.4)
	if clip.begins_with("attack"):
		return 2.0
	if clip.begins_with("death"):
		return 1.9
	return {"idle": 1.0, "stun": 1.4, "shocked": 1.2, "fallen": 2.2, "trip": 2.2, "trip_fall": 1.4}.get(clip, 1.75)


## Metri percorsi in un secondo di animazione; 0 = resta sul posto.
static func pace(body: String, clip: String, own: float) -> float:
	return Gait.SPEED.get(clip, own if clip in ["walk_own", "crawl"] else 0.0)


static func markdown() -> String:
	var s := "# Catalogo di personaggi e animazioni\n\nGenerato da `src/catalog.gd` con `tools/catalogo.gd`: non modificarlo a mano.\n\n"
	s += "Ogni animazione ha un codice univoco, per esempio **Z04.A32** = Junior developer, salto dell'ostacolo. I numeri da A01 a A29 e da A40 in su sono comuni:\n"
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
	s += "\n## Andature, dalla più lenta alla più veloce\n\nVelocità naturale; in gioco ognuna si adatta di circa un quarto in più o in meno.\n\n| numero | nome | m/s |\n|---|---|---|\n"
	var by := Gait.SPEED.keys()
	by.sort_custom(func(a: String, b: String) -> bool: return Gait.SPEED[a] < Gait.SPEED[b])
	for c: String in by:
		s += "| **A%02d** | %s | %s |\n" % [COMMON[c][0], COMMON[c][1], ("%.2f" % Gait.SPEED[c]).replace(".", ",")]
	s += "\n## Impatti\n\n| numero | nome | descrizione | chi la usa in gioco |\n|---|---|---|---|\n"
	for c: String in HITS:
		var no := bodies().filter(func(b: String) -> bool: return not used(b, c)).map(who)
		s += "| **A%02d** | %s | %s | %s |\n" % (HITS[c] + ["tutti" if no.is_empty() else "tutti tranne " + ", ".join(no)])
	s += "\n## Animazioni proprie\n\n| codice | personaggio | nome | descrizione |\n|---|---|---|---|\n"
	for b: String in PEOPLE:
		for c: String in OWN[b]:
			s += "| **%s** | %s | %s | %s |\n" % [code(b, c), PEOPLE[b][0], OWN[b][c][0], OWN[b][c][1]]
	s += "\n## Elenco completo dei codici\n"
	for b: String in PEOPLE:
		s += "\n**%s %s**: %s\n" % [who(b), PEOPLE[b][0], ", ".join(clips(b).map(func(c: String) -> String: return "%s %s" % [code(b, c), title(b, c)]))]
	return s
