extends SceneTree
## Photographs every screen of the interface, to check texts and layout. Needs a window.
## Usage: $GODOT --path . --windowed --disable-vsync --resolution 1280x720 -s res://tests/ui_sheet.gd -- FOLDER [lang=it] [screen ...]
var dir := ""
var want: PackedStringArray
var m: Node
var w: World
var p: Player

func wait(s: float) -> void:
	await create_timer(s).timeout

func wants(n: String) -> bool:
	return want.is_empty() or n in want

func shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s_%d.jpg" % [dir, n, root.size.y], 0.88)

func hold(k: Key, on: bool) -> void:
	var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = on; Input.parse_input_event(e)

func siege(id: String, more := 4.0) -> void:
	var i := Balance.STAGES.find_custom(func(g: Dictionary) -> bool: return g.id == id)
	w.rpc("cl_phase", World.P.SIEGE, Balance.starts_at(i) + more, false)

func table(cards: Array[int], up: int) -> void:
	w.rpc("cl_phase", World.P.CLEAR, 100.0, true)
	w.offers = {1: {"cards": cards, "taken": -1}}
	w.cl_offer(Perks.masked(cards, up))

func _initialize() -> void:
	Save.off = true
	var a := OS.get_cmdline_user_args()
	dir = a[0]
	want = Array(a.slice(1)).filter(func(x: String) -> bool: return not x.begins_with("lang="))      # lang=it, fr or pseudo: read by main.gd
	m = load("res://src/main.tscn").instantiate()
	root.add_child(m)
	await wait(0.6)
	if wants("menu"): await shot("menu")
	if wants("picker"):
		m._pick(); await wait(1.5); await shot("picker"); m._unpick(); await wait(0.2)
	await _more()
	if wants("training"): await _training()
	m._solo()
	await wait(0.8)
	w = m.world; w.god = true; p = w.me()
	w.new_room(3)
	w.points = 143.5
	await wait(1.2)
	if wants("barricade"): await shot("barricade")
	for i in w.room.entries.size(): w.rpc("cl_open", i)
	p.teleport(w.room.exit.pos + w.room.exit.dir * 2.6)
	w.boss = -1.0
	for id: String in ["shift", "exit1", "over1", "exit2", "over2", "open"]:
		if wants(id):
			siege(id); await wait(1.5); await shot(id)
	if wants("leaving"):
		siege("exit1"); p.teleport(w.room.exit.pos + w.room.exit.dir * 0.8); await wait(1.2); await shot("leaving")
	p.teleport(w.room.start)
	if wants("pause"):
		m._pause(true); await wait(0.2); await shot("pause"); m._pause(false)
	if wants("help"):
		siege("shift", 20.0); m.get_node("Hud").show_help(true); await wait(0.3); await shot("help"); m.get_node("Hud").show_help(false)
	if wants("busy"):
		await _busy()
	if wants("hands"):
		await _in_hand()
	var l := func(s: String) -> int: return Perks.index(s)
	if wants("cards"):
		table([l.call("dash"), l.call("tough"), l.call("combo")] as Array[int], 0); await wait(0.4); await shot("cards_down")
		table([l.call("turret"), l.call("tough"), l.call("combo")] as Array[int], 2); await wait(0.4); await shot("cards_up")
		p.active = l.call("adren"); w.sv_pick(0); await wait(0.4); await shot("cards_swap")
		w.sv_swap(false); w.gadgets.cl_shop(false, 0.0)
		table([l.call("shock"), l.call("thorns"), l.call("crush")] as Array[int], 3); await wait(0.4); await shot("cards_long")
	if wants("shop"):
		w.gadgets.open[1] = false; w.rpc("cl_phase", World.P.CLEAR, 100.0, true)
		w.gadgets.vouchers[1] = 2; w.gadgets.owned[1] = {"laser": 2, "bands": 1}
		w.gadgets.cl_shop(true, 30.0); await wait(0.5); await shot("shop"); w.gadgets.cl_shop(false, 0.0)
	if wants("fallen"):
		w.rpc("cl_phase", World.P.SIEGE, 133.0, false); w.rpc("cl_phase", World.P.OVER, 133.0, false); await wait(0.6); await shot("fallen")
	if wants("roof"):
		w.new_room(10); await wait(0.2); w.kills = 212; w.combo_best = 41; w.points = 1533.0; w.share = 1840; w.promoted = 3; w.rpc("cl_phase", World.P.SIEGE, 100.0, true); w.rpc("cl_phase", World.P.WIN, 100.0, true); await wait(0.6); await shot("roof")
	quit()

## Everything at once: the CEO, four people in trouble, an ability, gadgets, a long streak and little ammo. Then alone with the gamepad.
func _busy() -> void:
	w.new_room(5); await wait(0.5)
	w.god = false
	for q in [2, 3, 4]: w.cl_spawn(q, q - 1, [], 2, ["", "WWWWWWWWWWWWWWWW", "Sam from Payroll", ""][q - 1])
	p.active = Perks.index("turret"); p.active_cd = 9.0
	w.gadgets.owned[1] = {"laser": 2, "bands": 1, "receipt": 1, "reply": 1}; w.gadgets.vouchers[1] = 2
	siege("over1", 20.0); w.boss = 0.62; p.ammo[p.main] = [4, 9]
	w._vit[1].hp = 28.0; w._vit[2].down = true; w._vit[2].revive = 0.4; w._vit[2].hp = 0.0; w._vit[3].hp = 61.0
	w._push_vitals(); w.combo = 34; w.combo_t = 9.0; w.points = 1287.5; p.say(L10n.text("streak.25")); p.msg_t = 3.0
	await wait(0.15); await shot("busy")
	siege("exit1", 3.0); w.boss = 0.31; w.exit_open = false; w.process_mode = Node.PROCESS_MODE_DISABLED; await process_frame; await process_frame; await shot("blocked"); w.process_mode = Node.PROCESS_MODE_PAUSABLE
	for q in [2, 3, 4]: w.cl_left(q)
	Ui.pad = true; w.god = true; w.new_room(2); p.weapon = 0; await wait(0.4)
	for f in w.room.furn.values():
		if DB.FURN[f.type].topple:
			var r := w.room.rect_of(f); p.teleport(w.room.nearest_free((Vector2(r.position) + Vector2(r.size) * 0.5) * Room.CELL)); break
	await wait(0.5); await shot("gamepad"); Ui.pad = false; w.boss = -1.0; w.new_room(3); await wait(0.3)

## The hints: what is being aimed, held, exchanged, treated, kicked; signals and team status.
func _in_hand() -> void:
	w.new_room(1); await wait(0.3); w.horde.hold = true; w.cam.size = 11.0
	var hud: Hud = m.get_node("Hud")
	p.teleport(w.room.depot.out + w.room.depot.dir * 1.6); await wait(1.0); await shot("cabinet")
	p.ammo[p.main] = [1, 0]; w.arsenal.kit[1].ammo = [1, 0]; w.sv_take(w.dispenser.box); w.rpc("cl_phase", World.P.SIEGE, 20.0, false); p.teleport(w.room.depot.out); await wait(2.2); await shot("cabinet_waits")
	w.rpc("cl_phase", World.P.PREP, 30.0, false)
	w.backpack.bags[1] = [Backpack.item("trap", 1), Backpack.item("weapon", DB.weapon("bat"), 7), Backpack.item("bomb", 0)]; w.backpack.send(1)
	for id in w.room.furn.keys():
		if w.room.area_of(w.room.furn[id]).grow(2.6).has_point(w.room.start): w.cl_furn_gone(id)
	var o := w.room.nearest_free(w.room.start); p.teleport(o); p.sel = 1
	w._new_item("med", 0, o + Vector2(0.3, 0), []); await wait(0.8); await shot("exchange")
	for i in w.items.keys(): w.cl_item_gone(i)
	w.mouse_active = false; p.aim_yaw = PI / 2; await wait(1.0)
	for d: Array in [[0, "aim_mine"], [2, "aim_bomb"]]:
		p.sel = d[0]; Input.action_press("trap"); await wait(0.4); await shot(d[1]); Controls.settle(["trap"]); Input.action_release("trap"); await wait(0.1)
	w.cl_spawn(2, 2, [], 1, "Sam"); w.players[2].teleport(o + Vector2(0.95, 0)); w._vit[2].hp = 35.0; w._vit[1].hp = 60.0; w._push_vitals()
	w.backpack.bags[1][1] = Backpack.item("med", 0); w.backpack.send(1); p.sel = 1
	p.aim_yaw = PI / 2; hold(KEY_G, true); await wait(0.4); await shot("aim_kit"); hold(KEY_G, false); await wait(1.4); await shot("treating"); w.medic.stop_all(); await wait(0.2)
	hud.status.visible = true; await wait(0.2); await shot("team_status"); hud.fold()
	w.pings.sv_ping(3, o + Vector2(2, 1)); w.pings.cl_ping(2, 2, o + Vector2(-1.5, 1)); hud.wheel._at = o; hud.wheel._by = "ping"; hud.wheel._t = 0.0; Input.action_press("ping"); await wait(0.6); hud.wheel.pick = 3; await shot("wheel"); hud.wheel.fold(); Input.action_release("ping"); await wait(0.3)
	w._vit[2].hp = 0.0; w._vit[2].down = true; w._push_vitals(); await wait(1.6); await shot("revive"); w.cl_left(2)
	var z := w.horde.spawn(0, 0); z.entry = -1; z.pos = o + Vector2(0.9, 0); z.stun = 99.0; z.speed = 0.0; await wait(0.4); p.aim_yaw = PI / 2; await wait(0.2); await shot("kick_small")
	w.horde.list.clear(); w.hview.clear(); z = w.horde.spawn(3, 0); z.entry = -1; z.pos = o + Vector2(1.0, 0); z.stun = 99.0; z.speed = 0.0; await wait(0.5); await shot("kick_heavy"); w.horde.list.clear(); w.hview.clear()
	w.cl_furn_new({"id": 900, "type": "cabinet", "c": Room.cell_of(o + Vector2(0.9, 0)) - Vector2i(0, 0), "rot": 0, "toppled": false, "hp": 620.0}); p.teleport(o + Vector2(0.15, 0)); p.aim_yaw = PI / 2; await wait(0.5); await shot("cabinet_near")
	p._take(900); await wait(0.5); await shot("held"); p.grab = -1; w.cl_furn_gone(900)
	Ui.pad = true; await wait(0.3); await shot("hints_pad"); Ui.pad = false

func _training() -> void:
	Save.off = false; Save.use("user://sheet.cfg"); Save.rename("Kim"); m._go("training"); await wait(0.3); await shot("invite"); m._shut()
	m._invite(true); await wait(0.3); await shot("certificate"); m._shut()
	for i in 7:
		m._train(i); await wait(1.6); await shot("training_%d" % (i + 1))
		if i == 0: m._pause(true); await wait(0.2); await shot("training_pause"); m._pause(false)
		m._back(""); await wait(0.2)
	Save.off = true
	for f in ["user://sheet.cfg", "user://sheet.cfg.bak", "user://sheet_staff.cfg", "user://sheet_staff.cfg.bak"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(f))

## Screens reached from the menu.
func _more() -> void:
	if wants("controls"):
		m._go("settings"); m.page.tabs[1].pressed.emit(); await wait(0.2); await shot("controls_keys")
		m.page.tabs[2].pressed.emit(); await wait(0.2); await shot("controls_pad")
		var b: Bindings = m.page.find_children("*", "Bindings", true, false)[-1]; b.listen("kick", 0); await wait(0.1); await shot("controls_listen"); b.got("joy:0"); await wait(0.1); await shot("controls_taken"); b._new = ""; b._close(); m._shut()
	if wants("story"):
		m._go("handbook"); m.page.tabs[2].grab_focus(); await wait(0.2); await shot("story"); m._shut()
	for n: String in ["team", "handbook", "settings"]:
		if wants(n):
			m._go(n); await wait(0.2); await shot(n); m._shut()
	if wants("film"):
		if Film.there(): m._film(); await wait(9.0); await shot("film"); m._shut()
		var had := Film.media; Film.media = {}; m._film(); await wait(0.3); await shot("film_paper"); m._shut(); Film.media = had
	if wants("locker"):
		m._open_locker(); await wait(0.4); await shot("locker"); m.locker.buttons[DB.weapon("launcher")].grab_focus(); await wait(0.3); await shot("locker_shut")
		m.locker._finds(); await wait(0.1); m.locker._list.get_child(9).grab_focus(); await wait(0.4); await shot("locker_finds"); m.locker.closed.emit(); await wait(0.1)
	if wants("directory"):
		m._go("directory"); await wait(1.0); await shot("directory_new"); m.page.rows.ceo.grab_focus(); await wait(0.2); await shot("directory_shut"); m._shut()
		Save.best("best_floor", 9); m._go("directory"); m.page.rows.janitor.grab_focus(); await wait(0.1); m.page._acts[2].pressed.emit(); await wait(1.1); await shot("directory")
		m.page.rows.manager.grab_focus(); m.page._acts[2].pressed.emit(); await wait(1.4); await shot("directory_acid"); m.page.rows.ceo.grab_focus(); await wait(0.5); await shot("directory_ceo"); m._shut()
	if wants("register"):
		m._open_register(false); await wait(0.2); await shot("register_new"); m.register.field.text = "Morgan"; m.register._sign()
		for n in ["Sam from Payroll", "WWWWWWWWWWWWWWWW"]: Save.hire(n); Save.add_points(5200); Save.add("runs", 14); Save.best("best_floor", 6); Save.add("seconds", 40210)
		m._open_register(false); await wait(0.2); await shot("register"); m.register.leave(); await wait(0.1); await shot("menu_named")
		Save.choose(1)
	if wants("profile"):
		m._open_profile(); await wait(0.2); await shot("profile_new"); m._close_profile()
		Save.add_points(13250); Save.add("runs", 21); Save.add("floors", 48); Save.best("best_floor", 7); Save.add("zombies", 9120); Save.best("best_streak", 63); Save.add("seconds", 52300); Save.serve("p02_curling"); Save.serve("smg"); Save.set_benefits([1, 0, 1, 0]); m._home()
		m._open_profile(); await wait(0.2); await shot("profile"); m._close_profile()
