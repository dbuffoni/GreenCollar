class_name Picker
extends Control
## Scelta del personaggio: i quattro fianco a fianco in 3D, quello indicato fa un passo avanti sotto la luce.
signal chosen(hero: int)
const WIDE := 5.2                  # metri inquadrati in larghezza: una colonna ciascuno
const BACK := Vector3(0, 1.1, 7.2)

var focus := 0
var buttons: Array[Button] = []
var bodies: Array[Node3D] = []
var _lamp := SpotLight3D.new()
var _view := SubViewport.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.012, 0.014, 0.02)
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fit := AspectRatioContainer.new()              # le colonne restano sotto i personaggi su ogni schermo
	fit.ratio = 16.0 / 9.0
	add_child(fit)
	fit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := Control.new()
	fit.add_child(box)
	var vc := SubViewportContainer.new()
	vc.stretch = true
	vc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(vc)
	vc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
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
	var t := Label.new()
	t.text = "WHO TAKES THE NIGHT SHIFT?"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 40)
	t.add_theme_color_override("font_color", Color(1.0, 0.36, 0.28))
	t.add_theme_color_override("font_outline_color", Color.BLACK)
	t.add_theme_constant_override("outline_size", 12)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(t)
	t.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	t.offset_top = 14
	var none := Label.new()
	none.text = "Head office has no information about Interns 01 and 02."
	none.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	none.add_theme_font_size_override("font_size", 16)
	none.add_theme_color_override("font_color", Color(0.55, 0.58, 0.65))
	none.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(none)
	none.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	none.offset_top = -34


func _stage() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.012, 0.014, 0.02)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.45, 0.55, 0.75)
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.2
	env.fog_enabled = true                             # il pavimento sfuma nel buio
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = env.background_color
	env.fog_depth_begin = 7.8
	env.fog_depth_end = 11.0
	we.environment = env
	_view.add_child(we)
	var cam := Camera3D.new()
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.fov = rad_to_deg(2.0 * atan(WIDE * 0.5 / BACK.z))
	_view.add_child(cam)
	cam.look_at_from_position(BACK, Vector3(0, 0.6, 0))
	cam.current = true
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
	_lamp.spot_range = 7.0
	_lamp.spot_angle = 15.0
	_lamp.light_energy = 9.0
	_lamp.light_color = Color(1.0, 0.93, 0.8)
	_lamp.shadow_enabled = true
	_view.add_child(_lamp)
	var floor_mesh := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(16, 12)
	floor_mesh.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.05, 0.055, 0.07)
	fm.roughness = 1.0
	fm.metallic_specular = 0.0
	floor_mesh.material_override = fm
	_view.add_child(floor_mesh)
	for i in DB.HEROES.size():
		var path: String = "res://assets/characters/" + DB.HEROES[i].id
		var b: Node3D = load(path + ".glb").instantiate()
		_view.add_child(b)
		b.position.x = _x(i)
		b.rotation.y = -_x(i) * 0.12
		var ap: AnimationPlayer = b.find_children("*", "AnimationPlayer", true, false)[0]
		for l in ap.get_animation_library_list():
			ap.remove_animation_library(l)
		ap.add_animation_library("", load(path + "_animations.tres"))
		ap.play("idle")
		ap.speed_scale = 0.85 + 0.08 * i                   # ognuno respira per conto suo
		ap.seek(0.9 * i, true)
		bodies.append(b)
	_lamp.position = Vector3(_x(0), 4.6, 2.4)


func _column(i: int) -> Button:
	var b := Button.new()
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_stretch_ratio = 1.0
	b.clip_contents = true
	var h: Dictionary = DB.HEROES[i]
	var v := VBoxContainer.new()                       # the words go at the bottom, below the feet
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.alignment = BoxContainer.ALIGNMENT_BEGIN
	v.add_theme_constant_override("separation", 3)
	b.add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.anchor_top = 0.735
	v.offset_left = 22
	v.offset_right = -22
	for l: Array in [[h.name.to_upper(), 27, Color.WHITE], [h.desc, 18, Color(0.75, 0.8, 0.9)], [h.perk, 18, Color(1.0, 0.8, 0.35)], ["\u201c%s\u201d" % h.bio, 15, Color(0.72, 0.75, 0.8)]]:
		var t := Label.new()
		t.text = l[0]
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.add_theme_font_size_override("font_size", l[1])
		t.add_theme_color_override("font_color", l[2])
		t.add_theme_color_override("font_outline_color", Color.BLACK)
		t.add_theme_constant_override("outline_size", 6)
		v.add_child(t)
	for st: String in ["normal", "hover", "pressed", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1, 1, 1, 0.0)
		sb.border_color = Color(1.0, 0.45, 0.35) if st == "focus" else Color(0, 0, 0, 0)
		sb.border_width_bottom = 5
		b.add_theme_stylebox_override(st, sb)
	b.mouse_entered.connect(b.grab_focus)
	b.focus_entered.connect(func() -> void: focus = i)
	b.pressed.connect(func() -> void:
		Sfx.ui("click")
		focus = i
		chosen.emit(i))
	buttons.append(b)
	return b


func _x(i: int) -> float:
	return (i - (DB.HEROES.size() - 1) * 0.5) * WIDE / DB.HEROES.size()


func _process(dt: float) -> void:
	var k := 1.0 - exp(-dt * 9.0)
	for i in bodies.size():
		bodies[i].position.z = lerpf(bodies[i].position.z, 0.55 if i == focus else -0.25, k)
	_lamp.position.x = lerpf(_lamp.position.x, _x(focus) * 0.9, k)
	_lamp.look_at(Vector3(_lamp.position.x, 0.9, 0.5))
