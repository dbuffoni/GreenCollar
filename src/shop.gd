class_name Shop
extends Control
## The voucher screen, between two floors: the weapon, its three gadgets, the final form, the refill, and what the colleagues are choosing.
var w: World
var _cards: Array[Button] = []
var _what: Array[String] = []
var _title := Label.new()
var _left := Label.new()
var _mates := Label.new()
var _done := Button.new()
var _was := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := ColorRect.new()
	bg.color = Color(0.01, 0.015, 0.025, 0.90)
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var c := CenterContainer.new()
	add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	c.add_child(v)
	_text(_title, 34, Color(1.0, 0.36, 0.28), v)
	_text(_left, 21, Color(1.0, 0.85, 0.4), v)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)
	for i in 5:
		var b := Button.new()
		b.custom_minimum_size = Vector2(236, 330)
		b.pressed.connect(_buy.bind(i))
		row.add_child(b)
		_cards.append(b)
	_text(_mates, 17, Color(0.75, 0.85, 1.0), v)
	_done.text = "ENTER  Go up"
	_done.custom_minimum_size = Vector2(300, 44)
	_done.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_done.pressed.connect(_finish)
	v.add_child(_done)
	visible = false


func _text(l: Label, px: int, col: Color, to: Control) -> void:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", col)
	to.add_child(l)


func _process(_dt: float) -> void:
	var g := w.gadgets
	var m := w.me()
	var on := g.shown and w.phase == World.P.CLEAR and m != null
	if on != visible:
		visible = on
		_was = ""
		if on:
			_cards[0].grab_focus.call_deferred()
	if not on:
		return
	var n: int = g.vouchers.get(m.peer, 0)
	_left.text = "%d %s  -  %d s" % [n, "voucher" if n == 1 else "vouchers", ceili(g.secs)]
	var mates := PackedStringArray()
	for p: Player in w.players.values():
		if p != m:
			var s := g.summary(p.peer)
			mates.append("%s, %s: %s  (%d left)" % [DB.HEROES[p.hero].name, DB.WEAPONS[p.main].name, s if s != "" else "nothing mounted yet", g.vouchers.get(p.peer, 0)])
	_mates.text = "\n".join(mates)
	var now := str([m.main, g.owned.get(m.peer), n, m.ammo.get(m.main)])
	if now != _was:
		_was = now
		_title.text = "STATIONERY VOUCHERS  -  %s" % DB.WEAPONS[m.main].name.to_upper()
		_what.assign(Gadgets.of(m.main).map(func(d: Dictionary) -> String: return d.id) + ["refill"])
		for i in 5:
			_fill(i, m)


func _fill(i: int, m: Player) -> void:
	var b := _cards[i]
	var why := w.gadgets.why_not(m.peer, _what[i])
	var last := i == 3
	var col := Color(1.0, 0.8, 0.3) if last else Color(0.45, 0.95, 0.6) if i == 4 else Color(0.4, 0.8, 1.0)
	b.disabled = why != ""
	for st: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.13, 0.17, 0.24) if st in ["hover", "focus"] else Color(0.06, 0.08, 0.12)
		sb.border_color = Color.WHITE if st in ["hover", "focus"] and why == "" else Color(col, 0.35 if why != "" else 1.0)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(8)
		b.add_theme_stylebox_override(st, sb)
	for k in b.get_children():
		b.remove_child(k)
		k.queue_free()
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)
	var cost := w.gadgets.price(m.peer, _what[i])
	_line(v, "%d   %s" % [i + 1, "1 voucher" if cost == 1 else "%d vouchers" % cost], 15, Color(1, 0.85, 0.4))
	if i < 4:
		var a := AtlasTexture.new()
		a.atlas = preload("res://assets/gadgets.png")
		a.region = Gadgets.icon(m.main, i)
		var t := TextureRect.new()
		t.texture = a
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.custom_minimum_size = Vector2(0, 64)
		t.modulate = Color(col, 0.45 if why != "" and w.gadgets.level(m.peer, _what[i]) == 0 else 1.0)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(t)
	if i == 4:
		_line(v, "REFILL", 20, col)
		_line(v, "Ammo to the maximum and a random item for the backpack", 16, Color.WHITE, true)
		_line(v, "%d of %d rounds now" % [m.left_in(m.main), Arsenal.most(m.main)], 15, Color(0.8, 0.85, 0.95))
	else:
		var d: Dictionary = Gadgets.of(m.main)[i]
		var l := w.gadgets.level(m.peer, d.id)
		_line(v, d.name.to_upper(), 20, col)
		if last:
			_line(v, "Final form", 14, Color(col, 0.8))
		_line(v, d.what, 16, Color.WHITE, true)
		for k in d.lv.size():
			_line(v, ("" if last else ["I:  ", "II:  "][k]) + d.lv[k], 15, Color(0.55, 1.0, 0.65) if l > k else Color(0.8, 0.85, 0.95) if l == k else Color(0.6, 0.65, 0.72))
	_line(v, why if why != "" else ("Take it" if i == 4 or w.gadgets.level(m.peer, _what[i]) == 0 else "Upgrade to level II"), 15, Color(0.62, 0.62, 0.66) if why != "" else Color(0.55, 1.0, 0.65))


static func _line(v: Control, t: String, px: int, col: Color, wide := false) -> void:
	var l := Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", col)
	if wide:
		l.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(l)


func _buy(i: int) -> void:
	if w.me() == null or i >= _what.size() or w.gadgets.why_not(w.me().peer, _what[i]) != "":
		return
	Sfx.ui("stamp" if Sfx.has("stamp") else "click")
	w.gadgets.rpc_id(1, "sv_buy", _what[i])


func _finish() -> void:
	Sfx.ui("click")
	w.gadgets.rpc_id(1, "sv_done")


func _unhandled_input(e: InputEvent) -> void:
	if not visible or not e.is_pressed() or e.is_echo():
		return
	if e is InputEventKey:
		var k: int = e.physical_keycode - KEY_1
		if k >= 0 and k < 5:
			_buy(k)
			get_viewport().set_input_as_handled()
	if e.is_action_pressed("ready"):
		_finish()
		get_viewport().set_input_as_handled()
