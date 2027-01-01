extends SceneTree
## The languages: a complete catalogue, no text left in the code, the language of each person, every page in every language. Headless.
## Usage: $GODOT --headless --path . -s res://tests/test_locale.gd
const CSV := "res://localization/strings.csv"
const BASE := "user://test_locale"
## Made for whoever develops or runs the game, not for players: they stay in English.
const TOOLS := ["src/review.gd", "src/catalog.gd", "src/bot.gd", "src/locale.gd", "src/sfx.gd", "src/net/hall.gd", "src/net/session.gd", "src/net/server.gd", "src/net/card.gd", "src/referee.gd"]
## Reviewed by hand: a piece of the literal -> why it is not for players, or not to be translated.
const ALLOWED := {"GREEN COLLAR": "the name of the game", "Hit test": "developer mode", "Developer mode": "developer mode", "Restricted access": "developer mode", "Every zombie and": "developer mode",
	"Every character, every": "developer mode", "Back to menu": "developer mode", "swaps weapon": "developer mode", "Character review": "developer mode",
	"GC-": "the shape of a code", "loose packets": "figures for whoever runs the server", "server step": "the same", "put back": "the same", " peers": "the same", "reload of": "log of the server", "shot too soon": "log of the server",
	"first aid": "a seed", "P%": "a code"}
var fails := 0
var keys := {}          # key -> {en, it, fr}

func ok(c: bool, m: String) -> void:
	print(("  ok   " if c else "  FAIL ") + m)
	if not c: fails += 1

func rx(p: String) -> RegEx:
	return RegEx.create_from_string(p)

func find(p: String, t: String) -> Array:
	return rx(p).search_all(t).map(func(m: RegExMatch) -> String: return m.get_string(m.get_group_count()))

func files(d: String) -> Array:
	var out := []
	for f in DirAccess.get_files_at("res://" + d): if f.ends_with(".gd"): out.append(d + "/" + f)
	for s in DirAccess.get_directories_at("res://" + d): out.append_array(files(d + "/" + s))
	return out

## The code without comments, line by line.
func code(f: String) -> Array:
	return Array(FileAccess.get_file_as_string("res://" + f).split("\n")).map(func(l: String) -> String:
		var inside := false
		for i in l.length():
			if l[i] == "\"" and (i == 0 or l[i - 1] != "\\"): inside = not inside
			if l[i] == "#" and not inside: return l.left(i)
		return l)

func wipe() -> void:
	for a in ["", "_staff"]:
		for b in ["", ".bak", ".new"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(BASE + a + ".cfg" + b))
	Save.use(BASE + ".cfg")

func catalogue() -> void:
	print("catalogue")
	var f := FileAccess.open(CSV, FileAccess.READ)
	var head := f.get_csv_line()
	ok(head == PackedStringArray(["keys", "en", "it", "fr"]), "columns %s" % [head])
	var bad := []
	while not f.eof_reached():
		var r := f.get_csv_line()
		if r.size() == 1 and r[0] == "": continue
		if r.size() != 4 or keys.has(r[0]) or "" in Array(r): bad.append(r[0]); continue
		keys[r[0]] = {"en": r[1].c_unescape(), "it": r[2].c_unescape(), "fr": r[3].c_unescape()}
	ok(keys.size() > 1000 and bad.is_empty(), "%d texts, each once and in every language %s" % [keys.size(), bad])
	var stale := []; var holes := []; var typed := []; var spaced := []; var pairs := []
	for l: String in L10n.LOCALES:
		var tr: Translation = load("res://localization/strings.%s.translation" % l)
		for k: String in keys:
			var t: String = keys[k][l]
			if str(tr.get_message(k)) != t: stale.append([l, k])
			if t != t.strip_edges(): typed.append([l, k])
			var a := find("\\{(\\w+)\\}", t); var b := find("\\{(\\w+)\\}", keys[k].en); a.sort(); b.sort()
			if a != b or t.count("{") != a.size() or t.count("}") != a.size(): holes.append([l, k])
			if l == "fr" and rx("[^\\x{a0}\\x{202f}?!:\\s][?!;:%\\x{bb}](?!/)|\\x{ab}[^\\x{a0}]").search(t): spaced.append(k)
			if k.ends_with(".one") and not keys.has(k.trim_suffix(".one") + ".other") or k.ends_with(".other") and k != "bindings.other" and not keys.has(k.trim_suffix(".other") + ".one"): pairs.append(k)
	ok(stale.is_empty(), "what the game reads is what is written: import again if not %s" % [stale.slice(0, 5)])
	ok(holes.is_empty(), "the same {names} in every language %s" % [holes.slice(0, 5)])
	ok(typed.is_empty(), "no stray spaces %s" % [typed.slice(0, 8)])
	ok(spaced.is_empty(), "French spaces before ? ! ; : %% and inside quotation marks %s" % [spaced.slice(0, 8)])
	ok(pairs.is_empty(), "singular and plural go together %s" % [pairs])
	var harsh := {"en": "(?i)\\b(kill|crush)", "it": "(?i)\\b(ucci[ds]|schiacci|ammazz)", "fr": "(?i)\\b(tu(er|ez|\\x{e9}|ent|es?)\\b|\\x{e9}cras)"}
	var hard := []
	for k: String in keys:
		for l: String in harsh:
			if rx(harsh[l]).search(keys[k][l]) and not (keys.has(k + ".mild") and not k.ends_with(".mild")): hard.append([l, k])
	ok(hard.is_empty(), "the non-violent mode has its own words %s" % [hard.slice(0, 8)])

func in_code() -> void:
	print("code")
	var families := {}
	for k: String in keys: families[k.get_slice(".", 0)] = true
	var missing := []; var loose := []; var used := {}; var shapes: Array[RegEx] = []
	for f: String in files("src"):
		for l: String in code(f):
			for m in rx("\"((?:[^\"\\\\]|\\\\.)*)\"").search_all(l):
				var t := m.get_string(1)
				if rx("^[a-z]+\\.[A-Za-z0-9_.%]*$").search(t) and families.has(t.get_slice(".", 0)) and not t.get_extension() in ["ogv", "cfg"]:
					if "%" in t: shapes.append(rx("^" + t.replace(".", "\\.").replace("%s", "\\w+").replace("%d", "\\d+") + "(\\..+)?$"))
					elif t.ends_with(".") or t.ends_with("_"): shapes.append(rx("^" + t.replace(".", "\\.")))
					elif keys.has(t) or keys.has(t + ".one"): used[t] = true
					elif not f in TOOLS: missing.append([f.get_file(), t])
				elif not f in TOOLS and not rx("print|push_|assert|OS\\.|_log").search(l) and not ALLOWED.keys().any(func(a: String) -> bool: return a in t):
					var worded := rx("[A-Za-z]{2,} [a-zA-Z]{2,}").search(t) != null and not l.contains("\"name\": \"" + t) or rx("^[A-Z][a-z]{2,}").search(t) != null and rx("(Ui\\.(label|words|button|panel|page)|\\.text = |say)\\(?.*\"" + "").search(l) != null and l.contains("\"" + t + "\"") and not l.contains("theme") and not t in ["Primary", "Danger", "Row", "RowOn"]
					if worded: loose.append("%s: %s" % [f.get_file(), t.left(50)])
			for t in find("L10n\\.of\\(\"(\\w+)\"", l): shapes.append(rx("^%s\\." % t))
	for t: String in find("\"say\": \"(\\w+)\"", "\n".join(code("src/training.gd"))) + find("tell\\(\"(\\w+)\"", "\n".join(code("src/training.gd"))):
		if not keys.has("training." + t): missing.append(["training", t])
	ok(missing.is_empty(), "every key in the code has its text %s" % [missing.slice(0, 10)])
	ok(loose.is_empty(), "no text for players outside the catalogue %s" % ["\n         ".join([""] + loose)])
	var idle := keys.keys().filter(func(k: String) -> bool:
		var b := k.trim_suffix(".mild").trim_suffix(".one").trim_suffix(".other")
		return not used.has(k) and not used.has(b) and not k.get_slice(".", 0) in ["bomb", "med", "trap"] and not shapes.any(func(r: RegEx) -> bool: return r.search(b) != null))
	ok(idle.is_empty(), "no text that nobody reads %s" % [idle])

func tables() -> void:
	print("tables")
	var need := []
	for h in DB.HEROES: for k in ["name", "desc", "perk", "bio"]: need.append("hero.%s.%s" % [h.code, k])
	for w in DB.WEAPONS: need.append("weapon.%s.name" % w.id); if Arsenal.is_main(DB.weapon(w.id)): need.append("weapon.%s.note" % w.id)
	for w in DB.WEAPONS.filter(func(d: Dictionary) -> bool: return not Arsenal.is_main(DB.weapon(d.id))) + DB.TRAPS + DB.BOMBS: need.append("about." + w.id)
	for b in DB.BOMBS: need.append_array(["bomb.%s.name" % b.id, "bomb.%s.tip" % b.id])
	for b in DB.MEDS: need.append_array(["med.%s.name" % b.id, "med.%s.tip" % b.id])
	for b in DB.TRAPS: need.append("trap.%s.name" % b.id)
	for z in DB.ZOMBIES.filter(func(d: Dictionary) -> bool: return d.id != "crawler"): need.append_array(["zombie.%s.name" % z.id, "zombie.%s.line" % z.id]); if not keys.has("zombie.%s.tip" % z.id): need.append("zombie.%s.about" % z.id)
	for c in Perks.LIST: for k in ["name", "desc", "note"]: need.append("card.%s.%s" % [c.id, k])
	for i in Perks.CATS.size(): need.append_array(["cat.%d.name" % i, "cat.%d.desc" % i])
	for m in Shift.MEMOS: if m.id != "": for k in ["name", "line", "text"]: need.append("memo.%s.%s" % [m.id, k])
	for g in Shift.GOALS: need.append("goal." + g.id)
	for n in Shift.STREAK: need.append("streak.%d" % n)
	for i in Balance.RANKS.size(): need.append("rank.%d" % i)
	for b in Balance.BENEFITS: for i in 3: need.append("benefit.%s.%d" % [b.id, i + 1])
	for s in Balance.STAGES: need.append("stage." + s.id)
	for a in Controls.LIST: need.append("bind." + a.id)
	for p in Pings.KINDS: need.append("ping." + p.id)
	for i in Arsenal.mains(): for g in Gadgets.of(i): need.append_array(["gadget.%s.name" % g.id, "gadget.%s.what" % g.id]); for l: int in g.lv: need.append("gadget.%s.%d" % [g.id, l + 1])
	for i in Training.MODULES: need.append_array(["training.%d.name" % (i + 1), "training.%d.line" % (i + 1)])
	for i in Film.CUES.size(): need.append("film.cue%d" % (i + 1))
	for i in Handbook.KEYS.size(): need.append("handbook.key%d" % (i + 1))
	for i in Handbook.RULES: need.append("handbook.rule%d" % (i + 1))
	for e: int in Wire.SAID: need.append(Wire.SAID[e])
	var lost := need.filter(func(k: String) -> bool: return not keys.has(k))
	ok(lost.is_empty(), "%d entries of the tables have their words %s" % [need.size(), lost])

func service() -> void:
	print("service")
	ok(L10n.normalize("it_IT") == "it" and L10n.normalize("FR-ca") == "fr" and L10n.normalize("de") == "en" and L10n.normalize(null) == "en" and L10n.normalize([]) == "en", "codes of any shape, English for the rest")
	var said := []
	for l in L10n.LOCALES:
		L10n.apply(l); said.append([L10n.num(1234567.5, 1), L10n.percent(0.15), L10n.plural("unit.points", 0), L10n.plural("unit.points", 1), L10n.plural("unit.points", 2)])
	ok(said[0][0] == "1,234,567.5" and said[1][0] == "1.234.567,5" and said[2][0] == "1\u202f234\u202f567,5" and said[2][1] == "15\u00a0%", "numbers and percentages %s" % [said])
	ok(said[0][2] == "0 points" and said[1][2].begins_with("0 punti") and said[2][2] == said[2][3].replace("1", "0") and said[2][4] != said[2][3].replace("1", "2"), "zero, one and many, each language its own way")
	L10n.faults.clear(); push_warning("the next two warnings are wanted")
	ok(L10n.text("nobody.here") == "nobody.here" and L10n.text("nobody.here") != "" and L10n.faults.size() == 1, "a missing text shows its key, and is logged once")
	ok(L10n.text("hud.you", {"name": "{name} [b]%s"}).begins_with("{name} [b]%s"), "a name with brackets stays a name"); L10n.faults.clear()
	var more := Translation.new(); more.locale = "en"; more.add_message("test.only", "Only here"); TranslationServer.add_translation(more); L10n.apply("it")
	ok(L10n.text("test.only") == "Only here", "a hole in one language falls back to English"); TranslationServer.remove_translation(more)
	L10n.apply("en")

func staff() -> void:
	print("people")
	wipe()
	Save.hire("Ada"); Save.hire("Bea", "it"); Save.hire("Cleo", "xx"); Save.forget()
	ok([Save.language(1), Save.language(2), Save.language(3)] == ["en", "it", "en"] and Save.has_language(3), "each with their own, nonsense is English")
	Save.choose(1); Save.set_language("fr"); Save.forget()
	ok(Save.language() == "fr" and Save.language(2) == "it", "changing one does not touch the others")
	Save.rename("Ada B."); ok(Save.language() == "fr", "a new name keeps the language")
	Save.dismiss(2); Save.hire("Dan"); ok(Save.language(2) == "en", "a place used again starts clean")
	wipe(); Save.hire("One", "it"); Save.hire("Two", "fr"); Save.choose(1)
	var mine: Dictionary = Engine.get_meta("save")
	Save.use(BASE + ".cfg"); Save.choose(2); Save.set_language("en"); Engine.set_meta("save", mine); Save.add_points(5); Save.forget()
	ok(Save.language(1) == "it" and Save.language(2) == "en", "two windows do not overwrite each other")
	Save.staff().set_value("1.who", "language", 42); ok(Save.language(1) == "en" and not Save.has_language(1), "a damaged value is English")

func texts(n: Node) -> Array:
	var out := []
	for c in n.find_children("*", "", true, false):
		if (c is Label or c is Button) and c.text != "": out.append(c.text)
	return out

func frames(n := 2) -> void:
	for i in n: await process_frame

func flow() -> void:
	print("contract")
	wipe(); Film.media = {}
	var m: Node = load("res://src/main.tscn").instantiate(); root.add_child(m); await frames()
	wipe(); L10n.apply("en"); m._home(); m._open_register(false); await frames()
	var r: Register = m.register
	ok(r.tongues.keys() == ["en", "it", "fr"] and r.tongues.values().map(func(b: Button) -> String: return b.text) == ["English", "Italiano", "Fran\u00e7ais"] and r.tongues.en.button_pressed, "three languages, each by its own name")
	r.field.text = "Mika"; r.field.caret_column = 2; r.tongues.it.pressed.emit(); await frames()
	ok(L10n.current() == "it" and r.field.text == "Mika" and r.field.caret_column == 2 and r.tongues.it.has_focus() and r.tongues.it.button_pressed and r.sign_button.text == keys["register.sign"].it, "the whole contract changes, the name and the caret stay")
	ok(Save.people().is_empty(), "and nothing is signed")
	r._sign(); await frames(3)
	ok(Save.name_of() == "Mika" and Save.language() == "it" and m.page is Film and keys["film.title"].it in texts(m.page), "signed: the story is in Italian at once")
	m.page.skip.pressed.emit(); await frames(3); ok(m.page is Induction and keys["induction.title"].it in texts(m.page), "then the training"); m._shut(); await frames()
	ok(m.portal.buttons.team.text == keys["portal.start"].it, "and the portal")
	m._open_register(false); r = m.register; r.ask(); r.tongues.fr.pressed.emit(); r.leave(); await frames()
	ok(L10n.current() == "it" and Save.people().size() == 1 and r.field == null, "a hire called off gives the language back")
	r.ask(); r.tongues.fr.pressed.emit(); r._sign(); await frames(3); m._shut(); await frames(3); m._shut()
	ok(Save.language() == "fr" and Save.name_of().begins_with(keys["register.number"].fr.get_slice("{", 0)) and Save.people().size() == 2, "nobody's name, in French: %s" % Save.name_of())
	m._open_register(false); ok(" ".join(texts(m.register)).contains("Italiano"), "the list says who speaks what")
	m.register.rows[1].pressed.emit(); await frames(3); m._shut(); await frames()
	ok(L10n.current() == "it" and m.portal.spoken == "it", "clocking in brings the language of that person")
	print("personnel file")
	var first := {}
	for l: String in ["en", "it", "fr", "en"]:
		m._open_profile(); await frames(); m.profile.tongues[l].pressed.emit(); await frames()
		ok(Save.language() == l and m.profile.tongues[l].has_focus() and keys["profile.service"][l] in texts(m.profile), "%s, saved and on screen" % L10n.NATIVE[l])
		m._close_profile(); await frames()
		var now := texts(m.portal) + texts(m.pause)
		ok(first.get(l, now) == now, "nothing left behind"); first[l] = now
	ok(first.en != first.it and first.it != first.fr, "three different portals")
	print("people of before")
	wipe(); Save.hire("Old"); Save.staff().erase_section_key("1.who", "language"); Save.add("runs", 4); Save.write(); Save.forget(); L10n.apply(m._language()); m._home(); m._welcome(); await frames()
	ok(L10n.current() == "en" and m.portal.offer.get_parent().visible and m.page == null, "English as before, and one question")
	m._welcome(); m.portal.speak.emit("fr"); await frames()
	ok(Save.language() == "fr" and not m.portal.offer.get_parent().visible and m.portal.spoken == "fr" and Save.num("runs") == 4, "answered: career untouched"); m._welcome(); await frames(); ok(not m.portal.offer.get_parent().visible, "never asked again")
	wipe(); Save._put("career", "points", 1300); Save.write(); Save.forget(); m._open_register(false); await frames()
	if m.register.field: m.register.tongues.it.pressed.emit(); m.register.field.text = "Vera"; m.register._sign(); await frames()
	ok(Save.name_of() == "Vera" and Save.language() == "it" and Save.points() == 1300 and Save.people().size() == 1, "who only lacked a name chooses both, and keeps the career"); m._shut(); await frames(); m._shut()
	print("every page")
	Save.off = true; L10n.faults.clear()
	for l: String in ["en", "it", "fr", "pseudo"]:
		L10n.pseudo = l == "pseudo"; L10n.apply(l); m._home()
		var seen := 0; var raw := []
		for g: String in ["settings", "handbook", "team", "directory", "training"]:
			m._go(g); await frames()
			for b: Button in (m.page.tabs if "tabs" in m.page else []): b.pressed.emit(); b.grab_focus(); await frames(1); seen += look(m.page, raw)
			seen += look(m.page, raw); m._shut(); await frames(1)
		for making: bool in [true, false]: m._go("team"); m.page.online.emit(making); await frames(); seen += look(m.page, raw); m._shut(); await frames(1)
		m._film(); await frames(); seen += look(m.page, raw); m._shut(); await frames(1)
		m._pick(); await frames(); seen += look(m.picker, raw); m._unpick(); m._open_locker(); await frames(); seen += look(m.locker, raw); m.locker._finds(); await frames(); seen += look(m.locker, raw); m.locker.closed.emit(); await frames()
		m._solo(); await frames(4); var w: World = m.world; var h: Node = m.get_node("Hud"); seen += look(h, raw)
		w.god = true; w.new_room(5); await frames(3)
		for s in Balance.STAGES: w.rpc("cl_phase", World.P.SIEGE, Balance.starts_at(Balance.STAGES.find(s)) + 2.0, false); await frames(); seen += look(h, raw)
		h.show_help(true); h.status.visible = true; await frames(); seen += look(h, raw); h.show_help(false)
		w.rpc("cl_phase", World.P.CLEAR, 100.0, true); w.offers = {1: {"cards": [0, 5, 23], "taken": -1}}; w.cl_offer(Perks.masked([0, 5, 23] as Array[int], 3)); await frames(); seen += look(h, raw)
		w.gadgets.open[1] = false; w.gadgets.vouchers[1] = 2; w.gadgets.cl_shop(true, 30.0); await frames(); seen += look(h, raw); w.gadgets.cl_shop(false, 0.0)
		w.rpc("cl_phase", World.P.OVER, 133.0, false); await frames(3); seen += look(h, raw); m._back(""); await frames(3)
		ok(seen > 400 and raw.is_empty() and L10n.faults.is_empty(), "%s: %d texts, none missing %s %s" % [l, seen, raw.slice(0, 14), L10n.faults])
	L10n.pseudo = false; L10n.apply("en"); m.queue_free(); await frames()

## Counts what is on screen; keeps what is not a text, and what falls off the screen.
func look(n: Node, raw: Array) -> int:
	var all := texts(n)
	var screen := Rect2(Vector2.ZERO, n.get_viewport().get_visible_rect().size).grow(2.0)
	for c in n.find_children("*", "", true, false):
		if not (c is Label or c is Button) or c.text == "" or not c.is_visible_in_tree() or c.modulate.a == 0.0: continue
		var up: Node = c.get_parent()
		while up is Control and not up is ScrollContainer: up = up.get_parent()
		if not up is ScrollContainer and not screen.encloses(c.get_global_rect()): raw.append("off screen: %s %s" % [c.text.left(40), c.get_global_rect()])
	for t: String in all: if keys.has(t) or rx("\\{\\w+\\}|%[sd]").search(t): raw.append(t)
	return all.size()

func _initialize() -> void:
	root.size = Vector2i(1280, 720)
	catalogue(); in_code(); tables(); service(); staff(); await flow()
	wipe(); Save.use("user://none.cfg"); Save.off = true
	print("RESULT: locale ", "ok" if fails == 0 else "FAILED %d" % fails)
	quit(1 if fails else 0)
