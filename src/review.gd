class_name Review
extends Node3D
## Developer mode, character review: one zombie up close, with the game's real poses and the objects it needs.
## Everything depends only on the instant `t` of the clip (seconds), so you can scrub back and forth and always photograph the same moment.
signal closed

const O := Vector2(200, 200)               # where the zombie stands: in the middle of a floor large enough to hide its edge
const LEFT := 400.0                        # width of the panels
const LOW_H := 262.0
const HOLD := 0.8                          # pause on the last pose before starting again
const VIEWS := [["Three-quarter", 0.6, 0.16], ["Front", 0.0, 0.08], ["Side", PI / 2, 0.08], ["Back", PI, 0.12], ["Game", PI / 4, 0.955]]
const SPEEDS := [0.1, 0.25, 0.5, 1.0, 2.0]
const VICTIM := {"attack": 0.8, "attack_swipe": 0.8, "attack_bite": 0.72, "act": 0.8, "act2": 0.62}      # distance of the victim; the Accountant's act and act2

static var folder := ""                    # where photos go; empty = Pictures/GreenCollar

var guest := false                         # inside the employee directory: only the scene, without the tools
var body := "z07_clerk"
var clip := "idle"
var t := 0.0                               # animation seconds
var playing := true
var speed := 1.0
var props_on := true
var sound := false
var game_light := false
var last_photo := ""

var _hv := HordeView.new()
var _fx := Fx.new()
var _v: HordeView.V
var _set := Node3D.new()                   # stage props
var _move := Callable()                    # (game seconds, fraction) -> moves the props
var _events: Array = []                    # [fraction, Callable]: flashes and sounds, only while playing
var _cam := Camera3D.new()
var _yaw := 0.6
var _pitch := 0.16
var _dist := 1.0                           # zoom: 1 = full figure
var _iso := false
var _view := 0                             # chosen framing; -1 = turned by hand
var _open := 0.6                           # three-quarter angle: from the side where door, furniture or victim do not hide the zombie
var _aim := Vector3.ZERO
var _wide := 1.0                           # how much room the scene needs
var _look := Vector3.ZERO                  # centre of the scene, from the body
var _wait := 0.0
var _walked := 0.0
var _busy := false
var _env := Environment.new()
var _sun := DirectionalLight3D.new()
var _fill := DirectionalLight3D.new()
var _lamp := OmniLight3D.new()
var _victim: Node3D
var _victim_ap: AnimationPlayer
var _ui := CanvasLayer.new()
var _stamp := CanvasLayer.new()
var _stamp_text: Array[Label] = []
var _who: ItemList
var _what: ItemList
var _code: Label
var _about: Label
var _slider: HSlider
var _time: Label
var _play: Button
var _speed: Button
var _toast: Label
var _toast_t := 0.0


func _ready() -> void:
	_hv.lazy = guest
	for n in [_hv, _fx, _set, _cam, _ui, _stamp]:
		add_child(n)
	_hv.set_process(false)
	_light()
	_floor()
	_panels()
	_overlay()
	if guest:
		_ui.visible = false
		set_process_unhandled_input(false)
	pick(body, clip)


# ---------- scene ----------
func _light() -> void:
	_env.background_mode = Environment.BG_COLOR
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env.ssao_enabled = true
	if guest:                                      # the floor fades into the dark
		_env.fog_enabled = true
		_env.fog_mode = Environment.FOG_MODE_DEPTH
		_env.fog_light_color = Ui.DEEP
		_env.fog_depth_begin = 6.0
		_env.fog_depth_end = 13.0
	var we := WorldEnvironment.new()
	we.environment = _env
	add_child(we)
	_sun.shadow_enabled = true
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_sun.directional_shadow_max_distance = 30.0
	_lamp.omni_range = 6.5
	_lamp.omni_attenuation = 1.2
	_lamp.light_color = DB.THEMES[0].light
	for n in [_sun, _fill, _lamp]:
		add_child(n)
	_set_light()


## Studio: bright and even, to judge shapes and textures. Game: the same lights as a real room.
func _set_light() -> void:
	_env.background_color = Ui.DEEP if guest else Color(0.012, 0.014, 0.02) if game_light else Color(0.23, 0.25, 0.28)
	_env.ambient_light_color = Color(0.42, 0.52, 0.72) if game_light else Color(0.80, 0.86, 1.0)
	_env.ambient_light_energy = 0.26 if game_light else 0.55
	_env.tonemap_exposure = 1.25 if game_light else 1.0
	_env.glow_enabled = game_light
	_env.ssao_intensity = 2.5 if game_light else 1.2
	_sun.light_color = Color(0.6, 0.72, 1.0) if game_light else Color(1.0, 0.96, 0.9)
	_sun.light_energy = 0.32 if game_light else 1.1
	_lamp.visible = game_light
	_lamp.light_energy = 2.0
	_fill.visible = not game_light
	_fill.light_energy = 0.35


func _floor() -> void:
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(400, 400)
	fl.mesh = pm
	fl.position = Vector3(200, 0, 200)
	var m := ShaderMaterial.new()
	m.shader = load("res://src/floor.gdshader")
	m.set_shader_parameter("room", Vector2(400, 400))
	var im := Image.create(1, 1, false, Image.FORMAT_RGBAF)
	im.fill(DB.THEMES[0].floor * (0.45 if guest else 1.6))
	m.set_shader_parameter("tint", ImageTexture.create_from_image(im))
	fl.material_override = m
	add_child(fl)


func _type() -> int:
	return Catalog.type_of(body)


func _scale() -> float:
	return DB.ZOMBIES[_type()].scale


func _clip() -> Array:
	return _v.body.clips[clip]


func length() -> float:
	return _clip()[1]


func loops() -> bool:
	return _clip()[2]


func rate() -> float:
	return Catalog.rate(body, clip, length(), Catalog.pace(body, clip, _clip()[3]))


func pick(b: String, c: String) -> void:
	var fresh := b != body or _what.item_count == 0
	body = b
	_hv.need(b)
	for m: MultiMeshInstance3D in _hv.get_children():
		m.custom_aabb = AABB(Vector3(-10, -5, -10), Vector3(420, 15, 420))
	clip = c if c in Catalog.clips(b) else "idle"
	_v = HordeView.V.new()
	_v.type = _type()
	_v.body = _hv.bodies[b]
	_v.dead = 0.0
	_v.clip = clip
	_v.cut = Gore.SHOW.get(clip, 0)
	t = 0.0
	_wait = 0.0
	_walked = 0.0
	if fresh:
		_what.clear()
		for k: String in Catalog.clips(b):
			_what.add_item("%s   %s" % [Catalog.code(b, k).substr(4), Catalog.title(b, k)])
			if not Catalog.used(b, k):
				_what.set_item_custom_fg_color(-1 + _what.item_count, Color(0.5, 0.53, 0.58))
			_what.set_item_tooltip_enabled(-1 + _what.item_count, false)
	_who.select(Catalog.bodies().find(b))
	_what.select(Catalog.clips(b).find(clip))
	_what.ensure_current_is_visible()
	_code.text = "%s   %s: %s" % [Catalog.code(b, clip), Catalog.PEOPLE[b][0], Catalog.title(b, clip)]
	_about.text = Catalog.text(b, clip) + ("" if Catalog.used(b, clip) else "  [spare: this character does not use it in the game]") + "\n" + Catalog.PEOPLE[b][1]
	_slider.max_value = length()
	_stage()
	if _view == 0:
		_yaw = _open
	_fire(-1.0, 0.0)
	_draw()


func jump(d: int) -> void:
	var l := Catalog.clips(body)
	pick(body, l[posmod(l.find(clip) + d, l.size())])


func jump_who(d: int) -> void:
	var l := Catalog.bodies()
	pick(l[posmod(l.find(body) + d, l.size())], clip)


## One frame forward or back (30 per second).
func nudge(d: int) -> void:
	playing = false
	seek((roundf(t * 30.0) + d) / 30.0)


func seek(to: float) -> void:
	_wait = 0.0
	t = fposmod(to, length()) if loops() else clampf(to, 0.0, length())
	_draw()


# ---------- stage props ----------
func _put(n: Node3D, p: Vector3, yaw := 0.0) -> Node3D:
	_set.add_child(n)
	n.position = Vector3(O.x, 0, O.y) + p
	n.rotation.y = yaw
	return n


func _stage() -> void:
	for c in _set.get_children():
		c.queue_free()
	_fx.clear()
	_victim = null
	_move = Callable()
	_events = []
	_wide = 1.0
	_open = 0.6
	_look = Vector3.ZERO
	_v.back = 0.0
	_v.y = 0.0
	var s := _scale()
	var here := Vector3(O.x, 1.2 * s, O.y)
	var said: String = HordeView.ACT_SOUND.get(DB.ZOMBIES[_type()].id + ("2" if clip == "act2" else ""), "")
	if clip in ["act", "act2"] and said != "":
		_events.append([0.0, func() -> void: Sfx.at(said, here)])
	if clip.begins_with("attack"):
		_events.append([0.0, func() -> void: Sfx.at("attack", here, 0.0, 1.0 / s)])
	if clip.begins_with("death"):
		_wide = 1.25
		_look = Vector3(0, -0.25, {"death": 0.7, "death_back": -0.6, "death_crumple": -0.4, "death_headless": 0.7, "death_headless_b": 0.8, "death_cut": 0.8, "death_bat_c": 0.7}.get(clip, -0.3))
		_events.append([0.0, func() -> void: Sfx.at("burst" if body == "z03_manager" else "die", here, 0.0, 1.0 / s)])
		_events.append([0.26, func() -> void: Sfx.at("body_fall", here)])
	if clip in ["fallen", "crawl"]:
		_look = Vector3(0, -0.25, 0)
	if not props_on:
		return
	if clip in ["bang_fists", "bang_shoulder", "ram"]:
		var d := Node3D.new()
		d.add_child(RoomView.prop("door_frame"))
		var leaf := RoomView.prop("door")
		RoomView.panes(leaf)
		d.add_child(leaf)
		_against(d, 0.06, 4)
		_events.append([0.3, func() -> void: Sfx.at("door_bang", here)])
	elif clip in ["slam_high", "shove"]:
		_furniture("cabinet", 4)
	elif clip == "bang_claw":
		_furniture("counter", 5)
	elif clip in ["slam_low", "reach_over", "kick"]:
		_furniture("desk", 5)
	elif clip.begins_with("attack"):
		_marine(VICTIM[clip] * lerpf(1.0, s, 0.8))
	elif clip == "trip" or clip == "trip_fall":
		_stumble()
	elif clip == "shocked":
		_put(RoomView.prop("electric"), Vector3.ZERO)
		for k in 6:
			_events.append([k / 6.0, func() -> void:
				_fx.puff("volts", here + Vector3(randf_range(-0.2, 0.2), randf_range(-0.8, 0.4), 0.15), Vector3.UP, 1.0)
				Sfx.at("shock", here)])
	elif clip == "act" or clip == "act2":
		_action(s, here)


## A door or furniture flush with the body: it moves back as needed for hands and head to reach, as in the game.
func _against(n: Node3D, half: float, far: int) -> void:
	_put(n, Vector3(0, 0, Room.BODY + 0.03 + half), PI)
	_open = 1.95
	_v.back = clampf(_clip()[far] * _scale() - Room.BODY - 0.03, -0.6, 0.9)
	_look = Vector3(0, 0, 0.1)
	_wide = 1.12


func _furniture(type: String, far: int) -> void:
	_against(RoomView.prop(type), RoomView.box_of(type).size.z * 0.5, far)
	var snd: String = {"wood": "beat_wood", "metal": "beat_metal"}.get(DB.FURN[type].mat, "beat_soft")
	_events.append([0.3, func() -> void: Sfx.at(snd, Vector3(O.x, 1.0, O.y))])


## The player, standing still in front of the zombie.
func _marine(dist: float) -> void:
	_victim = load("res://assets/characters/marine.glb").instantiate()
	_put(_victim, Vector3(0, 0, dist), PI)
	_victim_ap = _victim.find_children("*", "AnimationPlayer", true, false)[0]
	for l in _victim_ap.get_animation_library_list():
		_victim_ap.remove_animation_library(l)
	_victim_ap.add_animation_library("", load("res://assets/characters/marine_animations.tres"))
	_victim_ap.play("idle")
	_victim_ap.pause()
	_open = 1.25
	_look = Vector3(0, 0, dist * 0.5)
	_wide = 1.0 + dist * 0.18


## Overturned chair between its feet: arrives running, trips and carries on by inertia.
func _stumble() -> void:
	var c := _put(RoomView.prop("chair"), Vector3(0.12, 0.24, -0.15), 0.7)
	c.rotation.x = PI / 2
	var go := clampf(DB.ZOMBIES[_type()].speed, 0.7, 1.8)
	var brake := 3.5 if clip == "trip_fall" else 1.2
	_move = func(g: float, _u: float) -> void:
		var k := minf(g, go / brake)
		_v.pos = O + Vector2(0, -0.45 + go * k - 0.5 * brake * k * k)
	_wide = 1.3
	_look = Vector3(0, 0, 0.3)


func _pool(kind: String, dist: float, from: float) -> void:
	var c: Array = Staff.POOL[kind]
	var n := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * c[0] * 2.3
	q.orientation = PlaneMesh.FACE_Y
	var m := ShaderMaterial.new()
	m.shader = load("res://src/pool.gdshader")
	m.set_shader_parameter("tint", c[2])
	m.set_shader_parameter("acid", 1.0 if kind == "acid" else 0.0)
	m.set_shader_parameter("seed", 4.0)
	n.mesh = q
	n.material_override = m
	_put(n, Vector3(0, 0.022, dist))
	var secs: float = DB.ZOMBIES[_type()].act[0]
	_move = func(g: float, u: float) -> void:
		n.visible = u >= from
		m.set_shader_parameter("grow", clampf((g - from * secs) * 4.0, 0.0, 1.0))
	var p := n.position
	_events.append([from, func() -> void:
		Sfx.at("vomit" if kind == "acid" else "splash", p)
		for i in 3:
			if not guest: _fx.puff("drops", p + Vector3(0, 0.3, 0), Vector3(randf_range(-1, 1), 1.2, randf_range(-1, 1)), 1.0)])
	_wide = 1.3
	_look = Vector3(0, 0, dist * 0.45)


func _action(s: float, here: Vector3) -> void:
	var secs: float = DB.ZOMBIES[_type()].act[0]
	match body + "." + clip:
		"z10_guard.act":
			for u: float in [0.32, 0.52, 0.72]:
				_events.append([u, _bang])
		"z10_guard.act2":
			_events.append([0.05, func() -> void: Sfx.at("dry", here)])
		"z04_junior.act":
			_put(RoomView.prop("desk"), Vector3.ZERO)
			_move = func(g: float, u: float) -> void:
				_v.pos = O + Vector2(0, lerpf(-1.15, 1.15, smoothstep(0.18, 0.82, u)))
				_v.y = sin(clampf((u - 0.12) / 0.76, 0.0, 1.0) * PI) * 0.25
			_wide = 1.55
		"z08_janitor.act":
			var c := Node3D.new()
			var m := RoomView.prop("chair")
			var half := RoomView.box_of("chair").size.y * 0.5
			m.position.y = -half
			c.add_child(m)
			_put(c, Vector3.ZERO)
			var from := Vector3(O.x, half, O.y + 0.65)
			var up := Vector3(O.x, 2.25 * s, O.y + 0.1)
			var to := Vector3(O.x, 0.3, O.y + 4.5)
			var off: float = DB.ZOMBIES[_type()].act[2] * secs
			_move = func(g: float, _u: float) -> void:
				var k := clampf((g - off) / Staff.FLY, 0.0, 1.0)
				c.position = from.lerp(up, smoothstep(0.35, 1.1, g)) if g < off else up.lerp(to, k) + Vector3(0, sin(k * PI) * 0.9, 0)
				c.rotation = Vector3(6.0, 2.0, 0) * k * Staff.FLY
			_events.append([0.12, func() -> void: Sfx.at("lift", here)])
			_events.append([0.62, func() -> void: Sfx.at("swing", here, 4.0, 0.7)])
			_events.append([(off + Staff.FLY) / secs, func() -> void: Sfx.at("break_plastic", to)])
			_wide = 1.75
			_look = Vector3(0, 0.25, 1.1)
		"z03_manager.act":
			_pool("acid", 1.5, 0.5)
		"z09_cleaner.act":
			_pool("wet", 2.0, 0.5)
		"z05_developer.act":
			_put(RoomView.prop("electric"), Vector3(0, 0, 0.72))
			_events.append([0.98, func() -> void:
				var p := Vector3(O.x, 0.2, O.y + 0.72)
				_fx.puff("sparks", p, Vector3.UP, 1.4)
				_fx.flash(p + Vector3(0, 0.2, 0), Color(0.5, 0.8, 1.0), 4.0, 0.2)
				Sfx.at("cut", p)])
			_look = Vector3(0, -0.2, 0.3)
		"z06_accountant.act", "z06_accountant.act2":
			_marine(VICTIM[clip])
			_events.append([0.6 if clip == "act" else 0.0, func() -> void: Sfx.at("grab", here)])
		"z01_ceo.act":
			_marine(2.4)
			_events.append([0.4, func() -> void:
				_fx.flash(Vector3(O.x, 2.0, O.y + 2.4), Color(1.0, 0.15, 0.1), 7.0, 0.8)
				Sfx.at("boss", here)])
		"z01_ceo.act2":
			_events.append([0.35, func() -> void: Sfx.at("scream", here)])
		"z02_director.act":
			_events.append([0.4, func() -> void: Sfx.at("scream", here)])


## The guard's shot, from the hand as it is at this instant.
func _bang() -> void:
	var h := _hv.hand(_v)
	var f := -h.basis.z.normalized()
	var at := h.origin + f * 0.2 + h.basis.y.normalized() * 0.07
	var d := Vector2(f.x, f.z).normalized()
	_fx.shot("pistol", at, d)
	_fx.tracer(at, at + Vector3(d.x, 0, d.y) * 12.0, false, "", false, "pistol")
	Sfx.at("pistol", at, -2.0, 0.92)


# ---------- time ----------
func _process(dt: float) -> void:
	_toast_t -= dt
	_toast.visible = _toast_t > 0.0
	if not _busy:
		if playing:
			_advance(dt * speed)
		_draw()
	_place_cam(dt)
	if not guest:
		Sfx.listen(_aim, _yaw)


func _advance(g: float) -> void:
	var step := g * rate()
	var mps := Catalog.pace(body, clip, _clip()[3])
	_walked = fmod(_walked + step * mps * _scale(), 24.0)
	var was := t
	t += step
	if t < length():
		_fire(was, t)
	elif loops():
		_fire(was, length())
		t = fmod(t, length())
		_fire(-1.0, t)
	else:
		_fire(was, length() + 0.001)
		t = length()
		_wait += g
		if _wait > HOLD:
			_wait = 0.0
			t = 0.0
			_fx.clear()
			_fire(-1.0, 0.0)


func _fire(from: float, to: float) -> void:
	if not playing:
		return
	var keep := Sfx.me
	if not sound:
		Sfx.me = null
	for e in _events:
		var at: float = e[0] * length()
		if at > from and at <= to:
			e[1].call()
	Sfx.me = keep


func _draw() -> void:
	var g := t / rate()
	_v.t = minf(t, length() - 0.001)
	_v.pos = O + Vector2(0, _walked)
	_v.armed = body == "z10_guard" and not (clip == "act2" and g > 1.3)
	if _move.is_valid():
		_move.call(g, t / length())
	if _victim:
		_victim_ap.seek(fmod(g, _victim_ap.current_animation_length), true)
	_hv.corpses.clear()
	_hv.corpses.append(_v)
	_hv._process(0.0)
	_slider.set_value_no_signal(t)
	_time.text = "%s   %s" % [_moment(), "loops" if loops() else "only once"]
	_play.text = "Pause" if playing else "Play"
	_speed.text = "Speed %s" % ("game speed" if speed == 1.0 else "x" + str(speed))


func _moment() -> String:
	return "%.2f s of %.2f s   frame %d of %d" % [t, length(), int(t * 30.0 + 0.01), int(length() * 30.0)]


func _place_cam(dt: float) -> void:
	var s := _scale()
	var p := _v.pos if _walked > 0.0 or clip.begins_with("trip") else O
	var side := 0.0 if _stamp.visible or guest else 1.0
	_aim = Vector3(p.x, 0.92 * s, p.y) + (_look if not clip.begins_with("trip") else Vector3.ZERO)
	_lamp.position = Vector3(p.x + 0.8, 2.9, p.y + 1.2)
	var view := get_viewport().get_visible_rect().size
	var b := Basis(Vector3.UP, _yaw) * Basis(Vector3.RIGHT, -_pitch)
	_sun.basis = Basis(Vector3.UP, _yaw - 0.7) * Basis(Vector3.RIGHT, -0.95)
	_fill.basis = Basis(Vector3.UP, _yaw + 1.1) * Basis(Vector3.RIGHT, -0.3)
	var tall := 2.35 * s * _wide * _dist / (1.0 - side * LOW_H / view.y)      # metres framed vertically
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL if _iso else Camera3D.PROJECTION_PERSPECTIVE
	_cam.size = tall
	_cam.fov = 32.0
	_cam.far = 260.0
	var away := 12.0 if _iso else tall * 0.5 / tan(deg_to_rad(16.0))
	var off := side * Vector2(LEFT, LOW_H) * 0.5 / view.y * tall              # in the middle of the area free of panels
	_cam.basis = b
	_cam.position = _aim + b.z * away - b.x * off.x - b.y * off.y
	_cam.position.y = maxf(_cam.position.y, 0.08)
	_cam.current = true


## Turned and zoomed from outside.
func orbit(turn: float, zoom: float) -> void:
	_yaw += turn
	_dist = clampf(_dist + zoom, 0.55, 1.6)
	_view = -1 if turn != 0.0 else _view


func view(i: int) -> void:
	_view = i
	_yaw = _open if i == 0 else VIEWS[i][1]
	_pitch = VIEWS[i][2]
	_iso = i == VIEWS.size() - 1
	_dist = 1.0


# ---------- photos ----------
static func photo_dir() -> String:
	if folder == "":
		var pics := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
		folder = (pics if pics != "" else ProjectSettings.globalize_path("user://")).path_join("GreenCollar")
	return folder


## The scene in full screen, without panels, with code, animation, instant and date overlaid.
func photo(path := "") -> String:
	if _busy:
		return ""
	_busy = true
	var now := Time.get_datetime_dict_from_system()
	var code := Catalog.code(body, clip)
	_stamp_text[0].text = code
	_stamp_text[1].text = "%s: %s" % [Catalog.PEOPLE[body][0], Catalog.title(body, clip)]
	_stamp_text[2].text = "%s   %02d/%02d/%d %02d:%02d:%02d" % [_moment(), now.day, now.month, now.year, now.hour, now.minute, now.second]
	if path == "":
		DirAccess.make_dir_recursive_absolute(photo_dir())
		path = photo_dir().path_join("%s_t%.2f_%d%02d%02d-%02d%02d%02d.png" % [code, t, now.year, now.month, now.day, now.hour, now.minute, now.second])
	_ui.visible = false
	_stamp.visible = true
	for k in 2:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	var err := im.save_png(path) if im else ERR_UNAVAILABLE
	_ui.visible = true
	_stamp.visible = false
	_busy = false
	last_photo = path if err == OK else ""
	_toast.text = "Photo saved: " + path if err == OK else "Photo failed: " + error_string(err)
	_toast_t = 6.0
	return last_photo


func _overlay() -> void:
	_stamp.layer = 9
	_stamp.visible = false
	var p := PanelContainer.new()
	var sb := _box(Color(0.02, 0.025, 0.035, 0.78))
	sb.set_content_margin_all(18)
	p.add_theme_stylebox_override("panel", sb)
	_stamp.add_child(p)
	p.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE, 20)
	var v := VBoxContainer.new()
	p.add_child(v)
	for k in 3:
		var l := Label.new()
		l.add_theme_font_size_override("font_size", [64, 28, 20][k])
		l.add_theme_color_override("font_color", [Color(1.0, 0.8, 0.33), Color.WHITE, Color(0.78, 0.83, 0.9)][k])
		v.add_child(l)
		_stamp_text.append(l)


# ---------- panels ----------
func _box(c: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(10)
	return sb


func _label(v: Node, text: String, size: int, c := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	v.add_child(l)
	return l


func _button(v: Control, text: String, f: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE                  # arrows and space stay with the review
	b.add_theme_font_size_override("font_size", 17)
	for st: String in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(st, _box(Color(0.12, 0.14, 0.19) if st == "normal" else Color(0.36, 0.14, 0.11)))
	b.pressed.connect(f)
	v.add_child(b)
	return b


func _list(v: Control, fill: bool) -> ItemList:
	var l := ItemList.new()
	l.focus_mode = Control.FOCUS_NONE
	l.add_theme_font_size_override("font_size", 17)
	l.add_theme_stylebox_override("panel", _box(Color(0, 0, 0, 0.25)))
	if fill:
		l.size_flags_vertical = Control.SIZE_EXPAND_FILL
	else:
		l.auto_height = true
	v.add_child(l)
	return l


func _panels() -> void:
	var side := PanelContainer.new()
	side.add_theme_stylebox_override("panel", _box(Color(0.045, 0.055, 0.075)))
	_ui.add_child(side)
	side.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	side.offset_right = LEFT
	var v := VBoxContainer.new()
	side.add_child(v)
	_label(v, "Character", 20, Color(1.0, 0.8, 0.33))
	_who = _list(v, false)
	for b: String in Catalog.bodies():
		_who.add_item("%s   %s" % [Catalog.who(b), Catalog.PEOPLE[b][0]])
	_who.item_selected.connect(func(i: int) -> void: pick(Catalog.bodies()[i], clip))
	_label(v, "Animation", 20, Color(1.0, 0.8, 0.33))
	_what = _list(v, true)
	_what.item_selected.connect(func(i: int) -> void: pick(body, Catalog.clips(body)[i]))
	_button(v, "Back to menu  (Esc)", func() -> void: closed.emit())
	var low := PanelContainer.new()
	low.add_theme_stylebox_override("panel", _box(Color(0.045, 0.055, 0.075)))
	_ui.add_child(low)
	low.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	low.offset_left = LEFT
	low.offset_top = -LOW_H
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation", 7)
	low.add_child(c)
	_code = _label(c, "", 28, Color(1.0, 0.8, 0.33))
	_about = _label(c, "", 16, Color(0.84, 0.87, 0.92))
	_about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_about.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_about.clip_text = true
	_slider = HSlider.new()
	_slider.step = 0.001
	_slider.focus_mode = Control.FOCUS_NONE
	_slider.value_changed.connect(func(x: float) -> void:
		playing = false
		t = x
		_draw())
	c.add_child(_slider)
	var r := HBoxContainer.new()
	c.add_child(r)
	_play = _button(r, "Pause", _toggle)
	_play.custom_minimum_size.x = 80
	_button(r, "-1", nudge.bind(-1))
	_button(r, "+1", nudge.bind(1))
	_speed = _button(r, "", _next_speed)
	_speed.custom_minimum_size.x = 170
	_time = _label(r, "", 16, Color(0.84, 0.87, 0.92))
	_time.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_time.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	r = HBoxContainer.new()
	c.add_child(r)
	for i in VIEWS.size():
		_button(r, VIEWS[i][0], view.bind(i))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(gap)
	_switch(r, "Props", props_on, func(on: bool) -> void:
		props_on = on
		_stage()
		_draw())
	_switch(r, "Game light", game_light, func(on: bool) -> void:
		game_light = on
		_set_light())
	_switch(r, "Sounds", sound, func(on: bool) -> void: sound = on)
	_button(r, "Photo  (P)", photo)
	_toast = _label(_ui, "", 18)
	_toast.add_theme_color_override("font_outline_color", Color.BLACK)
	_toast.add_theme_constant_override("outline_size", 8)
	_toast.position = Vector2(LEFT + 20, 50)
	var hint := _label(_ui, "Drag: rotate   Wheel: zoom   Space: pause   Left and right: frame   Up and down: animation   Page up and down: character", 15, Color(0.8, 0.84, 0.9, 0.8))
	hint.position = Vector2(LEFT + 20, 16)


func _switch(v: Control, text: String, on: bool, f: Callable) -> void:
	var b := CheckButton.new()
	b.text = text
	b.button_pressed = on
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 16)
	b.toggled.connect(f)
	v.add_child(b)


func _toggle() -> void:
	playing = not playing


func _next_speed() -> void:
	speed = SPEEDS[(SPEEDS.find(speed) + 1) % SPEEDS.size()]


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and e.button_mask & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT):
		_iso = false
		_view = -1
		_yaw -= e.relative.x * 0.008
		_pitch = clampf(_pitch + e.relative.y * 0.006, -0.1, 1.5)
	elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_dist = clampf(_dist * (0.9 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.1), 0.2, 3.0)
	elif e is InputEventKey and e.pressed:
		match e.physical_keycode:
			KEY_LEFT: nudge(-1)
			KEY_RIGHT: nudge(1)
			KEY_UP: jump(-1)
			KEY_DOWN: jump(1)
			KEY_PAGEUP: jump_who(-1)
			KEY_PAGEDOWN: jump_who(1)
			KEY_SPACE:
				if not e.echo: _toggle()
			KEY_P, KEY_F12:
				if not e.echo: photo()
			KEY_ESCAPE: closed.emit()
			_: return
		get_viewport().set_input_as_handled()
