extends SceneTree
## Non-violent mode: no blood, no lost parts, bodies that leave, milder sounds and words, and the same rules. With a window, photos: -- FOLDER
var fails := 0
var w: World
func ok(c: bool, m: String) -> void:
	print(("  ok   " if c else "  FAIL ") + m)
	if not c: fails += 1

func massacre() -> Array:                                 # every weapon on a row of colleagues; returns what the host decided
	seed(3)
	w.horde.gore_rng.seed = 11
	w.horde.list.clear(); w.hview.clear(); w.fx.clear(); w.zones.clear()
	var c := w.me().pos
	var out := []
	var i := 0
	for how in ["shot", "pellet", "bat", "homer", "axe", "blast", "heavy", "auto"]:
		for k in 3:
			var z := w.horde.spawn(0, 0); z.entry = -1; z.hp = 60.0 if k else 900.0
			z.pos = c + Vector2(-2.6 + 0.75 * (i % 8), -1.4 - 0.8 * k)
			w.hview.target(z.id, 0, Horde.S.CHASE, 0.4, z.pos); i += 1
			w.hview._process(0.0)
			w.fx.blood(Vector3(z.pos.x, 1.2, z.pos.y), Vector2(0, -1))
			var dead := w.horde.damage(z, 100.0, Vector2(0, -1), 1.0, 0.0, {"how": how, "off": 0.1, "near": 1.0})
			out.append([dead, z.cut])
	return out

func photo(n: String) -> void:
	var a := OS.get_cmdline_user_args()
	if a.is_empty(): return
	for l in root.find_children("*", "CanvasLayer", true, false): l.visible = false
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(a[0] + "/" + n + ".png")

func _initialize() -> void:
	var m: Node = load("res://src/main.tscn").instantiate()
	root.add_child(m); await process_frame
	Save.off = true
	Fx.gentle = false
	m._solo(); await create_timer(0.3).timeout
	w = m.world; w.set_physics_process(false); w.cam.size = 6.5
	await create_timer(0.3).timeout
	var red := massacre(); await create_timer(0.35).timeout
	ok(w.hview.bits.size() > 0 and w.fx._si > 0, "normally: %d flying pieces, %d stains" % [w.hview.bits.size(), w.fx._si])
	await photo("normal")
	await create_timer(0.8).timeout
	Fx.gentle = true                                          # in the middle of a game
	await process_frame; await process_frame
	ok(w.hview.bits.is_empty(), "switched on: the pieces already around disappear")
	await photo("switched")
	Sfx.count.clear()
	var mild := massacre()
	ok(red == mild, "the host decides exactly the same hits, deaths and cuts")
	ok(red.any(func(r: Array) -> bool: return r[1] != 0), "and there were cuts to hide")
	await create_timer(0.35).timeout
	ok(w.hview.bits.is_empty() and w.fx._si == 0 and w.view.walls._jobs.is_empty() and w.fx.debris.bits.all(func(b: Debris.Bit) -> bool: return not b.flesh), "no pieces, no stains, nothing on the walls")
	ok(w.hview.corpses.size() > 0 and w.hview.corpses.all(func(v: HordeView.V) -> bool: return v.fate == "" and v.jets.is_empty()), "ordinary falls, nothing spurts")
	ok(not Sfx.count.has("die") and not Sfx.count.has("hit_flesh") and not Sfx.count.has("melee_hit") and not Sfx.count.has("burst"), "milder sounds: %s" % [Sfx.count.keys()])
	await photo("gentle")
	await create_timer(1.0).timeout
	await photo("leaving")
	await create_timer(1.2).timeout
	ok(w.hview.corpses.is_empty(), "nobody stays on the floor")
	for p: Sfx in [Sfx.me]:
		for n: String in Sfx.MILD: ok(Sfx.MILD[n] == "" or p.stream(Sfx.MILD[n]) != null, "sound for " + n)
	var bad := []
	var texts: Array = Shift.GOALS.map(func(g: Dictionary) -> String: return Shift.goal_text(g))
	texts.append_array(Perks.LIST.map(func(p: Dictionary) -> String: return Fx.mild(p.desc)))
	texts.append(Fx.mild("Every kill puts free rounds in the magazine")); texts.append(Fx.mild("as long as you kill a zombie every 2 s"))
	for t: String in texts:
		if RegEx.create_from_string("(?i)\\b(kill|kills|crush)\\b").search(t): bad.append(t)
	print("  words: ", Shift.goal_text(Shift.GOALS[0].duplicate()), " | ", texts.filter(func(t: String) -> bool: return "stop" in t.to_lower()))
	ok(bad.is_empty() and Fx.mild("Skills") == "Skills", "milder words %s" % [bad])
	Fx.gentle = false
	ok(Fx.mild("Kill 3") == "Kill 3", "and back")
	print("RESULT: gentle ", "ok" if fails == 0 else "FAILED %d" % fails)
	quit(1 if fails else 0)
