class_name Player
extends Node3D
## Giocatore. Quello locale legge comandi (o bot) e decide il proprio movimento; gli altri sono interpolati.

const Props := preload("res://assets/characters/props.gd")
const SPEED := 3.3
const SPRINT := 4.8
const R := 0.24
const COLORS: Array[Color] = [Color(1, 1, 1), Color(0.65, 0.8, 1.25), Color(1.3, 0.75, 0.65), Color(1.2, 1.15, 0.6)]

var world: World
var peer := 1
var local := false
var bot: Bot
var pos := Vector2.ZERO
var vel := Vector2.ZERO
var aim_yaw := 0.0
var body_yaw := 0.0
var hp := 100.0
var down := false
var revive := 0.0
var weapon := 0
var ammo := {}            # indice arma -> [caricatore, riserva]
var special := -1         # arma raccolta (una sola); -1 = solo il revolver
var perks := {}           # indice carta -> copie
var active := -1          # abilità attiva (indice carta)
var active_cd := 0.0
var adren := 0.0
var offer: Array[int] = []
var offer_left := 0
var _dash := 0.0
var _swing := 0.0           # fendente in corso: il busto spazza da destra a sinistra
var _dash_dir := Vector2.ZERO
var msg := ""
var msg_t := 0.0
var _ask_t := 0.0
var cooldown := 0.0
var reloading := 0.0
var trap_sel := 0
var stock: Array[int] = []
var grab := -1
var using := false
var sprinting := false
var hover := -1
var stats := {"shots": 0, "moves": 0}
var _next_push := 0.0
var _alt := false
var _slide := Vector2.ZERO
var _slide_t := 0.0
var _tpos := Vector2.ZERO
var _y := 0.0
var _tree: AnimationTree
var _aim: AimModifier
var _model: Node3D
var _gun: Node3D
var _gun_id := -1
var _upper := 1.0
var _send := 0.0
var _anim := ""
var ghost: MeshInstance3D
var _full := "alive"
var _reload_on := false
var _reload_len := {}
var _act := ""              # gesto a corpo intero in corso (trappola, schivata, rialzata)
var _act_t := 0.0
var _down_t := 0.0
## gesto -> [animazione, velocità, durata a schermo]
const ACTS := {"death": ["death", 1.8, 0.0], "down_idle": ["x/down_idle", 1.0, 0.0], "get_up": ["x/get_up", 2.4, 1.1],
	"place": ["x/place_trap", 2.8, 0.9], "revive": ["x/revive", 1.0, 0.0], "dodge": ["x/dodge", 3.6, 0.5]}


func _ready() -> void:
	refill()
	_model = load("res://assets/characters/marine.glb").instantiate()
	add_child(_model)
	var ap: AnimationPlayer = _model.find_children("*", "AnimationPlayer", true, false)[0]
	for l in ap.get_animation_library_list():
		ap.remove_animation_library(l)
	var lib: AnimationLibrary = load("res://assets/characters/marine_animations.tres").duplicate()
	lib.add_animation("aim", _freeze(lib.get_animation("pistol_shoot"), 1.6))
	ap.add_animation_library("", lib)
	var extra: AnimationLibrary = load("res://assets/characters/marine_extra.res").duplicate()
	extra.add_animation("aim2", _freeze(extra.get_animation("rifle_aim"), 1.0))
	ap.add_animation_library("x", extra)
	_build_tree(ap)
	var sk: Skeleton3D = _model.find_children("*", "Skeleton3D", true, false)[0]
	_aim = AimModifier.new()
	_aim.socket = _model.find_child("socket_hand_r", true, false)
	sk.add_child(_aim)
	var idx := maxi(0, world.players.size() - 1) % COLORS.size()
	for mi: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		var m: StandardMaterial3D = mi.get_active_material(0).duplicate()
		m.albedo_color = COLORS[idx]
		mi.material_override = m
	var ring := MeshInstance3D.new()           # visibile anche attraverso la calca
	var tm := TorusMesh.new()
	tm.inner_radius = 0.40
	tm.outer_radius = 0.46
	tm.ring_segments = 4
	ring.mesh = tm
	ring.scale.y = 0.1
	ring.position.y = 0.03
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm.no_depth_test = true
	var rc: Color = [Color(0.4, 1, 0.6), Color(0.4, 0.7, 1), Color(1, 0.5, 0.35), Color(1, 0.9, 0.3)][idx]
	rm.albedo_color = Color(rc, 0.75)
	ring.material_override = rm
	add_child(ring)
	var torch := SpotLight3D.new()
	torch.position = Vector3(0, 1.5, 0.35)
	torch.rotation = Vector3(-0.16, PI, 0)
	torch.spot_range = 13.0
	torch.spot_angle = 30.0
	torch.light_energy = 5.0
	torch.light_color = Color(1.0, 0.95, 0.85)
	torch.shadow_enabled = true
	torch.name = "Torch"
	add_child(torch)
	if local:
		ghost = MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1, 0.04, 1)
		ghost.mesh = bm
		var gm := StandardMaterial3D.new()
		gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ghost.material_override = gm
		ghost.top_level = true
		add_child(ghost)


func refill() -> void:
	ammo = {0: [DB.WEAPONS[0].mag, -1]}
	special = -1
	weapon = 0
	reloading = 0.0
	stock.clear()
	for t in DB.TRAPS:
		stock.append(t.start)


## Somma dei bonus delle carte per una statistica.
func stat(k: String) -> float:
	var s := 0.0
	for i in perks:
		s += Perks.LIST[i].get("mod", {}).get(k, 0.0) * perks[i]
	return s


func mag_of(w: int) -> int:
	return ceili(DB.WEAPONS[w].mag * (1.0 + stat("mag")))


func _ability(c: Dictionary) -> void:
	if not c.get("ability", false) or active < 0 or active_cd > 0.0 or grab >= 0:
		return
	var a: Dictionary = Perks.LIST[active]
	active_cd = a.cd
	if a.id == "dash":
		_dash = 0.2
		act("dodge")
		_dash_dir = c.move.normalized() if c.move.length() > 0.2 else Vector2(sin(aim_yaw), cos(aim_yaw))
	elif a.id == "adren":
		adren = 6.0
	world.rpc_id(1, "sv_ability", Vector2(sin(aim_yaw), cos(aim_yaw)))


func trap_count() -> int:
	return stock.reduce(func(a: int, b: int) -> int: return a + b, 0)


func say(t: String) -> void:
	msg = t
	msg_t = 2.5


## Il server ha confermato la raccolta.
func got(k: String, type: int, am: Array) -> void:
	if k == "trap":
		stock[type] += 1
		trap_sel = type
		say("+1 " + DB.TRAPS[type].name)
		return
	if type == special:
		ammo[type][1] += am[0] + am[1]
		say("Munizioni +%d" % (am[0] + am[1]))
		return
	if special > 0:
		ammo.erase(special)
	special = type
	ammo[type] = am.duplicate()
	weapon = type
	reloading = 0.0
	say(DB.WEAPONS[type].name)


## Trappole, munizioni e prima arma si prendono passandoci sopra; per scambiare l'arma serve E. True se E è servito a questo.
func _pickup(use: bool) -> bool:
	var i := world.item_near(pos)
	if i < 0 or _ask_t > 0.0:
		return false
	var it: Dictionary = world.items[i]
	if it.kind == "trap":
		if trap_count() >= DB.MAX_TRAPS:
			return false
	elif special > 0 and it.type != special and not use:
		return false
	_ask_t = 0.4
	var swap: bool = it.kind == "weapon" and special > 0 and it.type != special
	world.rpc_id(1, "sv_take", i, special if swap else -1, ammo[special] if swap else [])
	return swap


static func _freeze(src: Animation, t: float) -> Animation:
	var a := Animation.new()
	a.length = 1.0
	a.loop_mode = Animation.LOOP_LINEAR
	for i in src.get_track_count():
		var ty := src.track_get_type(i)
		if ty != Animation.TYPE_ROTATION_3D:
			continue
		var k := a.add_track(ty)
		a.track_set_path(k, src.track_get_path(i))
		a.rotation_track_insert_key(k, 0.0, src.rotation_track_interpolate(i, t))
	return a


func _node(bt: AnimationNodeBlendTree, id: String, anim: String) -> void:
	var n := AnimationNodeAnimation.new()
	n.animation = anim
	bt.add_node(id, n)


func _switch(bt: AnimationNodeBlendTree, id: String, inputs: Array, fade: float) -> void:
	var t := AnimationNodeTransition.new()
	t.input_count = inputs.size()
	t.xfade_time = fade
	bt.add_node(id, t)
	for i in inputs.size():
		t.set_input_name(i, inputs[i])
		t.set_input_reset(i, true)


## Gambe (loco) -> busto in mira (up) -> ricarica sul solo busto (rel) -> gesti a corpo intero (full).
func _build_tree(ap: AnimationPlayer) -> void:
	var bt := AnimationNodeBlendTree.new()
	var loco := {"pistol_idle": "pistol_idle", "walk": "walk", "run": "run", "rifle_run": "x/rifle_run", "push": "x/push"}
	_switch(bt, "loco", loco.keys(), 0.18)
	for k: String in loco:
		_node(bt, "l_" + k, loco[k])
		bt.connect_node("loco", loco.keys().find(k), "l_" + k)
	bt.add_node("ts", AnimationNodeTimeScale.new())
	bt.connect_node("ts", 0, "loco")
	_switch(bt, "aim", ["one", "two"], 0.15)
	_node(bt, "aim1", "aim")
	_node(bt, "aim2", "x/aim2")
	bt.connect_node("aim", 0, "aim1")
	bt.connect_node("aim", 1, "aim2")
	var up := AnimationNodeBlend2.new()
	var rel := AnimationNodeOneShot.new()
	rel.fadein_time = 0.15
	rel.fadeout_time = 0.2
	for n: AnimationNode in [up, rel]:
		n.filter_enabled = true
		var src := ap.get_animation("aim")
		for i in src.get_track_count():
			var p := src.track_get_path(i)
			var b := String(p.get_concatenated_subnames())
			if not (b in ["Hips", "Root"] or b.ends_with("Leg") or b.ends_with("Shin") or b.contains("Foot") or b.contains("Toe")):
				n.set_filter_path(p, true)
	bt.add_node("up", up)
	bt.connect_node("up", 0, "ts")
	bt.connect_node("up", 1, "aim")
	bt.add_node("rel", rel)
	_switch(bt, "reload", ["one", "two"], 0.0)
	_node(bt, "rel1", "pistol_reload")
	_node(bt, "rel2", "x/rifle_reload")
	bt.connect_node("reload", 0, "rel1")
	bt.connect_node("reload", 1, "rel2")
	_reload_len = {"one": ap.get_animation("pistol_reload").length, "two": ap.get_animation("x/rifle_reload").length}
	bt.add_node("rts", AnimationNodeTimeScale.new())
	bt.connect_node("rts", 0, "reload")
	bt.connect_node("rel", 0, "up")
	bt.connect_node("rel", 1, "rts")
	_switch(bt, "full", ["alive"] + ACTS.keys(), 0.2)
	bt.connect_node("full", 0, "rel")
	for k: String in ACTS:
		_node(bt, "f_" + k, ACTS[k][0])
		bt.add_node("t_" + k, AnimationNodeTimeScale.new())
		bt.connect_node("t_" + k, 0, "f_" + k)
		bt.connect_node("full", ACTS.keys().find(k) + 1, "t_" + k)
	bt.connect_node("output", 0, "full")
	_tree = AnimationTree.new()
	_tree.tree_root = bt
	_model.add_child(_tree)
	_tree.anim_player = _tree.get_path_to(ap)
	_tree.active = true
	for k: String in ACTS:
		_tree.set("parameters/t_%s/scale" % k, ACTS[k][1])


## Gesto a corpo intero: trappola, schivata, rialzata.
func act(k: String) -> void:
	if local and k != "get_up":
		world.rpc("cl_act", k, reloading)
	if k == "reload":
		return
	_act = k
	_act_t = ACTS[k][2]


func _two_handed() -> bool:
	var w: Dictionary = DB.WEAPONS[weapon]
	return w.muzzle > 0.4 and w.get("mode", "") != "melee"


func _pose(dt: float) -> String:
	_act_t -= dt
	if down:
		_down_t += dt
		_act = ""
		return "death" if _down_t < 1.5 else "down_idle"
	if _down_t > 0.0:
		_down_t = 0.0
		act("get_up")
	if _act_t > 0.0 and (_act == "dodge" or vel.length() < 0.5):      # chi si muove interrompe il gesto
		return _act
	_act_t = 0.0
	if using and vel.length() < 0.3 and world.downed_near(self) != null:
		return "revive"
	return "alive"


func teleport(p: Vector2) -> void:
	pos = p
	_tpos = p
	grab = -1
	_slide_t = 0.0


func muzzle() -> Vector3:
	var a := Vector3(sin(aim_yaw), 0, cos(aim_yaw))
	return global_position + Vector3(0, 1.38, 0) + a * (0.55 + DB.WEAPONS[weapon].muzzle)


# ---------- giocatore locale ----------
func _human() -> Dictionary:
	var basis2 := world.cam_axes()
	var mv := Input.get_vector("left", "right", "up", "down")
	var c := {"move": (basis2[0] * mv.x + basis2[1] * mv.y).limit_length(1.0), "fire": Input.is_action_pressed("fire"),
		"fire_just": Input.is_action_just_pressed("fire"), "sprint": Input.is_action_pressed("sprint"),
		"use": Input.is_action_pressed("use"), "use_just": Input.is_action_just_pressed("use"),
		"rotate": Input.is_action_just_pressed("rotate"), "topple": Input.is_action_just_pressed("topple"),
		"reload": Input.is_action_just_pressed("reload"), "trap": Input.is_action_just_pressed("trap"), "ability": Input.is_action_just_pressed("ability"), "aim": aim_yaw}
	var st := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
	if st.length() > 0.35:
		var d: Vector2 = basis2[0] * st.x + basis2[1] * st.y
		c.aim = atan2(d.x, d.y)
	elif world.mouse_active:
		var d := world.mouse_ground(1.38) - pos
		if d.length() > 0.2:
			c.aim = atan2(d.x, d.y)
	if Input.is_action_just_pressed("weapon1"):
		c["weapon"] = 0
	if Input.is_action_just_pressed("weapon2"):
		c["weapon"] = special
	if Input.is_action_just_pressed("next_weapon"):
		c["weapon"] = special if weapon == 0 else 0
	if Input.is_action_just_pressed("next_trap"):
		next_trap()
	return c


func _local(dt: float) -> void:
	cooldown -= dt
	_ask_t -= dt
	msg_t -= dt
	active_cd -= dt
	adren -= dt
	var c: Dictionary = bot.think(dt) if bot else _human()
	if down or world.phase >= World.P.CLEAR:
		grab = -1
		vel = Vector2.ZERO
		using = false
		ghost.visible = false
		if bot and not offer.is_empty():
			world.rpc_id(1, "sv_pick", offer.pick_random())
			offer = Perks.NONE
		return
	aim_yaw = c.aim
	using = c.use
	if c.has("weapon") and c.weapon >= 0 and c.weapon != weapon and ammo.has(c.weapon):
		weapon = c.weapon
		reloading = 0.0
	if reloading > 0.0:
		reloading -= dt
		if reloading <= 0.0:
			var a: Array = ammo[weapon]
			var need: int = maxi(0, mag_of(weapon) - a[0])
			if a[1] >= 0:
				need = mini(need, a[1])
				a[1] -= need
			a[0] += need
	if weapon > 0 and reloading <= 0.0 and ammo[weapon][0] + ammo[weapon][1] <= 0:      # finita: si butta
		say(DB.WEAPONS[weapon].name + " scarico: torni al revolver")
		ammo.erase(weapon)
		special = -1
		weapon = 0
		cooldown = 0.25
	if grab < 0 and _pickup(c.use_just):
		c.use_just = false
	hover = world.furn_near(pos, aim_yaw) if grab < 0 else grab
	if grab >= 0 and not world.room.furn.has(grab):
		grab = -1
	if c.use_just and world.downed_near(self) == null:
		grab = -1 if grab >= 0 else hover
	if grab >= 0:
		_push(c.move)
		if c.rotate:
			world.rpc_id(1, "sv_rotate", grab)
		if c.topple:
			world.rpc_id(1, "sv_topple", grab)
	elif c.topple and hover >= 0:
		world.rpc_id(1, "sv_topple", hover)
	sprinting = c.sprint and c.move.length() > 0.3 and grab < 0 and not c.fire
	if grab < 0:
		var sp := (SPRINT if sprinting else SPEED) * (1.0 + stat("speed")) * (1.25 if adren > 0.0 else 1.0)
		if world.room.kind_at(pos) == Room.LOW:
			sp *= 0.45
		vel = c.move * sp
		if _dash > 0.0:
			_dash -= dt
			vel = _dash_dir * 15.0
		for k in ceili(vel.length() * dt / 0.2):            # passi corti: lo scatto non attraversa i muri
			_walk(vel * dt / ceilf(vel.length() * dt / 0.2))
	else:
		vel = Vector2.ZERO
	_ability(c)
	_shoot(c)
	_trap(c)


func _walk(step: Vector2) -> void:
	var r := world.room
	if r.kind_at(pos) == Room.HIGH:
		pos = r.nearest_free(pos)
	for ax in 2:
		var s := Vector2(step.x, 0) if ax == 0 else Vector2(0, step.y)
		var l := s.length()
		if l < 0.00001:
			continue
		var ahead := pos + s + s / l * R
		var side := Vector2(s.y, s.x) / l * R * 0.8
		if r.kind_at(ahead + side) != Room.HIGH and r.kind_at(ahead - side) != Room.HIGH:
			pos += s


## Spinta: passi di una cella chiesti al server. In diagonale alterna i due assi, così segue lo schermo.
func _push(mv: Vector2) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if mv.length() < 0.4 or now < _next_push:
		return
	var a := Vector2i(int(signf(mv.x)), 0)
	var b := Vector2i(0, int(signf(mv.y)))
	var opts: Array[Vector2i] = []
	if absf(mv.x) > 0.35: opts.append(a)
	if absf(mv.y) > 0.35: opts.append(b)
	if opts.size() == 2 and _alt:
		opts.reverse()
	_alt = not _alt
	_next_push = now + 0.06
	world.rpc_id(1, "sv_push", grab, opts)


## Il server ha accettato: chi spinge scorre insieme al mobile.
func slide(d: Vector2, dur: float) -> void:
	_slide = d / dur
	_slide_t = dur
	stats.moves += 1


func _shoot(c: Dictionary) -> void:
	var w: Dictionary = DB.WEAPONS[weapon]
	var a: Array = ammo[weapon]
	if (c.reload or a[0] == 0) and reloading <= 0.0 and a[0] < mag_of(weapon) and a[1] != 0:
		reloading = w.reload / (1.0 + stat("reload"))
	if grab >= 0 or sprinting or reloading > 0.0 or cooldown > 0.0 or a[0] <= 0:
		return
	if not (c.fire if w.auto else c.fire_just):
		return
	a[0] -= 1
	cooldown = w.rate / (1.0 + stat("rate")) / (1.6 if adren > 0.0 else 1.0)
	stats.shots += 1
	var dirs := PackedVector2Array()
	if w.get("mode", "") != "melee":
		world.fx.flash(muzzle(), Color(1, 0.75, 0.4) if w.get("mode", "") != "chain" else Color(0.4, 0.75, 1.0))
	for i in w.pellets:
		var y: float = aim_yaw + deg_to_rad(randf_range(-w.spread, w.spread))
		dirs.append(Vector2(sin(y), cos(y)))
	world.rpc_id(1, "sv_fire", weapon, pos, dirs)


func next_trap() -> void:
	for k in DB.TRAPS.size():
		trap_sel = (trap_sel + 1) % DB.TRAPS.size()
		if stock[trap_sel] > 0:
			return


func swing() -> void:
	_swing = 0.28


func trap_cell() -> Vector2i:
	var s := World.trap_size(trap_sel, trap_rot())
	var p := pos + Vector2(sin(aim_yaw), cos(aim_yaw)) * (0.8 + maxi(s.x, s.y) * 0.17)
	return Room.cell_of(p - Vector2(s - Vector2i.ONE) * Room.CELL * 0.5)


## Il davanti della trappola segue la mira, a scatti di 90°.
func trap_rot() -> int:
	return posmod(roundi(aim_yaw / (PI / 2)), 4)


func _trap(c: Dictionary) -> void:
	if stock[trap_sel] <= 0 and trap_count() > 0:
		next_trap()
	var cell := trap_cell()
	var s := World.trap_size(trap_sel, trap_rot())
	var good := world.trap_ok(trap_sel, cell, trap_rot()) and stock[trap_sel] > 0
	ghost.visible = grab < 0 and stock[trap_sel] > 0 and world.phase == World.P.PREP
	ghost.global_position = Vector3(cell.x + s.x * 0.5, 0.04, cell.y + s.y * 0.5) * Vector3(Room.CELL, 1, Room.CELL)
	ghost.scale = Vector3(s.x, 1, s.y) * Vector3(Room.CELL, 1, Room.CELL)
	(ghost.material_override as StandardMaterial3D).albedo_color = Color(0.2, 1, 0.5, 0.25) if good else Color(1, 0.2, 0.1, 0.25)
	if c.trap and good and grab < 0:
		stock[trap_sel] -= 1
		act("place")
		world.rpc_id(1, "sv_trap", trap_sel, cell, trap_rot())


# ---------- comune ----------
func net_state(p: Vector2, yaw: float, wpn: int, g: int, u: bool, spr: bool) -> void:
	_tpos = p
	aim_yaw = yaw
	weapon = wpn
	grab = g
	using = u
	sprinting = spr


func _process(dt: float) -> void:
	if world.room == null:
		return
	if local:
		_local(dt)
		if _slide_t > 0.0:
			var k := minf(dt, _slide_t)
			pos += _slide * k
			_slide_t -= dt
			vel = _slide
		_send -= dt
		if _send <= 0.0:
			_send = 0.05
			world.rpc("cl_state", pos, aim_yaw, weapon, grab, using, sprinting)
	else:
		var old := pos
		pos = pos.lerp(_tpos, 1.0 - exp(-dt * 16.0))
		vel = vel.lerp((pos - old) / maxf(dt, 0.001), 0.3)
	_animate(dt)


func _animate(dt: float) -> void:
	_y = lerpf(_y, world.room.height_at(pos), 1.0 - exp(-dt * 12.0))
	position = Vector3(pos.x, _y, pos.y)
	var sp := vel.length()
	var ty := aim_yaw
	var back := 1.0
	if sp > 0.3:
		ty = atan2(vel.x, vel.y)
		if not sprinting and absf(angle_difference(ty, aim_yaw)) > PI * 0.55:    # indietreggia: gambe al contrario
			ty += PI
			back = -1.0
	if grab >= 0 and world.room.furn.has(grab):                       # guarda il mobile che spinge
		var f := (Vector2(world.room.rect_of(world.room.furn[grab]).position) + Vector2(world.room.rect_of(world.room.furn[grab]).size) * 0.5) * Room.CELL - pos
		ty = atan2(f.x, f.y)
	if not down:
		body_yaw = lerp_angle(body_yaw, ty, 1.0 - exp(-dt * 12.0))
	_model.rotation.y = body_yaw
	($Torch as Node3D).rotation.y = PI + aim_yaw
	($Torch as Node3D).position = Vector3(sin(aim_yaw) * 0.95, 1.5, cos(aim_yaw) * 0.95)
	var pose := _pose(dt)
	var pushing := grab >= 0
	var a := "push" if pushing else ("pistol_idle" if sp < 0.3 else ("walk" if sp < 2.0 else ("rifle_run" if sprinting and _two_handed() else "run")))
	if a != _anim:
		_anim = a
		_tree.set("parameters/loco/transition_request", a)
	_tree.set("parameters/ts/scale", (clampf(sp / 0.9, 0.0, 2.0) if pushing else (1.0 if sp < 0.3 else back * (sp / 1.42 if a == "walk" else sp / 4.0))))
	_upper = move_toward(_upper, 0.0 if sprinting or pushing or pose != "alive" or reloading > 0.0 else 1.0, dt * 6.0)
	_tree.set("parameters/up/blend_amount", _upper)
	_aim.weight = _upper
	_swing = maxf(0.0, _swing - dt)
	_aim.yaw = aim_yaw - body_yaw + (sin((_swing / 0.28 - 0.5) * PI) * 1.3 if _swing > 0.0 else 0.0)
	if pose != _full:
		_full = pose
		_tree.set("parameters/full/transition_request", pose)
	if not local:
		reloading -= dt
	if reloading > 0.0 and not _reload_on:
		act("reload")
		_tree.set("parameters/rts/scale", _reload_len["two" if _two_handed() else "one"] / maxf(reloading, 0.3))
		_tree.set("parameters/rel/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
	elif reloading <= 0.0 and _reload_on:
		_tree.set("parameters/rel/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)
	_reload_on = reloading > 0.0
	if _gun and _upper > 0.01:                # canna orizzontale: la posa di mira la inclinerebbe
		var hand := (_gun.get_parent() as Node3D).global_basis.orthonormalized()
		var level := Basis(Vector3.UP, body_yaw + _aim.yaw + PI)
		_gun.basis = Basis((hand.inverse() * level).get_rotation_quaternion().slerp(Quaternion.IDENTITY, 1.0 - _upper))
	if _gun_id != weapon:
		_gun_id = weapon
		for n: String in ["aim", "reload"]:
			_tree.set("parameters/%s/transition_request" % n, "two" if _two_handed() else "one")
		if _gun:
			_gun.queue_free()
		_gun = RoomView.prop(DB.WEAPONS[weapon].id)
		Props.equip(_model, _gun, "hand_r", {"trigger_finger": true})
