extends SceneTree
## The registry of the controls: layouts without conflicts, new bindings, swaps, damaged settings, names of the keys, the settings page, what is held when a menu closes.
var fails := 0
const K := Controls.KEYS
const P := Controls.PAD

func ok(c: bool, m: String) -> void:
	print(("  ok   " if c else "  FAIL ") + m)
	if not c: fails += 1

func key(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k; e.keycode = k; e.pressed = down
	Input.parse_input_event(e)

func pad(b: int, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = b; e.pressed = down
	Input.parse_input_event(e)

func frames(n: int) -> void:
	for i in n: await process_frame

func _initialize() -> void:
	Save.use("user://test_controls.cfg")
	Controls.start()
	print("layouts")
	ok(Controls.clashes(K).is_empty() and Controls.clashes(P).is_empty() and Controls.preset() == "action", "the standard layouts have no conflicts")
	Controls.use_preset("classic")
	ok(Controls.clashes(P).is_empty() and Controls.preset() == "classic" and "joy:3" in Controls.bound(P, "kick"), "nor has Classic")
	Controls.use_preset("action")
	ok("joy:1" in Controls.bound(P, "kick") and "axis:5:1" in Controls.bound(P, "fire") and "key:70" in Controls.bound(K, "kick"), "kick is F and B, the right trigger shoots")
	ok(Controls.LIST.all(func(a: Dictionary) -> bool: return InputMap.has_action(a.id)) and not InputMap.has_action("weapon1") and not InputMap.has_action("weapon2") and not InputMap.has_action("next_weapon"), "every action is registered, the old weapon keys are gone")
	ok(not Controls.meet("reload", "rotate") and not Controls.meet("kick", "cancel") and Controls.meet("kick", "use"), "reload and rotate, kick and cancel never count together")
	print("new keys")
	ok(Controls.bind(K, "kick", 0, "key:86") and Controls.glyph("kick", K) == "V" and Controls.preset() == "action", "a free key is taken at once")
	ok(InputMap.event_is_action(Controls.event("key:86"), "kick") and not InputMap.event_is_action(Controls.event("key:70"), "kick"), "and the game listens to it")
	ok(not Controls.bind(K, "kick", 0, "key:69") and Controls.clash(K, "kick", "key:69") == "use" and Controls.glyph("kick", K) == "V", "a taken one is refused, and it says by what")
	ok(Controls.bind(K, "kick", 0, "key:69", true) and "key:69" in Controls.bound(K, "kick") and "key:86" in Controls.bound(K, "use") and Controls.clashes(K).is_empty(), "or the two are swapped")
	ok(not Controls.clear(K, "fire", 0) and Controls.clear(K, "team", 0) and Controls.glyph("team", K) == "", "what the game needs can never be left without a key")
	ok(not Controls.valid(K, "key:4194334") and not Controls.valid(K, "joy:1") and not Controls.valid(P, "key:70") and not Controls.valid(K, "nonsense"), "reserved keys and the wrong device are refused")
	Controls.bind(P, "sprint", 0, "joy:7")
	ok(Controls.preset() == "custom" and "key:69" in Controls.bound(K, "kick"), "an edited layout is called Custom")
	Controls.set_opt("zone", 20)
	print("saving")
	Save.forget(); Controls.start()
	ok("key:69" in Controls.bound(K, "kick") and "joy:7" in Controls.bound(P, "sprint") and Controls.opts.zone == 20 and Controls.bound(K, "team").is_empty(), "everything is found again")
	Controls.reset(K)
	ok("key:70" in Controls.bound(K, "kick") and "joy:7" in Controls.bound(P, "sprint"), "defaults come back for one device only")
	for bad: Variant in [{"v": 99}, {"v": "x", K: 4}, {"v": 1, K: {"fire": [], "kick": ["rubbish", 7], "use": "key:1"}, P: [], "zone": 900, "glyphs": "martian"}, {"v": 1, K: {"kick": ["key:69"]}}]:
		Controls.adopt(bad)
		ok(Controls.clashes(K).is_empty() and Controls.clashes(P).is_empty() and Controls.LIST.all(func(a: Dictionary) -> bool: return not a.has("must") or a.get("only", K) != K or not Controls.bound(K, a.id).is_empty()) and Controls.opts.zone <= 45 and Controls.opts.glyphs == "auto", "damaged settings still give a game that can be played: %s" % str(bad).left(50))
	Controls.adopt({})
	print("names")
	ok(Controls.family_of("DualSense Wireless Controller") == "playstation" and Controls.family_of("Xbox Series X Controller") == "xbox" and Controls.family_of("Mystery pad") == "generic", "the controller is recognised by its name")
	Controls.opts.glyphs = "playstation"; ok(Controls.glyph("kick", P) == "Circle" and Controls.glyph("fire", P) == "R2", "PlayStation names")
	Controls.opts.glyphs = "xbox"; ok(Controls.glyph("kick", P) == "B" and Ui.key("use") == "A", "Xbox names, everywhere if one asks")
	Controls.opts.glyphs = "auto"
	ok(Controls.shape(Vector2(0.3, 0), 0.35, 1.0) == Vector2.ZERO and is_equal_approx(Controls.shape(Vector2(1, 0), 0.35, 2.0).x, 1.0) and Controls.shape(Vector2(0.6, 0), 0.35, 2.0).x > Controls.shape(Vector2(0.6, 0), 0.35, 0.5).x, "dead zone and response of the stick")
	print("page")
	var main: Node = load("res://src/main.tscn").instantiate()
	root.add_child(main); await frames(2)
	for z: Vector2i in [Vector2i(1280, 720), Vector2i(1920, 1080)]:
		root.size = z
		main._go("settings"); await frames(3)
		main.page.tabs[1].pressed.emit(); await frames(3)
		ok(main.page.get_global_rect().encloses(main.page._sheet.get_global_rect()), "the page fits at %s" % z)
		main._shut()
	main._go("settings"); await frames(2)
	main.page.tabs[1].pressed.emit(); await frames(2)
	var b: Bindings = main.page.find_children("*", "Bindings", true, false)[0]
	b.listen("kick", 0); await frames(1); key(KEY_V, true); await frames(2); key(KEY_V, false)
	ok(Controls.glyph("kick", K) == "V" and not b.asking() and b.rows.kick[0].text == "V", "asked for a key, V is taken")
	b.listen("kick", 0); await frames(1); key(KEY_ESCAPE, true); await frames(2); key(KEY_ESCAPE, false); await frames(1)
	ok(not b.asking() and main.page != null and Controls.glyph("kick", K) == "V", "Esc only closes the question")
	b.listen("kick", 0); await frames(1); key(KEY_E, true); await frames(2); key(KEY_E, false)
	ok(b.asking() and b._act.get_child_count() == 2, "a key already taken asks what to do")
	b._act.get_child(0).pressed.emit(); await frames(1)
	ok("key:69" in Controls.bound(K, "kick") and "key:86" in Controls.bound(K, "use"), "and swaps them")
	b._restore(); ok("key:69" in Controls.bound(K, "kick"), "the defaults ask for confirmation"); b._restore()
	ok("key:70" in Controls.bound(K, "kick"), "and then come back")
	main.page.tabs[2].pressed.emit(); await frames(2)
	b = main.page.find_children("*", "Bindings", true, false).filter(func(x: Node) -> bool: return not x.is_queued_for_deletion())[0]
	b.listen("kick", 0); await frames(2); pad(JOY_BUTTON_B, true); await frames(3); pad(JOY_BUTTON_B, false); await frames(3)
	ok(not b.asking() and main.page != null, "on the controller a tap on B cancels")
	b.listen("kick", 0); await frames(2); pad(JOY_BUTTON_RIGHT_STICK, true); await frames(3); pad(JOY_BUTTON_RIGHT_STICK, false)
	ok(b.asking(), "R3 is the ready button: it asks"); b._act.get_child(1).pressed.emit(); await frames(1)
	main._shut()
	print("in the game")
	main._solo(); await create_timer(0.4).timeout
	var w: World = main.world
	var p := w.me()
	key(KEY_F, true); await frames(2)
	ok(p.kicking(), "F kicks"); key(KEY_F, false)
	await create_timer(1.2).timeout
	p.bag[0] = Backpack.item("bomb", 0); w.backpack.bags[1][0] = p.bag[0].duplicate(); p.sel = 0
	pad(JOY_BUTTON_RIGHT_SHOULDER, false)
	key(KEY_G, true); await frames(3); ok(p._aim_trap, "G aims the item")
	pad(JOY_BUTTON_B, true); await frames(3); pad(JOY_BUTTON_B, false); await frames(3)
	ok(not p._aim_trap and not p.kicking() and not main.pause.visible and not p.bag[0].is_empty(), "B calls it off without kicking, G still held does nothing")
	key(KEY_G, false); await frames(3); ok(not p.bag[0].is_empty(), "and letting go throws nothing")
	key(KEY_G, true); await frames(3); ok(p._aim_trap, "pressed again, it aims again"); key(KEY_ESCAPE, true); await frames(2); key(KEY_ESCAPE, false); key(KEY_G, false); await frames(2)
	pad(JOY_BUTTON_B, true); await frames(2); ok(p.kicking(), "with nothing to cancel B kicks"); pad(JOY_BUTTON_B, false)
	await create_timer(1.2).timeout
	key(KEY_ESCAPE, true); await frames(2); key(KEY_ESCAPE, false); await frames(2)
	ok(main.pause.visible and paused, "with nothing to cancel Esc pauses")
	pad(JOY_BUTTON_B, true); await frames(2); pad(JOY_BUTTON_B, false); await create_timer(0.3).timeout
	ok(not main.pause.visible and not p.kicking(), "B closes the menu, and is not a kick")
	key(KEY_W, true); await frames(2); main.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT); await frames(1)
	ok(not Input.is_action_pressed("up"), "a window that loses the keyboard lets everything go"); key(KEY_W, false)
	pad(JOY_BUTTON_A, true); await frames(2); pad(JOY_BUTTON_A, false); await frames(1)
	ok(Ui.pad, "a button switches the hints to the controller"); main._plugged(Controls.device, false); await frames(1)
	ok(main.pause.visible and not Ui.pad, "unplugged in the middle of a game, it pauses")
	paused = false
	for f in ["user://test_controls.cfg", "user://test_controls.cfg.bak", "user://test_controls_staff.cfg", "user://test_controls_staff.cfg.bak"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	Save.use("user://none.cfg"); Save.off = true
	print("RESULT: ", "all ok" if fails == 0 else "%d errors" % fails)
	quit(fails)
