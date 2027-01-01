class_name Wheel
extends Control
## Signals and team status: a tap marks the place aimed at, holding opens the wheel, letting go sends. On the controller both live on the same button, and a tap opens the team status.
const R := 150.0

var w: World
var _t := -1.0                 # how long the button has been down, -1 = it is not
var _by := ""                  # the action that is down: "ping", or "team" on a controller
var _at := Vector2.ZERO        # the place on the floor, chosen when it was pressed
var _mid := Vector2.ZERO       # the middle of the wheel, on screen
var pick := -1
signal status                  # the team status was asked for


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	theme = Ui.theme()


## Nothing is sent, and nothing else happens with the key that closed it.
func fold() -> void:
	_t = -1.0
	_by = ""
	w.wheel = false
	pick = -1
	queue_redraw()


func _place() -> Vector2:
	var m := w.me()
	if Ui.pad or not w.mouse_active:
		var d := Vector2(sin(m.aim_yaw), cos(m.aim_yaw))
		return m.pos + d * maxf(0.0, w.room.ray(m.pos, d, 5.0) - 0.2)
	return w.mouse_ground(0.0).clamp(Vector2.ONE * 0.3, Vector2(w.room.w, w.room.h) * Room.CELL - Vector2.ONE * 0.3)


func _process(dt: float) -> void:
	var m := w.me()
	if m == null or w.room == null or w.phase > World.P.SIEGE or w.hushed():
		if _by != "":
			fold()
		return
	if _by == "":
		for a: String in ["ping", "team"]:
			if Controls.just(a):
				if a == "team" and not (Ui.pad and Controls.bound(Controls.PAD, "ping").is_empty()):
					status.emit()
					return
				_by = a
				_t = 0.0
				_at = _place()
				_mid = get_viewport_rect().size * 0.5
		return
	_t += dt
	if Controls.up(_by) or not Input.is_action_pressed(_by):
		if w.wheel:
			if pick >= 0:
				w.pings.rpc_id(1, "sv_ping", pick, _at)
		elif _by == "team":
			status.emit()
		else:
			w.pings.rpc_id(1, "sv_ping", w.pings.guess(_at), _at)
		fold()
		return
	if _t >= Controls.HOLD and not w.wheel:
		w.wheel = true
		_mid = get_viewport_rect().size * 0.5
		if not Ui.pad:
			get_viewport().warp_mouse(get_viewport().get_screen_transform() * _mid)
	if w.wheel:
		if Controls.just("cancel") or Input.is_action_just_pressed("ui_cancel"):
			Controls.settle()
			fold()
			return
		var to := Controls.aim() * R if Ui.pad else get_viewport().get_mouse_position() - _mid
		if to.length() > R * 0.3:
			pick = posmod(roundi((to.angle() + PI / 2) / (TAU / Pings.KINDS.size())), Pings.KINDS.size())
		elif not Ui.pad:
			pick = -1
		queue_redraw()


func _draw() -> void:
	if not w.wheel:
		return
	var f := Ui.bold()
	draw_circle(_mid, R * 1.62, Color(Ui.DEEP, 0.72))
	draw_arc(_mid, R * 1.62, 0.0, TAU, 64, Ui.LINE, 2.0, true)
	draw_circle(_mid, R * 0.3, Color(Ui.PANEL, 0.9))
	var n := Pings.KINDS.size()
	for i in n:
		var at := _mid + Vector2.from_angle(i * TAU / n - PI / 2) * R
		var on := i == pick
		var words: PackedStringArray = L10n.text("ping.%s" % Pings.KINDS[i].id).split(" ", true, 1)
		if on:
			draw_line(_mid + (at - _mid) * 0.34, _mid + (at - _mid) * 0.62, Ui.GREEN, 6.0, true)
			draw_arc(_mid, R * 1.56, i * TAU / n - PI / 2 - PI / n * 0.92, i * TAU / n - PI / 2 + PI / n * 0.92, 24, Ui.GREEN, 8.0, true)
		for k in words.size():
			var wide := f.get_string_size(words[k], HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
			draw_string(f, at + Vector2(-wide * 0.5, 8 + (k - (words.size() - 1) * 0.5) * 27), words[k], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Ui.GREEN if on else Ui.PAPER)
	var t := "%s  %s" % [Ui.key("cancel"), L10n.text("common.cancel")]
	draw_string(f, _mid + Vector2(-f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x * 0.5, R * 1.62 + 30), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Ui.MUTED)
