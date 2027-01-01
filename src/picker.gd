class_name Picker
extends Control
## Character choice: the four side by side in 3D, the selected one steps forward into the light.
signal chosen(hero: int)
const TALL := 2.12                 # metres framed in height: heads and feet always inside
const BACK := Vector3(0, 1.0, 9.0)
const SCENE := 0.70                # part of the height taken by the characters; the words are below

var focus := 0
var buttons: Array[Button] = []
var bodies: Array[Node3D] = []
var _cam := Camera3D.new()
var _wide := 7.0                   # metres framed in width, one column each: depends on the screen
var _lamp := SpotLight3D.new()
var _view := SubViewport.new()


func _ready() -> void:
	var body := Ui.page(self, L10n.text("office.recruitment"), L10n.text("picker.title"), L10n.text("picker.sub"), 0.0, L10n.text("picker.hint"))
	var box := Control.new()
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(box)
	var frame := Panel.new()
	frame.add_theme_stylebox_override("panel", Ui.box(Ui.DEEP, Ui.LINE, 1, 0))
	box.add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var vc := SubViewportContainer.new()
	vc.stretch = true
	vc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(vc)
	vc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vc.anchor_bottom = SCENE
	for side in [SIDE_LEFT, SIDE_TOP]:
		vc.set_offset(side, 1)
	vc.offset_right = -1
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_4X
	vc.add_child(_view)
	_stage()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	box.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in DB.HEROES.size():
		row.add_child(_column(i))


func _stage() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Ui.DEEP
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.45, 0.55, 0.75)
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.2
	env.fog_enabled = true                             # the floor fades into the dark
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = env.background_color
	env.fog_depth_begin = 9.6
	env.fog_depth_end = 13.0
	we.environment = env
	_view.add_child(we)
	_cam.fov = rad_to_deg(2.0 * atan(TALL * 0.5 / BACK.z))
	_view.add_child(_cam)
	_cam.look_at_from_position(BACK, Vector3(0, 1.0, 0))
	_cam.current = true
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-35, 30, 0)
	key.light_color = Color(1.0, 0.94, 0.85)
	key.light_energy = 0.7
	key.shadow_enabled = true
	_view.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-30, 200, 0)
	rim.light_color = Color(0.5, 0.7, 1.0)
	rim.light_energy = 0.8
	_view.add_child(rim)
	_lamp.spot_range = 8.0
	_lamp.spot_angle = 15.0
	_lamp.light_energy = 9.0
	_lamp.light_color = Color(1.0, 0.93, 0.8)
	_lamp.shadow_enabled = true
	_view.add_child(_lamp)
	var floor_mesh := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 16)
	floor_mesh.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.05, 0.10, 0.14)
	fm.roughness = 1.0
	fm.metallic_specular = 0.0
	floor_mesh.material_override = fm
	_view.add_child(floor_mesh)
	for i in DB.HEROES.size():
		var b := Showcase.intern(i)
		_view.add_child(b)
		b.position.x = _x(i)
		b.rotation.y = -_x(i) * 0.12
		var ap: AnimationPlayer = b.find_children("*", "AnimationPlayer", true, false)[0]
		ap.play("idle")
		ap.speed_scale = 0.85 + 0.08 * i                   # each one breathes on its own
		ap.seek(0.9 * i, true)
		bodies.append(b)
	_lamp.position = Vector3(_x(0), 4.6, 2.4)


func _column(i: int) -> Button:
	var b := Button.new()
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.clip_contents = true
	var who: String = DB.HEROES[i].code
	var p := PanelContainer.new()                      # the words go at the bottom, below the feet
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", Ui.box(Ui.PANEL, Ui.LINE, 1, 16))
	b.add_child(p)
	p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	p.anchor_top = SCENE
	var v := Ui.col(p, 4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Ui.label(v, L10n.of("hero", who), 27, Ui.PAPER, true)
	Ui.words(v, L10n.of("hero", who, "desc"), 18, Ui.MUTED)
	Ui.words(v, L10n.of("hero", who, "perk"), 19, Ui.GREEN, true)
	Ui.words(v, L10n.of("hero", who, "bio"), 17, Ui.PAPER)
	for st: String in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	var edge := Panel.new()                            # over the words too
	var sb := Ui.box(Color.TRANSPARENT, Ui.GREEN, 3, 0)
	sb.draw_center = false
	edge.add_theme_stylebox_override("panel", sb)
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(edge)
	edge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	edge.visible = false
	b.focus_entered.connect(edge.show)
	b.focus_exited.connect(edge.hide)
	b.mouse_entered.connect(b.grab_focus)
	b.focus_entered.connect(func() -> void: focus = i)
	b.pressed.connect(func() -> void:
		Sfx.ui("click")
		focus = i
		chosen.emit(i))
	buttons.append(b)
	return b


func _x(i: int) -> float:
	return (i - (DB.HEROES.size() - 1) * 0.5) * _wide / DB.HEROES.size()


func _process(dt: float) -> void:
	var k := 1.0 - exp(-dt * 9.0)
	_wide = TALL * _view.size.x / maxf(_view.size.y, 1.0)
	for i in bodies.size():
		bodies[i].position.x = _x(i)
		bodies[i].rotation.y = -_x(i) * 0.12
		bodies[i].position.z = lerpf(bodies[i].position.z, 0.35 if i == focus else -0.35, k)
	_lamp.position.x = lerpf(_lamp.position.x, _x(focus) * 0.9, k)
	_lamp.look_at(Vector3(_lamp.position.x, 0.9, 0.5))
