class_name Fx
extends Node3D
## Effetti: traccianti, lampi, sangue, esplosioni. Tutto a riserva fissa.

var _tr: Array[MeshInstance3D] = []
var _ti := 0
var _blood: Array[GPUParticles3D] = []
var _bi := 0
var _boom: Array[GPUParticles3D] = []
var _oi := 0
var _light: Array[OmniLight3D] = []
var _li := 0
var _stains: MultiMeshInstance3D
var _si := 0
var shake := 0.0


func _ready() -> void:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.8, 0.4)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.7, 0.3)
	m.emission_energy_multiplier = 3.0
	var bm := BoxMesh.new()
	bm.size = Vector3(0.02, 0.02, 1)
	for i in 48:
		var t := MeshInstance3D.new()
		t.mesh = bm
		t.material_override = m
		t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		t.visible = false
		add_child(t)
		_tr.append(t)
	for i in 16:
		_blood.append(_burst(18, Color(0.28, 0.01, 0.01), 0.045, 3.2, 0.5, false))
	for i in 5:
		_boom.append(_burst(70, Color(1.0, 0.45, 0.1), 0.13, 8.0, 0.45, true))
	for i in 8:
		var l := OmniLight3D.new()
		l.light_energy = 0.0
		l.omni_range = 5.0
		add_child(l)
		_light.append(l)
	_stains = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var disc := PlaneMesh.new()
	disc.size = Vector2.ONE
	var sm := ShaderMaterial.new()
	sm.shader = load("res://src/stain.gdshader")
	disc.material = sm
	mm.mesh = disc
	mm.instance_count = 160
	mm.visible_instance_count = 0
	_stains.multimesh = mm
	_stains.custom_aabb = AABB(Vector3(-5, -1, -5), Vector3(50, 3, 50))
	add_child(_stains)


func _burst(n: int, col: Color, size: float, vel: float, life: float, glow: bool) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = n
	p.one_shot = true
	p.explosiveness = 0.95
	p.lifetime = life
	p.emitting = false
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 0.6, 1)
	pm.spread = 180.0 if glow else 35.0
	pm.initial_velocity_min = vel * 0.3
	pm.initial_velocity_max = vel
	pm.gravity = Vector3(0, -9, 0)
	pm.scale_min = 0.5
	pm.scale_max = 1.5
	p.process_material = pm
	var q := BoxMesh.new()
	q.size = Vector3.ONE * size
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	if glow:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = 4.0
	q.material = m
	p.draw_pass_1 = q
	add_child(p)
	return p


func clear() -> void:
	_stains.multimesh.visible_instance_count = 0
	_si = 0


func tracer(a: Vector3, b: Vector3) -> void:
	if a.distance_to(b) < 0.3:
		return
	var t := _tr[_ti]
	_ti = (_ti + 1) % _tr.size()
	t.visible = true
	t.look_at_from_position((a + b) / 2, b, Vector3.UP)
	t.scale = Vector3(1, 1, a.distance_to(b))
	var tw := create_tween()
	tw.tween_property(t, "scale:x", 0.05, 0.07)
	tw.tween_callback(func() -> void: t.visible = false)


func flash(p: Vector3, col := Color(1, 0.75, 0.4), e := 3.0, dur := 0.06) -> void:
	var l := _light[_li]
	_li = (_li + 1) % _light.size()
	l.position = p
	l.light_color = col
	l.light_energy = e
	create_tween().tween_property(l, "light_energy", 0.0, dur)


func blood(p: Vector3, dir: Vector2) -> void:
	var b := _blood[_bi]
	_bi = (_bi + 1) % _blood.size()
	b.position = p
	b.rotation.y = atan2(dir.x, dir.y)
	b.restart()


func stain(p: Vector2, s: float) -> void:
	var mm := _stains.multimesh
	var b := Basis(Vector3.UP, randf() * TAU).scaled(Vector3(s, 1, s * randf_range(0.55, 1.0)))
	mm.set_instance_transform(_si, Transform3D(b, Vector3(p.x, 0.003 + _si * 0.00002, p.y)))
	_si = (_si + 1) % mm.instance_count
	mm.visible_instance_count = maxi(mm.visible_instance_count, _si)


func boom(p: Vector3) -> void:
	var b := _boom[_oi]
	_oi = (_oi + 1) % _boom.size()
	b.position = p + Vector3(0, 0.3, 0)
	b.restart()
	flash(p + Vector3(0, 1, 0), Color(1, 0.6, 0.25), 12.0, 0.35)
	shake = 0.35
