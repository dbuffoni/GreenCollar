class_name Fx
extends Node3D
## Visual effects: muzzle flashes, tracers, impacts by material, blood, explosions, fire, electric arcs, wreckage. Fixed pools.

## Per weapon: fl flash (0 = none), sh casing [size, colour], k recoil, sm smoke, proj visible projectile.
const BRASS := Color(0.85, 0.6, 0.22)
const GUNS := {
	"revolver": {"fl": 1.2, "k": 1.35, "sm": 1.0},
	"pistol": {"fl": 0.6, "k": 0.5, "sm": 0.5, "sh": [Vector3(0.012, 0.012, 0.03), BRASS]},
	"shotgun": {"fl": 1.5, "k": 1.8, "sm": 1.8, "sh": [Vector3(0.022, 0.022, 0.065), Color(0.65, 0.06, 0.04)]},
	"rifle": {"fl": 0.85, "k": 0.4, "sm": 0.4, "sh": [Vector3(0.012, 0.012, 0.045), BRASS]},
	"smg": {"fl": 0.45, "k": 0.16, "sm": 0.0, "sh": [Vector3(0.011, 0.011, 0.026), BRASS]},
	"dbarrel": {"fl": 1.8, "k": 2.0, "sm": 2.2},
	"sniper": {"fl": 1.7, "k": 2.2, "sm": 1.6, "sh": [Vector3(0.016, 0.016, 0.075), BRASS]},
	"lmg": {"fl": 1.25, "k": 0.6, "sm": 0.5, "sh": [Vector3(0.014, 0.014, 0.055), BRASS]},
	"crossbow": {"fl": 0.0, "k": 0.5, "sm": 0.0, "proj": "bolt"},
	"nailgun": {"fl": 0.0, "k": 0.25, "sm": 0.15, "proj": "nail"},
	"launcher": {"fl": 0.7, "k": 1.4, "sm": 1.5},
	"tesla": {"fl": 0.0, "k": 0.6, "sm": 0.0},
}
## Bullet seen in flight. len, w: bright drop in metres; c colour; v speed; every: one in n is a tracer, the others are barely
## noticeable; air, dur: air trail left behind, strength and seconds. Without an entry the pistol's values apply.
const TRACE := {
	"revolver": {"len": 1.5, "w": 0.05, "c": Color(1.5, 0.75, 0.28), "v": 95.0, "air": 0.45, "dur": 0.3},
	"pistol": {"len": 0.8, "w": 0.03, "c": Color(1.1, 0.85, 0.55), "v": 100.0, "every": 2},
	"smg": {"len": 0.7, "w": 0.026, "c": Color(1.2, 0.95, 0.6), "v": 90.0, "every": 4},
	"rifle": {"len": 1.7, "w": 0.034, "c": Color(1.4, 0.55, 0.22), "v": 125.0, "every": 3},
	"lmg": {"len": 2.4, "w": 0.055, "c": Color(1.9, 0.32, 0.12), "v": 115.0, "every": 4},
	"sniper": {"len": 3.0, "w": 0.06, "c": Color(1.2, 1.3, 1.5), "v": 190.0, "air": 1.5, "dur": 0.8},
	"shotgun": {"len": 0.35, "w": 0.022, "c": Color(1.0, 0.62, 0.35), "v": 70.0},
	"dbarrel": {"len": 0.4, "w": 0.026, "c": Color(1.2, 0.6, 0.3), "v": 65.0},
	"laser": {"beam": true, "w": 0.05, "c": Color(2.4, 0.12, 0.1), "dur": 0.16},
}
## Flash of every weapon. j: tongues [angle in degrees from the barrel, length, width]; ball: glow at the muzzle; c: edge colour; dur: seconds.
const FLASH := {
	"revolver": {"j": [[0, 0.42, 0.20], [48, 0.20, 0.10], [-48, 0.20, 0.10]], "ball": 0.34, "c": Color(1.0, 0.42, 0.12), "dur": 0.055},      # wide ball, side vents of the cylinder
	"pistol": {"j": [[0, 0.20, 0.10]], "ball": 0.17, "c": Color(1.0, 0.66, 0.34), "dur": 0.035},
	"smg": {"j": [[0, 0.15, 0.07]], "ball": 0.12, "c": Color(0.85, 0.72, 0.62), "dur": 0.025},                                             # a pale flicker
	"rifle": {"j": [[0, 0.34, 0.07], [32, 0.22, 0.05], [-32, 0.22, 0.05]], "ball": 0.12, "c": Color(1.0, 0.5, 0.2), "dur": 0.035},          # three-pronged flash hider
	"lmg": {"j": [[0, 0.40, 0.13], [62, 0.28, 0.09], [-62, 0.28, 0.09], [24, 0.30, 0.07], [-24, 0.30, 0.07]], "ball": 0.24, "c": Color(1.0, 0.34, 0.08), "dur": 0.045},
	"shotgun": {"j": [[0, 0.50, 0.26], [16, 0.42, 0.12], [-16, 0.42, 0.12]], "ball": 0.28, "c": Color(1.0, 0.36, 0.10), "dur": 0.06},
	"dbarrel": {"j": [[7, 0.72, 0.20], [-7, 0.72, 0.20], [0, 0.40, 0.30]], "ball": 0.36, "c": Color(1.0, 0.28, 0.06), "dur": 0.075},          # two red tongues
	"sniper": {"j": [[104, 0.46, 0.13], [-104, 0.46, 0.13], [0, 0.26, 0.08]], "ball": 0.18, "c": Color(0.95, 0.62, 0.42), "dur": 0.06},        # muzzle brake: vents sideways
	"launcher": {"j": [[0, 0.22, 0.24]], "ball": 0.26, "c": Color(0.9, 0.4, 0.2), "dur": 0.06},
}
const MATS := {      # splinter colours by material
	"wood": [Color(0.42, 0.27, 0.15), Color(0.6, 0.42, 0.25), Color(0.3, 0.18, 0.1)],
	"metal": [Color(0.42, 0.46, 0.52), Color(0.28, 0.31, 0.36), Color(0.6, 0.62, 0.65)],
	"plastic": [Color(0.12, 0.13, 0.16), Color(0.7, 0.72, 0.74), Color(0.1, 0.16, 0.32)],
	"cloth": [Color(0.12, 0.2, 0.42), Color(0.72, 0.68, 0.55), Color(0.3, 0.2, 0.13)],
	"clay": [Color(0.55, 0.56, 0.6), Color(0.11, 0.07, 0.04), Color(0.12, 0.3, 0.1)],
	"glass": [Color(0.55, 0.70, 0.74), Color(0.75, 0.86, 0.88), Color(0.36, 0.48, 0.52)],
	"wall": [Color(0.55, 0.56, 0.56), Color(0.4, 0.42, 0.43)],
}

static var calm := false            # "Reduce flashes" in the settings: weaker lights, nothing that flickers, a steadier view
## "Non-violent mode" in the settings: no blood, nothing comes off, whoever falls goes home in a puff of paper. Only what this
## computer shows and says changes: the rules are the same, so colleagues online can choose differently.
static var gentle := false:
	set(on):
		gentle = on
		RenderingServer.global_shader_parameter_set("gentle", on)
const MILD := [["\\bkill streak\\b", "streak"], ["\\bA kill\\b", "A zombie stopped"], ["\\bEvery kill\\b", "Every zombie stopped"], ["\\bkills\\b", "zombies stopped"],
	["\\b(Kill|Crush)\\b", "Stop"], ["\\bkill\\b", "stop"]]
var shake := 0.0
var kick := Vector2.ZERO         # camera push in the direction of the recoil
var debris := Debris.new()
var room: Room:
	set(r):
		room = r
		debris.room = r
var walls: Walls                 # takes the damage; null where there are none
var _pool := {}
var _at := {}
var _noise: NoiseTexture2D
var _jets: Array[Dictionary] = []      # muzzle flashes
var _light: Array[OmniLight3D] = []
var _li := 0
var _stains: MultiMeshInstance3D
var _si := 0
var _marks: MultiMeshInstance3D
var _mi := 0
var _tracers: MultiMeshInstance3D
var _streaks: MultiMeshInstance3D
var _shots: Array[Dictionary] = []     # bullets and light beams
var _count := {}                       # weapon -> shots, for the tracers
var _live: Array[Dictionary] = []      # tracers, darts and grenades in flight
var _arcs: Array[Dictionary] = []
var _arc_mm: MultiMeshInstance3D
var _streams := {}
var _sweep: Array[MeshInstance3D] = []
var _wi := 0
static var _fire_mat: ShaderMaterial


func _ready() -> void:
	_noise = NoiseTexture2D.new()
	_noise.seamless = true
	_noise.width = 256
	_noise.height = 256
	var fn := FastNoiseLite.new()
	fn.frequency = 0.022
	fn.fractal_octaves = 4
	_noise.noise = fn
	add_child(debris)
	var smoke := _puff_mat(0.0)
	_fire_mat = _puff_mat(1.0)
	var spark := StandardMaterial3D.new()
	spark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark.vertex_color_use_as_albedo = true
	spark.emission_enabled = true
	spark.emission = Color(1.0, 0.6, 0.2)
	spark.emission_energy_multiplier = 2.5
	var wet := StandardMaterial3D.new()
	wet.albedo_color = Color(0.3, 0.012, 0.008)
	wet.roughness = 0.2
	_make("smoke", 8, 7, 0.9, smoke, 0.32, [0.4, 1.4], 22.0, [0.5, 2.0], Vector3(0, 0.55, 0), 2.2, [Color(0.5, 0.5, 0.52, 0.4), Color(0.42, 0.42, 0.44, 0.0)])
	_make("dust", 12, 9, 0.75, smoke, 0.3, [0.4, 1.7], 38.0, [0.6, 2.4], Vector3(0, -0.6, 0), 3.0, [Color(0.6, 0.58, 0.54, 0.55), Color(0.5, 0.48, 0.45, 0.0)])
	_make("cloud", 6, 26, 1.6, smoke, 0.9, [0.4, 1.6], 90.0, [0.6, 2.6], Vector3(0, 0.25, 0), 2.0, [Color(0.3, 0.28, 0.26, 0.7), Color(0.24, 0.23, 0.21, 0.0)])
	_make("sparks", 14, 14, 0.32, spark, Vector3(0.012, 0.16, 0.012), [0.5, 1.0], 48.0, [3.0, 9.0], Vector3(0, -12, 0), 1.0, [Color(1, 0.9, 0.6), Color(1, 0.35, 0.05)])
	_make("mist", 14, 8, 0.42, smoke, 0.34, [0.5, 1.5], 26.0, [0.8, 3.0], Vector3(0, -1.5, 0), 3.5, [Color(0.2, 0.008, 0.006, 0.95), Color(0.11, 0.004, 0.004, 0.0)])
	_make("drops", 14, 18, 0.6, wet, Vector3(0.022, 0.07, 0.022), [0.3, 1.0], 30.0, [1.5, 6.5], Vector3(0, -11, 0), 0.5, [])
	_make("fireball", 5, 60, 0.6, _fire_mat, 1.25, [0.5, 1.5], 180.0, [1.0, 6.5], Vector3(0, 2.5, 0), 4.5, [Color(1.0, 0.5, 0.15, 1.0), Color(0.7, 0.13, 0.02, 0.9), Color(0.08, 0.06, 0.06, 0.0)])
	_make("pillar", 5, 30, 2.6, smoke, 1.3, [0.5, 1.8], 55.0, [0.8, 3.6], Vector3(0, 1.2, 0), 1.6, [Color(0.09, 0.085, 0.08, 0.0), Color(0.05, 0.047, 0.045, 0.9), Color(0.09, 0.09, 0.09, 0.0)])
	_make("embers", 5, 40, 1.1, spark, Vector3(0.018, 0.07, 0.018), [0.4, 1.0], 80.0, [4.0, 13.0], Vector3(0, -9, 0), 0.8, [Color(1, 0.85, 0.5), Color(1, 0.25, 0.03)])
	var fizz := StandardMaterial3D.new()
	fizz.albedo_color = Color(0.72, 0.50, 0.28)
	fizz.roughness = 0.2
	_make("fizz", 12, 20, 0.7, fizz, Vector3(0.03, 0.06, 0.03), [0.4, 1.0], 28.0, [2.0, 7.0], Vector3(0, -10, 0), 0.5, [])
	_make("toner", 26, 8, 1.7, smoke, 0.85, [0.5, 1.5], 80.0, [0.1, 0.7], Vector3(0, 0.1, 0), 0.6, [Color(0.02, 0.02, 0.03, 0.0), Color(0.03, 0.03, 0.04, 0.75), Color(0.05, 0.05, 0.06, 0.0)])
	_make("flames", 24, 7, 0.6, _fire_mat, 0.5, [0.7, 1.2], 20.0, [0.6, 1.8], Vector3(0, 1.8, 0), 0.8, [Color(1.0, 0.55, 0.15, 0.9), Color(0.9, 0.2, 0.03, 0.8), Color(0.1, 0.07, 0.06, 0.0)])
	_make("volts", 10, 16, 0.28, _volt_mat(), Vector3(0.012, 0.13, 0.012), [0.4, 1.0], 180.0, [2.0, 7.0], Vector3(0, -8, 0), 1.0, [])
	_setup_light()
	_stains = _quads("res://src/stain.gdshader", 200, false)
	_marks = _quads("res://src/decal.gdshader", 220, true)
	_setup_tracers()


# ---------- construction ----------
func _puff_mat(glow: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://src/puff.gdshader")
	m.set_shader_parameter("noise", _noise)
	m.set_shader_parameter("glow", glow)
	return m


func _volt_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.7, 0.88, 1.0)
	m.emission_enabled = true
	m.emission = Color(0.3, 0.65, 1.0)
	m.emission_energy_multiplier = 5.0
	return m


static func _emitter(n: int, life: float, mat: Material, size: Variant, grow: Array, spread: float, vel: Array, grav: Vector3, damp: float, cols: Array) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = n
	p.lifetime = life
	p.emitting = false
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-8, -4, -8), Vector3(16, 12, 16))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 0, 1)
	pm.spread = spread
	pm.initial_velocity_min = vel[0]
	pm.initial_velocity_max = vel[1]
	pm.gravity = grav
	pm.damping_min = damp * 0.7
	pm.damping_max = damp
	pm.lifetime_randomness = 0.35
	var streak: bool = size is Vector3
	if streak:
		pm.particle_flag_align_y = true
	var cv := Curve.new()
	cv.max_value = 2.0
	cv.add_point(Vector2(0, grow[1] if streak else grow[0]))
	cv.add_point(Vector2(1, grow[0] * 0.3 if streak else grow[1]))
	var ct := CurveTexture.new()
	ct.curve = cv
	pm.scale_curve = ct
	pm.scale_min = 0.7
	pm.scale_max = 1.25
	if not cols.is_empty():
		var g := Gradient.new()
		g.offsets = PackedFloat32Array(range(cols.size()).map(func(i: int) -> float: return float(i) / (cols.size() - 1)))
		g.colors = PackedColorArray(cols)
		var gt := GradientTexture1D.new()
		gt.gradient = g
		pm.color_ramp = gt
	p.process_material = pm
	if streak:
		var b := BoxMesh.new()
		b.size = size
		b.material = mat
		p.draw_pass_1 = b
	else:
		var q := QuadMesh.new()
		q.size = Vector2.ONE * float(size)
		q.material = mat
		p.draw_pass_1 = q
	return p


func _make(kind: String, copies: int, n: int, life: float, mat: Material, size: Variant, grow: Array, spread: float, vel: Array, grav: Vector3, damp: float, cols: Array) -> void:
	var a := []
	for i in copies:
		var p := _emitter(n, life, mat, size, grow, spread, vel, grav, damp, cols)
		p.one_shot = true
		p.explosiveness = 0.92
		add_child(p)
		a.append(p)
	_pool[kind] = a
	_at[kind] = 0


## The words of the non-violent mode.
static func mild(text: String) -> String:
	if gentle and text.containsn("kill") or gentle and text.begins_with("Crush"):
		for m: Array in MILD:
			text = RegEx.create_from_string(m[0]).sub(text, m[1], true)
	return text


## Sheets of paper in the air: what comes out of colleagues in the non-violent mode.
func sheets(p: Vector3, n: int, force := 1.0) -> void:
	for i in n:
		debris.add(p + _rnd() * 0.15, (_rnd() + Vector3(0, 1.1, 0)) * force * randf_range(0.6, 1.8), Vector3(0.13, 0.004, 0.18), Color(0.9, 0.9, 0.86), 4.0, 2.2)


## A puff of particles in the given direction.
func puff(kind: String, p: Vector3, dir := Vector3.UP, size := 1.0) -> void:
	if gentle and kind == "drops":
		return
	if gentle and kind == "mist":
		kind = "dust"
		size *= 0.5
	var a: Array = _pool[kind]
	var e: GPUParticles3D = a[_at[kind]]
	_at[kind] = (_at[kind] + 1) % a.size()
	e.transform = Transform3D(_along(dir).scaled(Vector3.ONE * size), p)
	e.amount_ratio = clampf(size, 0.35, 1.0)
	e.restart()


static func _along(d: Vector3) -> Basis:
	d = d.normalized() if d.length() > 0.001 else Vector3.UP
	return Basis.looking_at(-d, Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT)


func _setup_light() -> void:
	for i in 10:
		var l := OmniLight3D.new()
		l.light_energy = 0.0
		l.omni_range = 6.0
		l.visible = false
		add_child(l)
		_light.append(l)


func _quads(shader: String, n: int, custom: bool) -> MultiMeshInstance3D:
	var mi := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = custom
	var disc := PlaneMesh.new()
	disc.size = Vector2.ONE
	var sm := ShaderMaterial.new()
	sm.shader = load(shader)
	disc.material = sm
	mm.mesh = disc
	mm.instance_count = n
	mm.visible_instance_count = 0
	mi.multimesh = mm
	mi.custom_aabb = AABB(Vector3(-5, -1, -5), Vector3(50, 5, 50))
	add_child(mi)
	return mi


func _setup_tracers() -> void:
	for k in 2:
		var mi := MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		var b := BoxMesh.new()
		b.size = Vector3.ONE
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.vertex_color_use_as_albedo = true
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		b.material = m
		mm.mesh = b
		mm.instance_count = 160 if k == 0 else 420
		mm.visible_instance_count = 0
		mi.multimesh = mm
		mi.custom_aabb = AABB(Vector3(-5, -1, -5), Vector3(50, 6, 50))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		if k == 0: _tracers = mi
		else: _arc_mm = mi
	_streaks = MultiMeshInstance3D.new()
	var sm := MultiMesh.new()
	sm.transform_format = MultiMesh.TRANSFORM_3D
	sm.use_colors = true
	sm.use_custom_data = true
	var quad := PlaneMesh.new()
	quad.size = Vector2.ONE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://src/streak.gdshader")
	mat.set_shader_parameter("noise", _noise)
	quad.material = mat
	sm.mesh = quad
	sm.instance_count = 200
	sm.visible_instance_count = 0
	_streaks.multimesh = sm
	_streaks.custom_aabb = AABB(Vector3(-5, -1, -5), Vector3(50, 6, 50))
	_streaks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_streaks)


func clear() -> void:
	for mi in [_stains, _marks]:
		mi.multimesh.visible_instance_count = 0
	_si = 0
	_mi = 0
	_live.clear()
	_shots.clear()
	_jets.clear()
	_arcs.clear()
	for b in _burning:
		b.v = null
		b.p.emitting = false
	debris.clear()


# ---------- shots ----------
## Shot: flash, light, smoke, casing.
func shot(id: String, at: Vector3, dir: Vector2) -> void:
	var g: Dictionary = GUNS.get(id, {})
	if g.is_empty():
		return
	var d := Vector3(dir.x, 0, dir.y)
	if g.fl > 0.0:
		var q: Dictionary = FLASH.get(id, FLASH.pistol)
		_jets.append({"a": at - d * minf(g.k * 0.06, 0.13), "d": d, "q": q, "t": 0.0, "z": randf(), "big": randf_range(0.8, 1.2) * (0.5 if calm else 1.0)})
		if _jets.size() > 16:
			_jets.pop_front()
		flash(at + d * 0.25, q.c.lerp(Color(1, 0.8, 0.55), 0.5), 1.4 + 2.2 * g.fl, 0.05)
	if g.sm > 0.0:
		puff("smoke", at + d * 0.12, d + Vector3(0, 0.25, 0), 0.45 + 0.35 * g.sm)
	if g.has("sh"):
		var side := Vector3(-d.z, 0, d.x)                  # ejected to the right of the barrel
		debris.add(at - d * 0.4, side * randf_range(1.3, 2.3) + Vector3(0, randf_range(1.6, 2.6), 0) - d * randf_range(0.0, 0.7), g.sh[0], g.sh[1], 7.0)


## The revolver and the double-barrel drop all their casings together, on reload.
func dump_shells(id: String, p: Vector3) -> void:
	var n: int = {"revolver": 6, "dbarrel": 2}.get(id, 0)
	for i in n:
		debris.add(p, Vector3(randf_range(-0.6, 0.6), randf_range(0.2, 0.9), randf_range(-0.6, 0.6)), Vector3(0.012, 0.012, 0.034) if n == 6 else Vector3(0.022, 0.022, 0.065), BRASS if n == 6 else Color(0.65, 0.06, 0.04), 8.0)


## Tracer: a short streak running from muzzle to target. proj: a dart or nail, which stays stuck.
func tracer(a: Vector3, b: Vector3, electric := false, proj := "", stick := false, gun := "") -> void:
	if electric:
		arc(a, b)
		return
	var l := a.distance_to(b)
	if l < 0.25 or _live.size() > 150:
		return
	match proj:
		"bolt": _live.append({"a": a, "b": b, "l": l, "s": 0.0, "v": 38.0, "len": 0.42, "w": 0.016, "c": Color(0.55, 0.42, 0.3), "stick": stick})
		"nail": _live.append({"a": a, "b": b, "l": l, "s": 0.0, "v": 45.0, "len": 0.1, "w": 0.01, "c": Color(0.8, 0.85, 0.9), "stick": stick})
		_: _bullet(a, b, l, gun)


func _bullet(a: Vector3, b: Vector3, l: float, gun: String) -> void:
	var q: Dictionary = TRACE.get(gun, TRACE.pistol)
	var n: int = _count.get(gun, 0)
	_count[gun] = n + 1
	var hot: bool = n % int(q.get("every", 1)) == 0
	_shots.append({"a": a, "d": (b - a) / l, "l": l, "s": 0.0, "q": q, "p": 1.0 if hot else 0.22, "t": 0.0, "z": randf(), "hot": hot})
	if _shots.size() > 90:
		_shots.pop_front()


## Draws the bright drops, air trails and beams: a single MultiMesh.
func _draw_shots(dt: float) -> void:
	var mm := _streaks.multimesh
	var n := 0
	for i in range(_shots.size() - 1, -1, -1):
		var t: Dictionary = _shots[i]
		var q: Dictionary = t.q
		if q.has("beam"):
			t.t += dt
			if t.t > q.dur:
				_shots.remove_at(i)
			else:
				n = _streak(mm, n, t, 0.0, t.l, q.w, q.c, 2.0, 1.0 - t.t / q.dur)
			continue
		var tail: float = maxf(0.0, t.s - q.len)
		if tail < t.l:                                      # the drop shortens against the target, it does not go through
			n = _streak(mm, n, t, tail, minf(maxf(t.s, 0.25), t.l), q.w, q.c, 0.0, t.p)
			t.s += q.v * dt * randf_range(0.92, 1.08)
		else:
			t.t += dt
		if q.has("air"):
			var k: float = 1.0 - t.t / q.dur
			if k > 0.0:                                     # widens and thins out
				n = _streak(mm, n, t, 0.15, minf(t.s, t.l), 0.05 + 0.13 * (1.0 - k), Color(0.62, 0.68, 0.78), 1.0, q.air * k * k)
		if tail >= t.l and t.t >= q.get("dur", 0.0):
			_shots.remove_at(i)
	for i in range(_jets.size() - 1, -1, -1):
		var t: Dictionary = _jets[i]
		var q: Dictionary = t.q
		if t.t > q.dur:
			_jets.remove_at(i)
			continue
		var k: float = 1.0 - 0.55 * t.t / q.dur                # one full frame, then it goes out
		for j: Array in q.j:
			var one := {"a": t.a, "d": t.d.rotated(Vector3.UP, deg_to_rad(j[0])), "z": t.z + j[0] * 0.013}
			n = _streak(mm, n, one, 0.0, j[1] * t.big * k, j[2], q.c, 3.0, k)
		n = _streak(mm, n, {"a": t.a - t.d * q.ball * 0.42, "d": t.d, "z": t.z}, 0.0, q.ball, q.ball, q.c, 4.0, k)
		t.t += dt
	mm.visible_instance_count = n


func _streak(mm: MultiMesh, n: int, t: Dictionary, from: float, to: float, w: float, c: Color, kind: float, power: float) -> int:
	if n >= mm.instance_count or to - from < 0.02:
		return n
	var y: Vector3 = Vector3.UP if absf(t.d.y) < 0.95 else Vector3.RIGHT
	var x := y.cross(t.d).normalized()
	mm.set_instance_transform(n, Transform3D(Basis(x * w, t.d.cross(x) * w, t.d * (to - from)), t.a + t.d * (from + to) * 0.5))
	mm.set_instance_color(n, c)
	mm.set_instance_custom_data(n, Color(kind, power, t.z, 0.0))
	return n + 1


## Grenade: an arc with a smoke trail; the server commands the blast.
func grenade(a: Vector3, b: Vector3, t: float) -> void:
	_live.append({"a": a, "b": b, "l": 1.0, "s": 0.0, "v": 1.0 / maxf(t, 0.05), "gren": true, "tr": 0.0})


## Impact on a wall or furniture, by material.
func impact(p: Vector3, normal: Vector3, mat: String, size := 1.0) -> void:
	var c: Array = MATS.get(mat, MATS.wall)
	match mat:
		"metal":
			puff("sparks", p, normal + Vector3(0, 0.3, 0), 0.6 + size * 0.4)
			flash(p + normal * 0.1, Color(1, 0.75, 0.4), 1.2, 0.05)
		"wall":
			puff("dust", p, normal, 0.6 + size * 0.4)
			if randf() < 0.35:
				puff("sparks", p, normal, 0.4)
			var was := walls.shot(p, normal, size, self) if is_instance_valid(walls) else -1.0
			if was < 0.0:
				mark(p, normal, 0, randf_range(0.07, 0.11) * (0.8 + size * 0.4))
			elif was > 0.45:                                # down to the brick
				c = [Color(0.36, 0.15, 0.10), Color(0.27, 0.10, 0.07), Color(0.5, 0.48, 0.44)]
		_:
			puff("dust", p, normal, 0.45 + size * 0.2)
	for i in (2 if mat == "wall" else 3):
		debris.add(p + normal * 0.03, (normal + _rnd() * 0.7) * randf_range(1.0, 3.2) + Vector3(0, 1, 0), Vector3(0.008, randf_range(0.012, 0.03), randf_range(0.02, 0.07 if mat == "wood" else 0.035)), c.pick_random(), 4.0)


## Splinters from furniture being hit.
func chips(p: Vector3, dir: Vector2, mat: String, n: int) -> void:
	var d := Vector3(dir.x, 0, dir.y).normalized()
	for i in n:
		debris.add(p + _rnd() * 0.15, (d + _rnd() * 0.8) * randf_range(0.8, 2.6) + Vector3(0, 1.4, 0), Vector3(0.01, randf_range(0.02, 0.05), randf_range(0.04, 0.12)), MATS.get(mat, MATS.wood).pick_random(), 5.0)
	puff("sparks" if mat == "metal" else "dust", p, d, 0.5)


## Hit on a body: mist, drops along the shot, a stain behind and a splash on the wall if it is near.
func blood(p: Vector3, dir: Vector2, size := 1.0) -> void:
	var d := Vector3(dir.x, 0, dir.y)
	puff("mist", p, d, 0.6 + 0.4 * size)
	if gentle:
		if randf() < 0.35:
			sheets(p, 1)
		return
	puff("drops", p, d + Vector3(0, 0.25, 0), 0.6 + 0.4 * size)
	if randf() < 0.5:
		stain(Vector2(p.x, p.z) + dir * randf_range(0.4, 1.4), randf_range(0.15, 0.4) * size)
	if room:
		var g := room.ray(Vector2(p.x, p.z), dir, 1.8)
		if g < 1.7:
			var s := surface(Vector2(p.x, p.z), dir, g)
			if s.mat == "wall":
				var at := Vector3(s.p.x, p.y + randf_range(-0.35, 0.1), s.p.y)
				if is_instance_valid(walls):
					walls.blood(at, s.n, randf_range(0.14, 0.34) * size)
				else:
					mark(at, Vector3(s.n.x, 0, s.n.y), 1, randf_range(0.35, 0.8) * size)


## Where and on what a shot ends: exact point, normal and material ("" = into thin air).
func surface(o: Vector2, d: Vector2, dist: float) -> Dictionary:
	var t := maxf(0.0, dist - 0.16)
	while t < dist + 0.2:
		var q := o + d * t
		var c := Room.cell_of(q)
		if not room.inside(c) or room.kind[room.idx(c)] >= Room.HIGH:
			var b := Vector2(Room.cell_of(o + d * (t - 0.02)) - c)
			var n := Vector2(signf(b.x), 0) if b.x != 0.0 else Vector2(0, signf(b.y))
			if n == Vector2.ZERO:
				n = -d
			var id: int = room.owner_id[room.idx(c)] if room.inside(c) else -2
			return {"p": q, "n": n, "mat": DB.FURN[room.furn[id].type].mat if room.furn.has(id) else "wall"}
		t += 0.02
	return {"p": o + d * dist, "n": -d, "mat": ""}


func mark(p: Vector3, normal: Vector3, kind: int, s: float) -> void:
	var mm := _marks.multimesh
	var y := normal.normalized()
	var z := Vector3.DOWN if absf(y.y) < 0.9 else Vector3(sin(p.x * 9.0), 0, cos(p.x * 9.0))
	var b := Basis(y.cross(z).normalized() * -1.0, y, z)
	b.x = y.cross(z).normalized()
	mm.set_instance_transform(_mi, Transform3D(b.scaled_local(Vector3(s, 1, s)), p + y * (0.006 + 0.00003 * _mi)))
	mm.set_instance_custom_data(_mi, Color(kind, randf(), 0, 0))
	_mi = (_mi + 1) % mm.instance_count
	mm.visible_instance_count = maxi(mm.visible_instance_count, _mi)


func stain(p: Vector2, s: float) -> void:
	if gentle:
		return
	var mm := _stains.multimesh
	var b := Basis(Vector3.UP, randf() * TAU).scaled(Vector3(s, 1, s * randf_range(0.55, 1.0)))
	mm.set_instance_transform(_si, Transform3D(b, Vector3(p.x, 0.003 + _si * 0.00002, p.y)))
	_si = (_si + 1) % mm.instance_count
	mm.visible_instance_count = maxi(mm.visible_instance_count, _si)


func flash(p: Vector3, col := Color(1, 0.75, 0.4), e := 3.0, dur := 0.06) -> void:
	var l := _light[_li]
	_li = (_li + 1) % _light.size()
	l.position = p
	l.light_color = col
	l.light_energy = minf(e * 0.25, 1.5) if calm else e
	l.visible = true
	var tw := create_tween()
	tw.tween_property(l, "light_energy", 0.0, dur)
	tw.tween_callback(func() -> void: l.visible = l.light_energy > 0.01)


## Swing: a pale trail following the blade.
func sweep(p: Vector3, dir: Vector2, reach: float) -> void:
	if _sweep.size() < 5:
		var n := MeshInstance3D.new()
		n.mesh = ArrayMesh.new()
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.vertex_color_use_as_albedo = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		n.material_override = m
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var v := PackedVector3Array()
		var c := PackedColorArray()
		for i in 25:                                        # sector from right to left, denser at the end
			var a := lerpf(-1.2, 1.2, i / 24.0)
			for r: float in [0.72, 1.0]:
				v.append(Vector3(sin(a) * r, 0, cos(a) * r))
				c.append(Color(0.85, 0.92, 1.0, pow(i / 24.0, 2.0) * (0.16 if r == 1.0 else 0.0)))
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_COLOR] = c
		(n.mesh as ArrayMesh).add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, arr)
		add_child(n)
		_sweep.append(n)
	var s := _sweep[_wi % _sweep.size()]
	_wi += 1
	s.transform = Transform3D(Basis(Vector3.UP, atan2(dir.x, dir.y)).scaled(Vector3(reach, 1, reach)), p)
	s.transparency = 0.0
	s.visible = true
	create_tween().tween_property(s, "transparency", 1.0, 0.2)


# ---------- explosions and wreckage ----------
func boom(p: Vector3, size := 1.0) -> void:
	puff("fireball", p + Vector3(0, 0.35, 0), Vector3.UP, size)
	puff("pillar", p + Vector3(0, 0.5, 0), Vector3.UP, size)
	puff("embers", p + Vector3(0, 0.3, 0), Vector3.UP, size)
	puff("cloud", p + Vector3(0, 0.15, 0), Vector3.UP, size)
	mark(p * Vector3(1, 0, 1), Vector3.UP, 2, 2.6 * size)
	flash(p + Vector3(0, 1, 0), Color(1, 0.6, 0.25), 16.0 * size, 0.45)
	for i in 16:
		debris.add(p + Vector3(0, 0.2, 0), (_rnd() + Vector3(0, 0.9, 0)) * randf_range(2.0, 7.0), Vector3.ONE * randf_range(0.02, 0.07), Color(0.1, 0.1, 0.1).lerp(Color(0.4, 0.38, 0.35), randf()), 6.0)
	shake = maxf(shake, 0.35 * size)
	if is_instance_valid(walls):
		walls.blast(p, size, self)


## Furniture giving way: panels, planks and contents fly, each according to what it is made of.
func wreck(f: Dictionary, area: Rect2) -> void:
	var d: Dictionary = DB.FURN[f.type]
	var box := RoomView.box_of(f.type).size
	var high: float = 0.5 if f.toppled else box.y
	var mid := area.get_center()
	var cols: Array = MATS[d.mat]
	var big: int = {"metal": 9, "wood": 12, "plastic": 7, "cloth": 8, "clay": 6}[d.mat]
	if d.has("light"):
		big = 5
	for i in big:
		var s := Vector3(randf_range(0.25, 0.75) * minf(box.x, 1.4), 0.03, randf_range(0.12, 0.4)) if not d.has("light") else Vector3(0.18, 0.025, 0.08)
		if d.mat == "wood":
			s = Vector3(randf_range(0.35, 0.95) * minf(box.x, 1.4), 0.035, randf_range(0.06, 0.16))
		debris.add(_inside(area, high), _burst(mid, area, 2.6), s, cols.pick_random(), 13.0).w *= 0.4
	for i in 26:
		debris.add(_inside(area, high), _burst(mid, area, 3.6), Vector3(0.015, randf_range(0.02, 0.06), randf_range(0.05, 0.16)), cols.pick_random(), 9.0)
	match f.type:
		"bookshelf":
			for i in 22:
				debris.add(_inside(area, high), _burst(mid, area, 2.2), Vector3(0.05, 0.22, 0.16), Color.from_hsv(randf(), 0.55, randf_range(0.25, 0.6)), 14.0)
		"cabinet", "desk", "table", "copier":
			for i in 20:
				debris.add(_inside(area, high) + Vector3(0, 0.3, 0), _burst(mid, area, 2.0) + Vector3(0, 1.6, 0), Vector3(0.2, 0.004, 0.28), Color(0.9, 0.9, 0.86), 14.0, 2.2)
		"rack", "fridge":
			for i in 10:
				debris.add(_inside(area, high), _burst(mid, area, 2.6), Vector3(0.09, 0.07, 0.12), [Color(0.1, 0.5, 0.3), Color(0.7, 0.12, 0.1), Color(0.12, 0.12, 0.14)].pick_random(), 12.0)
		"sofa":
			for i in 24:
				debris.add(_inside(area, high), _burst(mid, area, 2.0) + Vector3(0, 1, 0), Vector3.ONE * randf_range(0.04, 0.11), Color(0.85, 0.8, 0.62), 11.0, 1.5)
	var c := Vector3(mid.x, high * 0.4, mid.y)
	puff("cloud", c, Vector3.UP, 0.6 if d.has("light") else 1.1)
	if d.mat == "metal" or f.type == "copier":
		for i in 3:
			puff("sparks", _inside(area, high), Vector3.UP + _rnd(), 1.0)
		flash(c + Vector3(0, 0.6, 0), Color(1, 0.8, 0.5), 3.0, 0.15)
	if f.type in ["rack", "copier"]:
		puff("volts", c, Vector3.UP, 1.0)
	shake = maxf(shake, 0.05 if d.has("light") else 0.16)


## Pieces of a pane falling into the room.
func glass(p: Vector3, dir: Vector2, size: Vector2, n: int) -> void:
	var d := Vector3(dir.x, 0, dir.y)
	var side := Vector3(-d.z, 0, d.x)
	for i in n:
		debris.add(p + side * randf_range(-0.5, 0.5) * size.x + Vector3(0, randf_range(-0.5, 0.5) * size.y, 0) + d * 0.06, d * randf_range(0.3, 1.6) + _rnd() * 0.4, Vector3(randf_range(0.02, 0.09), 0.006, randf_range(0.02, 0.07)), MATS.glass.pick_random(), 14.0)


func door_burst(p: Vector3, dir: Vector2) -> void:
	var d := Vector3(dir.x, 0, dir.y)
	var side := Vector3(-d.z, 0, d.x)
	for i in 14:
		debris.add(p + side * randf_range(-0.6, 0.6) + Vector3(0, randf_range(0.3, 2.0), 0), d * randf_range(1.5, 4.5) + _rnd(), Vector3(randf_range(0.15, 0.6), 0.03, randf_range(0.05, 0.15)), MATS.wood.pick_random(), 10.0)
	puff("cloud", p + Vector3(0, 0.9, 0) + d * 0.3, d, 0.9)
	shake = maxf(shake, 0.12)


func _inside(a: Rect2, high: float) -> Vector3:
	return Vector3(randf_range(a.position.x, a.end.x), randf_range(0.1, maxf(high, 0.3)), randf_range(a.position.y, a.end.y))


func _burst(_mid: Vector2, _a: Rect2, v: float) -> Vector3:
	var r := _rnd()
	return Vector3(r.x, absf(r.y) + 0.35, r.z) * v * randf_range(0.3, 1.0)


func _rnd() -> Vector3:
	return Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1))


# ---------- continuous jets ----------
## Flamethrower (hot) or extinguisher: one jet per player, alive while shots keep coming. reach: free space ahead.
func stream(key: int, from: Vector3, dir: Vector2, hot: bool, reach: float, green := false) -> void:
	var k := key * 3 + int(hot) + int(green)
	if not _streams.has(k):
		var p: GPUParticles3D
		if hot:
			var tones := [Color(0.55, 0.6, 1.0, 0.8), Color(1.0, 0.42, 0.09, 1.0), Color(0.8, 0.17, 0.02, 0.9), Color(0.09, 0.07, 0.07, 0.0)]
			if green:                                  # modified coffee
				tones = [Color(0.7, 1.0, 0.8, 0.8), Color(0.12, 1.0, 0.22, 1.0), Color(0.03, 0.6, 0.12, 0.9), Color(0.05, 0.08, 0.05, 0.0)]
			p = _emitter(240, 0.55, _fire_mat, 0.75, [0.16, 1.8], 6.0, [7.5, 9.5], Vector3(0, 2.2, 0), 1.5, tones)
		else:
			p = _emitter(260, 0.95, _pool.smoke[0].draw_pass_1.material, 0.8, [0.2, 2.0], 9.0, [6.0, 8.0], Vector3(0, -0.4, 0), 6.0, [Color(0.72, 0.75, 0.78, 0.9), Color(0.62, 0.65, 0.68, 0.6), Color(0.85, 0.88, 0.92, 0.0)])
		add_child(p)
		var l := OmniLight3D.new()
		l.light_color = Color(0.2, 1.0, 0.3) if green else Color(1, 0.5, 0.15)
		l.omni_range = 7.0
		l.visible = false
		add_child(l)
		_streams[k] = {"p": p, "l": l, "t": 0.0, "hot": hot}
	var s: Dictionary = _streams[k]
	s.t = 0.14
	s.p.transform = Transform3D(_along(Vector3(dir.x, -0.06, dir.y)), from)
	s.p.process_material.initial_velocity_max = clampf(reach / 0.5, 2.0, 9.5)
	s.p.process_material.initial_velocity_min = s.p.process_material.initial_velocity_max * 0.8
	s.p.emitting = true
	s.l.position = from + Vector3(dir.x, 0.3, dir.y) * minf(reach, 2.2)
	if hot and is_instance_valid(walls):                   # the flames lick the wall
		var o := Vector2(from.x, from.z)
		var g := room.ray(o, dir, 4.0)
		var hit := surface(o, dir, g) if g < 3.9 else {"mat": ""}
		if hit.mat == "wall":
			walls.scorch(hit.p, hit.n, from.y + randf_range(-0.1, 0.6), randf_range(0.35, 0.75), 0.10)


## Flames on a body or on a pool.
static func fire(radius: float) -> GPUParticles3D:
	var p := _emitter(int(30 + radius * 45), 0.75, _fire_mat, 0.55, [0.7, 1.0], 14.0, [0.7, 2.0], Vector3(0, 1.4, 0), 0.6, [Color(1.0, 0.5, 0.15, 0.0), Color(1.0, 0.38, 0.07, 1.0), Color(0.7, 0.12, 0.02, 0.8), Color(0.07, 0.06, 0.06, 0.0)])
	var pm: ParticleProcessMaterial = p.process_material
	pm.direction = Vector3.UP
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(radius, 0.05 if radius > 0.4 else 0.7, radius)
	p.emitting = true
	return p


## A body catches fire: the flames follow it, even when dead.
func ignite(v: HordeView.V, secs: float) -> void:
	for b in _burning:
		if b.v == v:
			b.t = secs
			return
	for b in _burning:
		if b.v == null:
			b.v = v
			b.t = secs
			b.p.emitting = true
			return
	if _burning.size() < 14:
		var p := fire(0.22)
		add_child(p)
		_burning.append({"v": v, "t": secs, "p": p})


func _burn(dt: float) -> void:
	for b in _burning:
		if b.v == null:
			continue
		b.t -= dt
		b.p.position = Vector3(b.v.pos.x, 0.25 if b.v.dead >= 0.0 else 0.95, b.v.pos.y)
		if b.t <= 0.0:
			b.v = null
			b.p.emitting = false


var _burning: Array[Dictionary] = []


# ---------- electricity ----------
func arc(a: Vector3, b: Vector3) -> void:
	_arcs.append({"a": a, "b": b, "t": 0.16})
	if _arcs.size() > 12:
		_arcs.pop_front()
	puff("volts", b, Vector3.UP, 0.8)


func _process(dt: float) -> void:
	kick = kick.lerp(Vector2.ZERO, 1.0 - exp(-dt * 16.0))
	_fly(dt)
	_draw_shots(dt)
	_volts(dt)
	_burn(dt)
	for s: Dictionary in _streams.values():
		s.t -= dt
		if s.t <= 0.0:
			s.p.emitting = false
			s.l.visible = false
		elif s.hot:
			s.l.visible = true
			s.l.light_energy = 2.5 if calm else randf_range(3.0, 5.5)


func _fly(dt: float) -> void:
	var mm := _tracers.multimesh
	var n := 0
	for i in range(_live.size() - 1, -1, -1):
		var t: Dictionary = _live[i]
		t.s += t.v * dt
		if t.has("gren"):
			var k: float = minf(t.s, 1.0)
			var p: Vector3 = t.a.lerp(t.b, k) + Vector3(0, sin(k * PI) * 0.7, 0)
			if n < mm.instance_count:
				mm.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3.ONE * 0.09), p))
				mm.set_instance_color(n, Color(0.35, 0.42, 0.28))
				n += 1
			t.tr -= dt
			if t.tr <= 0.0:
				t.tr = 0.05
				puff("smoke", p, Vector3.UP, 0.4)
			if k >= 1.0:
				_live.remove_at(i)
			continue
		var head: float = minf(t.s, t.l)
		var tail: float = clampf(t.s - t.len, 0.0, t.l)
		if tail >= t.l - 0.01 or (t.stick and t.s >= t.l):
			if t.stick:
				var d: Vector3 = (t.b - t.a).normalized()
				var b := debris.add(t.b - d * t.len * 0.35, Vector3.ZERO, Vector3(t.w, t.w, t.len), t.c, 12.0)
				b.q = _along(d).get_rotation_quaternion()
				b.rest = true
			_live.remove_at(i)
			continue
		if n >= mm.instance_count:
			continue
		var dir: Vector3 = (t.b - t.a) / t.l
		mm.set_instance_transform(n, Transform3D(_along(dir).scaled_local(Vector3(t.w, t.w, maxf(head - tail, 0.02))), t.a + dir * (head + tail) * 0.5))
		mm.set_instance_color(n, t.c)
		n += 1
	mm.visible_instance_count = n


func _volts(dt: float) -> void:
	var mm := _arc_mm.multimesh
	var n := 0
	for i in range(_arcs.size() - 1, -1, -1):
		var e: Dictionary = _arcs[i]
		e.t -= dt
		if e.t <= 0.0:
			_arcs.remove_at(i)
			continue
		if randf() < 0.25:                                  # flicker
			continue
		for strand in 3:                                    # core, thin branch and light blue halo
			var l: float = e.a.distance_to(e.b)
			var steps := clampi(int(l / 0.11), 5, 26)
			var bow := _rnd() * 0.14 * minf(l, 1.5)
			var from: Vector3 = e.a
			for k in range(1, steps + 1):
				var f := float(k) / steps
				var to: Vector3 = e.a.lerp(e.b, f) + (_rnd() * 0.075 * (1.0 + 0.8 * (strand % 2)) + bow * sin(f * PI) if k < steps else Vector3.ZERO)
				n = _segment(mm, n, from, to, [0.014, 0.008, 0.07][strand], Color(0.8, 0.92, 1.0) if strand < 2 else Color(0.03, 0.12, 0.32))
				if strand == 0 and randf() < 0.18:          # branch
					n = _segment(mm, n, to, to + _rnd() * 0.4, 0.007, Color(0.5, 0.75, 1.0))
				from = to
	mm.visible_instance_count = n


func _segment(mm: MultiMesh, n: int, a: Vector3, b: Vector3, w: float, c: Color) -> int:
	if n >= mm.instance_count or a.distance_to(b) < 0.01:
		return n
	mm.set_instance_transform(n, Transform3D(_along(b - a).scaled_local(Vector3(w, w, a.distance_to(b))), (a + b) * 0.5))
	mm.set_instance_color(n, c)
	return n + 1
