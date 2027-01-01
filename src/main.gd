extends Node
## Start-up, menu and network. Options after "--": solo | host | join=IP | review[=Z04.A32[@SECONDS]] | trial[=WEAPON] | hero=P02 | dev | bot | leave=S | bench=N | shot=FILE@SECONDS (repeatable) | quit=S | speed=N
var port := 27800
var menu: Control
var portal: Portal
var page: Control              # team, settings, handbook or film: one at a time
var world: World
var bot := false
var bench := 0
var drill := false               # the next game is the training
var trial := ""                 # hit test: "-" or the weapon to start with
var leave := 60.0
var zoom := 0.0
var first := 1               # starting floor, for the tests
var shots: Array = []
var quit_at := -1.0
var clock := 0.0
var pause: CoffeeBreak
var dev: Control
var status := "":              # the last thing the network said
	set(v):
		status = v
		if portal:
			portal.note.text = v
var review: Review
var picker: Picker
var locker: Locker
var arm := ""                  # main weapon from the command line, for tests; empty = the one chosen in the menu
var profile: Profile
var register: Register
var _since := 0.0              # when this game started, for the time on duty
var hero := ""                 # character from the command line; empty = the one chosen in the menu
var nohud := false
var line := Line.new()         # to a dedicated server (src/net): idle unless an online game is opened
var done := {}                 # floors already counted, across a dropped connection: see World.done
var hold: Control              # "Reconnecting..."
var _samples := PackedFloat32Array()


func _ready() -> void:
	Save.off = DisplayServer.get_name() == "headless" or not OS.get_cmdline_user_args().is_empty()      # tests and bots do not touch the records
	Card.look()
	Controls.start()
	Input.joy_connection_changed.connect(_plugged)
	Fx.calm = Save.option("calm", false)
	Fx.gentle = Save.option("gentle", false)
	if Save.option("fullscreen", false):
		get_window().mode = Window.MODE_FULLSCREEN
	get_viewport().size_changed.connect(_scale3d)
	_scale3d()
	add_child(Sfx.new())
	process_mode = Node.PROCESS_MODE_ALWAYS
	line.name = "Line"
	add_child(line)
	line.seated.connect(_seated)
	line.begin.connect(_begin)
	line.over.connect(_lobby)
	line.lost.connect(_lost)
	line.ended.connect(_ended)
	L10n.apply(_language())
	_menu()
	multiplayer.connected_to_server.connect(_start)
	multiplayer.connection_failed.connect(func() -> void: _refused(L10n.text("main.nobody")))
	multiplayer.server_disconnected.connect(func() -> void: _back(L10n.text("main.host_left")))
	var mode := ""
	for a in OS.get_cmdline_user_args():
		if a in ["solo", "host"] or a.begins_with("join=") or a.begins_with("review") or a.begins_with("trial"): mode = a
		elif a == "bot": bot = true
		elif a == "nohud": nohud = true
		elif a.begins_with("guest=") and OS.is_debug_build(): add_child(load("res://tests/multiplayer/guest.gd").new())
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
	if mode == "":
		Showcase.warm()
		RoomView.warm()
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


func _layer(n: int, c: Control) -> void:
	var cl := CanvasLayer.new()
	cl.layer = n
	add_child(cl)
	cl.add_child(c)


func _menu() -> void:
	_furnish()
	_home()
	portal.buttons.team.grab_focus()
	_welcome()


## The language of whoever is on duty. Somebody who has yet to sign reads what the computer speaks; people of before this choice existed go on in English.
func _language() -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("lang="):                     # for pictures and tests: nothing is saved
			L10n.forced = L10n.normalize(a.substr(5))
			L10n.pseudo = a == "lang=pseudo"
	return Save.language() if Save.has_language() or Save.off or Save.name_of() != "" else L10n.suggested()


## What stays there between one page and the next, in the language of the moment.
func _furnish() -> void:
	portal = Portal.new()
	_layer(5, portal)
	menu = portal
	portal.go.connect(_go)
	portal.speak.connect(func(l: String) -> void:
		Save.set_language(l)
		L10n.apply(l)
		portal.offer.get_parent().visible = false
		_home()
		_play_button().grab_focus())
	dev = Control.new()
	_layer(5, dev)
	dev.visible = false
	var v := Ui.col(Ui.page(dev, "Restricted access", "Developer mode"))
	v.custom_minimum_size.x = 620
	v.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	Ui.button(v, "Character review", _review)
	Ui.words(v, "Every zombie and every animation up close, with code, description and photo", 19, Ui.MUTED)
	Ui.button(v, "Hit test", _trial)
	Ui.words(v, "Every character, every weapon on the floor, endless ammunition and no damage", 19, Ui.MUTED)
	Ui.button(v, "Back to menu", func() -> void: _dev(false))
	pause = CoffeeBreak.new()
	_layer(5, pause)
	pause.visible = false
	pause.resume.connect(_pause.bind(false))
	pause.leave.connect(_back.bind(""))
	pause.again.connect(_again)
	pause.skip.connect(_skip_training)
	pause.handbook.connect(_go.bind("handbook"))
	pause.settings.connect(_go.bind("settings"))


## Somebody else, or another language: the same pages, written again.
func _retell() -> void:
	var was := menu.visible
	for c: Control in [portal, dev, pause]:
		c.get_parent().queue_free()
	status = ""
	_furnish()
	menu.visible = was


func _go(where: String) -> void:
	match where:
		"register": _open_register(false)
		"picker": _pick()
		"locker": _open_locker()
		"profile": _open_profile()
		"dev": _dev(true)
		"quit": get_tree().quit()
		"team":
			var t := Team.new()
			t.hero = my_hero()
			t.weapon = my_weapon()
			t.solo.connect(_solo)
			t.host.connect(_host)
			t.join.connect(_join)
			t.online.connect(func(making: bool) -> void:
				_close_page()
				var o := Online.new()
				o.line = line
				o.making = making
				o.wear = [my_hero(), my_weapon()]
				o.network.connect(func() -> void:
					_shut()
					_go("settings")
					(page as Settings).network())
				_open(o, where))
			t.cancel.connect(_refused.bind(""))
			_open(t, where)
		"handbook":
			var h := Handbook.new()
			h.in_game = world != null
			h.training.connect(func() -> void:
				_shut()
				_go("training"))
			h.film.connect(func() -> void:
				_shut()
				_film())
			_open(h, where)
		"training": _invite()
		"directory": _open(Directory.new(), where)
		"settings":
			var s := Settings.new()
			s.detail.connect(_scale3d)
			s.file.connect(func() -> void:
				_shut()
				_open_profile())
			s.line = line
			s.playing = world != null or line.busy()
			_open(s, where)


## One of the pages with a "closed" signal, over the menu or over the pause.
func _open(p: Control, from: String) -> void:
	if page:
		return
	page = p
	p.set_meta("from", from)
	menu.visible = false
	_layer(6, p)
	p.connect("closed", _shut)


func _shut() -> void:
	if page == null:
		return
	if page is Team and (page as Team).busy:
		_refused("")
	if page is Lobby and not (page as Lobby).moving or page is Online:      # leaving the page is leaving the team
		line.hang_up()
	var from: String = page.get_meta("from")
	page.get_parent().queue_free()
	page = null
	if world:
		pause.first.grab_focus()
		return
	menu.visible = true
	_home()
	portal.buttons.get(from, _play_button()).grab_focus()


## Once, and in nobody's way: they already have a name and a career, and nothing else changes.
func _offer_language() -> void:
	if not Save.off and Save.name_of() != "" and not Save.has_language() and not Save.seen("language"):
		Save.mark("language")
		portal.offer.get_parent().visible = true


## Somebody alone goes straight to the menu; the first time it asks for a name, and with several people who is playing.
func _welcome() -> void:
	if not Save.off and (Save.people().size() != 1 or Save.name_of() == ""):
		_open_register(false)
	else:
		_offer_language()
		_orient()


## The orientation film, once for every newcomer, as soon as they have signed; without the file, its story on paper. Never on the way into a game.
func _orient() -> void:
	if Save.due("story"):
		_film()
		page.closed.connect(func() -> void: _offer.call_deferred())
	else:
		_offer()


## Whoever is new is invited to the training; "not now" leaves the invitation for the next time.
func _offer() -> void:
	if Save.due("training") and page == null and world == null and register == null:
		_invite()


func _invite(done := false) -> void:
	var o := Induction.new()
	o.done = done
	o.at = Save.reached() if Save.due("training") else 0
	o.begin.connect(_train)
	o.skip.connect(func() -> void:
		Save.mark("training")
		_shut())
	_open(o, "training")


## The training: a game alone on a floor of its own. Nothing in it touches the career.
func _train(from: int) -> void:
	if world:
		return
	drill = true
	_solo()
	drill = false
	var t := Training.new()
	t.name = "Training"
	t.w = world
	t.hud = get_node("Hud")
	t.module = from
	world.add_child(t)
	t.finished.connect(func() -> void:
		Save.mark("training")
		Save.reach(0)
		_back("")
		_invite(true))


func _again() -> void:
	_pause(false)
	world.get_node("Training").again()


func _skip_training() -> void:
	Save.mark("training")
	_back("")


func _film() -> void:
	var f := Film.new()
	f.closed.connect(func() -> void: Save.mark("story"))
	_open(f, "handbook" if Save.seen("story") else "team")


func _play_button() -> Button:
	return portal.buttons.team


## The menu again, with what may have changed.
func _home() -> void:
	if portal.spoken != L10n.current():
		_retell()
	portal.refresh(my_hero(), my_weapon())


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
	portal.buttons.profile.grab_focus()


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
	_offer_language()
	_orient()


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
	_home()
	menu.visible = true
	portal.buttons.picker.grab_focus()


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
	locker.chosen.connect(func(i: int) -> void: Save.set_option("weapon", DB.WEAPONS[i].id))
	locker.closed.connect(func() -> void:
		locker.get_parent().queue_free()
		locker = null
		_home()
		menu.visible = true
		portal.buttons.locker.grab_focus())


func my_weapon() -> int:
	if arm != "":
		return maxi(1, DB.weapon(arm))
	if bot:                                        # bots try all the ones they have unlocked
		return Arsenal.mains().filter(func(i: int) -> bool: return Arsenal.allowed(i, Save.points())).pick_random()
	return Arsenal.pick(str(Save.option("weapon", "")), Save.points())


func my_hero() -> int:
	if hero == "" and bot:
		return randi() % DB.HEROES.size()          # bots try them all
	return DB.hero_of(hero if hero != "" else str(Save.option("character", "")))


## Developer mode, in the menu only with "-- dev".
func _dev(on: bool) -> void:
	dev.visible = on
	menu.visible = not on
	(dev.find_children("*", "Button", true, false)[0] if on else _play_button()).grab_focus()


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
	if on and world:
		get_node("Hud").fold()
		get_node("Hud").show_help(false)
	var alone := multiplayer.multiplayer_peer is OfflineMultiplayerPeer
	pause.visible = on
	get_tree().paused = on and alone
	if world:
		world.hands_off(on)
		get_node("Hud").hush(on)
	if on:
		pause.show_for(alone, Team.addresses() if not alone and multiplayer.is_server() else "", world != null and world.drill)


## The controls are open (H): the same pause, without its menu.
func _reading(on: bool) -> void:
	get_tree().paused = on and world.alone()
	world.hands_off(on)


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
		_refused(L10n.text("main.port_busy", {"port": port}))
		return
	(multiplayer as SceneMultiplayer).server_relay = false      # colleagues only hear what the host has checked
	multiplayer.multiplayer_peer = p
	_start()


func _join(addr: String) -> void:
	if world:
		return
	var p := ENetMultiplayerPeer.new()
	if p.create_client(addr, port) != OK:
		_refused(L10n.text("main.bad_address"))
		return
	multiplayer.multiplayer_peer = p
	status = L10n.text("main.connecting", {"address": addr})
	if page is Team:
		(page as Team).connecting(true, status)
	Save.set_option("address", addr)


## No connection, or no longer wanted: ready to try again.
func _refused(why: String) -> void:
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	status = why
	if page is Team:
		(page as Team).connecting(false, why)


func _start() -> void:
	status = ""
	if page is Team:
		(page as Team).busy = false
	_shut()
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
	world.drill = drill
	world.done = done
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
	h.leave.connect(_back.bind(""))
	h.reading.connect(_reading)
	add_child(h)


# ---------- online ----------
## A seat in a lobby, for the first time or again. If the shift is on, its world comes next.
func _seated() -> void:
	if not line.team.playing and world == null and not page is Lobby:
		_lobby()


## The page of the team: after sitting down, and after every shift.
func _lobby() -> void:
	_hold(false)
	if page is Lobby:
		return
	_drop()
	if page is Online:
		(page as Online).moving = true
	_close_page()
	var l := Lobby.new()
	l.line = line
	_open(l, "team")


## A shift, or the same one after the connection dropped: the world is built anew and the server tells how things are.
func _begin(tube: Tube) -> void:
	_hold(false)
	_drop()
	_close_page()
	multiplayer.multiplayer_peer = tube
	tube.peer_connected.emit(1)                   # from here on it is like joining any other host: see _start


func _lost() -> void:
	if world:
		_pause(false)
		_hold(true)


func _ended(why: String) -> void:
	_hold(false)
	if page is Online:
		(page as Online).failed(why)
	else:
		_back(why)


func _hold(on: bool) -> void:
	if hold:
		hold.get_parent().queue_free()
		hold = null
	if world:
		world.hands_off(on)
	if on:
		hold = Online.holding(line, _back.bind(""))
		_layer(7, hold)


## The page goes without this meaning anything for the team.
func _close_page() -> void:
	if page:
		page.get_parent().queue_free()
		page = null


func _drop() -> void:
	if world:
		_pause(false)
		_clock_out()
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()      # not one more word from a world that is over
		world.process_mode = Node.PROCESS_MODE_DISABLED
		world.name = "Left"
		world.queue_free()
		world = null
		var old := get_node("Hud")
		old.name = "Gone"                     # the next game may start before this one is really gone
		old.queue_free()


func _back(msg: String) -> void:
	_hold(false)
	line.hang_up()
	_shut()
	_pause(false)
	_drop()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	menu.visible = true
	_home()
	_play_button().grab_focus()
	status = msg


## Time on duty, also for games left halfway. The hit test is not work.
func _clock_out() -> void:
	if world and world.drill:
		if world.has_node("Training") and Save.due("training"):
			Save.reach(world.get_node("Training").module)
	elif world and trial == "" and bench == 0:
		Save.add("seconds", int(clock - _since))
		Save.write()
	_since = clock


func _exit_tree() -> void:
	Showcase.cool()
	RoomView.cool()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_clock_out()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		Controls.let_go()


## Which hands are playing: the hints on screen follow them.
func _input(e: InputEvent) -> void:
	Controls.notice(e)
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_F12 and review == null:
		_photo()
		get_viewport().set_input_as_handled()


## A controller comes or goes: nothing stays pressed, and a game in progress waits for whoever was holding it.
func _plugged(id: int, on: bool) -> void:
	if on:
		return
	Controls.let_go()
	if Ui.pad and id == Controls.device:
		Ui.pad = false
		if world and not bot and not pause.visible and world.phase <= World.P.SIEGE:
			_pause(true)


## F12: a picture in the folder of the game. The address of whoever hosts never ends up in it.
func _photo() -> void:
	pause.discreet(true)
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	var f := "user://screenshots/green_collar_%s.png" % Time.get_datetime_string_from_system().replace(":", "-")
	await _shot(f)
	pause.discreet(false)
	if world and world.me():
		world.me().say(L10n.text("main.photo"))


func _unhandled_input(e: InputEvent) -> void:
	if world and world.me() and not pause.visible and page == null and (world.me().occupied() or world.wheel) and (e.is_action_pressed("pause") or e.is_action_pressed("cancel")):
		return                                             # it only calls off what the hands are doing: see Player
	if register and (e.is_action_pressed("pause") or e.is_action_pressed("ui_cancel")):
		register.leave()
		get_viewport().set_input_as_handled()
	elif profile and (e.is_action_pressed("pause") or e.is_action_pressed("ui_cancel")):
		_close_profile()
		get_viewport().set_input_as_handled()
	elif page and (e.is_action_pressed("pause") or e.is_action_pressed("ui_cancel")):
		page.emit_signal("closed")
		get_viewport().set_input_as_handled()
	elif picker and (e.is_action_pressed("pause") or e.is_action_pressed("ui_cancel")):
		_unpick()
		get_viewport().set_input_as_handled()
	elif locker and (e.is_action_pressed("pause") or e.is_action_pressed("ui_cancel")):
		locker.closed.emit()
		get_viewport().set_input_as_handled()
	elif (e.is_action_pressed("pause") or e.is_action_pressed("ui_cancel")) and dev.visible:
		_dev(false)
		get_viewport().set_input_as_handled()
	elif world and (e.is_action_pressed("pause") or pause.visible and e.is_action_pressed("ui_cancel")):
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
		print("REPORT no game: ", status)
		return
	var m := world.me()
	var hp := []
	for p: Player in world.players.values():
		hp.append("%d:%d%s@%.1f,%.1f" % [p.peer, p.hp, "D" if p.down else "", p.pos.x, p.pos.y])
	print("REPORT peer=%d floor=%d phase=%d t=%.0f killed=%d alive=%d traps=%d furniture=%d hash=%d shots=%d pushes=%d players=%s" % [m.peer, world.level, world.phase,
		world.phase_t, world.kills, world.alive_z, world.traps.size(), world.room.furn.size(), hash(world.room.kind), m.stats.shots, m.stats.moves, " ".join(hp)])
	if world.sync[0] + world.sync[1] > 0:
		print("SYNC ok=%d failed=%d" % world.sync)
	if world.ref.pulls + world.fixes > 0:
		print("REFEREE pulls=%d fixes=%d" % [world.ref.pulls, world.fixes])
	if _samples.size() > 10:
		_samples.sort()
		print("BENCH zombies=%d average=%.1f fps  p99=%.1f ms  sim=%.2f ms  gpu=%s  window=%s x%.2f  tri=%s" % [world.alive_z, 1000.0 * _samples.size() / _sum(_samples), _samples[int(_samples.size() * 0.99)],
			world.sim_ms, RenderingServer.get_video_adapter_name(), get_window().size, get_viewport().scaling_3d_scale, world.hview.tris])


func _sum(a: PackedFloat32Array) -> float:
	var s := 0.0
	for x in a: s += x
	return s
