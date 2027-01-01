extends SceneTree
## Menu and pause: alone the game stops, resumes, goes back to the menu and starts again. With an argument it saves two photos.
var fails := 0
func ok(c: bool, m: String) -> void:
	print(("  ok   " if c else "  FAIL ") + m)
	if not c: fails += 1

func esc() -> void:
	for d in [true, false]:
		var e := InputEventKey.new(); e.physical_keycode = KEY_ESCAPE; e.keycode = KEY_ESCAPE; e.pressed = d
		Input.parse_input_event(e)
	await create_timer(0.15).timeout

func press(k: Key) -> void:
	for d in [true, false]:
		var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = d
		Input.parse_input_event(e)
	await create_timer(0.15).timeout

func shot(n: String) -> void:
	if OS.get_cmdline_user_args().is_empty(): return
	await create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0] + n + ".png")

func joy(b: int) -> void:
	for down in [true, false]:
		var j := InputEventJoypadButton.new(); j.button_index = b; j.pressed = down
		Input.parse_input_event(j); await process_frame; await process_frame

func _initialize() -> void:
	var m: Node = load("res://src/main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	Save.off = true
	await shot("menu")
	for where in ["team", "handbook", "settings", "directory"]:
		m._go(where); await process_frame; await process_frame
		ok(m.page != null and not m.menu.visible and root.gui_get_focus_owner() != null, "%s opens, with something selected" % where)
		await shot(where)
		await esc()
		ok(m.page == null and m.menu.visible and root.gui_get_focus_owner() == m.portal.buttons[where], "Esc closes it and goes back to its button")
	m._go("directory"); var d: Directory = m.page
	ok(Directory.known(Directory.of("clerk")) and not Directory.known(Directory.of("ceo")) and d.rows.ceo.text == "Classified", "the directory opens floor by floor")
	d.rows.junior.grab_focus(); d._acts[2].pressed.emit(); await create_timer(0.2).timeout
	ok(d.stage.body == "z04_junior" and d.stage.clip == "act" and d.stage.t > 0.0, "a colleague shows what only they do")
	d.rows.ceo.grab_focus(); ok(not d._hold.visible and d._seal.visible, "a closed record shows nobody"); m._shut()
	m.portal.buttons.settings.grab_focus(); await joy(JOY_BUTTON_A)
	ok(m.page is Settings, "A on the gamepad opens a page"); await joy(JOY_BUTTON_B)
	ok(m.page == null and m.menu.visible, "and B goes back")
	m._go("settings"); m.page.calm.pressed.emit()
	ok(Fx.calm and m.page.calm.text == "On", "flashes can be reduced"); m.page.calm.pressed.emit(); ok(not Fx.calm, "and brought back"); m._shut()
	m._go("settings"); m.page.gentle.pressed.emit()
	ok(Fx.gentle and m.page.gentle.text == "On", "the non-violent mode can be chosen"); m.page.gentle.pressed.emit(); ok(not Fx.gentle, "and left"); m._shut()
	m._go("team"); m._join("127.0.0.1")
	ok(m.page.busy and m.page.alone.disabled, "while it connects there is only Cancel")
	m.page.enter.pressed.emit(); ok(not m.page.busy and m.page != null and m.multiplayer.multiplayer_peer is OfflineMultiplayerPeer, "cancelled: ready to try again")
	m._refused("Nobody"); ok(m.page.note.text == "Nobody", "a failure is explained where one tries again")
	m._solo()
	var first: World = m.world
	m._solo()
	ok(m.world == first and m.find_children("*", "World", true, false).size() <= 1, "two clicks on Play: one game only")
	await create_timer(0.4).timeout
	await esc()
	var t: float = m.world.phase_t
	await create_timer(0.3).timeout
	ok(paused and m.pause.visible and m.world.phase_t == t, "Esc stops the game when alone")
	await shot("pause")
	m._go("settings"); await process_frame; await esc()
	ok(m.page == null and m.pause.visible and paused, "settings from the pause go back to the pause")
	Input.action_press("fire"); Input.action_press("up")
	var c: Dictionary = m.world.me()._human()
	ok(c.move == Vector2.ZERO and not c.fire, "with the menu open the character ignores the commands, online too")
	m.world.hands_off(false); m.world._hush = 0.0
	ok(not m.world.me()._human().fire and m.world.me()._human().move != Vector2.ZERO, "when it closes it walks again, but what was held does not shoot")
	Input.action_release("fire"); await process_frame; await process_frame; m.world.me()._human(); Input.action_press("fire")
	ok(m.world.me()._human().fire, "until it is pressed again")
	Input.action_release("fire"); Input.action_release("up"); m.world.hands_off(true)
	await esc()
	await create_timer(0.3).timeout
	ok(not paused and m.world.phase_t > t, "Esc resumes")
	var hd: Hud = m.get_node("Hud")
	await press(KEY_H)
	var th: float = m.world.phase_t
	await create_timer(0.3).timeout
	ok(hd.help.visible and paused and m.world.phase_t == th and not m.pause.visible and m.world.hushed(), "H opens the controls and stops the game")
	await shot("help")
	await press(KEY_H); await create_timer(0.3).timeout
	ok(not hd.help.visible and not paused and m.world.phase_t > th and not m.world.hushed(), "H again resumes")
	await press(KEY_H); await esc(); await create_timer(0.1).timeout
	ok(not hd.help.visible and not paused and not m.pause.visible, "Esc too closes the controls, without opening the menu")
	await joy(JOY_BUTTON_BACK); ok(hd.status.visible and not hd.help.visible and not paused, "a tap on View shows the team status, and the game goes on")
	await joy(JOY_BUTTON_BACK); ok(not hd.status.visible, "and another closes it")
	await press(KEY_F1); ok(hd.help.visible and paused, "F1 opens the controls too")
	await joy(JOY_BUTTON_B); await create_timer(0.1).timeout
	ok(not hd.help.visible and not paused, "and B closes them")
	await esc(); await press(KEY_H)
	ok(m.pause.visible and not hd.help.visible and paused, "with the menu open H does nothing"); await esc()
	await press(KEY_H); m.world.cl_phase(World.P.CLEAR, 100.0, true); await create_timer(0.2).timeout
	ok(not hd.help.visible and not paused, "when the floor ends the controls close and the game goes on")
	m.world.new_room(1); await create_timer(0.3).timeout
	await press(KEY_H); m._back("x")
	ok(not paused, "leaving with the controls open does not leave the game stopped"); await create_timer(0.2).timeout
	m.port = 28417; m._host(); await create_timer(0.4).timeout
	await press(KEY_H); var on: float = m.world.phase_t; await create_timer(0.3).timeout
	ok(m.get_node("Hud").help.visible and not paused and m.world.phase_t > on and m.world.hushed(), "online the controls open, and the game goes on")
	m._back("x"); await create_timer(0.2).timeout
	m._solo(); await create_timer(0.3).timeout
	await esc()
	m._back("x")
	ok(not paused and m.menu.visible and m.world == null, "goes back to the menu")
	await create_timer(0.2).timeout
	m._solo()
	await create_timer(0.4).timeout
	ok(m.world.phase_t > 0.1 and m.world.me() != null, "new game after the menu")
	var z: int = Save.num("zombies"); var r: int = Save.num("runs")
	m.world.kills = 7
	m.world.cl_phase(World.P.OVER, 1.0, false); m.world.cl_phase(World.P.OVER, 1.1, false)
	ok(Save.num("zombies") == z + 7 and Save.num("runs") == r + 1, "records count only once")
	var hud: Hud = m.get_node("Hud")
	await create_timer(1.0).timeout
	ok(hud.verdict != null and root.gui_get_focus_owner() == hud.verdict.first, "alone, the last page waits for a choice")
	m.world._exit_t = 99.0; await create_timer(0.2).timeout
	ok(m.world.phase == World.P.OVER, "however long it takes")
	hud.verdict.again.emit(); await create_timer(0.2).timeout
	ok(m.world.phase == World.P.PREP and m.world.level == 1 and hud.verdict == null, "a new run when asked")
	m.world.cl_phase(World.P.OVER, 1.0, false); await process_frame; await process_frame
	hud.verdict.leave.emit(); await process_frame
	ok(m.world == null and m.menu.visible, "or back to the portal")
	print("RESULT: ", "all ok" if fails == 0 else "%d errors" % fails)
	quit(fails)
