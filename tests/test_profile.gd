extends SceneTree
## The staff archive: names, several people, newcomers, things shown once, the old save, damaged files, two windows, the register screen. Headless.
const BASE := "user://test_staff_archive"
var fails := 0

func ok(c: bool, m: String) -> void:
	print(("  ok   " if c else "  FAIL ") + m)
	if not c: fails += 1

func real(p: String) -> String:
	return ProjectSettings.globalize_path(p)

func wipe() -> void:
	for a in ["", "_staff"]:
		for b in ["", ".bak", ".new"]: DirAccess.remove_absolute(real(BASE + a + ".cfg" + b))
	Save.use(BASE + ".cfg")

func _initialize() -> void:
	print("people")
	wipe()
	ok(Save.people().is_empty() and Save.name_of() == "" and Save.newcomer(), "an empty archive: nobody, and a newcomer")
	var a := Save.hire("  Ada  ")
	Save.add_points(4100); Save.set_benefits([1, 1, 0, 0]); Save.add("runs", 3); Save.set_option("character", "p02_curling"); Save.set_option("volume", 40)
	var b := Save.hire("Bo")
	ok(a == 1 and b == 2 and Save.active() == 2 and Save.points() == 0 and Save.benefits() == [0, 0, 0, 0] and Save.newcomer() and Save.option("character", "") == "", "a second person starts from zero, with their own choices")
	ok(Save.option("volume", 100) == 40, "the volume belongs to the computer")
	Save.forget(); Save.choose(1); Save.forget()
	ok(Save.name_of() == "Ada" and Save.points() == 4100 and Save.benefits() == [1, 1, 0, 0] and Save.option("character", "") == "p02_curling" and not Save.newcomer(), "the first one finds everything again")
	Save.hire("C"); var d := Save.hire("D")
	ok(d == 4 and Save.hire("E") == 0 and Save.people().size() == Save.MOST, "four at most")
	Save.dismiss(2); Save.forget()
	ok(Save.people() == [1, 3, 4] and Save.active() == 4 and Save.points(1) == 4100, "one leaves, the others stay as they were")
	ok(Save.hire("F") == 2 and Save.points() == 0 and Save.num("runs") == 0, "their place is free again, and clean")
	Save.dismiss(2)
	ok(Save.people().has(Save.active()), "if whoever is on duty leaves, somebody else takes over")
	print("names")
	ok(Save.clean("[b]x[/b]") == "bx/b" and Save.clean("a\n\tb\u202Ec") == "abc" and Save.clean("x".repeat(500)).length() == Save.LONGEST and Save.clean("  a   b ") == "a b" and Save.clean("Zoë 愛") == "Zoë 愛" and Save.clean(null).length() <= Save.LONGEST, "one line, no markup, short, any alphabet")
	ok(Save.hire(" [] ") == 0, "nobody without a name")
	Save.choose(1); Save.rename("Ada L."); Save.rename("   "); Save.forget()
	ok(Save.name_of() == "Ada L." and Save.points() == 4100, "a new name, the same career")
	print("newcomers")
	wipe(); Save.hire("New")
	ok(Save.due("story") and Save.due("training") and not Save.due("nonsense"), "a newcomer is offered story and training")
	Save.add("seconds", 300)
	ok(Save.newcomer(), "a game left halfway does not count")
	Save.mark("story"); Save.forget()
	ok(not Save.due("story") and Save.due("training"), "what was shown is not shown again")
	Save.add("runs", 1); Save.write()
	ok(not Save.newcomer() and not Save.due("training"), "after a run there is no need for training")
	Save.hire("Newer")
	ok(Save.due("story") and Save.due("training"), "but the next person is new")
	print("files")
	wipe()
	var old := ConfigFile.new()
	old.set_value("profile", "points", 1300); old.set_value("profile", "benefits", [1, 0, 0, 0]); old.set_value("records", "runs", 5)
	old.set_value("options", "character", "marine"); old.set_value("options", "story_seen", true); old.set_value("options", "volume", 25)
	old.save(BASE + ".cfg")
	ok(Save.people() == [1] and Save.name_of() == "" and Save.points() == 1300 and Save.benefits() == [1, 0, 0, 0] and Save.num("runs") == 5 and Save.seen("story") and Save.option("character", "") == "marine" and Save.option("volume", 100) == 25, "the old save becomes the first person")
	Save.rename("Vera"); Save.forget()
	ok(Save.name_of() == "Vera" and Save.points() == 1300 and Save.people() == [1], "who only lacks a name")
	Save.add_points(10); Save.add_points(10)
	for junk: String in ["", "[1.who\nname=\"Ve"]:
		var f := FileAccess.open(BASE + "_staff.cfg", FileAccess.WRITE); f.store_string(junk); f.close()
		Save.forget()
		ok(Save.name_of() == "Vera" and Save.points() >= 1310, "a file %s: the copy is used (%d points)" % ["emptied" if junk == "" else "cut in half", Save.points()])
		Save.add_points(1); Save.forget()
		ok(Save.name_of() == "Vera" and Save.points() >= 1311, "and written again")
		Save.write()
	Save.staff().set_value("1.career", "points", "lots"); Save.staff().set_value("1.records", "runs", [1]); Save.staff().set_value("1.career", "benefits", {"a": 1}); Save.staff().set_value("archive", "active", "x")
	ok(Save.points() == 0 and Save.num("runs") == 0 and Save.benefits() == [0, 0, 0, 0] and Save.active() == 1 and Save.summary() != "", "nonsense values count as nothing")
	wipe(); Save.hire("One"); Save.hire("Two"); Save.choose(1)
	var mine: Dictionary = Engine.get_meta("save")
	Save.use(BASE + ".cfg"); Save.choose(2); Save.add_points(700)           # a second window
	Engine.set_meta("save", mine); Save.add_points(50); Save.forget()
	ok(Save.points(1) == 50 and Save.points(2) == 700, "two windows, two people: neither loses anything")
	Save.off = true; Save.forget(); Save.hire("Ghost"); Save.off = false; Save.forget()
	ok(Save.people() == [1, 2], "tests and bots leave no trace")
	print("register")
	var m: Node = load("res://src/main.tscn").instantiate(); root.add_child(m); await process_frame
	wipe(); Film.media = {}
	m._welcome()
	ok(m.register != null and not m.menu.visible and m.register.field != null and not m.register.leave(), "the first time there is only the name")
	m.register.field.text = "Kim"; m.register.field.text_submitted.emit("Kim")
	ok(m.page is Film and m.page.video == null, "whoever has just signed reads the story, if there is no film"); m.page.skip.pressed.emit(); await process_frame
	ok(m.page is Induction, "and is invited to the training"); m._shut()
	ok(m.register == null and Save.name_of() == "Kim" and m.menu.visible and "Kim" in m.portal.badge.text, "signed: the menu greets them")
	m._open_register(false); m.register.sign_button.pressed.emit(); m.register._sign(); m._shut(); await process_frame; m._shut()
	ok(m.register == null and Save.name_of().begins_with("Intern ") and Save.active() == 2, "no keyboard: a number instead of a name")
	m._open_register(false)
	ok(m.register.rows.size() == 2, "from the second time, a list")
	m.register.fires[2].pressed.emit(); ok(Save.people().size() == 2, "dismissing asks first")
	m.register.fires[1].pressed.emit(); ok(Save.people().size() == 2, "and asks again for somebody else")
	m.register.fires[1].pressed.emit(); ok(Save.people() == [2] and m.register.rows.size() == 1, "then does it")
	m.register.rows[2].pressed.emit(); ok(m.register == null and Save.active() == 2, "clocked in"); m._shut()
	m._open_profile(); m.profile.register.emit(true)
	m.register.field.text = "Lee"; m.register._sign()
	ok(Save.name_of() == "Lee" and Save.people() == [2] and m.profile == null, "a new name from the personnel file")
	m._welcome()
	ok(m.register == null, "somebody alone goes straight to the menu")
	Save.hire("Max"); m._welcome()
	ok(m.register != null and m.register.rows.size() == 2, "two people: the game asks who is playing")
	m.register.rows[2].pressed.emit(); m._shut()
	print("orientation film")
	wipe(); Save.hire("Ann"); m._orient()
	ok(m.page is Film and m.page.video == null, "without the file, the page"); m.page.skip.pressed.emit(); await process_frame
	ok(m.page is Induction and Save.seen("story"), "then the training, and the story is not offered again"); m._shut()
	if ResourceLoader.exists(Film.MEDIA.en):
		Film.media = Film.MEDIA
		m._open_register(false); m.register.ask(); m.register.field.text = "Lee"; m.register._sign()
		ok(m.page is Film and not m.menu.visible, "whoever has just signed sees the film")
		await create_timer(0.3).timeout
		m.page.skip.pressed.emit()
		await process_frame; ok(m.page is Induction and Save.seen("story"), "skipped: the training comes next, and the film is not offered again"); m._shut()
		m._orient(); ok(not m.page is Film, "only once"); m._shut()
		m._go("handbook"); m.page.film.emit(); ok(m.page is Film, "but the handbook has it"); m._shut()
		Save.hire("Old"); Save.add("runs", 3); m._orient(); ok(m.page == null, "who has already worked here is not interrupted")
		Save.choose(2); Save.dismiss(3); Save.dismiss(1)
	else:
		Save.rename("Lee")
	m._solo(); ok(m.world != null and m.page == null, "a game starts at once, film or not"); m._back(""); await create_timer(0.1).timeout
	print("in play")
	m._solo(); await create_timer(0.3).timeout
	var w: World = m.world
	ok(w.me().called() == "Lee" and m.get_node("Hud").mates[1].name.text == "Lee (you)", "the name is on screen")
	w.cl_spawn(2, 1, [], 1, "[color=red]Mallory with a very long name[/color]"); w.cl_spawn(3, 1, [], 1)
	ok(not "[" in w.players[2].called() and w.players[2].called().length() <= Save.LONGEST and w.players[3].called() == L10n.of("hero", DB.HEROES[1].code), "a colleague's name is cleaned, and without one there is the intern's number")
	w.combo_best = 12; w.kills = 30
	w.cl_phase(World.P.OVER, 1.0, false)
	ok(Save.num("runs") == 1 and Save.num("best_streak") == 12 and Save.favourite(DB.HEROES.map(func(h: Dictionary) -> String: return h.id)) == DB.HEROES[w.me().hero].id and not Save.newcomer(), "a run leaves its record of service")
	m._since = m.clock - 65.0; m._back("x")
	ok(Save.num("seconds") >= 65 and Save.num("seconds") < 80, "and the time on duty")
	wipe(); Save.off = true
	print("RESULT: ", "all ok" if fails == 0 else "%d errors" % fails)
	Sfx.silence()
	await create_timer(0.1).timeout
	quit(fails)
