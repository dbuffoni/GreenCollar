class_name Thumb
extends TextureRect
## A small photo of a weapon, a trap or a bomb: drawn once when it changes, then it costs nothing.
var _view := SubViewport.new()
var _cam := Camera3D.new()
var _n: Node3D
var _id := ""
var _left := 0                     # frames still to draw: the first ones of a new model may be empty


func _init(px: Vector2) -> void:
	custom_minimum_size = px
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.size = Vector2i(px * 2.0)
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	Showcase.light(_view)
	_cam.fov = 28.0
	_view.add_child(_cam)


## "" = an empty place.
func put(id: String, flat := false) -> void:
	if id == _id:
		return
	_id = id
	if _n:
		_n.queue_free()
		_n = null
	texture = null
	if id == "":
		return
	_n = RoomView.prop(id)
	var b := RoomView.box_of(id)
	var hub := Node3D.new()
	_n.position = -b.get_center()
	hub.add_child(_n)
	_n = hub
	hub.rotation.y = 0.6 if flat else 0.5 if id == "firstaid" else 1.35
	_view.add_child(hub)
	var r := b.size.length() * 0.5
	_cam.look_at_from_position(Vector3(0, r * (1.9 if flat else 0.4), r * (3.0 if flat else 3.6)), Vector3.ZERO)
	_cam.current = true
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_left = 5


func _process(_dt: float) -> void:
	if _left > 0:
		_left -= 1
		if _left == 2:
			texture = _view.get_texture()
		elif _left == 0:
			_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
