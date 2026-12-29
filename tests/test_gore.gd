extends SceneTree
## Smembramento: frequenze per arma, regole, server e schermo d'accordo, costo.
var fails := 0
func ok(c: bool, m: String) -> void:
	print(("  ok   " if c else "  FAIL ") + m)
	if not c: fails += 1

func arena(seed_: int) -> Horde:
	var r := Room.new()
	r.w = 60; r.h = 40
	r.kind.resize(2400); r.reserved.resize(2400); r.owner_id.resize(2400); r.owner_id.fill(-1)
	r.entries = [{"side": 3, "at": 10, "pos": Vector2(0, 5.25), "dir": Vector2(1, 0), "type": "door", "open": true}]
	r.exit = {"side": 1, "at": 10, "pos": Vector2(30, 5.25), "dir": Vector2(-1, 0), "type": "exit", "open": false}
	var h := Horde.new(); h.rng.seed = seed_; h.gore_rng.seed = seed_; h.setup(r, 1)
	return h

func _initialize() -> void:
	var h := arena(1)
	var seen := {}
	var bad := 0
	var line := ""
	for w: Dictionary in DB.WEAPONS:
		var k := Gore.how(w)
		if k == "": continue
		var cuts := 0; var kills := 0; var hits := 0; var kinds := {}
		for i in 300:
			var z := h.spawn(0, 0); z.entry = -1; z.pos = Vector2(14, 10); z.yaw = -PI / 2 if i % 4 else PI / 2; z.state = Horde.S.CHASE
			var got := {}
			if i >= 200: z.hp = 400.0                      # i robusti reggono la mazza: anche loro devono reagire
			var f := func(_id: int, clip: String, part: int, _how: String, _s: float, _d: Vector2) -> void:
				if clip != "": kinds[clip] = 1; seen[clip] = 1
				if part: got["cut"] = true
				if part & Gore.HEAD and z.hp > 0.0: got["bad"] = true
			h.hurt.connect(f)
			for shot in 40:
				if z.hp <= 0.0: break
				hits += 1
				for p in w.pellets:
					if z.hp <= 0.0: break
					h.damage(z, w.dmg, Vector2.RIGHT, 0.0, 0.0, {"how": k, "off": h.rng.randf_range(-0.3, 0.3), "near": 2.0})
				z.react -= w.rate
			h.hurt.disconnect(f)
			if got.has("cut"): cuts += 1
			if got.has("bad"): bad += 1
			if z.hp <= 0.0: kills += 1
			else: h.list.erase(z)
		line += "\n         %-22s %3d%% mutilati, %2d animazioni" % [w.name, cuts / 3, kinds.size()]
		if cuts < 15 or kinds.size() < 2: bad += 1
	ok(bad == 0, "ogni arma stacca qualcosa e ha più reazioni; da vivi la testa resta" + line)
	ok(seen.size() == Gore.CLIPS.size() - 1, "tutte le %d animazioni di impatto si usano %s" % [Gore.CLIPS.size() - 1, Gore.CLIPS.filter(func(c: String) -> bool: return c != "" and not seen.has(c))])
	h = arena(2)
	var z := h.spawn(0, 0)
	z.entry = -1; z.pos = Vector2(5, 10); z.cut = Gore.SHIN_L
	h.players = {1: Vector2(20, 10)}
	var from := z.pos
	for i in 150: h.tick(1.0 / 30)
	var gone := z.pos.distance_to(from)
	ok(gone > 1.0 and gone < 3.6, "senza una gamba striscia ancora verso il giocatore (%.1f m in 5 s)" % gone)
	ok(Gore.power(Gore.ARM_L) < 1.0 and Gore.power(Gore.ARM_L | Gore.FORE_R) < Gore.power(Gore.ARM_L), "meno braccia, meno danno")
	var hv := HordeView.new(); root.add_child(hv); hv.set_process(false)
	await process_frame
	hv.hurt(7, "", Gore.FORE_L, "", 0.0, Vector2.ZERO)                      # la notizia arriva prima dello zombie
	hv.target(7, 0, Horde.S.CHASE, 0.0, Vector2(5, 5))
	ok(hv.items[7].cut == Gore.FORE_L and hv.bits.is_empty(), "chi entra a partita iniziata vede i mutilati, senza pezzi che volano")
	var miss := Gore.CLIPS.filter(func(c: String) -> bool: return c != "" and not hv.bodies.z07_clerk.clips.has(c))
	ok(miss.is_empty(), "impatti cotti nel corpo %s" % [miss])
	for i in 60:
		hv.target(100 + i, 0, Horde.S.CHASE, 0.0, Vector2(5 + i * 0.1, 8))
		hv.hurt(100 + i, "", Gore.ARM_L | Gore.SHIN_R, "axe", 0.0, Vector2.RIGHT)
	var t := Time.get_ticks_usec()
	for i in 120: hv._process(1.0 / 60)
	ok(hv.bits.size() == HordeView.BITS, "al massimo %d pezzi in scena (%.2f ms a fotogramma)" % [HordeView.BITS, (Time.get_ticks_usec() - t) / 120000.0])
	ok(hv.bits.all(func(b: HordeView.Bit) -> bool: return b.p.y > 0.0 and b.p.y < 0.6), "i pezzi si posano a terra")
	print("RISULTATO: %s" % ("tutto ok" if fails == 0 else "%d errori" % fails))
	quit(1 if fails else 0)
