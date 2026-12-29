extends Node
## Avvio, menu e rete. Opzioni dopo "--": solo | host | join=IP | review[=Z04.A32[@SECONDI]] | prova[=ARMA] | hero=P02 | bot | leave=S | bench=N | shot=FILE@SECONDI (ripetibile) | quit=S | speed=N
var port := 27800
var menu: Control
var status: Label
var ip: LineEdit
var world: World
var bot := false
var bench := 0
var trial := ""                 # prova impatti: "-" oppure l'arma con cui cominciare
var leave := 60.0
var zoom := 0.0
var first := 1               # piano di partenza, per i test
var shots: Array = []
var quit_at := -1.0
var clock := 0.0
var pause: Control
var dev: Control
var review: Review
var picker: Picker
var hero := ""                 # personaggio da riga di comando; vuoto = quello scelto nel menu
var _who: Button
var record: Label
var nohud := false
var _samples := PackedFloat32Array()


func _ready() -> void:
	Save.off = DisplayServer.get_name() == "headless" or not OS.get_cmdline_user_args().is_empty()      # test e bot non toccano i primati
	_inputs()
	if Save.option("schermo_intero", false):
		get_window().mode = Window.MODE_FULLSCREEN
	get_viewport().size_changed.connect(_scale3d)
	_scale3d()
	add_child(Sfx.new())
	process_mode = Node.PROCESS_MODE_ALWAYS
	_menu()
	multiplayer.connected_to_server.connect(_start)
	multiplayer.connection_failed.connect(func() -> void: _back("Connessione fallita"))
	multiplayer.server_disconnected.connect(func() -> void: _back("Chi ospitava ha chiuso la partita"))
	var mode := ""
	for a in OS.get_cmdline_user_args():
		if a in ["solo", "host"] or a.begins_with("join=") or a.begins_with("review") or a.begins_with("prova"): mode = a
		elif a == "bot": bot = true
		elif a == "nohud": nohud = true
		elif a.begins_with("hero="): hero = a.substr(5)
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
		_ when mode.begins_with("prova"): _trial(mode.substr(6))
		_ when mode.begins_with("review"): _review(mode.substr(7))
		_: _join(mode.substr(5))


## Il 3D non supera ~1200 righe: su schermi 4K e oltre l'interfaccia resta nitida e la GPU respira.
func _scale3d() -> void:
	var h := float(get_window().size.y)
	get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
	get_viewport().scaling_3d_scale = minf(1.0, float(Save.option("righe", 1200)) / maxf(h, 1.0))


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


func _options(v: Control) -> void:
	_button(v, "", func() -> void: pass)
	var full: Button = v.get_child(-1)
	_button(v, "", func() -> void: pass)
	var res: Button = v.get_child(-1)
	_button(v, "", func() -> void: pass)
	var vol: Button = v.get_child(-1)
	var show := func() -> void:
		vol.text = "Volume: %d%%" % Save.option("volume", 100)
		full.text = "Schermo intero: %s" % ("sì" if Save.option("schermo_intero", false) else "no")
		res.text = "Dettaglio 3D: %s" % {800: "leggero", 1200: "normale", 2160: "massimo"}[Save.option("righe", 1200)]
	full.pressed.connect(func() -> void:
		Save.set_option("schermo_intero", not Save.option("schermo_intero", false))
		get_window().mode = Window.MODE_FULLSCREEN if Save.option("schermo_intero", false) else Window.MODE_WINDOWED
		show.call())
	res.pressed.connect(func() -> void:
		Save.set_option("righe", {800: 1200, 1200: 2160, 2160: 800}[Save.option("righe", 1200)])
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
	record = _text(v, 17)
	_button(v, "Gioca da solo", _solo).grab_focus()
	_button(v, "Ospita una partita (fino a 4)", _host)
	ip = LineEdit.new()
	ip.text = Save.option("indirizzo", "127.0.0.1")
	ip.placeholder_text = "Indirizzo IP di chi ospita"
	ip.alignment = HORIZONTAL_ALIGNMENT_CENTER
	ip.custom_minimum_size.y = 42
	ip.add_theme_font_size_override("font_size", 20)
	v.add_child(ip)
	_button(v, "Entra nella partita", func() -> void: _join(ip.text.strip_edges()))
	_who = _button(v, "", _pick)
	_who_text()
	_options(v)
	_button(v, "Modalità sviluppatore", func() -> void: _dev(true))
	_button(v, "Esci", get_tree().quit)
	status = _text(v, 18)
	status.text = "In partita premi H per i comandi"
	record.text = Save.summary()
	var d := _overlay(Color(0.03, 0.035, 0.05), "SVILUPPO")
	dev = d[0]
	dev.visible = false
	_button(d[1], "Revisione personaggi", _review)
	_text(d[1], 16).text = "Ogni zombie e ogni sua animazione da vicino,\ncon codice, descrizione e foto"
	_button(d[1], "Prova impatti", _trial)
	_text(d[1], 16).text = "Tutti i personaggi, tutte le armi a terra,\nmunizioni infinite e nessun danno"
	_button(d[1], "Torna al menu", func() -> void: _dev(false))
	var p := _overlay(Color(0, 0, 0, 0.72), "PAUSA CAFFÈ")
	pause = p[0]
	pause.visible = false
	pause.process_mode = Node.PROCESS_MODE_ALWAYS
	var info := _text(p[1], 18)
	pause.visibility_changed.connect(func() -> void:
		var ips := Array(IP.get_local_addresses()).filter(func(a: String) -> bool: return a.begins_with("192.168.") or a.begins_with("10."))
		info.text = "La partita è ferma" if world and world.players.size() == 1 and multiplayer.multiplayer_peer is OfflineMultiplayerPeer else "In rete il gioco continua!" + ("\nI colleghi entrano da: %s" % ", ".join(ips) if multiplayer.is_server() else ""))
	_button(p[1], "Riprendi", func() -> void: _pause(false))
	_options(p[1])
	_button(p[1], "Torna al menu", func() -> void: _back("In partita premi H per i comandi"))


## Scelta del personaggio: resta salvata e vale da soli e in rete.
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
		Save.set_option("personaggio", DB.HEROES[i].id)
		_unpick())
	picker.buttons[my_hero()].grab_focus()


func _unpick() -> void:
	picker.get_parent().queue_free()
	picker = null
	_who_text()
	menu.visible = true
	_who.grab_focus()


func _who_text() -> void:
	_who.text = "Personaggio: %s" % DB.HEROES[my_hero()].name


func my_hero() -> int:
	if hero == "" and bot:
		return randi() % DB.HEROES.size()          # i bot li provano tutti
	return DB.hero_of(hero if hero != "" else str(Save.option("personaggio", "")))


## Modalità sviluppatore: gli strumenti si aggiungono come pulsanti in _menu().
func _dev(on: bool) -> void:
	dev.visible = on
	menu.visible = not on
	(dev if on else menu).find_children("*", "Button", true, false)[0].grab_focus()


## Una stanza per provare armi, impatti e smembramento.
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


## Da soli il gioco si ferma davvero; in rete si apre solo il riquadro.
func _pause(on: bool) -> void:
	pause.visible = on
	get_tree().paused = on and multiplayer.multiplayer_peer is OfflineMultiplayerPeer
	if on:
		pause.find_children("*", "Button", true, false)[0].grab_focus()


func _solo() -> void:
	if world:                      # doppio clic o Invio ripetuto: una partita sola
		return
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	_start()


func _host() -> void:
	if world:
		return
	var p := ENetMultiplayerPeer.new()
	if p.create_server(port, 3) != OK:
		status.text = "Porta %d occupata" % port
		return
	multiplayer.multiplayer_peer = p
	_start()


func _join(addr: String) -> void:
	var p := ENetMultiplayerPeer.new()
	if p.create_client(addr, port) != OK:
		status.text = "Indirizzo non valido"
		return
	multiplayer.multiplayer_peer = p
	status.text = "Connessione a %s..." % addr
	Save.set_option("indirizzo", addr)


func _start() -> void:
	menu.visible = false
	world = World.new()
	world.name = "World"
	world.bot_mode = bot
	world.hero = my_hero()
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
		world.queue_free()
		world = null
		get_node("Hud").queue_free()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	menu.visible = true
	record.text = Save.summary()
	status.text = msg


func _unhandled_input(e: InputEvent) -> void:
	if picker and (e.is_action_pressed("pause") or e.is_action_pressed("ui_cancel")):
		_unpick()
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
		print("BENCH zombie=%d medio=%.1f fps  p99=%.1f ms  sim=%.2f ms  gpu=%s  finestra=%s x%.2f  tri=%s" % [world.alive_z, 1000.0 * _samples.size() / _sum(_samples), _samples[int(_samples.size() * 0.99)],
			world.sim_ms, RenderingServer.get_video_adapter_name(), get_window().size, get_viewport().scaling_3d_scale, world.hview.tris])


func players_n() -> int:
	return world.players.size()


func _sum(a: PackedFloat32Array) -> float:
	var s := 0.0
	for x in a: s += x
	return s
