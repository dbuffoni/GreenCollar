extends SceneTree
## Catalogo e revisione dei personaggi. Senza argomenti: controlli senza grafica. Con finestra e -- cartella Z04.A32@0.4 …: foto vere.
## foglio=Z04 mette in un'immagine sola tutte le animazioni di quel personaggio, a metà gesto.
var fails := 0
func ok(c: bool, m: String) -> void:
	print(("  ok   " if c else "  FAIL ") + m)
	if not c: fails += 1

func key(k: Key) -> void:
	for d in [true, false]:
		var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = d
		Input.parse_input_event(e)
	await process_frame
	await process_frame

func _initialize() -> void:
	var m: Node = load("res://src/main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	Save.off = true
	var args := OS.get_cmdline_user_args()
	m._dev(true)
	m._review()
	var r: Review = m.review
	if not args.is_empty():
		Review.folder = args[0]
		await photos(r, args.slice(1))
		quit()
		return
	var seen := {}
	var bad := []
	for b: String in Catalog.bodies():
		var baked: Dictionary = r._hv.bodies[b].clips
		for c: String in Catalog.clips(b):
			var k := Catalog.code(b, c)
			if seen.has(k) or Catalog.find(k) != [b, c]: bad.append(k)
			seen[k] = 1
			if not baked.has(c) or Catalog.title(b, c) == "" or Catalog.text(b, c).length() < 10: bad.append(k)
		for c: String in baked:
			if not Catalog.clips(b).has(c): bad.append(b + "/" + c)
	for z in DB.ZOMBIES:
		if z.body != "" and not Catalog.PEOPLE.has(z.body): bad.append(z.body)
	ok(bad.is_empty(), "%d codici univoci, ognuno con nome e descrizione, nessuna animazione fuori catalogo %s" % [seen.size(), bad])
	ok(FileAccess.get_file_as_string("res://CATALOGO.md") == Catalog.markdown(), "CATALOGO.md è aggiornato (altrimenti: tools/catalogo.gd)")
	bad = []
	for b: String in Catalog.bodies():                   # chi inciampa è spostato dal server: la clip deve restare sul posto
		var h: HordeBody = load("res://assets/characters/staff/%s.res" % b)
		for c in ["trip", "trip_fall"]:
			for f in int(h.clips[c][1] * 30.0):
				var o: int = (int(h.clips[c][0]) + f) * 12
				if Vector2(h.hand[o + 3], h.hand[o + 11]).length() > 1.1: bad.append(Catalog.code(b, c))
	ok(bad.is_empty(), "l'inciampo resta sul posto %s" % [bad])
	bad = []
	r.sound = true
	for b: String in Catalog.bodies():
		for c: String in Catalog.clips(b):
			r.pick(b, c)
			r.playing = true
			var lap := (r.length() / r.rate() + 1.0)
			for i in 12: r._process(lap / 10.0)
			if not (r.t >= 0.0 and r.t <= r.length()) or r._v.clip != c: bad.append(Catalog.code(b, c))
			if r._hv.bodies[b].n != 1: bad.append("non disegnato " + Catalog.code(b, c))
	ok(bad.is_empty(), "tutte le animazioni scorrono con i loro oggetti %s" % [bad])
	r.pick("z08_janitor", "act")
	r.seek(1.0)
	var a := r._set.get_child(-1).position as Vector3
	r.seek(2.2)
	r.seek(1.0)
	ok(a == r._set.get_child(-1).position, "stesso istante, stessa scena, anche tornando indietro")
	r.pick("z08_janitor", Catalog.clips("z08_janitor").back())
	await key(KEY_DOWN)
	ok(r.clip == "idle" and r.body == "z08_janitor", "giù: animazione successiva, dall'ultima si ricomincia")
	await key(KEY_PAGEDOWN)
	ok(r.body == "z09_cleaner", "pag giù: personaggio successivo")
	await key(KEY_RIGHT)
	ok(not r.playing, "frecce: un fotogramma alla volta, in pausa")
	await key(KEY_ESCAPE)
	await process_frame
	ok(m.review == null and m.dev.visible, "Esc torna alla modalità sviluppatore")
	await key(KEY_ESCAPE)
	ok(m.menu.visible and not m.dev.visible, "Esc torna al menu")
	print("RISULTATO: ", "tutto ok" if fails == 0 else "%d errori" % fails)
	Sfx.silence()
	await create_timer(0.2).timeout
	quit(fails)

func photos(r: Review, list: Array) -> void:
	root.unfocusable = true
	for a: String in list:
		if a.begins_with("passi=") or a.begins_with("impatti="):      # tutte le andature comuni, o gli impatti: cinque istanti l'una
			var b: String = Catalog.find(a.get_slice("=", 1) + ".A01")[0]
			var gs: Array = Gait.SPEED.keys() if a.begins_with("passi=") else Catalog.HITS.keys()
			var big := Image.create(10 * 240, ceili(gs.size() / 2.0) * 200, false, Image.FORMAT_RGB8)
			r.view(2)
			r._pitch = 0.2
			for i in gs.size():
				r.pick(b, gs[i])
				r.playing = false
				for k in 5:
					r.seek(r.length() * k / (5.0 if r.loops() else 4.05))
					var im := Image.load_from_file(await r.photo(Review.folder.path_join("_t.png")))
					im.convert(Image.FORMAT_RGB8)
					if k > 0: im = im.get_region(Rect2i(im.get_width() / 2 - im.get_height() * 6 / 10, 0, im.get_height() * 12 / 10, im.get_height()))
					else: im = im.get_region(Rect2i(0, 0, im.get_height() * 12 / 10, im.get_height()))
					im.resize(240, 200)
					big.blit_rect(im, Rect2i(0, 0, 240, 200), Vector2i((i % 2 * 5 + k) * 240, i / 2 * 200))
			DirAccess.remove_absolute(Review.folder.path_join("_t.png"))
			big.save_png(Review.folder.path_join(a.replace("=", "_") + ".png"))
			continue
		if a.begins_with("foglio="):
			var at := Catalog.find(a.trim_prefix("foglio=") + ".A01")
			var cs := Catalog.clips(at[0])
			var sheet := Image.create(5 * 480, ceili(cs.size() / 5.0) * 270, false, Image.FORMAT_RGB8)
			for i in cs.size():
				r.pick(at[0], cs[i])
				r.playing = false
				r.seek(r.length() * 0.5)
				var f: String = await r.photo(Review.folder.path_join("_t.png"))
				var im := Image.load_from_file(f)
				im.convert(Image.FORMAT_RGB8)
				im.resize(480, 270)
				sheet.blit_rect(im, Rect2i(0, 0, 480, 270), Vector2i(i % 5 * 480, i / 5 * 270))
			DirAccess.remove_absolute(Review.folder.path_join("_t.png"))
			sheet.save_png(Review.folder.path_join(a.trim_prefix("foglio=") + ".png"))
			continue
		var at := Catalog.find(a.get_slice("@", 0))
		r.pick(at[0], at[1])
		r.playing = false
		r.seek(float(a.get_slice("@", 1)))
		print("FOTO ", await r.photo())
