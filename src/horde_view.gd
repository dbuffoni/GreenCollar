class_name HordeView
extends MultiMeshInstance3D
## Disegna tutta l'orda con un MultiMesh. Riceve bersagli (dal server locale o dalla rete) e interpola.

const CAP := 320
## clip -> [animazione, inizio, fine, loop, fotogrammi di sutura]. Con sutura la coda sfuma nell'inizio.
## Gli attacchi durano 1 s di gioco e colpiscono al 45%, come decide il server. Se una "x/" manca, la variante non si usa.
const CLIPS := {
	"idle": ["idle", 0.0, -1.0, true, 0], "walk": ["walk", 0.0, -1.0, true, 0], "sprint": ["sprint", 0.0, -1.0, true, 0],
	"attack": ["attack", 0.7, 2.7, true, 0], "stun": ["reaction", 0.0, 1.6, true, 0], "death": ["m/death", 0.0, -1.0, false, 0],
	"walk_limp": ["x/walk_limp", 0.0, -1.0, true, 0], "walk_arms": ["x/walk_arms", 0.0, -1.0, true, 0],
	"walk_lurch": ["x/walk_lurch", 0.0, -1.0, true, 0], "run_hunched": ["x/run_hunched", 0.0, -1.0, true, 0],
	"crawl": ["x/crawl", 0.0, -1.0, true, 0],
	"attack_swipe": ["x/attack_swipe", 0.6, 2.6, true, 8], "attack_bite": ["x/attack_bite", 1.2, 3.2, true, 10],
	"bang_fists": ["x/bang_fists", 0.0, -1.0, true, 10], "bang_claw": ["x/bang_claw", 0.0, -1.0, true, 10],
	"bang_shoulder": ["x/bang_shoulder", 0.0, -1.0, true, 10],
	"slam_high": ["x/slam_high", 0.0, -1.0, true, 10], "ram": ["x/ram", 0.0, -1.0, true, 10], "shove": ["x/shove", 0.0, -1.0, true, 10],
	"slam_low": ["x/slam_low", 0.0, -1.0, true, 10], "reach_over": ["x/reach_over", 0.0, -1.0, true, 10], "kick": ["x/kick", 2.1, 3.6, true, 10],
	"trip": ["x/trip", 1.1, 3.4, false, 0], "trip_fall": ["x/trip_fall", 0.6, -1.0, false, 0],
	"shocked": ["x/electrocuted", 0.0, -1.0, true, 8], "fallen": ["x/knockdown", 0.15, -1.0, false, 0],
	"death_back": ["x/death_back", 0.7, -1.0, false, 0], "death_crumple": ["x/death_crumple", 0.2, -1.0, false, 0],
	"death_spin": ["x/death_spin", 0.6, -1.0, false, 0],
}
const WALKS := ["walk", "walk_limp", "walk_arms", "walk_lurch"]
const RUNS := ["sprint", "run_hunched"]
const BITES := ["attack", "attack_swipe", "attack_bite"]
const BANGS := ["attack", "bang_fists", "bang_claw", "bang_shoulder"]
const SMASH := ["attack", "bang_fists", "bang_claw", "bang_shoulder", "slam_high", "ram", "shove", "slam_low", "reach_over", "kick"]
const HIGHS := ["bang_fists", "slam_high", "ram", "shove"]        # contro armadi e scaffali
const LOWS := ["bang_claw", "slam_low", "reach_over", "kick"]        # contro scrivanie, divani e mobili ribaltati
const FURY := ["bang_fists", "bang_claw", "slam_high", "shove", "slam_low", "reach_over"]      # ci si butta anche con la testa
const DEATHS := ["death", "death_back", "death_crumple", "death_spin"]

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
	var back := 0.0          # arretrato quanto serve perché mani e testa tocchino il mobile senza entrarci
	var dead := -1.0
	var seen := 0.0
	var flash := 0.0
	var vel: Vector2
	var tint := Color.WHITE
	var rate := 1.0          # ritmo personale delle animazioni
	var size := 1.0
	var ph := 0.0
	var move := "walk"       # le sue varianti
	var bite := "attack"
	var bang := "attack"
	var high := "attack"
	var low := "attack"

## Osso -> spessore del corpo davanti a quel punto, in metri.
const REACH := {"Head": 0.13, "Chest": 0.15, "Spine2": 0.15, "LeftHandMiddle1": 0.09, "RightHandMiddle1": 0.09, "LeftForeArm": 0.06, "RightForeArm": 0.06,
	"LeftShin": 0.08, "RightShin": 0.08, "LeftToeBase": 0.09, "RightToeBase": 0.09}

var room: Room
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
	ap.add_animation_library("x", load("res://assets/characters/infected_extra.res"))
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
		if not ap.has_animation(d[0]):
			continue
		var an := ap.get_animation(d[0])
		var end: float = d[2] if d[2] > 0.0 else an.length
		var frames := int(round((end - d[1]) * 30.0))
		_range[c] = [row, frames / 30.0, d[3], an.get_meta("speed", 0.0)]
		var first := row * bn * 12
		ap.play(d[0])
		var hips := sk.find_bone("Hips")
		var far := 0.0                             # quanto si sporge in avanti, tutto il corpo e solo sotto il metro scarso
		var far_low := 0.0
		for f in frames + 2:                       # due righe in più: interpolazione e chiusura del loop
			var ff := f % frames if d[3] else mini(f, frames - 1)
			ap.seek(minf(d[1] + ff / 30.0, an.length - 0.01), true)
			if c in FURY:
				_rage(sk, float(ff) / frames * maxf(1.0, round(frames / 30.0 / 1.15)), c in LOWS)
			var mix := clampf((ff - (frames - 1 - d[4])) / float(d[4] + 1), 0.0, 1.0) if d[4] > 0 else 0.0
			var hp0 := rel * sk.get_bone_global_pose(hips).origin
			var fix := Transform3D.IDENTITY       # attacco e stordimento restano sul posto: la posizione la decide il server
			if c in ["stun", "shocked"] or c.begins_with("attack") or c in SMASH:
				fix.origin = Vector3(-hp0.x, 0, -hp0.z)
			if c in SMASH:
				for b: String in REACH:
					var bi := sk.find_bone(b)
					if bi >= 0:
						var o := (fix * rel * sk.get_bone_global_pose(bi)).origin
						far = maxf(far, o.z + REACH[b])
						if o.y < 0.85:
							far_low = maxf(far_low, o.z + REACH[b])
			for i in bn:
				var x := fix * rel * sk.get_bone_global_pose(bone_of[i]) * skin.get_bind_pose(i)
				for r in 3:
					var q := [x.basis.x[r], x.basis.y[r], x.basis.z[r], x.origin[r]]
					if mix > 0.0:
						for j in 4:
							q[j] = lerpf(q[j], data[first + (i * 3 + r) * 4 + j], mix)
					data.append_array(q)
			row += 1
		_range[c].append_array([far, far_low])
	return ImageTexture.create_from_image(Image.create_from_data(bn * 3, row, false, Image.FORMAT_RGBAF, data.to_byte_array()))


## Rabbia: busto e testa caricano indietro e si scagliano sull'ostacolo insieme alle mani. beat: colpi trascorsi, frazione compresa.
func _rage(sk: Skeleton3D, beat: float, low: bool) -> void:
	var u := fposmod(beat, 1.0)
	var k := -0.75 * smoothstep(0.0, 0.5, u) if u < 0.5 else (lerpf(-0.75, 1.0, smoothstep(0.5, 0.66, u)) if u < 0.66 else 1.0 - smoothstep(0.66, 1.0, u))
	var shake := sin(beat * TAU * 3.0) * 0.10                            # la testa si agita fra un colpo e l'altro
	for b: Array in [["Spine1", 0.10], ["Spine2", 0.12], ["Chest", 0.10], ["Neck1", 0.20], ["Head", 0.24]]:
		var i := sk.find_bone(b[0])
		if i < 0:
			continue
		var pb := sk.get_bone_global_pose(sk.get_bone_parent(i)).basis.get_rotation_quaternion()
		var add := Quaternion(Vector3.RIGHT, k * b[1] * (1.25 if low else 1.0))
		if b[0] in ["Neck1", "Head"]:
			add = Quaternion(Vector3.UP, shake * (1.0 - maxf(k, 0.0))) * add
		sk.set_bone_pose_rotation(i, pb.inverse() * add * pb * sk.get_bone_pose_rotation(i))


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
		v.move = "crawl" if DB.ZOMBIES[type].id == "crawler" and _range.has("crawl") else _pick(RUNS if DB.ZOMBIES[type].clip == "sprint" else WALKS, id)
		v.bite = _pick(BITES, id / 3)
		v.bang = _pick(BANGS, id / 5)
		v.high = _pick(HIGHS, id / 2)
		v.low = _pick(LOWS, id / 2)
		items[id] = v
	v.tpos = pos
	v.tyaw = yaw
	if state == Horde.S.ATTACK and v.state != state:
		Sfx.at2("attack", pos, 0.0, 1.0 / DB.ZOMBIES[type].scale)
	v.state = state
	v.seen = time


## Ogni pochi secondi cambia modo di colpire, ognuno coi suoi tempi.
func _swap(v: V, from: Array, own: String) -> String:
	var turn := int((time + v.ph) / (2.6 + v.rate))
	return own if turn % 2 == 0 else _pick(from, turn + int(v.ph))


## Una variante fra quelle disponibili, sempre la stessa per lo stesso zombie.
func _pick(from: Array, k: int) -> String:
	var have := from.filter(func(c: String) -> bool: return _range.has(c))
	return have[(k * 7 + k / 4) % have.size()]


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
	_set_clip(v, _pick(DEATHS, id))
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
		if c.begins_with("trip"):
			v.t = 0.0
		elif c in ["fallen", "shocked"]:
			v.t = v.ph if c == "shocked" else fmod(v.ph, 0.35)      # mai tutti nella stessa posa
		elif c == v.bite or c in SMASH:          # chi morde parte dall'inizio, chi batte sulle porte da un punto a caso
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
			Horde.S.ATTACK: _set_clip(v, v.bite); sp = 2.0
			Horde.S.BREAK: _set_clip(v, _swap(v, HIGHS, v.high)); sp = 1.75 * v.rate
			Horde.S.BREAK_LOW: _set_clip(v, _swap(v, LOWS, v.low)); sp = 1.75 * v.rate
			Horde.S.TRIP: _set_clip(v, "trip" if _range.has("trip") else "stun"); sp = 2.2
			Horde.S.TRIP_FALL: _set_clip(v, "trip_fall" if _range.has("trip_fall") else "stun"); sp = 1.4
			Horde.S.BANG:                          # alterna colpi e attese, ognuno coi suoi tempi
				var busy := sin(time * (0.4 + v.rate * 0.5) + v.ph) > -0.7
				_set_clip(v, _swap(v, HIGHS, v.bang) if busy else "idle")
				sp = 1.75 * v.rate
			Horde.S.STUN: _set_clip(v, "stun"); sp = 1.4
			Horde.S.SHOCKED: _set_clip(v, "shocked" if _range.has("shocked") else "stun"); sp = 1.2 * v.rate
			Horde.S.FALLEN: _set_clip(v, "fallen" if _range.has("fallen") else "stun"); sp = 1.7 + 0.5 * v.rate
			_:
				var real := (v.pos - old).length() / maxf(dt, 0.001)
				if real < 0.2: _set_clip(v, "idle"); sp = v.rate
				else:
					var c := v.move
					_set_clip(v, c)
					var cs: float = _range[c][3] if _range[c][3] > 0.0 else d.clip_speed
					sp = clampf(real / (cs * d.scale * v.size), 0.5, 2.4)
		v.t += dt * sp
		var lean := 0.0
		if v.state in [Horde.S.BREAK, Horde.S.BREAK_LOW, Horde.S.BANG] and _range[v.clip].size() > 5:
			lean = clampf(_range[v.clip][5 if v.state == Horde.S.BREAK_LOW else 4] * d.scale * v.size - Horde.RADIUS - 0.03, 0.0, 0.65)
		v.back = lerpf(v.back, lean, 1.0 - exp(-dt * 8.0))
		if n < CAP:
			_write(n, v, d.scale * v.size)
			n += 1
		v.blend = maxf(0.0, v.blend - dt * 6.0)
		v.flash = maxf(0.0, v.flash - dt * 5.0)
	for i in range(corpses.size() - 1, -1, -1):
		var v := corpses[i]
		v.dead += dt
		v.t += dt * 1.9
		v.pos = room.slide(v.pos, v.vel * dt) if room else v.pos + v.vel * dt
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
	_buf[o] = c; _buf[o + 1] = 0.0; _buf[o + 2] = z; _buf[o + 3] = v.pos.x - sin(v.yaw) * v.back
	_buf[o + 4] = 0.0; _buf[o + 5] = s; _buf[o + 6] = 0.0; _buf[o + 7] = v.y
	_buf[o + 8] = -z; _buf[o + 9] = 0.0; _buf[o + 10] = c; _buf[o + 11] = v.pos.y - cos(v.yaw) * v.back
	_buf[o + 12] = v.tint.r; _buf[o + 13] = v.tint.g; _buf[o + 14] = v.tint.b; _buf[o + 15] = 1.0
	_buf[o + 16] = _frame(v); _buf[o + 17] = v.prev; _buf[o + 18] = v.blend; _buf[o + 19] = v.flash
