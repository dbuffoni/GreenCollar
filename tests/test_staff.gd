extends SceneTree
## Azioni speciali degli zombie, una per una, in una partita vera senza grafica. -- <nome>...
## Con finestra, --fixed-fps 60 e foto=foglio.png salva anche un fotogramma ogni 0,3 s, una striscia per zombie.
var fails := 0
var w: World
var h: Horde
var p: Player
var photo := ""
var step := 18
var zoom := 4.6
var shots: Array[Image] = []
var strips: Array[Image] = []


func ok(c: bool, m: String) -> void:
	print("  ok   " if c else "  FAIL ", m)
	if not c:
		fails += 1


func _initialize() -> void:
	var m: Node = load("res://src/main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	Save.off = true
	m._solo()
	await create_timer(0.2).timeout
	w = m.world
	h = w.horde
	p = w.me()
	p.set_process_input(false)
	for t in OS.get_cmdline_user_args():
		if t.begins_with("zoom="):
			zoom = float(t.trim_prefix("zoom="))
			continue
		if t.begins_with("passo="):                     # fotogrammi fra una foto e l'altra
			step = int(t.trim_prefix("passo="))
			continue
		if t.begins_with("foto="):
			photo = t.trim_prefix("foto=")
			_film()
			continue
		await _case(t)
		if photo:
			var row := Image.create(300 * 12, 260, false, Image.FORMAT_RGB8)
			for k in mini(12, shots.size()):
				row.blit_rect(shots[k], Rect2i(0, 0, 300, 260), Vector2i(k * 300, 0))
			strips.append(row)
			shots.clear()
	if photo:
		var sheet := Image.create(1800, 520 * strips.size(), false, Image.FORMAT_RGB8)
		for r in strips.size():
			sheet.blit_rect(strips[r], Rect2i(0, 0, 1800, 260), Vector2i(0, r * 520))
			sheet.blit_rect(strips[r], Rect2i(1800, 0, 1800, 260), Vector2i(0, r * 520 + 260))
		sheet.save_png(photo)
	print("RISULTATO: ", "tutto ok" if fails == 0 else "%d errori" % fails)
	quit(1 if fails else 0)


## Telecamera sua: stessa inclinazione del gioco, a metà fra zombie e giocatore.
func _film() -> void:
	root.unfocusable = true
	for n in root.find_children("*", "CanvasLayer", true, false):
		n.visible = false
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = zoom
	root.add_child(cam)
	var f := 0
	while true:
		await process_frame
		if h.list.is_empty():
			continue
		var m := h.list[0].pos
		if m.distance_to(p.pos) < 5.0:
			m = (m * 1.4 + p.pos * 0.6) / 2.0
		cam.global_basis = w.cam.global_basis
		cam.global_position = Vector3(m.x, 0.9, m.y) + cam.global_basis.z * 30.0
		cam.current = true
		f += 1
		if f % step == 0 and shots.size() < 12:
			await RenderingServer.frame_post_draw
			var im := root.get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			var q := Vector2i(int(im.get_height() * 300 / 260.0), im.get_height())
			im = im.get_region(Rect2i((im.get_size() - q) / 2, q))
			im.resize(300, 260)
			shots.append(im)


func _type(id: String) -> int:
	return DB.ZOMBIES.find_custom(func(d: Dictionary) -> bool: return d.id == id)


## Stanza vuota al centro, un solo zombie già dentro, giocatore a distanza data.
func _stage(id: String, dist: float) -> Horde.Z:
	for z in h.list.duplicate():
		h.stop_act(z)
	h.list.clear()
	w.hview.clear()
	w.staff.clear()
	for f in w.room.furn.keys():
		w.cl_furn_gone(f)
	for t in w.traps.keys():
		w.cl_trap_fire(t, true, Vector2.ZERO)
	w.traps.clear()
	h.bodies.clear()
	w.phase = World.P.SIEGE
	w.phase_t = 1.0
	w._spawn = -9999.0
	w._vit[1] = w._vit[1].duplicate()
	w._vit[1].hp = 100.0
	w._vit[1].down = false
	w.doors.clear()
	for k in w.room.entries.size():
		w.doors.append(9999.0)
	var spot := Vector2.ZERO                            # il tratto libero più lungo
	for y in range(2, w.room.h - 2):
		for x in range(2, w.room.w - 2):
			var q := Room.center(Vector2i(x, y))
			if spot == Vector2.ZERO and w.room.fits(q, 0.9) and w.room.gap(q, Vector2.RIGHT, 7.0) >= 6.4 and w.room.gap(q + Vector2(0, 0.9), Vector2.RIGHT, 7.0) >= 6.4:
				spot = q
	p.pos = spot + Vector2(dist, 0)
	var z := h.spawn(_type(id), 0)
	z.entry = -1
	z.pos = spot
	z.state = Horde.S.CHASE
	z.act_cd = 0.0
	z.next_pause = 99.0
	z.pause = 0.0
	return z


func _until(f: Callable, secs: float) -> bool:
	var t := 0.0
	while t < secs:
		if f.call():
			return true
		await physics_frame
		t += 1.0 / 60.0
	return false


func _case(id: String) -> void:
	print(id)
	match id:
		"junior":
			var z := _stage(id, 5.0)
			var c := Room.cell_of(z.pos) + Vector2i(3, -1)
			var fid := 900
			w.cl_furn_new({"id": fid, "type": "desk", "c": c, "rot": 1, "toppled": false, "hp": 420.0})
			w.horde.mark_dirty()
			z.speed = 2.0
			z.act_cd = 99.0
			z.pos = Vector2(c.x * Room.CELL - 0.35, z.pos.y)
			await physics_frame
			await physics_frame
			z.act_cd = 0.0
			ok(await _until(func() -> bool: return h.leaping(z), 1.5), "davanti alla scrivania salta")
			ok(await _until(func() -> bool: return not h.leaping(z) and z.pos.x > w.room.area_of(w.room.furn[fid]).end.x, 1.5), "atterra dall'altra parte")
			ok(w.room.fits(z.pos, Room.BODY - 0.03), "non atterra dentro un mobile")
		"janitor":
			var z := _stage(id, 4.5)
			w.cl_furn_new({"id": 901, "type": "chair", "c": Room.cell_of(z.pos) + Vector2i(0, 1), "rot": 0, "toppled": false, "hp": 45.0})
			ok(await _until(func() -> bool: return w.staff.lifts.has(z.id), 1.0) and not w.room.furn.has(901), "solleva la sedia, che sparisce dal pavimento")
			ok(await _until(func() -> bool: return w._vit[1].hp < 99.0, 4.0), "la lancia e colpisce chi sta fermo")
			z = _stage(id, 4.5)
			w.cl_furn_new({"id": 902, "type": "chair", "c": Room.cell_of(z.pos) + Vector2i(0, 1), "rot": 0, "toppled": false, "hp": 45.0})
			await _until(func() -> bool: return w.staff.lifts.has(z.id), 1.0)
			h.damage(z, 9999.0, Vector2.RIGHT, 0.0)
			await create_timer(1.0).timeout
			ok(w.staff.lifts.is_empty() and w._vit[1].hp > 99.0, "se muore prima, la sedia cade e non colpisce")
		"manager":
			var z := _stage(id, 2.0)
			ok(await _until(func() -> bool: return w.staff.pools.size() == 1, 2.0), "vomita una pozza")
			z.pos = p.pos + Vector2(-6, 0)
			z.stun = 5.0
			var before: float = w._vit[1].hp
			await create_timer(1.0).timeout
			ok(w._vit[1].hp < before - 3.0, "l'acido brucia chi ci resta dentro")
			ok(await _until(func() -> bool: return w.staff.pools.is_empty(), 7.0), "la pozza si asciuga")
		"director":
			var z := _stage(id, 6.0)
			var o: Array[Horde.Z] = []
			for i in 5:
				var q := h.spawn(0, 0)
				q.entry = -1
				q.pos = z.pos + Vector2(0.6 + i * 0.6, 0.9)
				q.act_cd = 99.0
				o.append(q)
			ok(await _until(func() -> bool: return o.all(func(q: Horde.Z) -> bool: return q.burst > 1.0), 2.5), "la chiamata aizza chi le sta vicino")
		"ceo":
			var z := _stage(id, 5.0)
			ok(await _until(func() -> bool: return p.sacked > 0.0 and h.focus == 1 and h.focus_t > 0.0, 2.5), "licenzia il giocatore: l'orda punta su di lui")
			z.hp = z.max_hp * 0.4
			z.act_cd = 0.0
			var was := z.speed
			ok(await _until(func() -> bool: return z.speed > was * 1.2, 4.0), "a metà vita s'infuria e accelera")
		"guard":
			var z := _stage(id, 6.0)
			w.staff.shots = 0
			var yaws := {}
			var seen := {"n": 0}
			var watch := func() -> bool:
				z.act_cd = minf(z.act_cd, 0.1)
				z.pos = p.pos + Vector2(-6, 0)
				w._vit[1].hp = 100.0
				if w.staff.shots > seen.n:
					seen.n = w.staff.shots
					yaws[int(rad_to_deg(z.yaw) / 12.0)] = true
				return z.ammo <= 0
			ok(await _until(watch, 25.0), "scarica gli 8 colpi")
			ok(w.staff.shots == DB.GUARD_AMMO, "un proiettile per colpo (%d)" % w.staff.shots)
			ok(yaws.size() >= 3, "non mira: spara in %d direzioni diverse" % yaws.size())
			var gv: HordeView.V = w.hview.items.get(z.id)
			var gm: AABB = w.hview._gun_xf * w.hview._guns.multimesh.mesh.get_aabb()
			ok(gv != null and gm.position.z < -0.1 and gm.end.z < 0.08, "la canna sta lungo -Z del socket, dove partono i colpi")
			ok(await _until(func() -> bool: return z.state == Horde.S.CHASE and z.act <= 0.0, 4.0), "a secco torna a inseguire")
			z = _stage(id, 9.0)
			var v := h.spawn(0, 0)
			v.entry = -1
			v.stun = 99.0
			var hp := v.hp
			var near := func() -> bool:
				z.act_cd = minf(z.act_cd, 0.1)
				z.ammo = 8
				var a := z.yaw + w.hview.arm_yaw(z.id)
				v.pos = z.pos + Vector2(sin(a), cos(a)) * 0.9
				w._vit[1].hp = 100.0
				return v.hp < hp
			ok(await _until(near, 12.0), "colpisce anche gli altri zombie")
		"developer":
			var z := _stage(id, 6.0)
			w.cl_trap(700, _type_trap("electric"), Room.cell_of(z.pos) + Vector2i(4, 0), 0)
			ok(await _until(func() -> bool: return z.act > 0.0, 5.0), "raggiunge la trappola e ci lavora")
			ok(z.hp == z.max_hp, "la corrente non la ferisce")
			ok(await _until(func() -> bool: return not w.traps.has(700), 4.0), "la disattiva")
			z = _stage(id, 6.0)
			w.cl_trap(701, _type_trap("electric"), Room.cell_of(z.pos) + Vector2i(3, 0), 0)
			await _until(func() -> bool: return z.act > 0.0, 5.0)
			h.damage(z, 9999.0, Vector2.RIGHT, 0.0)
			await create_timer(0.5).timeout
			ok(w.traps.has(701), "se la uccidi prima, la trappola resta")
		"accountant":
			var z := _stage(id, 0.9)
			ok(await _until(func() -> bool: return p.held == z.id, 2.0), "afferra")
			var a := p.pos
			p.vel = Vector2.ZERO
			var before: float = w._vit[1].hp
			await create_timer(1.2).timeout
			ok(p.pos.distance_to(a) < 0.05 and w._vit[1].hp < before - 3.0, "bloccato, e fa male")
			h.damage(z, 60.0, Vector2.RIGHT, 0.0)
			await physics_frame
			await physics_frame
			ok(p.held == 0 and z.stun > 0.0, "a colpi si molla")
			z = _stage(id, 0.9)
			await _until(func() -> bool: return p.held == z.id, 2.0)
			w._vit[1].hp = 1000.0
			ok(await _until(func() -> bool: return p.held == 0, DB.HOLD.secs + 0.6), "la presa finisce comunque")
			z = _stage(id, 0.9)
			await _until(func() -> bool: return p.held == z.id, 2.0)
			h.damage(z, 9999.0, Vector2.RIGHT, 0.0)
			ok(p.held == 0, "uccisa, libera subito")
		"cleaner":
			var z := _stage(id, 3.0)
			ok(await _until(func() -> bool: return w.staff.pools.size() == 1, 2.5), "bagna il pavimento")
			ok(w.staff.slippery(w.staff.pools.values()[0].pos), "sul bagnato si scivola")
			var at: Vector2 = w.staff.pools.values()[0].pos
			var v := h.spawn(0, 0)
			v.entry = -1
			v.pos = at + Vector2(0.9, 0.3)
			v.stun = 9.0
			v.hp = 1000.0
			z.pos = at + Vector2(-0.5, 0)
			z.stun = 9.0
			w.cl_trap(702, _type_trap("electric"), Room.cell_of(at) + Vector2i(-2, 0), 0)
			ok(await _until(func() -> bool: return v.hp < 1000.0, 2.5), "la corrente passa dall'acqua agli zombie")
		"clerk":
			var z := _stage(id, 3.0)
			await create_timer(1.0).timeout
			ok(z.act <= 0.0 and z.pos.distance_to(p.pos) < 2.9, "nessuna azione speciale: insegue e basta")


func _type_trap(id: String) -> int:
	return DB.TRAPS.find_custom(func(d: Dictionary) -> bool: return d.id == id)
