class_name Showcase
extends SubViewportContainer
## One 3D model on its own little stage: a weapon, a trap or an intern. It turns slowly; dragging turns it by hand.
var spin := 0.5                    # radians per second
var _view := SubViewport.new()
var _cam := Camera3D.new()
var _pivot := Node3D.new()
var _drag := false
var _wait := 3                     # frames before showing it: the first ones are not drawn yet


func _ready() -> void:
	modulate.a = 0.0
	stretch = true
	focus_mode = Control.FOCUS_NONE
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.msaa_3d = Viewport.MSAA_4X
	add_child(_view)
	light(_view)
	_view.add_child(_pivot)
	_cam.fov = 28.0
	_view.add_child(_cam)


## The same light for every stage: warm from the front, cold from behind.
static func light(to: Node) -> Environment:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Ui.DEEP
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.76, 0.9)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.25
	env.sky = _studio()
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	we.environment = env
	to.add_child(we)
	for d: Array in [[Vector3(-38, 32, 0), Color(1.0, 0.94, 0.85), 1.3], [Vector3(-25, 205, 0), Color(0.45, 0.9, 0.75), 1.1], [Vector3(-10, -60, 0), Color(0.6, 0.75, 1.0), 0.4]]:
		var l := DirectionalLight3D.new()
		l.rotation_degrees = d[0]
		l.light_color = d[1]
		l.light_energy = d[2]
		to.add_child(l)
	return env


## What metal reflects: a bright ceiling, a dim room, a dark floor. Never seen, and one for every stage.
static func _studio() -> Sky:
	if not Engine.has_meta("studio"):
		var m := ProceduralSkyMaterial.new()
		m.sky_top_color = Color(1.0, 0.97, 0.92)
		m.sky_horizon_color = Color(0.42, 0.52, 0.62)
		m.sky_curve = 0.35
		m.ground_horizon_color = Color(0.20, 0.27, 0.34)
		m.ground_bottom_color = Color(0.05, 0.09, 0.13)
		m.sun_angle_max = 0.0
		m.energy_multiplier = 0.9
		var s := Sky.new()
		s.sky_material = m
		s.radiance_size = Sky.RADIANCE_SIZE_128
		Engine.set_meta("studio", s)
	return Engine.get_meta("studio")


func _clear() -> void:
	for c in _pivot.get_children():
		_pivot.remove_child(c)
		c.queue_free()


## A weapon seems to float, seen from the side; what stays on the floor is seen from above.
func prop(id: String, flat := false) -> void:
	_clear()
	var n := RoomView.prop(id)
	var b := RoomView.box_of(id)
	n.position = -b.get_center()
	_pivot.add_child(n)
	_pivot.rotation.y = 0.6 if flat else 1.15
	var r := b.size.length() * 0.5
	_look(Vector3(0, r * (1.9 if flat else 0.5), r * 3.3), Vector3.ZERO)


func hero(i: int) -> void:
	_clear()
	spin = 0.0
	_pivot.add_child(intern(i))
	_pivot.rotation.y = -0.9
	_look(Vector3(0, 1.55, 2.35), Vector3(0, 1.42, 0))


func _look(from: Vector3, to: Vector3) -> void:
	_cam.look_at_from_position(from, to)
	_cam.current = true


## Loads the interns in the background while somebody is reading the menu, and keeps them: the pages that show them open at once.
static func warm() -> void:
	if DisplayServer.get_name() == "headless" or Engine.has_meta("interns"):
		return
	Engine.set_meta("interns", [])
	for h in DB.HEROES:
		for end: String in [".glb", "_animations.tres"]:
			ResourceLoader.load_threaded_request("res://assets/characters/" + h.id + end)


static func cool() -> void:
	if Engine.has_meta("interns"):
		Engine.remove_meta("interns")
	if Engine.has_meta("studio"):
		Engine.remove_meta("studio")


static func _file(path: String) -> Resource:
	var r: Resource = ResourceLoader.load_threaded_get(path) if ResourceLoader.load_threaded_get_status(path) in [ResourceLoader.THREAD_LOAD_IN_PROGRESS, ResourceLoader.THREAD_LOAD_LOADED] else load(path)
	if Engine.has_meta("interns") and not Engine.get_meta("interns").has(r):
		Engine.get_meta("interns").append(r)
	return r


## An intern breathing on the spot.
static func intern(i: int) -> Node3D:
	var path: String = "res://assets/characters/" + DB.HEROES[i].id
	var b: Node3D = (_file(path + ".glb") as PackedScene).instantiate()
	var ap: AnimationPlayer = b.find_children("*", "AnimationPlayer", true, false)[0]
	for l in ap.get_animation_library_list():
		ap.remove_animation_library(l)
	ap.add_animation_library("", _file(path + "_animations.tres"))
	ap.autoplay = "idle"
	return b


func _process(dt: float) -> void:
	_wait -= 1
	modulate.a = 0.0 if _wait > 0 else minf(1.0, modulate.a + dt * 6.0)
	if not _drag:
		_pivot.rotation.y += spin * dt


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		_drag = e.pressed
	elif e is InputEventMouseMotion and _drag:
		_pivot.rotation.y += e.relative.x * 0.01
