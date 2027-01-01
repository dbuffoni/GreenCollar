class_name Marker
extends Node3D
## The sign on the floor under what the hints are talking about: a ring for who can be kicked back, a cross for who is too heavy, a wide ring for a colleague to revive.
## For whoever builds the game (F6) also the grid: what is occupied, and which way the horde would go. Child of World.
var w: World
var kickable := {}               # what a kick would find now (Kick.seen)
var grid := false:
	set(v):
		grid = v
		if _cells:
			_cells.visible = v
var _ring := MeshInstance3D.new()
var _mat := StandardMaterial3D.new()
var _word := Label3D.new()
var _cells: MultiMeshInstance3D
var _t := 0.0


func _ready() -> void:
	var tm := TorusMesh.new()
	tm.inner_radius = 0.40
	tm.outer_radius = 0.47
	tm.ring_segments = 4
	_ring.mesh = tm
	_ring.scale.y = 0.1
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.no_depth_test = true
	_ring.material_override = _mat
	add_child(_ring)
	_word.font = Ui.bold()
	_word.font_size = 48
	_word.outline_size = 14
	_word.pixel_size = 0.005
	_word.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_word.no_depth_test = true
	add_child(_word)


func _process(dt: float) -> void:
	var m := w.me()
	visible = m != null and w.room != null and w.phase <= World.P.SIEGE
	if not visible:
		return
	var at := Vector2.INF
	var col := Color.WHITE
	var t := ""
	var size := 1.0
	kickable = {}
	var fallen := w.downed_near(m)
	if not m.down and not m.treating() and fallen:
		at = fallen.pos
		col = Color(1.0, 0.8, 0.3)
		t = Ui.key("use")
		size = 1.6
	elif not (m.down or m.treating() or m._aim_trap or w.wheel):
		kickable = w.kick.seen(m) if m.grab < 0 else {}
		if kickable.has("kick") and Controls.opts.hints:
			at = kickable.pos
			var heavy: bool = kickable.kick == "heavy"
			col = Color(1.0, 0.45, 0.35) if heavy else Color(0.55, 0.85, 1.0, 0.9 if m._kick_cd <= 0.0 else 0.3)
			t = "\u00d7" if heavy else ""
	_ring.visible = at != Vector2.INF
	_word.visible = _ring.visible and t != ""
	if _ring.visible:
		_ring.position = Vector3(at.x, 0.04, at.y)
		_ring.scale = Vector3(size, 0.1, size)
		_mat.albedo_color = col
		_word.position = Vector3(at.x, 1.1 if size > 1.0 else 2.0, at.y)
		_word.text = t
		_word.modulate = col
	_t -= dt
	if grid and _t <= 0.0:
		_t = 0.25
		_draw_grid()


func _draw_grid() -> void:
	var r := w.room
	if _cells == null:
		_cells = MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		var b := BoxMesh.new()
		b.size = Vector3(0.44, 0.02, 0.44)
		var mat: StandardMaterial3D = _mat.duplicate()
		mat.vertex_color_use_as_albedo = true
		b.material = mat
		mm.mesh = b
		_cells.multimesh = mm
		add_child(_cells)
	var n := r.w * r.h
	if _cells.multimesh.instance_count != n:
		_cells.multimesh.instance_count = n
	for i in n:
		var c := Room.center(Vector2i(i % r.w, i / r.w))
		var col: Color = [Color(0, 0, 0, 0), Color(1, 0.8, 0.2, 0.4), Color(1, 0.4, 0.1, 0.45), Color(0.3, 0.5, 1, 0.45)][r.kind[i]]
		if r.kind[i] == Room.FREE and i < r.dist.size() and r.dist[i] < Room.UNREACHED:      # nearer to its target, greener
			col = Color(0.2, 1.0, 0.5, clampf(0.35 - r.dist[i] / 2400.0, 0.03, 0.35))
		_cells.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(c.x, 0.05, c.y)))
		_cells.multimesh.set_instance_color(i, col)
