extends SceneTree
## Gadgets seen: final forms in hand, and the effects that stay on screen. Usage: $GODOT --windowed --disable-vsync --resolution 1280x720 --path . -s res://tests/gadget_sheet.gd -- FOLDER forms|effects
const W := 420
const H := 320
var w: World
var p: Player
var o: Vector2


class Still extends Bot:
	func think(_dt: float) -> Dictionary:
		return {"move": Vector2.ZERO, "fire": false, "fire_just": false, "sprint": false, "use": false, "use_just": false, "rotate": false, "topple": false, "reload": false, "trap": false, "ability": false, "aim": PI / 2}


func wait(s: float) -> void:
	await create_timer(s).timeout


func zed(at: Vector2, hp := 9000.0) -> Horde.Z:
	var z := w.horde.spawn(0, 0)
	z.pos = o + at; z.entry = -1; z.hp = hp; z.max_hp = hp; z.stun = 99.0
	return z


func arm(id: String, have: Dictionary) -> void:
	p.main = DB.weapon(id); p.weapon = p.main
	w.gadgets.owned[1] = have; w.gadgets._mount(1)
	w.arsenal.kit[1] = {"main": p.main, "ammo": [99, 99]}; p.ammo[p.main] = [99, 99]
	w.horde.list.clear(); w.horde.allies.clear(); w.zones.clear()


func fire(d := Vector2(1, 0)) -> void:
	var dirs := PackedVector2Array()
	for k in DB.WEAPONS[p.main].pellets: dirs.append(d.normalized())
	w.arsenal.kit[1].ammo = [99, 99]
	w.sv_fire(p.main, o, dirs)


func snap(zoom: float) -> Image:
	await RenderingServer.frame_post_draw
	var i := root.get_texture().get_image(); i.convert(Image.FORMAT_RGB8)
	var c := w.cam.unproject_position(Vector3(o.x + (0.35 if zoom > 2 else 2.0), 1.0, o.y)) * Vector2(i.get_size()) / root.get_visible_rect().size
	var s := Vector2i(int(W / zoom * 2), int(H / zoom * 2))
	i = i.get_region(Rect2i(Vector2i(c) - s / 2, s)); i.resize(W, H, Image.INTERPOLATE_LANCZOS)
	return i


func _initialize() -> void:
	root.unfocusable = true
	Save.off = true; seed(5)
	var out: String = OS.get_cmdline_user_args()[0]
	var main: Node = load("res://src/main.tscn").instantiate(); root.add_child(main); await process_frame
	main._solo(); await wait(0.3)
	w = main.world; w.god = true; p = w.me(); p.bot = Still.new(p); w.phase_t = -900.0
	for id in w.room.furn.keys(): w.cl_furn_gone(id)
	for id in w.items.keys(): w.cl_item_gone(id)
	o = Vector2(3, 3)
	for y in range(6, w.room.h - 6):
		if w.room.ray(Vector2(3, y * 0.5 + 0.25), Vector2.RIGHT, 9.0) > 6.0: o = Vector2(3, y * 0.5 + 0.25); break
	p.teleport(o); w.fx.shake = 0.0; root.scaling_3d_scale = 1.0
	await wait(0.6)
	var a := Image.create(W * 4, H * 3, false, Image.FORMAT_RGB8)
	var k := 0
	var size := w.cam.size
	w.cam.size = size / 5.0
	for id: String in Gadgets.LIST if OS.get_cmdline_user_args()[1] == "forms" else {}:
		arm(id, {Gadgets.LIST[id][3].id: 1}); await wait(0.35)
		a.blit_rect(await snap(2.01), Rect2i(0, 0, W, H), Vector2i(k % 4 * W, k / 4 * H)); k += 1
	if k > 0:
		a.save_png(out + "/forms.png")
		quit()
		return
	w.cam.size = size
	k = 0
	for id: String in ["mines", "storm", "party", "tape", "barricade", "beam", "orbs", "evergreen", "allies", "puddles", "suction", "blackout"]:
		print(id, " ", Time.get_ticks_msec())
		await stage(id)
		a.blit_rect(await snap(1.4), Rect2i(0, 0, W, H), Vector2i(k % 4 * W, k / 4 * H)); k += 1
	a.save_png(out + "/effects.png")
	quit()


func stage(id: String) -> void:
	match id:
		"storm":
			arm("smg", {"storm": 1}); zed(Vector2(1.5, 0.5))
			for i in 26: fire(); await wait(0.05)
		"party":
			arm("shotgun", {"party": 1}); zed(Vector2(2, 0)); zed(Vector2(2.5, 0.6))
			for i in 3: fire()
			await wait(0.06)
		"tape":
			arm("crossbow", {"tape": 1}); w.zones.add("tape", o + Vector2(3, -1.6), {"b": o + Vector2(2, 2.5)}); await wait(0.3)
		"barricade":
			arm("nailgun", {"loose": 1, "human": 1})
			w.zones.add("pins", o + Vector2(1.3, 0.8)); w.zones.add("pins", o + Vector2(3.4, -0.4))
			zed(Vector2(2.4, 0))
			for i in 5: fire()
			await wait(0.1)
		"beam":
			arm("sniper", {"printer": 1}); zed(Vector2(3, 0.2)); fire(); await wait(0.4)
		"orbs":
			arm("tesla", {"strip": 1})
			for i in 3: zed(Vector2(1.6 + i, i * 0.8 - 0.8), 5); fire(Vector2(1.6 + i, i * 0.8 - 0.8))
			await wait(0.3)
		"evergreen":
			arm("flamer", {"evergreen": 1}); zed(Vector2(4.6, 1.2))
			for i in 3: zed(Vector2(1.8 + i * 0.6, i * 0.4 - 0.4), 1)
			for i in 14: fire(); await wait(0.05)
		"allies": await wait(1.6)
		"puddles":
			arm("flamer", {"spilled": 2})
			for i in 5: w.gadgets.kits[1]._spill = 0.0; fire(Vector2(1, i * 0.25 - 0.5))
			await wait(0.7)
		"mines":
			arm("launcher", {"office": 2})
			for i in 3: w.zones.add("mine", o + Vector2(1.5 + i, i * 0.7 - 0.7))
			await wait(0.2)
		"suction":
			arm("launcher", {"hands": 1}); zed(Vector2(3, 0))
			for i in 6: zed(Vector2(3, 0) + Vector2.from_angle(i) * 1.8)
			fire(); await wait(0.4)
		"blackout":
			arm("tesla", {"blackout": 1})
			for i in 6: zed(Vector2(2, 0) + Vector2.from_angle(i) * 1.3)
			w.gadgets.kits[1]._shots = 9; fire(); await wait(0.05)
