extends SceneTree
## Porte e mobili: a ogni colpo la mano (o la spalla) arriva davvero alla superficie e non ci affonda. E bocche, facce, corse.
var fails := 0
func ok(c: bool, m: String) -> void:
	print(("  ok   " if c else "  FAIL ") + m)
	if not c: fails += 1

func _initialize() -> void:
	var bad := []; var deep := []; var worst := 0.0; var mouth := []; var stale := []; var alike := []
	for b: String in HordePose.MOUTH:
		var h: HordeBody = load("res://assets/characters/staff/%s.res" % b)
		if h.key != HordeBaker.key(b): stale.append(b)
		var im := h.bones.get_image()
		var tall: float = DB.ZOMBIES[DB.ZOMBIES.find_custom(func(z: Dictionary) -> bool: return z.body == b)].scale
		var pts := HordePose.sample(h.shadow, true)
		var trunk := HordePose.sample(h.shadow, false)
		var mats := func(row: int) -> Array:
			var m := []
			for i in 78:
				var r := []
				for k in 3: r.append(im.get_pixel(i * 3 + k, row))
				m.append(Transform3D(Vector3(r[0].r, r[1].r, r[2].r), Vector3(r[0].g, r[1].g, r[2].g), Vector3(r[0].b, r[1].b, r[2].b), Vector3(r[0].a, r[1].a, r[2].a)))
			return m
		for c: String in HordePose.STRIKE:
			var d: Dictionary = HordePose.STRIKE[c]
			var frames := roundi(h.clips[c][1] * 30.0)
			var n := HordePose.beats(c, frames / 30.0)
			if d.hands == "LR": n += n % 2
			for k in n:
				var row := int(h.clips[c][0]) + mini(int(ceil((k + 0.60) * frames / n)), frames - 11)
				var ms: Array = mats.call(row)
				var lim: float = 0.80 / tall if d.get("low", false) else 9.0      # sopra un mobile basso ci si può sporgere
				var far := HordePose.front(pts, ms, 0.0, 1.05 / tall if d.get("top", false) else lim)
				var gap: float = far - h.clips[c][4]          # > 0 affonda, < 0 non arriva
				if d.get("top", false): gap = maxf(0.0, -gap)      # sul piano la mano passa oltre il bordo: basta che ci arrivi
				worst = maxf(worst, absf(gap))
				if gap < -0.06: bad.append("%s.%s %d cm" % [b, c, gap * 100])
				if gap > 0.06: deep.append("%s.%s %d cm" % [b, c, gap * 100])
				if d.hands != "" and not d.get("top", false) and HordePose.front(trunk, ms, 0.0, lim) > h.clips[c][4] + 0.03: deep.append("%s.%s busto" % [b, c])
		var jaw := func(u: float) -> float:
			var ms: Array = mats.call(int(h.clips.attack_bite[0] + u * h.clips.attack_bite[1] * 30.0))
			return rad_to_deg(ms[7].basis.y.normalized().angle_to(ms[9].basis.y.normalized()))
		if jaw.call(0.35) < 24.0 or jaw.call(0.47) > 8.0: mouth.append(b)
		var hands := []                                       # dove stanno in media le mani in ogni corsa
		for c: String in HordePose.RUN:
			var s := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
			for f in 20:
				var ms: Array = mats.call(int(h.clips[c][0]) + f * int(h.clips[c][1] * 30.0) / 20)
				var chest: Vector3 = ms[4] * h.rest[4]
				s[0] += (ms[15] * h.rest[15] - chest) / 20.0; s[1] += (ms[43] * h.rest[43] - chest) / 20.0
			for o: Array in hands:
				if (o[1][0] - s[0]).length() + (o[1][1] - s[1]).length() < 0.24: alike.append("%s %s=%s" % [b, c, o[0]])
			hands.append([c, s])
	ok(stale.is_empty(), "pose cotte con le tabelle attuali (altrimenti: tools/anims/rebake.sh) %s" % [stale])
	ok(bad.is_empty(), "ogni colpo arriva alla superficie (scarto massimo %.0f cm) %s" % [worst * 100, bad])
	ok(deep.is_empty(), "e nessuno ci affonda %s" % [deep])
	ok(mouth.is_empty(), "nel morso la bocca si spalanca e si richiude al momento del danno %s" % [mouth])
	ok(alike.is_empty(), "ogni corsa porta le mani a modo suo %s" % [alike])
	print("RISULTATO: ", "tutto ok" if fails == 0 else "%d errori" % fails)
	quit(fails)
