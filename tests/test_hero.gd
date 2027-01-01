extends SceneTree
## Playable characters: complete files, same bones and animations for all, right height, weapons in hand, choice from the menu. With an argument it saves the photos.
const TALL := {"marine": 1.8, "p02_curling": 1.72, "p03_recovery": 1.88, "p04_runner": 1.8}
var fails := 0
func ok(c: bool, m: String) -> void:
	print(("  ok   " if c else "  FAIL ") + m)
	if not c: fails += 1

func press(k: Key) -> void:
	for d in [true, false]:
		var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = d
		Input.parse_input_event(e)
	await create_timer(0.1).timeout

func shot(n: String) -> void:
	if OS.get_cmdline_user_args().is_empty(): return
	await create_timer(1.2).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0] + n + ".png")

func _initialize() -> void:
	root.unfocusable = true
	var bones := []; var clips := []; var extra := []
	for h in DB.HEROES:
		var at: String = "res://assets/characters/" + h.id
		var n: Node3D = load(at + ".glb").instantiate()
		root.add_child(n)
		var sk: Skeleton3D = n.find_children("*", "Skeleton3D", true, false)[0]
		var names := range(sk.get_bone_count()).map(func(i: int) -> String: return sk.get_bone_name(i)); names.sort()
		var a: AnimationLibrary = load(at + "_animations.tres"); var x: AnimationLibrary = load(at + "_extra.res")
		if bones.is_empty(): bones = names; clips = Array(a.get_animation_list()); extra = Array(x.get_animation_list())
		ok(names == bones, "%s: same %d bones" % [h.code, names.size()])
		ok(Array(a.get_animation_list()) == clips and Array(x.get_animation_list()) == extra, "%s: %d animations" % [h.code, clips.size() + extra.size()])
		var top := 0.0
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			top = maxf(top, (m.global_transform * m.get_aabb()).end.y)
		ok(absf(top - TALL[h.id]) < 0.05, "%s: %.2f m tall" % [h.code, top])
		var sockets := ["hand_r", "back"].filter(func(s: String) -> bool: return n.find_child("socket_" + s, true, false) == null)
		ok(sockets.is_empty(), "%s: weapon sockets" % h.code)
		n.free()
	Save.off = true
	var main: Node = load("res://src/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	Save.off = true
	Save.set_option("character", "marine")
	await shot("menu")
	main.portal.buttons.picker.pressed.emit()
	await create_timer(0.3).timeout
	ok(main.picker != null and not main.menu.visible and main.picker.focus == 0, "the choice opens on the current character")
	await press(KEY_RIGHT); await press(KEY_RIGHT)
	ok(main.picker.focus == 2, "arrows move the choice")
	await shot("choice")
	await press(KEY_ESCAPE)
	ok(main.picker == null and main.menu.visible and main.my_hero() == 0, "Esc changes nothing")
	main._pick()
	await create_timer(0.1).timeout
	await press(KEY_RIGHT); await press(KEY_ENTER)
	ok(main.picker == null and main.my_hero() == 1 and main.portal.buttons.picker.text.contains(L10n.of("hero", DB.HEROES[1].code)), "Enter chooses and the choice stays")
	main._solo()
	await create_timer(0.4).timeout
	ok(main.world.me().hero == 1, "the chosen character is in the game")
	ok(main.world.me()._gun != null and main.world.me()._tree.active, "weapon in hand and animations running")
	for i in range(2, 5): main.world.cl_spawn(i, (i - 1) % DB.HEROES.size(), [])      # the others as they arrive from the network
	await create_timer(0.3).timeout
	ok(main.world.players.size() == 4 and main.world.players.values().map(func(p: Player) -> int: return p.slot) == [0, 1, 2, 3], "four in the team, a different ring each")
	await shot("team")
	Save.set_option("character", "marine")
	print("RESULT: ", "all ok" if fails == 0 else "%d errors" % fails)
	main.queue_free()
	await process_frame
	quit(fails)
