extends SceneTree
## Menu e pausa: da soli il gioco si ferma, si riprende, si torna al menu e si ricomincia. Con un argomento salva due foto.
var fails := 0
func ok(c: bool, m: String) -> void:
	print(("  ok   " if c else "  FAIL ") + m)
	if not c: fails += 1

func esc() -> void:
	for d in [true, false]:
		var e := InputEventKey.new(); e.physical_keycode = KEY_ESCAPE; e.keycode = KEY_ESCAPE; e.pressed = d
		Input.parse_input_event(e)
	await create_timer(0.15).timeout

func shot(n: String) -> void:
	if OS.get_cmdline_user_args().is_empty(): return
	await create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0] + n + ".png")

func _initialize() -> void:
	var m: Node = load("res://src/main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	Save.off = true
	await shot("menu")
	m._solo()
	var first: World = m.world
	m._solo()
	ok(m.world == first and m.find_children("*", "World", true, false).size() <= 1, "due clic su Gioca: una partita sola")
	await create_timer(0.4).timeout
	await esc()
	var t: float = m.world.phase_t
	await create_timer(0.3).timeout
	ok(paused and m.pause.visible and m.world.phase_t == t, "Esc ferma il gioco da soli")
	await shot("pausa")
	await esc()
	await create_timer(0.3).timeout
	ok(not paused and m.world.phase_t > t, "Esc riprende")
	await esc()
	m._back("x")
	ok(not paused and m.menu.visible and m.world == null, "torna al menu")
	await create_timer(0.2).timeout
	m._solo()
	await create_timer(0.4).timeout
	ok(m.world.phase_t > 0.1 and m.world.me() != null, "nuova partita dopo il menu")
	var z: int = Save.num("zombie"); var r: int = Save.num("partite")
	m.world.kills = 7
	m.world.cl_phase(World.P.OVER, 1.0, false); m.world.cl_phase(World.P.OVER, 1.1, false)
	ok(Save.num("zombie") == z + 7 and Save.num("partite") == r + 1, "i primati contano una volta sola")
	print("RISULTATO: ", "tutto ok" if fails == 0 else "%d errori" % fails)
	quit(fails)
