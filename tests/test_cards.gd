extends SceneTree
## Reward cards: deck, face-down offers, keep or swap, time limit, values and how bonuses add up.
var fails := 0
var w: World
var p: Player

func ok(c: bool, m: String) -> void:
	print(("  ok   " if c else "  FAIL ") + m)
	if not c: fails += 1

func wait(s: float) -> void:
	await create_timer(s).timeout

func leave(stage: String) -> void:
	var i := Balance.STAGES.find_custom(func(g: Dictionary) -> bool: return g.id == stage)
	w.offers.clear()
	w.rpc("cl_phase", World.P.SIEGE, Balance.starts_at(i) + 1.0, true)
	w.rpc("cl_phase", World.P.CLEAR, Balance.starts_at(i) + 1.0, true)
	w._exit_t = 0.0
	w._deal()

func _initialize() -> void:
	Save.off = true
	print("deck")
	var deck := Perks.deck()
	ok(Perks.LIST.size() == 24 and deck.size() == 68, "24 cards, 68 copies")
	ok(Perks.LIST.filter(func(d: Dictionary) -> bool: return d.get("active", false)).size() == 6, "18 passive, 6 active")
	var each := range(4).map(func(c: int) -> int: return Perks.LIST.filter(func(d: Dictionary) -> bool: return d.cat == c).size())
	ok(each == [6, 6, 6, 6], "six cards for each category")
	ok(range(24).all(func(i: int) -> bool: return deck.count(i) == [4, 2, 1][Perks.LIST[i].rar]), "4 copies of commons, 2 of rares, 1 of epics")
	ok(Perks.LIST.all(func(d: Dictionary) -> bool: return L10n.has("card.%s.note" % d.id) and L10n.has("card.%s.desc" % d.id) and d.has("mod") != d.has("active")), "every card has an effect and a note")
	var rng := RandomNumberGenerator.new(); rng.seed = 9
	var bad := 0; var seen := {}; var dash := Perks.index("dash")
	for k in 4000:
		var o := Perks.draw(rng, deck, dash)
		if o.size() != 3 or o[0] == o[1] or o[1] == o[2] or o[0] == o[2] or dash in o: bad += 1
		for c in o: seen[c] = seen.get(c, 0) + 1
	ok(bad == 0 and seen.size() == 23, "always three different cards, never the ability in hand")
	var r: float = seen[Perks.index("dmg")] / float(seen[Perks.index("turret")])
	ok(r > 3.0 and r < 5.0, "a common card turns up about 4 times as often as an epic (%.1f)" % r)
	ok(Perks.masked([3, 7, 20] as Array[int], 0) == [-1, -2, -4] and Perks.masked([3, 7, 20] as Array[int], 1) == [3, -2, -4] and Perks.masked([3, 7, 20] as Array[int], 2) == [3, 7, -4], "face down: only the category leaves the host")
	var m: Node = load("res://src/main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	m._solo()
	await wait(0.3)
	w = m.world; w.god = true; p = w.me()
	print("offers")
	for c: Array in [["exit1", 0], ["exit2", 1], ["open", 2]]:
		leave(c[0])
		ok(p.offer.size() == 3 and p.offer.filter(func(i: int) -> bool: return i >= 0).size() == c[1], "%s: %d face up, %d face down" % [c[0], c[1], 3 - c[1]])
	ok(w.goal_n == w.goal_n and w.offers.size() == 1, "one choice each")
	w.goal_n = w.goal.n; leave("exit1")
	ok(p.offer.size() == 3, "the objective adds no cards")
	var card: int = w.offers[1].cards[1]
	while Perks.is_active(card):
		leave("exit1"); card = w.offers[1].cards[1]
	var before: int = w.decks[1].size()
	w.sv_pick(1)
	ok(p.revealed == card and p.perks == {card: 1} and w.decks[1].size() == before - 1 and p.offer.is_empty(), "the card chosen is revealed, works and leaves the deck")
	w.sv_pick(0)
	ok(p.perks.size() == 1, "no second choice")
	print("abilities")
	var shock := Perks.index("shock"); var heal := Perks.index("heal")
	w.decks[1] = Perks.deck()
	w.offers = {1: {"cards": [shock, 0, 1] as Array[int], "taken": -1}}; w.sv_pick(0)
	ok(p.active == shock and not p.swap and w.decks[1].count(shock) == 1, "first ability: taken at once")
	w.offers = {1: {"cards": [heal, 0, 1] as Array[int], "taken": -1}}; w.sv_pick(0)
	ok(p.swap and p.active == shock and p.revealed == heal, "second ability: revealed, then keep or swap")
	w.sv_swap(false)
	ok(p.active == shock and w.decks[1].count(heal) == 1 and w.offers.is_empty(), "kept: the refused card is back in the deck")
	w.offers = {1: {"cards": [heal, 0, 1] as Array[int], "taken": -1}}; w.sv_pick(0); w.sv_swap(true)
	ok(p.active == heal and w.decks[1].count(heal) == 0 and w.decks[1].count(shock) == 2, "swapped: the old ability is back in the deck")
	print("time")
	leave("exit1"); w._exit_t = 100.0; await wait(0.2)
	ok(w.offers.size() == 1 and w.phase == World.P.CLEAR, "alone there is no time limit")
	var mate := Player.new(); w.players[1000] = mate; w._vit[1000] = {"hp": 100.0, "down": false, "bleed": 0.0, "revive": 0.0}
	leave("exit1"); w._exit_t = Balance.PICK_SECS - 0.4; await wait(0.2)
	ok(w.offers.size() >= 1, "in a team, 30 seconds to choose")
	var had: int = p.perks.values().reduce(func(a: int, b: int) -> int: return a + b, 0)
	w.offers.erase(1000); w.players.erase(1000)
	w._choose_for_the_late()
	ok(w.offers.is_empty() and p.revealed >= 0 and (Perks.is_active(p.revealed) or p.perks.values().reduce(func(a: int, b: int) -> int: return a + b, 0) == had + 1), "then one is drawn at random")
	w._vit.erase(1000); mate.free()
	w.new_room(1)
	ok(p.perks.is_empty() and p.active == -1 and w.decks[1].size() == 68, "floor 1: no cards and a full deck")
	print("values")
	for c: Array in [["dmg", "dmg", 0.15], ["mag", "mag", 0.3], ["intern", "intern", 0.3], ["crit", "crit", 0.2], ["pierce", "pierce", 1.0], ["push", "push", 0.3], ["tough", "tough", 0.12],
			["kb", "kb", 0.4], ["trap", "trap", 0.6], ["crush", "crush", 2.0], ["hp", "hp", 25.0], ["speed", "speed", 0.08], ["leech", "leech", 9.0], ["thorns", "thorns", 50.0], ["rate", "rate", 0.12],
			["reload", "reload", 0.25], ["combo", "combo", 0.4], ["rage", "rage", 0.5]]:
		p.perks = {}
		var none := p.stat(c[1])
		p.perks = {Perks.index(c[0]): 2}
		if not is_equal_approx(p.stat(c[1]) - none, c[2] * 2.0): ok(false, "%s: two copies are worth %.2f" % [c[0], p.stat(c[1]) - none])
	ok(true, "copies add up")
	for c: Array in [["turret", 25.0], ["wall", 10.0], ["dash", 3.0], ["heal", 25.0], ["shock", 14.0], ["adren", 22.0]]:
		if Perks.LIST[Perks.index(c[0])].cd != c[1]: ok(false, "cooldown of " + c[0])
	print("RESULT: ", "all ok" if fails == 0 else "%d failures" % fails)
	Sfx.silence()
	quit(fails)
