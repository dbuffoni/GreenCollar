class_name HordeView
extends MultiMeshInstance3D
## Disegna tutta l'orda con un MultiMesh. Riceve bersagli (dal server locale o dalla rete) e interpola.

const CAP := 320
## clip -> [animazione, inizio, fine, loop]
const CLIPS := {
	"idle": ["idle", 0.0, -1.0, true], "walk": ["walk", 0.0, -1.0, true], "sprint": ["sprint", 0.0, -1.0, true],
	"attack": ["attack", 0.7, 2.7, true], "stun": ["reaction", 0.0, 1.6, true], "death": ["m/death", 0.0, -1.0, false],
}

class V:
	var type := 0
	var pos: Vector2
	var tpos: Vector2
	var yaw := 0.0
	var tyaw := 0.0
	var state := 0
	var clip := "idle"
	var t := 0.0
	var prev := 0.0
	var blend := 0.0
	var y := 0.0
	var dead := -1.0
	var seen := 0.0
	var flash := 0.0
	var vel: Vector2
	var tint := Color.WHITE
	var rate := 1.0          # ritmo personale delle animazioni
	var size := 1.0
	var ph := 0.0

var height_fn: Callable
var items := {}
var tris := []
var corpses: Array[V] = []
var _range := {}       # clip -> [primo fotogramma, durata s, loop]
var _buf := PackedFloat32Array()
var time := 0.0
var _shadow: MultiMeshInstance3D      # copia molto semplificata, solo per le ombre


func _ready() -> void:
	var scene: Node3D = load("res://assets/characters/infected.glb").instantiate()
	add_child(scene)
	var mi: MeshInstance3D = scene.find_children("*", "MeshInstance3D", true, false)[0]
	var sk: Skeleton3D = scene.find_children("*", "Skeleton3D", true, false)[0]
	var ap: AnimationPlayer = scene.find_children("*", "AnimationPlayer", true, false)[0]
	ap.add_animation_library("m", load("res://assets/characters/marine_animations.tres"))
	var mat := ShaderMaterial.new()
	mat.shader = load("res://src/horde.gdshader")
	var src: BaseMaterial3D = mi.get_active_material(0)
	mat.set_shader_parameter("albedo_tex", src.albedo_texture)
	mat.set_shader_parameter("normal_tex", src.normal_texture)
	mat.set_shader_parameter("bones", _bake(scene, sk, ap, mi.skin))
	multimesh = _multi(_static_mesh(mi.mesh, 3600))
	material_override = mat
	custom_aabb = AABB(Vector3(-10, -2, -10), Vector3(60, 8, 60))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shadow = MultiMeshInstance3D.new()
	_shadow.multimesh = _multi(_static_mesh(mi.mesh, 1100))
	_shadow.material_override = mat
	_shadow.custom_aabb = custom_aabb
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	add_child(_shadow)
	_buf.resize(CAP * 20)
	scene.queue_free()


func _multi(m: Mesh) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = m
	mm.instance_count = CAP
	mm.visible_instance_count = 0
	return mm


## Mesh senza scheletro (ossa e pesi in CUSTOM0/1), ridotta al primo livello sotto max_tris.
func _static_mesh(m: Mesh, max_tris: int) -> ArrayMesh:
	var a := m.surface_get_arrays(0)
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a)
	im.generate_lods(60.0, 0.0, [])
	var pick: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for l in im.get_surface_lod_count(0):
		if pick.size() / 3 > max_tris:
			pick = im.get_surface_lod_indices(0, l)
	a[Mesh.ARRAY_INDEX] = pick
	tris.append(pick.size() / 3)
	var n: int = a[Mesh.ARRAY_VERTEX].size()
	var per: int = a[Mesh.ARRAY_BONES].size() / n
	var b := PackedFloat32Array()
	var w := PackedFloat32Array()
	b.resize(n * 4)
	w.resize(n * 4)
	for i in n:
		for k in 4:
			b[i * 4 + k] = a[Mesh.ARRAY_BONES][i * per + k]
			w[i * 4 + k] = a[Mesh.ARRAY_WEIGHTS][i * per + k]
	a[Mesh.ARRAY_BONES] = null
	a[Mesh.ARRAY_WEIGHTS] = null
	a[Mesh.ARRAY_CUSTOM0] = b
	a[Mesh.ARRAY_CUSTOM1] = w
	var out := ArrayMesh.new()
	var f := Mesh.ARRAY_CUSTOM_RGBA_FLOAT
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, (f << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (f << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	return out


func _bake(root: Node3D, sk: Skeleton3D, ap: AnimationPlayer, skin: Skin) -> ImageTexture:
	var rel := root.global_transform.affine_inverse() * sk.global_transform
	var bn := skin.get_bind_count()
	var bone_of := PackedInt32Array()
	for i in bn:
		var b := skin.get_bind_bone(i)
		bone_of.append(b if b >= 0 else sk.find_bone(skin.get_bind_name(i)))
	var data := PackedFloat32Array()
	var row := 0
	for c in CLIPS:
		var d: Array = CLIPS[c]
		var an := ap.get_animation(d[0])
		var end: float = d[2] if d[2] > 0.0 else an.length
		var frames := int(round((end - d[1]) * 30.0))
		_range[c] = [row, frames / 30.0, d[3]]
		ap.play(d[0])
		var hips := sk.find_bone("Hips")
		for f in frames + 2:                       # due righe in più: interpolazione e chiusura del loop
			var ff := f % frames if d[3] else mini(f, frames - 1)
			ap.seek(d[1] + ff / 30.0, true)
			var hp0 := rel * sk.get_bone_global_pose(hips).origin
			var fix := Transform3D.IDENTITY       # attacco e stordimento restano sul posto: la posizione la decide il server
			if c in ["attack", "stun"]:
				fix.origin = Vector3(-hp0.x, 0, -hp0.z)
			for i in bn:
				var x := fix * rel * sk.get_bone_global_pose(bone_of[i]) * skin.get_bind_pose(i)
				for r in 3:
					data.append_array([x.basis.x[r], x.basis.y[r], x.basis.z[r], x.origin[r]])
			row += 1
	return ImageTexture.create_from_image(Image.create_from_data(bn * 3, row, false, Image.FORMAT_RGBAF, data.to_byte_array()))


func clear() -> void:
	items.clear()
	corpses.clear()


func target(id: int, type: int, state: int, yaw: float, pos: Vector2) -> void:
	var v: V = items.get(id)
	if v == null:
		v = V.new()
		v.type = type
		v.pos = pos
		v.yaw = yaw
		v.ph = fmod(id * 0.7548, 1.0) * 50.0
		v.t = v.ph
		v.rate = 0.75 + 0.55 * fmod(id * 0.5698, 1.0)
		v.size = 0.93 + 0.13 * fmod(id * 0.3247, 1.0)
		var g := 0.8 + 0.25 * fmod(id * 0.618, 1.0)
		v.tint = DB.ZOMBIES[type].tint * Color(g, g * (0.94 + 0.1 * fmod(id * 0.41, 1.0)), g)
		items[id] = v
	v.tpos = pos
	v.tyaw = yaw
	v.state = state
	v.seen = time


func apply_snapshot(b: PackedByteArray) -> void:
	for k in b.size() / 9:
		target(b.decode_u16(k * 9), b.decode_u8(k * 9 + 2), b.decode_u8(k * 9 + 3), b.decode_u8(k * 9 + 4) / 255.0 * TAU,
			Vector2(b.decode_s16(k * 9 + 5), b.decode_s16(k * 9 + 7)) / 500.0)


func kill(id: int, dir: Vector2) -> Vector2:
	var v: V = items.get(id)
	if v == null:
		return Vector2.INF
	items.erase(id)
	v.dead = 0.0
	v.vel = dir * 2.2
	_set_clip(v, "death")
	v.t = 0.25
	corpses.append(v)
	if corpses.size() > 60:
		corpses.pop_front()
	return v.pos


func flash_at(p: Vector2) -> void:
	for v: V in items.values():
		if v.pos.distance_squared_to(p) < 0.16:
			v.flash = 0.16


func _frame(v: V) -> float:
	var r: Array = _range[v.clip]
	return r[0] + (fmod(v.t, r[1]) if r[2] else minf(v.t, r[1] - 0.04)) * 30.0


func _set_clip(v: V, c: String) -> void:
	if v.clip != c:
		v.prev = _frame(v)
		v.blend = 1.0
		v.clip = c
		if c == "attack":          # chi morde parte dall'inizio, chi batte sulle porte da un punto a caso
			v.t = 0.0 if v.state == Horde.S.ATTACK else v.ph


func _process(dt: float) -> void:
	time += dt
	var n := 0
	var k := 1.0 - exp(-dt * 14.0)
	for id in items.keys():
		var v: V = items[id]
		if time - v.seen > 1.0:
			items.erase(id)
			continue
		var old := v.pos
		v.pos = v.pos.lerp(v.tpos, k)
		v.yaw = lerp_angle(v.yaw, v.tyaw, k)
		var d: Dictionary = DB.ZOMBIES[v.type]
		var sp := 1.0
		match v.state:
			Horde.S.ATTACK: _set_clip(v, "attack"); sp = 2.0
			Horde.S.BANG, Horde.S.BREAK:           # alterna colpi e attese, ognuno coi suoi tempi
				var busy := v.state == Horde.S.BREAK or sin(time * (0.4 + v.rate * 0.5) + v.ph) > -0.35
				_set_clip(v, "attack" if busy else "idle")
				sp = 1.4 * v.rate
			Horde.S.STUN: _set_clip(v, "stun"); sp = 1.4
			_:
				var real := (v.pos - old).length() / maxf(dt, 0.001)
				if real < 0.2: _set_clip(v, "idle"); sp = v.rate
				else:
					_set_clip(v, d.clip)
					sp = clampf(real / d.clip_speed, 0.5, 2.2)
		v.t += dt * sp
		v.y = lerpf(v.y, height_fn.call(v.pos), 1.0 - exp(-dt * 10.0))
		if n < CAP:
			_write(n, v, d.scale * v.size)
			n += 1
		v.blend = maxf(0.0, v.blend - dt * 6.0)
		v.flash = maxf(0.0, v.flash - dt * 5.0)
	for i in range(corpses.size() - 1, -1, -1):
		var v := corpses[i]
		v.dead += dt
		v.t += dt * 1.9
		v.pos += v.vel * dt
		v.vel = v.vel.move_toward(Vector2.ZERO, dt * 5.0)
		v.y = move_toward(v.y, -0.5 if v.dead > 9.0 else 0.0, dt * (0.25 if v.dead > 9.0 else 2.5))
		v.blend = maxf(0.0, v.blend - dt * 6.0)
		if v.dead > 11.0:
			corpses.remove_at(i)
		elif n < CAP:
			_write(n, v, DB.ZOMBIES[v.type].scale * v.size)
			n += 1
	if n > 0:
		multimesh.buffer = _buf
		_shadow.multimesh.buffer = _buf
	multimesh.visible_instance_count = n
	_shadow.multimesh.visible_instance_count = n


func _write(i: int, v: V, s: float) -> void:
	var o := i * 20
	var c := cos(v.yaw) * s
	var z := sin(v.yaw) * s
	_buf[o] = c; _buf[o + 1] = 0.0; _buf[o + 2] = z; _buf[o + 3] = v.pos.x
	_buf[o + 4] = 0.0; _buf[o + 5] = s; _buf[o + 6] = 0.0; _buf[o + 7] = v.y
	_buf[o + 8] = -z; _buf[o + 9] = 0.0; _buf[o + 10] = c; _buf[o + 11] = v.pos.y
	_buf[o + 12] = v.tint.r; _buf[o + 13] = v.tint.g; _buf[o + 14] = v.tint.b; _buf[o + 15] = 1.0
	_buf[o + 16] = _frame(v); _buf[o + 17] = v.prev; _buf[o + 18] = v.blend; _buf[o + 19] = v.flash
