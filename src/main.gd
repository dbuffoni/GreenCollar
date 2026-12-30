extends Node
## Start-up, menu and network. Options after "--": solo | host | join=IP | review[=Z04.A32[@SECONDS]] | trial[=WEAPON] | hero=P02 | bot | leave=S | bench=N | shot=FILE@SECONDS (repeatable) | quit=S | speed=N
var port := 27800
var menu: Control
var status: Label
var ip: LineEdit
var world: World
var bot := false
var bench := 0
var trial := ""                 # hit test: "-" or the weapon to start with
var leave := 60.0
var zoom := 0.0
var first := 1               # starting floor, for the tests
var shots: Array = []
var quit_at := -1.0
var clock := 0.0
var pause: Control
var dev: Control
var review: Review
var picker: Picker
var locker: Locker
var arm := ""                  # main weapon from the command line, for tests; empty = the one chosen in the menu
var _arm: Button
var profile: Profile
var register: Register
var _name: Button
var _since := 0.0              # when this game started, for the time on duty
var tale: Control
var _next := Callable()        # what the story was delaying
var _file: Button
var _play: Button
const STORY := """The parent company, Overmore Inc., ships a modified coffee to one of its branches. It is meant to make employees want to stay in the office and work 24 hours a day. The project is called Project Evergreen, and it works too well: the employees work themselves to death, and then carry on as zombies.

Head office knows what happened. At night it sends in up to four HR interns, hired and shipped out without even time to change clothes. It is a suicide mission: climb the building and clean it up before the union finds out. If they are discovered, the company will deny ever sending them."""
var hero := ""                 # character from the command line; empty = the one chosen in the menu
var _who: Button
var record: Label
var nohud := false
var _samples := PackedFloat32Array()


func _ready() -> void:
	Save.off = DisplayServer.get_name() == "headless" or not OS.get_cmdline_user_args().is_empty()      # tests and bots do not touch the records
	_inputs()
	if Save.option("fullscreen", false):
		get_window().mode = Window.MODE_FULLSCREEN
	get_viewport().size_changed.connect(_scale3d)
	_scale3d()
	add_child(Sfx.new())
	process_mode = Node.PROCESS_MODE_ALWAYS
	_menu()
	multiplayer.connected_to_server.connect(_start)
	multiplayer.connection_failed.connect(func() -> void: _back("Connection failed"))
	multiplayer.server_disconnected.connect(func() -> void: _back("The host closed the game"))
	var mode := ""
	for a in OS.get_cmdline_user_args():
		if a in ["solo", "host"] or a.begins_with("join=") or a.begins_with("review") or a.begins_with("trial"): mode = a
		elif a == "bot": bot = true
		elif a == "nohud": nohud = true
		elif a.begins_with("hero="): hero = a.substr(5)
		elif a.begins_with("weapon="): arm = a.substr(7)
		elif a.begins_with("port="): port = int(a.substr(5))
		elif a.begins_with("tune="): Balance.tune(a.substr(5))
		elif a.begins_with("floor="): first = int(a.substr(6))
		elif a.begins_with("bench="): bench = int(a.substr(6))
		elif a.begins_with("leave="): leave = float(a.substr(6))
		elif a.begins_with("shot="): shots.append([a.substr(5).get_slice("@", 0), float(a.get_slice("@", 1))])
		elif a.begins_with("quit="): quit_at = float(a.substr(5))
		elif a.begins_with("zoom="): zoom = float(a.substr(5))
		elif a.begins_with("speed="):                       # faster, with the same small physics steps
			Engine.time_scale = float(a.substr(6))
			Engine.physics_ticks_per_second = int(30 * Engine.time_scale)
			Engine.max_physics_steps_per_frame = 32
	match mode:
		"solo": _solo()
		"host": _host()
		"": pass
		_ when mode.begins_with("trial"): _trial(mode.substr(6))
		_ when mode.begins_with("review"): _review(mode.substr(7))
		_: _join(mode.substr(5))


## 3D never exceeds ~1200 lines: on 4K screens and above the interface stays sharp and the GPU can breathe.
func _scale3d() -> void:
	var h := float(get_window().size.y)
	get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
	get_viewport().scaling_3d_scale = minf(1.0, float(Save.option("lines", 1200)) / maxf(h, 1.0))


func _key(n: String, evs: Array) -> void:
	InputMap.add_action(n, 0.25)
	for e in evs:
		var ev: InputEvent
		if e is Array:
			ev = InputEventJoypadMotion.new()
			ev.axis = e[0]
			ev.axis_value = e[1]
		elif e is String:
			ev = InputEventJoypadButton.new()
			ev.button_index = int(e)
		elif e < 20:
			ev = InputEventMouseButton.new()
			ev.button_index = e
		else:
			ev = InputEventKey.new()
			ev.physical_keycode = e
		InputMap.action_add_event(n, ev)


func _inputs() -> void:
	_key("up", [KEY_W, KEY_UP, [JOY_AXIS_LEFT_Y, -1.0]]); _key("down", [KEY_S, KEY_DOWN, [JOY_AXIS_LEFT_Y, 1.0]])
	_key("left", [KEY_A, KEY_LEFT, [JOY_AXIS_LEFT_X, -1.0]]); _key("right", [KEY_D, KEY_RIGHT, [JOY_AXIS_LEFT_X, 1.0]])
	_key("aim_up", [[JOY_AXIS_RIGHT_Y, -1.0]]); _key("aim_down", [[JOY_AXIS_RIGHT_Y, 1.0]])
	_key("aim_left", [[JOY_AXIS_RIGHT_X, -1.0]]); _key("aim_right", [[JOY_AXIS_RIGHT_X, 1.0]])
	_key("fire", [MOUSE_BUTTON_LEFT, [JOY_AXIS_TRIGGER_RIGHT, 1.0]])
	_key("sprint", [KEY_SHIFT, str(JOY_BUTTON_LEFT_STICK)])
	_key("use", [KEY_E, str(JOY_BUTTON_A)])
	_key("rotate", [KEY_R, str(JOY_BUTTON_X)]); _key("reload", [KEY_R, str(JOY_BUTTON_X)])
	_key("topple", [KEY_F, str(JOY_BUTTON_Y)])
	_key("trap", [KEY_G, MOUSE_BUTTON_RIGHT, [JOY_AXIS_TRIGGER_LEFT, 1.0]])
	_key("next_trap", [KEY_T, str(JOY_BUTTON_DPAD_DOWN)])
	_key("next_weapon", [KEY_TAB, str(JOY_BUTTON_B)])
	_key("ability", [KEY_SPACE, str(JOY_BUTTON_DPAD_UP)])
	_key("pause", [KEY_ESCAPE, str(JOY_BUTTON_START)])
	_key("ready", [KEY_ENTER, KEY_KP_ENTER, str(JOY_BUTTON_DPAD_LEFT)])
	_key("help", [KEY_H, str(JOY_BUTTON_BACK)])
	for i in 2:
		_key("weapon%d" % (i + 1), [KEY_1 + i])
	_key("cam_left", [KEY_Q, str(JOY_BUTTON_LEFT_SHOULDER)]); _key("cam_right", [KEY_C, str(JOY_BUTTON_RIGHT_SHOULDER)])
	_key("zoom_in", [MOUSE_BUTTON_WHEEL_UP]); _key("zoom_out", [MOUSE_BUTTON_WHEEL_DOWN])


func _overlay(color: Color, title: String) -> Array:
	var cl := CanvasLayer.new()
	cl.layer = 5
	add_child(cl)
	var root := ColorRect.new()
	root.color = color
	cl.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var c := CenterContainer.new()
	root.add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 460
	v.add_theme_constant_override("separation", 12)
	c.add_child(v)
	var t := Label.new()
	t.text = title
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 54)
	t.add_theme_color_override("font_color", Color(1.0, 0.36, 0.28))
	t.add_theme_color_override("font_outline_color", Color.BLACK)
	t.add_theme_constant_override("outline_size", 14)
	v.add_child(t)
	return [root, v]


func _button(v: Control, text: String, f: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size.y = 48
	b.add_theme_font_size_override("font_size", 20)
	for st: String in ["normal", "hover", "pressed", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.09, 0.11, 0.15, 0.92) if st == "normal" else Color(0.32, 0.12, 0.1, 0.95)
		sb.set_corner_radius_all(6)
		sb.set_border_width_all(1)
		sb.border_color = Color(1, 1, 1, 0.14) if st == "normal" else Color(1.0, 0.45, 0.35)
		sb.draw_center = st != "focus"
		b.add_theme_stylebox_override(st, sb)
	b.pressed.connect(func() -> void: Sfx.ui("click"))
	b.pressed.connect(f)
	v.add_child(b)
	return b


func _text(v: Control, size: int) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	v.add_child(l)
	return l


## A row of buttons side by side.
func _row(v: Control) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	v.add_child(h)
	h.child_entered_tree.connect(func(n: Node) -> void: (n as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL)
	return h


func _options(v: Control) -> void:
	var line := _row(v)
	var full := _button(line, "", func() -> void: pass)
	var res := _button(line, "", func() -> void: pass)
	var vol := _button(line, "", func() -> void: pass)
	for b: Button in [full, res, vol]:
		b.add_theme_font_size_override("font_size", 17)
	var show := func() -> void:
		vol.text = "Volume: %d%%" % Save.option("volume", 100)
		full.text = "Full screen: %s" % ("yes" if Save.option("fullscreen", false) else "no")
		res.text = "3D detail: %s" % {800: "low", 1200: "normal", 2160: "high"}[Save.option("lines", 1200)]
	full.pressed.connect(func() -> void:
		Save.set_option("fullscreen", not Save.option("fullscreen", false))
		get_window().mode = Window.MODE_FULLSCREEN if Save.option("fullscreen", false) else Window.MODE_WINDOWED
		show.call())
	res.pressed.connect(func() -> void:
		Save.set_option("lines", {800: 1200, 1200: 2160, 2160: 800}[Save.option("lines", 1200)])
		_scale3d()
		show.call())
	vol.pressed.connect(func() -> void:
		Save.set_option("volume", Sfx.LEVELS[(Sfx.LEVELS.find(int(Save.option("volume", 100))) + 1) % Sfx.LEVELS.size()])
		Sfx.volume(Save.option("volume", 100))
		show.call())
	v.visibility_changed.connect(show)
	show.call()


func _menu() -> void:
	var o := _overlay(Color(0.03, 0.035, 0.05), "GREEN COLLAR")
	menu = o[0]
	var bg := TextureRect.new()
	bg.texture = load("res://assets/menu.jpg")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.modulate = Color(0.42, 0.42, 0.48)
	menu.add_child(bg)
	menu.move_child(bg, 0)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var v: Control = o[1]
	v.custom_minimum_size.x = 620
	_name = _button(v, "", _open_register.bind(false))
	record = _text(v, 17)
	_play = _button(v, "Play alone", func() -> void: _tell(_solo))
	_play.grab_focus()
	_button(v, "Host a game (up to 4)", func() -> void: _tell(_host))
	ip = LineEdit.new()
	ip.text = Save.option("address", "127.0.0.1")
	ip.placeholder_text = "IP address of the host"
	ip.alignment = HORIZONTAL_ALIGNMENT_CENTER
	ip.custom_minimum_size.y = 42
	ip.add_theme_font_size_override("font_size", 20)
	v.add_child(ip)
	_button(v, "Join a game", func() -> void: _tell(func() -> void: _join(ip.text.strip_edges())))
	var line := _row(v)
	_who = _button(line, "", _pick)
	_arm = _button(line, "", _open_locker)
	_file = _button(v, "Profile and career", _open_profile)
	line = _row(v)
	_button(line, "The story", func() -> void: _tell(Callable(), true))
	_button(line, "Developer mode", func() -> void: _dev(true))
	_options(v)
	_button(v, "Quit", get_tree().quit)
	status = _text(v, 18)
	status.text = "Press H during a game for the controls"
	var s := _overlay(Color(0.015, 0.017, 0.025), "PROJECT EVERGREEN")
	tale = s[0]
	tale.visible = false
	s[1].custom_minimum_size.x = 900
	var words := _text(s[1], 23)
	words.text = STORY
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_button(s[1], "Clock in", _told)
	var d := _overlay(Color(0.03, 0.035, 0.05), "DEVELOPER MODE")
	dev = d[0]
	dev.visible = false
	_button(d[1], "Character review", _review)
	_text(d[1], 16).text = "Every zombie and every animation up close,\nwith code, description and photo"
	_button(d[1], "Hit test", _trial)
	_text(d[1], 16).text = "Every character, every weapon on the floor,\nendless ammunition and no damage"
	_button(d[1], "Back to menu", func() -> void: _dev(false))
	var p := _overlay(Color(0, 0, 0, 0.72), "COFFEE BREAK")
	pause = p[0]
	pause.visible = false
	pause.process_mode = Node.PROCESS_MODE_ALWAYS
	p[1].custom_minimum_size.x = 620
	var info := _text(p[1], 18)
	pause.visibility_changed.connect(func() -> void:
		var ips := Array(IP.get_local_addresses()).filter(func(a: String) -> bool: return a.begins_with("192.168.") or a.begins_with("10."))
		info.text = "The game is paused" if world and world.players.size() == 1 and multiplayer.multiplayer_peer is OfflineMultiplayerPeer else "Online, the game goes on!" + ("\nColleagues can join at: %s" % ", ".join(ips) if multiplayer.is_server() else ""))
	_button(p[1], "Resume", func() -> void: _pause(false))
	_options(p[1])
	_button(p[1], "Back to menu", func() -> void: _back("Press H during a game for the controls"))
	_home()
	_welcome()


## The first time it asks for a name; with several people, who is playing. Somebody alone goes straight to the menu.
func _welcome() -> void:
	if not Save.off and (Save.people().size() != 1 or Save.name_of() == ""):
		_open_register(false)


## Shows the story: before the first run of all, or whenever asked from the menu. Then goes on with "next".
func _tell(next: Callable, again := false) -> void:
	if not again and not Save.due("story"):
		next.call()
		return
	_next = next
	menu.visible = false
	tale.visible = true
	tale.find_children("*", "Button", true, false)[0].grab_focus()


func _told() -> void:
	Save.mark("story")
	tale.visible = false
	menu.visible = true
	_play_button().grab_focus()
	if _next.is_valid():
		_next.call()
	_next = Callable()


func _play_button() -> Button:
	return _play


## The menu again, with what may have changed.
func _home() -> void:
	record.text = Save.summary()
	_name.text = "On duty: %s" % (Save.name_of() if Save.name_of() != "" else "nobody in particular")
	_who_text()
	var n := Profile.spare()
	_file.text = "Profile and career" + ("  (%d to choose)" % n if n > 0 else "")


func _open_profile() -> void:
	if profile or world:
		return
	menu.visible = false
	var cl := CanvasLayer.new()
	cl.layer = 6
	add_child(cl)
	profile = Profile.new()
	cl.add_child(profile)
	profile.closed.connect(_close_profile)
	profile.register.connect(func(rename: bool) -> void:
		_close_profile()
		_open_register(rename))


func _close_profile() -> void:
	profile.get_parent().queue_free()
	profile = null
	menu.visible = true
	_home()
	_file.grab_focus()


## The staff register: who is playing. rename: straight to the name of who is already on duty.
func _open_register(rename: bool) -> void:
	if register or world:
		return
	menu.visible = false
	var cl := CanvasLayer.new()
	cl.layer = 6
	add_child(cl)
	register = Register.new()
	cl.add_child(register)
	if rename:
		register.ask(Save.active())
	register.done.connect(_close_register)
	register.hired.connect(_close_register)


func _close_register() -> void:
	register.get_parent().queue_free()
	register = null
	menu.visible = true
	_home()
	_play_button().grab_focus()


## Character choice: it is saved and applies alone and online.
func _pick() -> void:
	if picker or world:
		return
	menu.visible = false
	var cl := CanvasLayer.new()
	cl.layer = 6
	add_child(cl)
	picker = Picker.new()
	cl.add_child(picker)
	picker.chosen.connect(func(i: int) -> void:
		Save.set_option("character", DB.HEROES[i].id)
		_unpick())
	picker.buttons[my_hero()].grab_focus()


func _unpick() -> void:
	picker.get_parent().queue_free()
	picker = null
	_who_text()
	menu.visible = true
	_who.grab_focus()


## Main weapon choice: like the character, it is saved and applies alone and online.
func _open_locker() -> void:
	if locker or world:
		return
	menu.visible = false
	var cl := CanvasLayer.new()
	cl.layer = 6
	add_child(cl)
	locker = Locker.new()
	locker.now = my_weapon()
	cl.add_child(locker)
	locker.chosen.connect(func(i: int) -> void:
		Save.set_option("weapon", DB.WEAPONS[i].id)
		locker.get_parent().queue_free()
		locker = null
		_who_text()
		menu.visible = true
		_arm.grab_focus())


func my_weapon() -> int:
	if arm != "":
		return maxi(1, DB.weapon(arm))
	if bot:                                        # bots try all the ones they have unlocked
		return Arsenal.mains().filter(func(i: int) -> bool: return Arsenal.allowed(i, Save.points())).pick_random()
	return Arsenal.pick(str(Save.option("weapon", "")), Save.points())


func _who_text() -> void:
	_who.text = "Character: %s" % DB.HEROES[my_hero()].name
	_arm.text = "Weapon: %s" % DB.WEAPONS[my_weapon()].name


func my_hero() -> int:
	if hero == "" and bot:
		return randi() % DB.HEROES.size()          # bots try them all
	return DB.hero_of(hero if hero != "" else str(Save.option("character", "")))


## Developer mode: tools are added as buttons in _menu().
func _dev(on: bool) -> void:
	dev.visible = on
	menu.visible = not on
	(dev if on else menu).find_children("*", "Button", true, false)[0].grab_focus()


## A room to test weapons, impacts and dismemberment.
func _trial(arm := "") -> void:
	if world or review:
		return
	dev.visible = false
	trial = arm if arm != "" else "-"
	_solo()
	trial = ""


func _review(code := "") -> void:
	if review or world:
		return
	dev.visible = false
	menu.visible = false
	review = Review.new()
	add_child(review)
	review.closed.connect(func() -> void:
		review.queue_free()
		review = null
		_dev(true))
	var at := Catalog.find(code.get_slice("@", 0))
	if not at.is_empty():
		review.pick(at[0], at[1])
		if "@" in code:
			review.playing = false
			review.seek(float(code.get_slice("@", 1)))


## Alone the game really stops; online only the panel opens.
func _pause(on: bool) -> void:
	pause.visible = on
	get_tree().paused = on and multiplayer.multiplayer_peer is OfflineMultiplayerPeer
	if on:
		pause.find_children("*", "Button", true, false)[0].grab_focus()


func _solo() -> void:
	if world:                      # double click or repeated Enter: one game only
		return
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	_start()


func _host() -> void:
	if world:
		return
	var p := ENetMultiplayerPeer.new()
	if p.create_server(port, 3) != OK:
		status.text = "Port %d is busy" % port
		return
	multiplayer.multiplayer_peer = p
	_start()


func _join(addr: String) -> void:
	var p := ENetMultiplayerPeer.new()
	if p.create_client(addr, port) != OK:
		status.text = "Invalid address"
		return
	multiplayer.multiplayer_peer = p
	status.text = "Connecting to %s..." % addr
	Save.set_option("address", addr)


func _start() -> void:
	menu.visible = false
	world = World.new()
	world.name = "World"
	world.bot_mode = bot
	world.hero = my_hero()
	world.badge = Save.name_of()
	_since = clock
	world.main_weapon = my_weapon()
	world.total = Save.points()
	world.benefits = Save.benefits()
	world.bench = bench
	world.first = first
	world.god = bench > 0 or trial != ""
	world.trial = trial
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(world)
	if zoom > 0.0:
		world.cam.size = zoom
	if bot and world.me():
		world.me().bot.leave_at = leave
	var h := Hud.new()
	h.world = world
	h.name = "Hud"
	h.visible = not nohud
	add_child(h)


func _back(msg: String) -> void:
	_pause(false)
	if world:
		_clock_out()
		world.queue_free()
		world = null
		get_node("Hud").queue_free()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	menu.visible = true
	_home()
	status.text = msg


## Time on duty, also for games left halfway. The hit test is not work.
func _clock_out() -> void:
	if world and trial == "" and bench == 0:
		Save.add("seconds", int(clock - _since))
		Save.write()
	_since = clock


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_clock_out()


func _unhandled_input(e: InputEvent) -> void:
	if register and (e.is_action_pressed("pause") or e.is_action_pressed("ui_cancel")):
		register.leave()
		get_viewport().set_input_as_handled()
	elif profile and (e.is_action_pressed("pause") or e.is_action_pressed("ui_cancel")):
		_close_profile()
		get_viewport().set_input_as_handled()
	elif tale.visible and (e.is_action_pressed("pause") or e.is_action_pressed("ui_cancel")):
		_told()
		get_viewport().set_input_as_handled()
	elif picker and (e.is_action_pressed("pause") or e.is_action_pressed("ui_cancel")):
		_unpick()
		get_viewport().set_input_as_handled()
	elif locker and (e.is_action_pressed("pause") or e.is_action_pressed("ui_cancel")):
		locker.chosen.emit(locker.now)
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("pause") and dev.visible:
		_dev(false)
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("pause") and world:
		_pause(not pause.visible)
		get_viewport().set_input_as_handled()


func _process(dt: float) -> void:
	clock += dt
	if bench > 0 and world and world.phase == World.P.SIEGE and world.phase_t > 12.0:
		_samples.append(dt * 1000.0)
	for s in shots:
		if s[1] > 0.0 and clock >= s[1]:
			s[1] = -1.0
			_shot(s[0])
	if quit_at > 0.0 and clock >= quit_at:
		quit_at = -1.0
		_report()
		Sfx.silence()
		await get_tree().create_timer(0.2, true, false, true).timeout
		get_tree().quit()


func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)


func _report() -> void:
	if world == null or world.room == null:
		print("REPORT no game: ", status.text)
		return
	var m := world.me()
	var hp := []
	for p: Player in world.players.values():
		hp.append("%d:%d%s@%.1f,%.1f" % [p.peer, p.hp, "D" if p.down else "", p.pos.x, p.pos.y])
	print("REPORT peer=%d floor=%d phase=%d t=%.0f killed=%d alive=%d traps=%d furniture=%d hash=%d shots=%d pushes=%d players=%s" % [m.peer, world.level, world.phase,
		world.phase_t, world.kills, world.alive_z, world.traps.size(), world.room.furn.size(), hash(world.room.kind), m.stats.shots, m.stats.moves, " ".join(hp)])
	if world.sync[0] + world.sync[1] > 0:
		print("SYNC ok=%d failed=%d" % world.sync)
	if _samples.size() > 10:
		_samples.sort()
		print("BENCH zombies=%d average=%.1f fps  p99=%.1f ms  sim=%.2f ms  gpu=%s  window=%s x%.2f  tri=%s" % [world.alive_z, 1000.0 * _samples.size() / _sum(_samples), _samples[int(_samples.size() * 0.99)],
			world.sim_ms, RenderingServer.get_video_adapter_name(), get_window().size, get_viewport().scaling_3d_scale, world.hview.tris])


func players_n() -> int:
	return world.players.size()


func _sum(a: PackedFloat32Array) -> float:
	var s := 0.0
	for x in a: s += x
	return s
