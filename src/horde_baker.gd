class_name HordeBaker
extends RefCounted
## Prepara un corpo dell'orda: riduce la mesh e cuoce tutte le pose in una texture. Gira una volta sola, vedi tools/anims/bake_staff.gd.

## clip -> [animazione, inizio, fine, loop, fotogrammi di sutura]. Con sutura la coda sfuma nell'inizio.
## Gli attacchi durano 1 s di gioco e colpiscono al 45%, come decide il server. Se una "" manca, la variante non si usa.
const CLIPS := {
	"idle": ["idle", 0.0, -1.0, true, 0], "walk": ["walk", 0.0, -1.0, true, 0], "sprint": ["sprint", 0.0, -1.0, true, 0],
	"attack": ["attack", 0.7, 2.7, true, 0], "stun": ["reaction", 0.0, 1.6, true, 0], "death": ["death", 0.0, -1.0, false, 0],
	"walk_limp": ["walk_limp", 0.0, -1.0, true, 0], "walk_arms": ["walk_arms", 0.0, -1.0, true, 0],
	"walk_lurch": ["walk_lurch", 0.0, -1.0, true, 0], "run_hunched": ["run_hunched", 0.0, -1.0, true, 0],
	"crawl": ["crawl", 0.0, -1.0, true, 0],
	"attack_swipe": ["attack_swipe", 0.6, 2.6, true, 8], "attack_bite": ["attack_bite", 1.2, 3.2, true, 10],
	"bang_fists": ["bang_fists", 0.0, -1.0, true, 10], "bang_claw": ["bang_claw", 0.0, -1.0, true, 10],
	"bang_shoulder": ["bang_shoulder", 0.0, -1.0, true, 10],
	"slam_high": ["slam_high", 0.0, -1.0, true, 10], "ram": ["ram", 0.0, -1.0, true, 10], "shove": ["shove", 0.0, -1.0, true, 10],
	"slam_low": ["slam_low", 0.0, -1.0, true, 10], "reach_over": ["reach_over", 0.0, -1.0, true, 10], "kick": ["kick", 2.1, 3.6, true, 10],
	"trip": ["trip", 1.1, 3.4, false, 0], "trip_fall": ["trip_fall", 0.6, -1.0, false, 0],
	"shocked": ["electrocuted", 0.0, -1.0, true, 8], "fallen": ["knockdown", 0.15, -1.0, false, 0],
	"death_back": ["death_back", 0.7, -1.0, false, 0], "death_crumple": ["death_crumple", 0.2, -1.0, false, 0],
	"death_spin": ["death_spin", 0.6, -1.0, false, 0],
	# andature comuni in più, dalla più lenta alla più veloce (velocità in Gait.SPEED)
	"walk_drag": ["walk_drag", 0.0, -1.0, true, 0],
	"walk_bent": ["walk_bent", 0.0, -1.0, true, 0],
	"walk_stiff": ["walk_stiff", 0.0, -1.0, true, 0],
	"walk_slump": ["walk_slump", 0.0, -1.0, true, 0],
	"walk_twitch": ["walk_twitch", 0.0, -1.0, true, 0],
	"walk_stumble": ["walk_stumble", 0.0, -1.0, true, 0],
	"walk_prowl": ["walk_prowl", 0.0, -1.0, true, 0],
	"walk_four": ["walk_four", 0.0, -1.0, true, 0],
	"walk_brisk": ["walk_brisk", 0.0, -1.0, true, 0],
	"run_jog": ["run_jog", 0.0, -1.0, true, 0],
	"run_limp": ["run_limp", 0.0, -1.0, true, 0],
	"run_stagger": ["run_stagger", 0.0, -1.0, true, 0],
	"run_reach": ["run_reach", 0.0, -1.0, true, 0],
	"run_flail": ["run_flail", 0.0, -1.0, true, 0],
	"run_fast": ["run_fast", 0.0, -1.0, true, 0],
}
## Reazioni ai colpi e morti di Gore. Tagliate intorno al colpo.
const HITS := {
	"hit_left": ["hit_left", 1.0, 1.75, false, 0],
	"hit_right": ["hit_right", 0.1, 1.0, false, 0],
	"hit_chest": ["hit_chest", 0.25, 1.5, false, 0],
	"hit_gut": ["hit_gut", 0.15, 1.3, false, 0],
	"hit_head": ["hit_head", 0.95, 1.9, false, 0],
	"hit_back": ["hit_back", 0.15, 1.1, false, 0],
	"hit_leg": ["hit_leg", 1.0, 2.3, false, 0],
	"hit_blast": ["hit_blast", 0.9, 2.1, false, 0],
	"hit_bat_left": ["hit_bat_left", 1.5, 2.8, false, 0],
	"hit_bat_right": ["hit_bat_right", 1.3, 2.6, false, 0],
	"lose_arm_left": ["lose_arm_left", 1.2, 2.6, false, 0],
	"lose_arm_right": ["lose_arm_right", 1.2, 2.7, false, 0],
	"lose_leg_left": ["lose_leg_left", 0.6, 2.0, false, 0],
	"lose_leg_right": ["lose_leg_right", 0.7, 2.2, false, 0],
	"death_headless": ["death_headless", 0.8, 3.4, false, 0],
	"death_headless_b": ["death_headless_b", 0.6, 3.3, false, 0],
	"death_blast": ["death_blast", 0.25, 2.4, false, 0],
	"death_blast_b": ["death_blast_b", 0.4, 2.3, false, 0],
	"death_bat": ["death_bat", 0.35, 2.0, false, 0],
	"death_bat_b": ["death_bat_b", 0.55, 2.6, false, 0],
	"death_bat_c": ["death_bat_c", 0.3, 2.98, false, 0],
	"death_cut": ["death_cut", 1.0, 3.2, false, 0],
}
## Animazioni solo sue: walk = andatura, act e act2 = azioni speciali. Stesso formato di CLIPS.
const OWN := {
	"z01_ceo": {"walk_own": ["ceo_walk", 0.0, -1.0, true, 0], "act": ["ceo_point", 0.15, 2.2, false, 0], "act2": ["ceo_rage", 0.0, 2.0, false, 0]},
	"z02_director": {"walk_own": ["director_walk", 0.0, -1.0, true, 0], "act": ["director_call", 0.2, 2.4, false, 0]},
	"z03_manager": {"walk_own": ["manager_walk", 0.0, -1.0, true, 0], "act": ["manager_vomit", 1.2, 3.2, false, 0]},
	"z04_junior": {"walk_own": ["junior_run", 0.0, -1.0, true, 0], "act": ["junior_leap", 1.75, 2.6, false, 0]},
	"z05_developer": {"walk_own": ["dev_walk", 0.0, -1.0, true, 0], "act": ["dev_sabotage", 0.0, 2.8, false, 0]},
	"z06_accountant": {"act": ["acc_grab", 0.5, 1.4, false, 0], "act2": ["acc_hold", 0.0, -1.0, true, 0]},
	"z07_clerk": {},
	"z08_janitor": {"walk_own": ["janitor_walk", 0.0, -1.0, true, 0], "act": ["janitor_throw", 0.4, 2.9, false, 0]},
	"z09_cleaner": {"walk_own": ["cleaner_walk", 0.0, -1.0, true, 0], "act": ["cleaner_splash", 0.7, 2.3, false, 0]},
	"z10_guard": {"walk_own": ["guard_walk", 0.0, -1.0, true, 0], "act": ["guard_shoot", 0.8, 2.9, false, 0], "act2": ["guard_empty", 0.6, 2.8, false, 0]},
}
## Gradi di cui allargare le braccia, per i corpi robusti: le animazioni nascono su uno scheletro snello.
const ARMS := {"z03_manager": 10.0, "z06_accountant": 8.0, "z08_janitor": 6.0, "z09_cleaner": 8.0, "z01_ceo": 4.0}

## Osso -> spessore del corpo davanti a quel punto, in metri.
const REACH := {"Head": 0.13, "Chest": 0.15, "Spine2": 0.15, "LeftHandMiddle1": 0.09, "RightHandMiddle1": 0.09, "LeftForeArm": 0.06, "RightForeArm": 0.06,
	"LeftShin": 0.08, "RightShin": 0.08, "LeftToeBase": 0.09, "RightToeBase": 0.09}


## Mesh senza scheletro (ossa e pesi in CUSTOM0/1), ridotta al primo livello sotto max_tris.
static func static_mesh(m: Mesh, max_tris: int, mouth := Vector3.ZERO, fine := false, rest := PackedVector3Array()) -> ArrayMesh:
	var a := m.surface_get_arrays(0)
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a)
	im.generate_lods(60.0, 0.0, [])
	var pick: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for l in im.get_surface_lod_count(0):
		if pick.size() / 3 > max_tris:
			pick = im.get_surface_lod_indices(0, l)
	a[Mesh.ARRAY_INDEX] = pick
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
	if not rest.is_empty():
		HordePose.strays(a, rest)
	if mouth != Vector3.ZERO:
		HordePose.mouth_mesh(a, mouth, 7, 9, fine)      # Head e Jaw nello scheletro comune
	var out := ArrayMesh.new()
	var f := Mesh.ARRAY_CUSTOM_RGBA_FLOAT
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, (f << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (f << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	return out


## Solo meno triangoli, materiale compreso.
static func light(m: Mesh, max_tris: int) -> ArrayMesh:
	var a := m.surface_get_arrays(0)
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a)
	im.generate_lods(60.0, 0.0, [])
	for l in im.get_surface_lod_count(0):
		if a[Mesh.ARRAY_INDEX].size() / 3 > max_tris:
			a[Mesh.ARRAY_INDEX] = im.get_surface_lod_indices(0, l)
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	out.surface_set_material(0, m.surface_get_material(0))
	return out


static func key(body: String) -> String:
	return str(hash([CLIPS, HITS, OWN[body], ARMS.get(body, 0.0), REACH, HordeView.SMASH, HordePose.key()]))


## scene: il modello, coi socket; sk e ap: scheletro e animazioni dello stesso rig. speeds: animazione -> m/s.
static func bake(body: String, scene: Node3D, sk: Skeleton3D, ap: AnimationPlayer, mi: MeshInstance3D, speeds: Dictionary) -> HordeBody:
	var out := HordeBody.new()
	out.key = key(body)
	var skin := mi.skin
	var sock := scene.find_child("socket_hand_r", true, false) as Node3D
	var hb := sk.find_bone("RightHand")
	var grip := (sk.global_transform * sk.get_bone_global_rest(hb)).affine_inverse() * sock.global_transform if sock.get_parent() == null or not sock.get_parent() is BoneAttachment3D else sock.transform
	var rel := scene.global_transform.affine_inverse() * sk.global_transform
	var bn := skin.get_bind_count()
	var bone_of := PackedInt32Array()
	for i in bn:
		var b := skin.get_bind_bone(i)
		bone_of.append(b if b >= 0 else sk.find_bone(skin.get_bind_name(i)))
	for i in bn:
		out.rest.append(rel * sk.get_bone_global_rest(bone_of[i]).origin)
	out.mesh = static_mesh(mi.mesh, 9000, HordePose.MOUTH[body], true, out.rest)
	out.shadow = static_mesh(mi.mesh, 1100, HordePose.MOUTH[body], false, out.rest)
	var hips := sk.find_bone("Hips")
	var feet := [sk.find_bone("LeftToeBase"), sk.find_bone("RightToeBase"), sk.find_bone("LeftFoot"), sk.find_bone("RightFoot")]
	var rest: Array = feet.map(func(i: int) -> float: return (rel * sk.get_bone_global_rest(i)).origin.y)
	var trunk := HordePose.sample(out.shadow, false)
	var whole := HordePose.sample(out.shadow, true)
	var size := 1.0                                # statura in gioco: le altezze di porte e mobili sono in metri veri
	for z in DB.ZOMBIES:
		if z.body == body:
			size = z.scale
	var wide := deg_to_rad(ARMS.get(body, 0.0)) * 0.35
	var data := PackedFloat32Array()
	var row := 0
	var all := CLIPS.duplicate()
	all.merge(OWN[body])
	all.merge(HITS)
	for c: String in all:
		var d: Array = all[c]
		if not ap.has_animation(d[0]):
			push_error("%s: manca l'animazione %s" % [body, d[0]])
			continue
		var an := ap.get_animation(d[0])
		var end: float = d[2] if d[2] > 0.0 else an.length
		var frames := int(round((end - d[1]) * 30.0))
		var first := row * bn * 12
		ap.play(d[0])
		var far := 0.0                             # quanto si sporge in avanti, tutto il corpo e solo sotto il metro scarso
		var far_low := 0.0
		# il bacino delle animazioni sta all'altezza di uno scheletro alto 1,78: i più bassi galleggerebbero, i più alti affonderebbero
		var lift := INF
		for f in frames:
			ap.seek(minf(d[1] + f / 30.0, an.length - 0.01), true)
			for k in feet.size():
				lift = minf(lift, (rel * sk.get_bone_global_pose(feet[k])).origin.y - rest[k])
		lift = clampf(lift, -0.12, 0.12)
		var still: bool = c in ["stun", "shocked", "act", "act2", "trip", "trip_fall"] or c.begins_with("attack") or c.begins_with("hit_") or c.begins_with("lose_") or c in HordeView.SMASH      # restano sul posto: la posizione la decide il server
		var blow: Dictionary = HordePose.STRIKE.get(c, {})
		var nb := HordePose.beats(c, frames / 30.0) if not blow.is_empty() else 0
		if blow.get("hands", "") == "LR":            # destra e sinistra: battute pari, così il giro si chiude
			nb += nb % 2
		# posa del fotogramma ff, senza ancora le mani a segno; restituisce lo spostamento sul posto
		var pose := func(ff: int) -> Transform3D:
			ap.seek(minf(d[1] + ff / 30.0, an.length - 0.01), true)
			var u := float(ff) / frames
			if nb > 0 and blow.hands != "":
				_rage(sk, u * nb, blow.get("low", false), 0.45 if blow.hands in ["LR", "P"] else 1.0)
			_open_arms(sk, deg_to_rad(ARMS.get(body, 0.0)))
			if c == "attack_bite":
				HordePose.bite(sk, u)
			HordePose.jaw(sk, HordePose.gape(c, u))
			if HordePose.RUN.has(c):
				HordePose.run_arms(sk, c, u, wide)
			else:
				for k in 2:
					HordePose.curl(sk, k, 0.55 if c == "attack_bite" else 0.30 if k == 0 else 0.42)
			var hp := rel * sk.get_bone_global_pose(hips).origin
			return Transform3D(Basis.IDENTITY, Vector3(-hp.x, -lift, -hp.z) if still else Vector3(0, -lift, 0))
		var mats := func(fix: Transform3D) -> Array:
			var m := []
			for i in bn:
				m.append(fix * rel * sk.get_bone_global_pose(bone_of[i]) * skin.get_bind_pose(i))
			return m
		var face := 0.0                              # dove sta la faccia del mobile, per i colpi
		if nb > 0:
			var body_far := -INF
			var arm := 0.0
			for f in range(0, frames, 3):
				var fix: Transform3D = pose.call(f)
				if blow.hands == "":
					body_far = maxf(body_far, HordePose.front(whole, mats.call(fix), deg_to_rad(4.0))) if f % 9 == 0 else body_far
				else:
					body_far = maxf(body_far, HordePose.front(trunk, mats.call(fix), 0.0, 0.80 / size if blow.get("top", false) else INF))
					arm = maxf(arm, (fix * rel * sk.get_bone_global_pose(sk.find_bone("LeftArm"))).origin.z)
			face = body_far if blow.hands == "" else maxf(body_far + 0.03, arm + (0.12 if blow.get("top", false) else 0.40))
			if blow.hands != "":                       # chinandosi per colpire il corpo avanza ancora: la faccia sta dove il busto non la passa
				for n in 4:
					var past := -INF
					for f in frames:
						if f % 2 == 0 and HordePose.hit(fposmod(float(f) / frames * nb, 1.0)) > 0.9 or blow.hands == "P" and f % 6 == 0:
							var fix: Transform3D = pose.call(f)
							HordePose.strike(sk, c, float(f) / frames * nb, face, fix * rel, size)
							past = maxf(past, HordePose.front(trunk, mats.call(fix), 0.0, 0.80 / size if blow.get("low", false) else INF))
					if past <= face - 0.01:
						break
					face = past + 0.015
		for f in frames + 2:                       # due righe in più: interpolazione e chiusura del loop
			var ff := f % frames if d[3] else mini(f, frames - 1)
			var fix: Transform3D = pose.call(ff)
			var mix := clampf((ff - (frames - 1 - d[4])) / float(d[4] + 1), 0.0, 1.0) if d[4] > 0 else 0.0
			if nb > 0:
				var beat := float(ff) / frames * nb
				if blow.hands == "":                       # di peso: il corpo intero cade in avanti sui piedi finché tocca
					var k := HordePose.hit(fposmod(beat, 1.0))
					var ms: Array = mats.call(fix)
					var a0 := deg_to_rad(-16.0)
					var a1 := deg_to_rad(26.0)
					for n in 7:
						var am := (a0 + a1) * 0.5
						if HordePose.front(whole, ms, am) > face:
							a1 = am
						else:
							a0 = am
					fix = Transform3D(Basis(Vector3.RIGHT, minf(a0, lerpf(deg_to_rad(-7.0), a0, k))), Vector3.ZERO) * fix
				else:
					HordePose.strike(sk, c, beat, face, fix * rel, size)
			if c in HordeView.SMASH:
				for b: String in REACH:
					var bi := sk.find_bone(b)
					if bi >= 0:
						var o := (fix * rel * sk.get_bone_global_pose(bi)).origin
						far = maxf(far, o.z + REACH[b])
						if o.y < 0.85:
							far_low = maxf(far_low, o.z + REACH[b])
				if nb > 0:
					far = face
					far_low = face
			for i in bn:
				var x := fix * rel * sk.get_bone_global_pose(bone_of[i]) * skin.get_bind_pose(i)
				for r in 3:
					var q := [x.basis.x[r], x.basis.y[r], x.basis.z[r], x.origin[r]]
					if mix > 0.0:
						for j in 4:
							q[j] = lerpf(q[j], data[first + (i * 3 + r) * 4 + j], mix)
					data.append_array(q)
			var h := fix * rel * sk.get_bone_global_pose(hb) * grip
			for r in 3:
				out.hand.append_array([h.basis.x[r], h.basis.y[r], h.basis.z[r], h.origin[r]])
			row += 1
		out.clips[c] = [int(first / (bn * 12)), frames / 30.0, d[3], speeds.get(d[0], 0.0), far, far_low]
	var img := Image.create_from_data(bn * 3, row, false, Image.FORMAT_RGBAF, data.to_byte_array())
	img.convert(Image.FORMAT_RGBAH)
	out.bones = ImageTexture.create_from_image(img)
	return out


## Allarga le braccia dal busto, solo quando pendono: alzate o tese in avanti restano come sono.
static func _open_arms(sk: Skeleton3D, a: float) -> void:
	if a <= 0.0:
		return
	for side: Array in [["LeftArm", "LeftForeArm", 1.0], ["RightArm", "RightForeArm", -1.0]]:
		var i := sk.find_bone(side[0])
		var o := sk.get_bone_global_pose(i).origin
		var down := clampf(-(sk.get_bone_global_pose(sk.find_bone(side[1])).origin - o).normalized().y, 0.0, 1.0)
		var pb := sk.get_bone_global_pose(sk.get_bone_parent(i)).basis.get_rotation_quaternion()
		var chest := sk.get_bone_global_pose(sk.find_bone("Chest")).basis.get_rotation_quaternion()
		var add := Quaternion(chest * Vector3.BACK, a * down * side[2])
		sk.set_bone_pose_rotation(i, pb.inverse() * add * pb * sk.get_bone_pose_rotation(i))


## Rabbia: busto e testa caricano indietro e si scagliano sull'ostacolo insieme alle mani. beat: colpi trascorsi, frazione compresa.
static func _rage(sk: Skeleton3D, beat: float, low: bool, power := 1.0) -> void:
	var u := fposmod(beat, 1.0)
	var k := -0.75 * smoothstep(0.0, 0.5, u) if u < 0.5 else (lerpf(-0.75, 1.0, smoothstep(0.5, 0.66, u)) if u < 0.66 else 1.0 - smoothstep(0.66, 1.0, u))
	var shake := sin(beat * TAU * 3.0) * 0.10                            # la testa si agita fra un colpo e l'altro
	for b: Array in [["Spine1", 0.10], ["Spine2", 0.12], ["Chest", 0.10], ["Neck1", 0.20], ["Head", 0.24]]:
		var i := sk.find_bone(b[0])
		if i < 0:
			continue
		var pb := sk.get_bone_global_pose(sk.get_bone_parent(i)).basis.get_rotation_quaternion()
		var add := Quaternion(Vector3.RIGHT, k * b[1] * power * (1.25 if low else 1.0))
		if b[0] in ["Neck1", "Head"]:
			add = Quaternion(Vector3.UP, shake * (1.0 - maxf(k, 0.0))) * add
		sk.set_bone_pose_rotation(i, pb.inverse() * add * pb * sk.get_bone_pose_rotation(i))
