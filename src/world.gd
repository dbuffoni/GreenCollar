class_name World
extends Node3D
## Partita. Il peer 1 (chi ospita) simula zombie, mobili, trappole e danni; gli altri ricevono eventi e istantanee.

enum P { PREP, SIEGE, CLEAR, OVER }
const BLEED := 30.0
const REVIVE := 2.5

var room: Room
var level := 1
var seed_value := 0
var phase := P.PREP
var phase_t := 0.0
var exit_open := false
var kills := 0
var alive_z := 0
var players := {}
var traps := {}               # id -> {type,c,charges,cd}
var items := {}               # id -> {kind,type,pos,ammo}
var _item_id := 0
var view := RoomView.new()
var hview := HordeView.new()
var fx := Fx.new()
var horde: Horde
var cam := Camera3D.new()
var cam_yaw := PI / 4
var cam_target := PI / 4
var mouse_active := true
var bot_mode := false
var god := false               # solo per misure
var bench := 0
var server := false
var _vit := {}                 # peer -> {hp,down,bleed,revive}
var _busy := {}                # mobile -> istante in cui torna libero
var _spawn := 0.0
var _snap := 0.0
var _exit_t := 0.0
var _trap_id := 0
var _hl := -1
var _vit_t := 0.0
var sim_ms := 0.0
var sync := [0, 0]             # controlli di sincronia riusciti / falliti (solo test con bot)
var _hist := []
var _chk := 0.0


func _ready() -> void:
	server = multiplayer.is_server()
	for n in [view, hview, fx, cam]:
		add_child(n)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 11.5
	cam.far = 120.0
	cam.look_at_from_position(Vector3(20, 40, 20), Vector3.ZERO)     # mai orizzontale: mouse_ground divide per la pendenza
	hview.height_fn = _height
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.012, 0.014, 0.02)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.42, 0.52, 0.72)
	env.ambient_light_energy = 0.26
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.25
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.ssao_enabled = true
	env.ssao_intensity = 2.5
	we.environment = env
	add_child(we)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-58, 160, 0)
	moon.light_color = Color(0.6, 0.72, 1.0)
	moon.light_energy = 0.32
	moon.shadow_enabled = true
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	moon.directional_shadow_max_distance = 60.0
	add_child(moon)
	if server:
		horde = Horde.new()
		horde.rng.randomize()
		horde.died.connect(func(id: int, d: Vector2) -> void: rpc("cl_died", id, d))
		horde.dropped.connect(_loot)
		horde.hit_player.connect(_hurt)
		horde.hit_furn.connect(_hurt_furn)
		multiplayer.peer_connected.connect(_joined)
		multiplayer.peer_disconnected.connect(func(id: int) -> void: rpc("cl_left", id))
		cl_spawn(1)
		new_room(1)
	else:
		rpc_id(1, "sv_ready")


func me() -> Player:
	return players.get(multiplayer.get_unique_id())


func _height(p: Vector2) -> float:
	for e in room.entries:                       # chi entra da una finestra passa sopra il davanzale
		if e.type == "window":
			var d: float = (p - e.pos).dot(e.dir)
			if e.open and absf(d) < 0.6 and absf((p - e.pos).cross(e.dir)) < 0.8:
				return 0.78 * cos(d / 0.6 * PI / 2)
	return room.height_at(p)


# ---------- ingresso dei giocatori ----------
func _joined(_id: int) -> void:
	pass


@rpc("any_peer", "reliable")
func sv_ready() -> void:
	var id := multiplayer.get_remote_sender_id()
	for q in players:
		rpc_id(id, "cl_spawn", q)
	rpc("cl_spawn", id)
	_vit[id] = {"hp": 100.0, "down": false, "bleed": 0.0, "revive": 0.0}
	var fs := room.furn.values()
	rpc_id(id, "cl_room", seed_value, level, fs)
	for i in room.entries.size():
		if room.entries[i].open:
			rpc_id(id, "cl_open", i)
	for t in traps:
		rpc_id(id, "cl_trap", t, traps[t].type, traps[t].c)
	for t in items:
		rpc_id(id, "cl_item", t, items[t].kind, items[t].type, items[t].pos, items[t].ammo)
	rpc_id(id, "cl_phase", phase, phase_t, exit_open)


@rpc("authority", "call_local", "reliable")
func cl_spawn(id: int) -> void:
	if players.has(id):
		return
	var p := Player.new()
	p.world = self
	p.peer = id
	p.name = str(id)
	p.local = id == multiplayer.get_unique_id()
	if p.local and bot_mode:
		p.bot = Bot.new(p)
	players[id] = p
	add_child(p)
	if room:
		p.teleport(_start_pos(id))
	if server and not _vit.has(id):
		_vit[id] = {"hp": 100.0, "down": false, "bleed": 0.0, "revive": 0.0}


@rpc("authority", "call_local", "reliable")
func cl_left(id: int) -> void:
	if players.has(id):
		players[id].queue_free()
		players.erase(id)
	_vit.erase(id)


func _start_pos(id: int) -> Vector2:
	var k := players.keys().find(id)
	return room.nearest_free(room.start + Vector2.from_angle(k * TAU / 4) * 1.0)


# ---------- stanza e fasi ----------
func new_room(lvl: int) -> void:
	for q in _vit:
		var v: Dictionary = _vit[q]
		v.hp = 100.0 if lvl == 1 else minf(100.0, maxf(v.hp, 0.0) + 35.0)
		v.down = false
	rpc("cl_room", randi() if bench == 0 else 7, lvl, [])
	horde.setup(room, lvl)
	for i in room.items:
		_new_item(i.kind, i.type, i.pos, [])
	rpc("cl_phase", P.PREP, 0.0, false)
	for i in room.entries.size():
		for k in 4:
			horde.spawn(0, i)
	_push_vitals()


@rpc("authority", "call_local", "reliable")
func cl_room(s: int, lvl: int, fs: Array) -> void:
	seed_value = s
	level = lvl
	room = Room.new()
	room.generate(s, lvl)
	if not fs.is_empty():                       # chi entra a partita iniziata riceve i mobili come sono ora
		for id in room.furn.keys():
			room.remove_furn(id)
		for f in fs:
			room.add_furn(f)
	traps.clear()
	items.clear()
	_busy.clear()
	kills = 0
	_hl = -1
	hview.clear()
	fx.clear()
	view.build(room)
	for q in players:
		players[q].teleport(_start_pos(q))
		if lvl == 1:                              # tra un piano e l'altro armi e trappole restano
			players[q].refill()


@rpc("authority", "call_local", "reliable")
func cl_phase(p: int, t: float, ex: bool) -> void:
	if server and bot_mode and p >= P.CLEAR and phase == P.SIEGE:
		print("ESITO %s piano=%d t=%.0f uccisi=%d" % ["superato" if p == P.CLEAR else "morti", level, t, kills])
	phase = p as P
	phase_t = t
	if ex and not exit_open:
		view.open_exit()
	exit_open = ex


@rpc("authority", "call_local", "reliable")
func cl_open(i: int) -> void:
	room.entries[i].open = true
	view.open_entry(i)


func _server_phase(dt: float) -> void:
	match phase:
		P.PREP:
			if phase_t >= (2.0 if bench > 0 else DB.PREP_TIME):
				rpc("cl_phase", P.SIEGE, 0.0, false)
				rpc("cl_open", 0)
		P.SIEGE:
			for i in room.entries.size():
				if not room.entries[i].open and phase_t > i * 7.0:
					rpc("cl_open", i)
			_spawner(dt)
			if not exit_open and phase_t >= DB.TIERS[0].time:
				rpc("cl_phase", P.SIEGE, phase_t, true)
			var up := 0
			var at := 0
			for q in players:
				if _vit[q].down:
					continue
				up += 1
				var d: Vector2 = players[q].pos - room.exit.pos
				if d.dot(room.exit.dir) < 1.6 and absf(d.cross(room.exit.dir)) < 0.9:
					at += 1
			if up == 0:
				rpc("cl_phase", P.OVER, phase_t, false)
			_exit_t = _exit_t + dt if exit_open and at == up and up > 0 else 0.0
			if _exit_t > 1.0:
				_exit_t = 0.0
				rpc("cl_phase", P.CLEAR, phase_t, true)
		_:
			_exit_t += dt
			if _exit_t > 6.0:
				_exit_t = 0.0
				new_room(level + 1 if phase == P.CLEAR else 1)


func _spawner(dt: float) -> void:
	if bench > 0:
		while horde.list.size() < bench:
			if horde.spawn(horde.rng.randi() % 2, horde.rng.randi() % room.entries.size()) == null:
				break
		return
	var pf := 1.0 + 0.55 * (players.size() - 1)
	var cap := minf(20.0 + phase_t * 0.5 + level * 6, 130.0) * pf
	_spawn += dt * (0.55 + phase_t * 0.013 + level * 0.15) * pf
	while _spawn >= 1.0:
		_spawn -= 1.0
		if horde.list.size() < cap:
			var runner := horde.rng.randf() < clampf(0.05 + phase_t * 0.0025 + level * 0.02, 0.0, 0.45)
			horde.spawn(1 if runner else 0, horde.rng.randi() % room.entries.size())


# ---------- danni ----------
func _hurt(q: int, dmg: float) -> void:
	if god or not _vit.has(q) or _vit[q].down:
		return
	var v: Dictionary = _vit[q]
	v.hp -= dmg
	if v.hp <= 0.0:
		v.hp = 0.0
		v.down = true
		v.bleed = BLEED
		v.revive = 0.0
	_push_vitals()


func _push_vitals() -> void:
	for q in _vit:
		rpc("cl_vital", q, _vit[q].hp, _vit[q].down, _vit[q].revive / REVIVE)


@rpc("authority", "call_local", "reliable")
func cl_vital(q: int, hp: float, down: bool, rev: float) -> void:
	var p: Player = players.get(q)
	if p:
		if hp < p.hp and p.local:
			fx.shake = maxf(fx.shake, 0.12)
		p.hp = hp
		p.down = down
		p.revive = rev


func _server_vitals(dt: float) -> void:
	var dirty := false
	for q in _vit:
		var v: Dictionary = _vit[q]
		if not v.down:
			continue
		dirty = true
		var helped := false
		for o in players:
			if o != q and not _vit[o].down and players[o].using and players[o].pos.distance_to(players[q].pos) < 1.4:
				helped = true
		v.revive = v.revive + dt if helped else 0.0
		if v.revive >= REVIVE:
			v.down = false
			v.hp = 40.0
			v.revive = 0.0
	_vit_t -= dt
	if dirty and _vit_t <= 0.0:
		_vit_t = 0.15
		_push_vitals()


func _hurt_furn(id: int, dmg: float) -> void:
	if not room.furn.has(id):
		return
	room.furn[id].hp -= dmg
	if room.furn[id].hp <= 0.0:
		rpc("cl_furn_gone", id)
		horde.mark_dirty()
	else:
		rpc("cl_furn_hit", id)


@rpc("authority", "call_local", "unreliable")
func cl_furn_hit(id: int) -> void:
	view.shake_furn(id)


@rpc("authority", "call_local", "reliable")
func cl_furn_gone(id: int) -> void:
	room.remove_furn(id)
	view.remove_furn(id)


@rpc("authority", "call_local", "reliable")
func cl_died(id: int, dir: Vector2) -> void:
	kills += 1
	var p := hview.kill(id, dir)
	if p != Vector2.INF:
		fx.stain(p + dir * 0.4, randf_range(0.7, 1.5))


# ---------- mobili ----------
func furn_near(p: Vector2, yaw: float) -> int:
	for d in [0.45, 0.75, 0.2]:
		var c := Room.cell_of(p + Vector2(sin(yaw), cos(yaw)) * d)
		if room.inside(c) and room.owner_id[room.idx(c)] >= 0:
			return room.owner_id[room.idx(c)]
	return -1


func _caller() -> int:
	var s := multiplayer.get_remote_sender_id()
	return s if s != 0 else 1


func _may(id: int, q: int) -> bool:
	if not room.furn.has(id) or not players.has(q) or _vit[q].down or Time.get_ticks_msec() < _busy.get(id, 0):
		return false
	var r := room.rect_of(room.furn[id])
	return Rect2(Vector2(r.position) * Room.CELL, Vector2(r.size) * Room.CELL).grow(1.3).has_point(players[q].pos)


@rpc("any_peer", "call_local", "reliable")
func sv_push(id: int, opts: Array[Vector2i]) -> void:
	var q := _caller()
	if not _may(id, q):
		return
	var movers := PackedInt32Array([q])
	for o in players:
		if o != q and players[o].grab == id and not _vit[o].down:
			movers.append(o)
	var f: Dictionary = room.furn[id]
	for d in opts:
		if absi(d.x) + absi(d.y) != 1 or not room.can_place(id, f.type, f.c + d, f.rot, f.toppled):
			continue
		if not _clear_of_players(id, f.type, f.c + d, f.rot, f.toppled, movers, Vector2(d) * Room.CELL):
			continue
		var dur: float = DB.FURN[f.type].push / pow(movers.size(), 0.8)
		_busy[id] = Time.get_ticks_msec() + int(dur * 1000)
		rpc("cl_furn", id, f.c + d, f.rot, f.toppled, dur, movers, Vector2(d) * Room.CELL)
		_shove(id)
		return


func _clear_of_players(id: int, type: String, c: Vector2i, rot: int, top: bool, movers: PackedInt32Array, delta: Vector2) -> bool:
	var r := Rect2i(c, Room.footprint(type, rot, top))
	for q in players:
		var at: Vector2 = players[q].pos + (delta if movers.has(q) else Vector2.ZERO)
		var cell := Room.cell_of(at)
		if movers.has(q):
			if not room.inside(cell):
				return false
			var i := room.idx(cell)
			if room.kind[i] == Room.HIGH and room.owner_id[i] != id:
				return false
		elif r.has_point(cell) and not r.has_point(cell - Vector2i(delta / Room.CELL)):
			return false
	return true


@rpc("any_peer", "call_local", "reliable")
func sv_rotate(id: int) -> void:
	if not _may(id, _caller()):
		return
	var c := room.rotated_cell(id)
	if c.x < 0:
		return
	var f: Dictionary = room.furn[id]
	_busy[id] = Time.get_ticks_msec() + 350
	rpc("cl_furn", id, c, (f.rot + 1) % 4, f.toppled, 0.3, PackedInt32Array(), Vector2.ZERO)
	_shove(id)


@rpc("any_peer", "call_local", "reliable")
func sv_topple(id: int) -> void:
	var q := _caller()
	if not _may(id, q):
		return
	var t := room.topple_result(id, players[q].pos)
	if t.is_empty():
		return
	var r := Rect2i(t.c, Room.footprint(room.furn[id].type, t.rot, true))
	for o in players:
		if o != q and r.has_point(Room.cell_of(players[o].pos)):
			return
	_busy[id] = Time.get_ticks_msec() + 500
	rpc("cl_furn", id, t.c, t.rot, true, 0.45, PackedInt32Array(), Vector2.ZERO)
	var d := Vector2(Room.DIRS[t.rot])               # schiaccia chi c'è sotto
	for z in horde.in_rect(Rect2(Vector2(r.position) * Room.CELL, Vector2(r.size) * Room.CELL)):
		horde.damage(z, 120.0, d, 3.0, 1.2)


func _shove(id: int) -> void:
	horde.mark_dirty()
	var r := room.rect_of(room.furn[id])
	for z in horde.in_rect(Rect2(Vector2(r.position) * Room.CELL, Vector2(r.size) * Room.CELL)):
		z.stun = maxf(z.stun, 0.25)


@rpc("authority", "call_local", "reliable")
func cl_furn(id: int, c: Vector2i, rot: int, top: bool, dur: float, movers: PackedInt32Array, d: Vector2) -> void:
	if not room.furn.has(id):
		return
	room.set_furn(id, c, rot, top)
	view.place_furn(room.furn[id], dur)
	var m := me()
	if m and movers.has(m.peer):
		m.slide(d, dur)
	if top and dur > 0.4:
		fx.shake = maxf(fx.shake, 0.1)


# ---------- armi e trappole ----------
@rpc("any_peer", "call_local", "reliable")
func sv_fire(wpn: int, o: Vector2, dirs: PackedVector2Array) -> void:
	var q := _caller()
	if wpn < 0 or wpn >= DB.WEAPONS.size() or dirs.size() > DB.WEAPONS[wpn].pellets or not _vit.has(q) or _vit[q].down:
		return
	var ends := PackedFloat32Array()
	var hits := PackedByteArray()
	for d in dirs:
		var r := horde.shoot(o, d.normalized(), DB.WEAPONS[wpn])
		ends.append(r.end)
		hits.append(r.hits)
	rpc("cl_shot", q, wpn, o, dirs, ends, hits)


@rpc("authority", "call_local", "unreliable")
func cl_shot(q: int, wpn: int, o: Vector2, dirs: PackedVector2Array, ends: PackedFloat32Array, hits: PackedByteArray) -> void:
	var p: Player = players.get(q)
	if p == null:
		return
	var from := p.muzzle()
	if not p.local:
		fx.flash(from)
	for i in dirs.size():
		var e := o + dirs[i] * ends[i]
		fx.tracer(from, Vector3(e.x, 1.25, e.y))
		if hits[i] > 0:
			fx.blood(Vector3(e.x, 1.2, e.y), dirs[i])
			hview.flash_at(e)
	if p.local:
		fx.shake = maxf(fx.shake, 0.09 if dirs.size() > 1 else 0.025)


func _new_item(k: String, type: int, p: Vector2, ammo: Array) -> void:
	if ammo.is_empty() and k == "weapon":
		ammo = [DB.WEAPONS[type].mag, DB.WEAPONS[type].reserve]
	_item_id += 1
	rpc("cl_item", _item_id, k, type, p, ammo)


## Uno zombie ogni tanto lascia qualcosa: resistere rende.
func _loot(p: Vector2) -> void:
	if horde.rng.randf() < DB.DROP_CHANCE and room.kind_at(p) == Room.FREE:
		if horde.rng.randf() < 0.55:
			_new_item("weapon", horde.rng.randi_range(1, DB.WEAPONS.size() - 1), p, [])
		else:
			_new_item("trap", horde.rng.randi_range(0, DB.TRAPS.size() - 1), p, [])


@rpc("authority", "call_local", "reliable")
func cl_item(id: int, k: String, type: int, p: Vector2, ammo: Array) -> void:
	items[id] = {"kind": k, "type": type, "pos": p, "ammo": ammo}
	view.add_item(id, k, type, p)


## Il primo che arriva prende; drop = arma lasciata a terra in cambio, con le sue munizioni.
@rpc("any_peer", "call_local", "reliable")
func sv_take(id: int, drop: int, drop_ammo: Array) -> void:
	var q := _caller()
	if not items.has(id) or not players.has(q) or _vit[q].down or players[q].pos.distance_to(items[id].pos) > 2.0:
		return
	var it: Dictionary = items[id]
	rpc("cl_item_gone", id)
	rpc_id(q, "cl_got", it.kind, it.type, it.ammo)
	if drop > 0 and drop < DB.WEAPONS.size() and it.kind == "weapon" and drop_ammo.size() == 2:
		_new_item("weapon", drop, it.pos, drop_ammo)


@rpc("authority", "call_local", "reliable")
func cl_item_gone(id: int) -> void:
	items.erase(id)
	view.remove_item(id)


@rpc("authority", "call_local", "reliable")
func cl_got(k: String, type: int, ammo: Array) -> void:
	if me():
		me().got(k, type, ammo)


func item_near(p: Vector2) -> int:
	var best := -1
	var bd := 0.85
	for i in items:
		var d: float = items[i].pos.distance_to(p)
		if d < bd:
			bd = d
			best = i
	return best


func trap_ok(type: int, c: Vector2i) -> bool:
	var r := Rect2i(c, DB.TRAPS[type].size)
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var k := Vector2i(x, y)
			if not room.inside(k) or room.kind[room.idx(k)] != Room.FREE:
				return false
	for t in traps.values():
		if r.intersects(Rect2i(t.c, DB.TRAPS[t.type].size)):
			return false
	return true


@rpc("any_peer", "call_local", "reliable")
func sv_trap(type: int, c: Vector2i) -> void:
	if type >= 0 and type < DB.TRAPS.size() and trap_ok(type, c):
		_trap_id += 1
		rpc("cl_trap", _trap_id, type, c)


@rpc("authority", "call_local", "reliable")
func cl_trap(id: int, type: int, c: Vector2i) -> void:
	traps[id] = {"type": type, "c": c, "charges": DB.TRAPS[type].charges, "cd": 0.8}
	view.add_trap(id, type, c)


func _server_traps(dt: float) -> void:
	for id in traps.keys():
		var t: Dictionary = traps[id]
		var d: Dictionary = DB.TRAPS[t.type]
		t.cd -= dt
		if t.cd > 0.0:
			continue
		var area := Rect2(Vector2(t.c) * Room.CELL, Vector2(d.size) * Room.CELL)
		var on := horde.in_rect(area)
		if on.is_empty():
			continue
		t.charges -= 1
		var mid := area.get_center()
		if d.id == "mine":
			for z in horde.in_radius(mid, d.radius):
				var v := z.pos - mid
				horde.damage(z, d.dmg * (1.0 - 0.5 * v.length() / d.radius), v.normalized(), d.kb, 0.6)
			for f in room.furn.values():
				if Room.center(f.c).distance_to(mid) < 1.6:
					_hurt_furn.call_deferred(f.id, 60.0)
		else:
			t.cd = d.period
			for z in on:
				horde.damage(z, d.dmg, Vector2.ZERO, 0.0, d.stun)
		rpc("cl_trap_fire", id, t.charges <= 0)


@rpc("authority", "call_local", "reliable")
func cl_trap_fire(id: int, gone: bool) -> void:
	if not traps.has(id):
		return
	var t: Dictionary = traps[id]
	var s: Vector2i = DB.TRAPS[t.type].size
	var p := Vector3(t.c.x + s.x * 0.5, 0, t.c.y + s.y * 0.5) * Room.CELL
	if DB.TRAPS[t.type].id == "mine":
		fx.boom(p)
	else:
		fx.flash(p + Vector3(0, 0.6, 0), Color(0.4, 0.8, 1.0), 6.0, 0.3)
	if gone:
		traps.erase(id)
		view.remove_trap(id)


# ---------- rete continua ----------
@rpc("any_peer", "call_remote", "unreliable_ordered")
func cl_state(p: Vector2, yaw: float, wpn: int, g: int, u: bool, spr: bool) -> void:
	var q: Player = players.get(multiplayer.get_remote_sender_id())
	if q and wpn >= 0 and wpn < DB.WEAPONS.size() and p.is_finite():
		q.net_state(p, yaw, wpn, g, u, spr)


@rpc("authority", "call_remote", "unreliable")
func cl_horde(b: PackedByteArray) -> void:
	if room:
		hview.apply_snapshot(b)


func _physics_process(dt: float) -> void:
	if room == null:
		return
	if phase <= P.SIEGE:
		phase_t += dt
	if bot_mode:
		_sync_check(dt)
	if not server:
		alive_z = hview.items.size()
		return
	var t0 := Time.get_ticks_usec()
	_server_phase(dt)
	horde.players.clear()
	for q in players:
		if not _vit[q].down:
			horde.players[q] = players[q].pos
	if phase <= P.SIEGE:
		horde.tick(dt)
		_server_traps(dt)
		_server_vitals(dt)
	for z in horde.list:
		hview.target(z.id, z.type, z.state, z.yaw, z.pos)
	alive_z = horde.list.size()
	_snap -= dt
	if _snap <= 0.0 and multiplayer.get_peers().size() > 0:
		_snap = 1.0 / 15.0
		for b in horde.snapshots():
			rpc("cl_horde", b)
	sim_ms = lerpf(sim_ms, (Time.get_ticks_usec() - t0) / 1000.0, 0.05)


## Test: i client mandano l'impronta del loro stato; deve combaciare con uno stato recente del server.
func _print_of() -> int:
	return hash([level, room.kind, room.furn.keys(), traps.keys(), items.keys(), room.entries.map(func(e: Dictionary) -> bool: return e.open)])


func _sync_check(dt: float) -> void:
	var h := _print_of()
	if server:
		_hist.append(h)
		if _hist.size() > 45:
			_hist.pop_front()
		return
	_chk -= dt
	if _chk <= 0.0:
		_chk = 2.0
		rpc_id(1, "sv_check", h, "piano %d t=%.1f mobili=%d trappole=%s griglia=%d" % [level, phase_t, room.furn.size(), traps.keys(), hash(room.kind)])


@rpc("any_peer", "reliable")
func sv_check(h: int, info: String) -> void:
	var good := _hist.has(h) or h == _print_of()      # anche lo stato attuale: può essere cambiato dopo l'ultimo tick
	sync[0 if good else 1] += 1
	if not good:
		print("SYNC diverso  client: %s  |  server: piano %d t=%.1f mobili=%d trappole=%s griglia=%d" % [info, level, phase_t, room.furn.size(), traps.keys(), hash(room.kind)])


# ---------- camera e aiuti ----------
func cam_axes() -> Array[Vector2]:
	return [Vector2(cos(cam_yaw), -sin(cam_yaw)), Vector2(sin(cam_yaw), cos(cam_yaw))]


func mouse_ground(y: float) -> Vector2:
	var m := get_viewport().get_mouse_position()
	var o := cam.project_ray_origin(m)
	var d := cam.project_ray_normal(m)
	if absf(d.y) < 0.01:
		return me().pos if me() else Vector2.ZERO
	var t := (y - o.y) / d.y
	return Vector2(o.x + d.x * t, o.z + d.z * t)


func downed_near(p: Player) -> Player:
	var d := downed_nearest(p)
	return d if d and d.pos.distance_to(p.pos) < 1.4 else null


func downed_nearest(p: Player) -> Player:
	var best: Player = null
	for o: Player in players.values():
		if o != p and o.down and (best == null or o.pos.distance_to(p.pos) < best.pos.distance_to(p.pos)):
			best = o
	return best


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		mouse_active = true
	elif e is InputEventJoypadMotion and absf(e.axis_value) > 0.4:
		mouse_active = false
	if e.is_action_pressed("cam_left"):
		cam_target -= PI / 2
	elif e.is_action_pressed("cam_right"):
		cam_target += PI / 2
	elif e.is_action_pressed("zoom_in"):
		cam.size = maxf(7.0, cam.size - 1.0)
	elif e.is_action_pressed("zoom_out"):
		cam.size = minf(18.0, cam.size + 1.0)


func _process(dt: float) -> void:
	var m := me()
	if m == null or room == null:
		return
	cam_yaw = lerpf(cam_yaw, cam_target, 1.0 - exp(-dt * 9.0))
	var focus := Vector3(m.pos.x, 0.8, m.pos.y)
	if mouse_active and not bot_mode:
		var look := (mouse_ground(0.8) - m.pos).limit_length(8.0) * 0.16
		focus += Vector3(look.x, 0, look.y)
	var off := Vector3(sin(cam_yaw) * cos(0.82), sin(0.82), cos(cam_yaw) * cos(0.82))
	var prev: Vector3 = cam.get_meta("f", focus)
	focus = prev.lerp(focus, 1.0 - exp(-dt * 7.0))
	cam.set_meta("f", focus)
	fx.shake = maxf(0.0, fx.shake - dt * 0.7)
	var jit := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * fx.shake
	cam.look_at_from_position(focus + off * 40.0 + jit, focus + jit, Vector3.UP)
	view.cutaway(Vector2(sin(cam_target), cos(cam_target)), m.pos, dt)
	view.floor_mat.set_shader_parameter("grid", 1.0 if m.grab >= 0 else (0.35 if phase == P.PREP else 0.0))
	if _hl != m.hover:
		view.highlight(_hl, false)
		_hl = m.hover
		view.highlight(_hl, true)
