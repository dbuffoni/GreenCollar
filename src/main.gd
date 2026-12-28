extends Node
## Avvio, menu e rete. Opzioni dopo "--": solo | host | join=IP | bot | leave=S | bench=N | shot=FILE@SECONDI (ripetibile) | quit=S | speed=N
var port := 27800
var menu: Control
var status: Label
var ip: LineEdit
var world: World
var bot := false
var bench := 0
var leave := 60.0
var zoom := 0.0
var first := 1               # piano di partenza, per i test
var shots: Array = []
var quit_at := -1.0
var clock := 0.0
var _samples := PackedFloat32Array()


func _ready() -> void:
	_inputs()
	get_viewport().size_changed.connect(_scale3d)
	_scale3d()
	_menu()
	multiplayer.connected_to_server.connect(_start)
	multiplayer.connection_failed.connect(func() -> void: _back("Connessione fallita"))
	multiplayer.server_disconnected.connect(func() -> void: _back("Chi ospitava ha chiuso la partita"))
	var mode := ""
	for a in OS.get_cmdline_user_args():
		if a in ["solo", "host"] or a.begins_with("join="): mode = a
		elif a == "bot": bot = true
		elif a.begins_with("port="): port = int(a.substr(5))
		elif a.begins_with("floor="): first = int(a.substr(6))
		elif a.begins_with("bench="): bench = int(a.substr(6))
		elif a.begins_with("leave="): leave = float(a.substr(6))
		elif a.begins_with("shot="): shots.append([a.substr(5).get_slice("@", 0), float(a.get_slice("@", 1))])
		elif a.begins_with("quit="): quit_at = float(a.substr(5))
		elif a.begins_with("zoom="): zoom = float(a.substr(5))
		elif a.begins_with("speed="): Engine.time_scale = float(a.substr(6))
	match mode:
		"solo": _solo()
		"host": _host()
		"": pass
		_: _join(mode.substr(5))


## Il 3D non supera ~1200 righe: su schermi 4K e oltre l'interfaccia resta nitida e la GPU respira.
func _scale3d() -> void:
	var h := float(get_window().size.y)
	get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
	get_viewport().scaling_3d_scale = minf(1.0, 1200.0 / maxf(h, 1.0))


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
	_key("help", [KEY_H, str(JOY_BUTTON_BACK)])
	for i in 2:
		_key("weapon%d" % (i + 1), [KEY_1 + i])
	_key("cam_left", [KEY_Q, str(JOY_BUTTON_LEFT_SHOULDER)]); _key("cam_right", [KEY_C, str(JOY_BUTTON_RIGHT_SHOULDER)])
	_key("zoom_in", [MOUSE_BUTTON_WHEEL_UP]); _key("zoom_out", [MOUSE_BUTTON_WHEEL_DOWN])


func _menu() -> void:
	var cl := CanvasLayer.new()
	add_child(cl)
	menu = ColorRect.new()
	menu.color = Color(0.03, 0.035, 0.05)
	cl.add_child(menu)
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var c := CenterContainer.new()
	menu.add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 420
	v.add_theme_constant_override("separation", 14)
	c.add_child(v)
	var t := Label.new()
	t.text = "OFFICE SCARY NIGHTS"
	t.add_theme_font_size_override("font_size", 40)
	v.add_child(t)
	for d in [["Gioca da solo", _solo], ["Ospita (fino a 4)", _host], ["Entra", func() -> void: _join(ip.text)]]:
		if d[0] == "Entra":
			ip = LineEdit.new()
			ip.text = "127.0.0.1"
			v.add_child(ip)
		var b := Button.new()
		b.text = d[0]
		b.custom_minimum_size.y = 46
		b.pressed.connect(d[1])
		v.add_child(b)
	status = Label.new()
	status.text = "In partita premi H per i comandi"
	v.add_child(status)


func _solo() -> void:
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	_start()


func _host() -> void:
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


func _start() -> void:
	menu.visible = false
	world = World.new()
	world.name = "World"
	world.bot_mode = bot
	world.bench = bench
	world.first = first
	world.god = bench > 0
	add_child(world)
	if zoom > 0.0:
		world.cam.size = zoom
	if bot and world.me():
		world.me().bot.leave_at = leave
	var h := Hud.new()
	h.world = world
	h.name = "Hud"
	add_child(h)


func _back(msg: String) -> void:
	if world:
		world.queue_free()
		world = null
		get_node("Hud").queue_free()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	menu.visible = true
	status.text = msg


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel") and world:
		_back("")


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
		get_tree().quit()


func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)


func _report() -> void:
	if world == null or world.room == null:
		print("REPORT nessuna partita: ", status.text)
		return
	var m := world.me()
	var hp := []
	for p: Player in world.players.values():
		hp.append("%d:%d%s@%.1f,%.1f" % [p.peer, p.hp, "D" if p.down else "", p.pos.x, p.pos.y])
	print("REPORT peer=%d livello=%d fase=%d t=%.0f uccisi=%d vivi=%d trappole=%d mobili=%d hash=%d colpi=%d spinte=%d giocatori=%s" % [m.peer, world.level, world.phase,
		world.phase_t, world.kills, world.alive_z, world.traps.size(), world.room.furn.size(), hash(world.room.kind), m.stats.shots, m.stats.moves, " ".join(hp)])
	if world.sync[0] + world.sync[1] > 0:
		print("SYNC ok=%d falliti=%d" % world.sync)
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
