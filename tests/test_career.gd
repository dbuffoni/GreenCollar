extends SceneTree
## Points, payout, ranks, benefits, saved profile, character advantages and how bonuses add up.
const FILE := "user://test_career.cfg"
var fails := 0
var w: World
var p: Player

func ok(c: bool, m: String) -> void:
	print(("  ok   " if c else "  FAIL ") + m)
	if not c: fails += 1

func wait(s: float) -> void:
	await create_timer(s).timeout

func at(id: String) -> float:
	return Balance.starts_at(Balance.STAGES.find_custom(func(g: Dictionary) -> bool: return g.id == id)) + 1.0

func kill(t: float, n: int) -> void:
	w.phase = World.P.SIEGE; w.phase_t = t
	for i in n:
		w.horde.damage(w.horde.spawn(0, 0), 1e5, Vector2.RIGHT, 0.0)

func _initialize() -> void:
	Save.off = true
	print("ranks and benefits")
	var r := []
	for n: int in [0, 1199, 1200, 3999, 4000, 9999, 10000, 19999, 20000, 39999, 40000, 79999, 80000, 999999]: r.append(Balance.rank(n))
	ok(r == [0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6] and Balance.title(0) == "HR Intern" and Balance.title(6) == "Chief Dead Officer", "rank thresholds")
	ok(Balance.BENEFITS.size() == 4 and Balance.BENEFITS.all(func(b: Dictionary) -> bool: return b.levels.size() == 3), "twelve benefits, six promotions")
	ok(Balance.valid_benefits([0, 0, 0, 0], 0) and not Balance.valid_benefits([1, 0, 0, 0], 1199) and Balance.valid_benefits([1, 0, 0, 0], 1200) and Balance.valid_benefits([3, 3, 0, 0], 80000)
		and not Balance.valid_benefits([3, 3, 1, 0], 80000) and not Balance.valid_benefits([4, 0, 0, 0], 80000) and not Balance.valid_benefits([-1, 1, 0, 0], 80000) and not Balance.valid_benefits(["x", 0, 0, 0], 80000)
		and not Balance.valid_benefits([1], 80000), "a selection is valid only for the rank that earned it")
	ok(is_equal_approx(Balance.benefit([3, 0, 0, 0], "dmg"), 0.05) and is_equal_approx(Balance.benefit([1, 0, 0, 0], "dmg"), 0.02) and is_equal_approx(Balance.benefit([0, 0, 3, 0], "hp"), 15.0), "levels add up in order")
	print("profile")
	for f: String in ["user://test_career.cfg", "user://test_career.cfg.bak", "user://test_career_staff.cfg", "user://test_career_staff.cfg.bak"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	Save.use(FILE)
	ok(Save.points() == 0 and Save.rank() == "HR Intern", "everyone starts from zero")
	Save.add_points(4100)
	var pr := Profile.new(); root.add_child(pr); await process_frame
	ok(Profile.spare() == 2, "two promotions, two benefits to choose")
	pr._take(0, 1); ok(Save.benefits() == [0, 0, 0, 0], "level 2 needs level 1")
	pr._take(0, 0); pr._take(0, 1); pr._take(1, 0)
	ok(Save.benefits() == [2, 0, 0, 0] and Profile.spare() == 0, "two taken in order, no third")
	Save.forget()
	ok(Save.points() == 4100 and Save.benefits() == [2, 0, 0, 0] and Save.rank() == "DR Specialist", "saved and loaded again")
	pr.reset.pressed.emit()
	ok(Save.benefits() == [0, 0, 0, 0] and Profile.spare() == 2 and Save.points() == 4100, "free redistribution")
	pr._take(2, 0); pr._take(3, 0)
	ok(Save.benefits() == [0, 0, 1, 1], "chosen again")
	pr.free()
	Save.staff().set_value("1.career", "benefits", [3, 3, 3, 3])
	ok(Save.benefits() == [0, 0, 0, 0], "an impossible selection in the file counts as none")
	Save.set_benefits([0, 0, 1, 1])
	Save.off = true
	print("points")
	var m: Node = load("res://src/main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	Save.off = true
	m._solo(); await wait(0.3)
	w = m.world; w.god = true; p = w.me()
	ok(p.benefits == [0, 0, 1, 1] and is_equal_approx(p.stat("hp"), 5.0) and w._vit[1].hp == 105.0, "benefits in play, health starts full")
	for c: Array in [["shift", 1.0], ["exit1", 1.0], ["over1", 1.5], ["exit2", 1.5], ["over2", 2.0], ["open", 3.0]]:
		w.points = 0.0; kill(at(c[0]), 10)
		ok(is_equal_approx(w.points, 10.0 * c[1]), "%s: %.1f points each" % c)
	ok(Balance.share(151.5, false, 1) == 151 and Balance.share(100.0, true, 1) == 120 and Balance.share(100.0, true, 4) == 30 and Balance.share(101.5, true, 2) == 60 and Balance.share(10.0, false, 4) == 2 and Balance.share(5.0, true, 1) == 6, "20% objective, equal split, only the final share rounded down")
	w.new_room(1); await wait(0.1)
	w.goal = {"id": "x", "desc": "%d", "n": 3}; w.goal_n = 3
	w.points = 0.0; kill(at("exit1"), 50)
	var was := Save.points()
	w.phase_t = at("exit1"); p.teleport(w.room.exit.pos + w.room.exit.dir * 0.8); w._spawn = -9999.0; w.horde.list.clear()
	await wait(3.6)
	ok(w.phase == World.P.CLEAR and w.share == 60 and Save.points() == was + 60, "50 kills with the objective: 60 points saved")
	w.cl_paid(9999.0, 9999)
	ok(Save.points() == was + 60, "a floor is paid only once")
	w.new_room(2); await wait(0.1)
	ok(w.points == 0.0, "a new floor starts from zero")
	kill(at("over1"), 40); w.god = false; w._vit[1].down = true; w._vit[1].hp = 0.0; w.coffee = false
	await wait(0.3)
	ok(w.phase == World.P.OVER and Save.points() == was + 60, "team down: this floor's points are lost, the others are safe")
	print("characters")
	for c: Array in [["P01", "Intern 03", "reload", 0.1], ["P02", "Intern 04", "push", 0.2], ["P04", "Intern 05", "speed", 0.06], ["P03", "Intern 06", "hp", 15.0]]:
		var h := DB.hero_of(c[0])
		p.hero = h; p.benefits = []; p.perks = {}
		ok(L10n.of("hero", DB.HEROES[h].code) == c[1] and is_equal_approx(p.stat(c[2]), c[3]), "%s is %s: %s" % [c[0], c[1], L10n.of("hero", DB.HEROES[h].code, "perk")])
	w.new_room(1); await wait(0.1)
	ok(w._vit[1].hp == 115.0, "extra maximum health starts full")
	print("one rule for all bonuses")
	p.perks = {Perks.index("hp"): 1}; p.benefits = [1, 0, 3, 0]
	ok(is_equal_approx(p.stat("hp"), 25.0 + 15.0 + 15.0), "health: card, character and benefits add up")
	p.perks = {Perks.index("dmg"): 1}
	ok(is_equal_approx(p.stat("dmg"), 0.17), "+15% and +2% damage give +17%")
	p.hero = DB.hero_of("P02"); p.perks = {Perks.index("push"): 2}; p.benefits = [0, 1, 0, 0]
	ok(is_equal_approx(p.stat("push"), 0.85), "furniture speed: 60% + 20% + 5%")
	var mate := Player.new(); mate.perks = {Perks.index("tough"): 3}; w.players[7] = mate
	p.perks = {Perks.index("tough"): 1}; p.benefits = [0, 3, 0, 0]
	ok(is_equal_approx(w.best_stat("tough"), 0.36), "team furniture: only the best player counts")
	w.players.erase(7); mate.free()
	for f: String in ["user://test_career.cfg", "user://test_career.cfg.bak", "user://test_career_staff.cfg", "user://test_career_staff.cfg.bak"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	print("RESULT: ", "all ok" if fails == 0 else "%d failures" % fails)
	Sfx.silence()
	quit(fails)
