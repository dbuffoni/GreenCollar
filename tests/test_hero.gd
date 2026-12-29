extends SceneTree
## Personaggi giocabili: file completi, stesse ossa e animazioni per tutti, altezza giusta, armi in mano, scelta dal menu. Con un argomento salva le foto.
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
		ok(names == bones, "%s: stesse %d ossa" % [h.name, names.size()])
		ok(Array(a.get_animation_list()) == clips and Array(x.get_animation_list()) == extra, "%s: %d animazioni" % [h.name, clips.size() + extra.size()])
		var top := 0.0
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			top = maxf(top, (m.global_transform * m.get_aabb()).end.y)
		ok(absf(top - TALL[h.id]) < 0.05, "%s: alto %.2f m" % [h.name, top])
		var sockets := ["hand_r", "back"].filter(func(s: String) -> bool: return n.find_child("socket_" + s, true, false) == null)
		ok(sockets.is_empty(), "%s: agganci per le armi" % h.name)
		n.free()
	Save.off = true
	var main: Node = load("res://src/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	Save.off = true
	Save.set_option("personaggio", "marine")
	await shot("menu")
	main._who.pressed.emit()
	await create_timer(0.3).timeout
	ok(main.picker != null and not main.menu.visible and main.picker.focus == 0, "la scelta si apre sul personaggio in uso")
	await press(KEY_RIGHT); await press(KEY_RIGHT)
	ok(main.picker.focus == 2, "le frecce spostano la scelta")
	await shot("scelta")
	await press(KEY_ESCAPE)
	ok(main.picker == null and main.menu.visible and main.my_hero() == 0, "Esc non cambia nulla")
	main._pick()
	await create_timer(0.1).timeout
	await press(KEY_RIGHT); await press(KEY_ENTER)
	ok(main.picker == null and main.my_hero() == 1 and main._who.text.contains(DB.HEROES[1].name), "Invio sceglie e la scelta resta")
	main._solo()
	await create_timer(0.4).timeout
	ok(main.world.me().hero == 1, "in partita c'è il personaggio scelto")
	ok(main.world.me()._gun != null and main.world.me()._tree.active, "arma in mano e animazioni attive")
	for i in range(2, 5): main.world.cl_spawn(i, (i - 1) % DB.HEROES.size())      # gli altri come arrivano dalla rete
	await create_timer(0.3).timeout
	ok(main.world.players.size() == 4 and main.world.players.values().map(func(p: Player) -> int: return p.slot) == [0, 1, 2, 3], "quattro in squadra, un anello diverso a testa")
	await shot("squadra")
	Save.set_option("personaggio", "marine")
	print("RISULTATO: ", "tutto ok" if fails == 0 else "%d errori" % fails)
	main.queue_free()
	await process_frame
	quit(fails)
