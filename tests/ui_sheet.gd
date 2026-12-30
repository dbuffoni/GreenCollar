extends SceneTree
## Photographs every screen of the interface, to check texts and layout. Needs a window.
## Usage: $GODOT --path . --windowed --disable-vsync --resolution 1280x720 -s res://tests/ui_sheet.gd -- FOLDER [screen ...]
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
	want = a.slice(1)
	m = load("res://src/main.tscn").instantiate()
	root.add_child(m)
	await wait(0.6)
	if wants("menu"): await shot("menu")
	if wants("picker"):
		m._pick(); await wait(1.5); await shot("picker"); m._unpick(); await wait(0.2)
	await _more()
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
		siege("shift", 20.0); m.get_node("Hud").help.visible = true; await wait(0.3); await shot("help"); m.get_node("Hud").help.visible = false
	var l := func(s: String) -> int: return Perks.index(s)
	if wants("cards"):
		table([l.call("dash"), l.call("tough"), l.call("combo")] as Array[int], 0); await wait(0.4); await shot("cards_down")
		table([l.call("turret"), l.call("tough"), l.call("combo")] as Array[int], 2); await wait(0.4); await shot("cards_up")
		p.active = l.call("adren"); w.sv_pick(0); await wait(0.4); await shot("cards_swap")
		w.sv_swap(false)
		table([l.call("shock"), l.call("thorns"), l.call("crush")] as Array[int], 3); await wait(0.4); await shot("cards_long")
	if wants("shop"):
		w.gadgets.open[1] = false; w.rpc("cl_phase", World.P.CLEAR, 100.0, true)
		w.gadgets.vouchers[1] = 2; w.gadgets.owned[1] = {"laser": 2, "bands": 1}
		w.gadgets.cl_shop(true, 30.0); await wait(0.5); await shot("shop"); w.gadgets.cl_shop(false, 0.0)
	if wants("fallen"):
		w.rpc("cl_phase", World.P.SIEGE, 133.0, false); w.rpc("cl_phase", World.P.OVER, 133.0, false); await wait(0.6); await shot("fallen")
	if wants("roof"):
		w.new_room(10); await wait(0.2); w.rpc("cl_phase", World.P.SIEGE, 100.0, true); w.rpc("cl_phase", World.P.WIN, 100.0, true); await wait(0.6); await shot("roof")
	quit()

## Screens reached from the menu.
func _more() -> void:
	if wants("story"):
		m._go("handbook"); m.page.tabs[2].grab_focus(); await wait(0.2); await shot("story"); m._shut()
	for n: String in ["team", "handbook", "settings"]:
		if wants(n):
			m._go(n); await wait(0.2); await shot(n); m._shut()
	if wants("film") and Film.there():
		m._film(); await wait(9.0); await shot("film"); m._shut()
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
