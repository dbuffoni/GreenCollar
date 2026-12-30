class_name Locker
extends Control
## Main weapon choice: the twelve of them, with what each asks in return. The locked ones say which promotion opens them.
signal chosen(weapon: int)

var now := 1
var _what := HBoxContainer.new()   # the gadgets of the weapon under the pointer
var buttons := {}              # weapon index -> Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.025, 0.03, 0.045)
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var c := CenterContainer.new()
	add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 1220
	v.add_theme_constant_override("separation", 10)
	c.add_child(v)
	_label(v, "STATIONERY CUPBOARD", 38, Color(1.0, 0.36, 0.28))
	_label(v, "One weapon for the whole run. The revolver always comes with you", 18, Color(0.75, 0.8, 0.9))
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 12)
	v.add_child(g)
	for i in Arsenal.mains():
		g.add_child(_card(i))
	_what.custom_minimum_size.y = 150
	_what.add_theme_constant_override("separation", 12)
	v.add_child(_what)
	_show(now)
	buttons[now if buttons.has(now) else 1].grab_focus()


func _label(to: Control, text: String, size_px: int, col: Color) -> void:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", col)
	to.add_child(l)


static func facts(i: int) -> String:
	var d := DB.WEAPONS[i]
	return "Damage %s%s   Magazine %d\nReload %.1f s   Ammo %d" % [Balance.num(d.dmg), " x %d" % d.pellets if d.pellets > 1 else "", d.mag, d.reload, Arsenal.most(i)]


func _card(i: int) -> Button:
	var d := DB.WEAPONS[i]
	var free := Arsenal.allowed(i, Save.points())
	var b := Button.new()
	b.custom_minimum_size = Vector2(296, 158)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_size_override("font_size", 15)
	b.text = "%s\n%s\n%s" % [d.name.to_upper(), facts(i), d.note if free else "Unlocked at %s points: %s" % [Balance.num(Balance.RANKS[d.rank][0]), Balance.RANKS[d.rank][1]]]
	b.disabled = not free
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.13, 0.26, 0.17) if i == now else Color(0.08, 0.10, 0.14)
	sb.border_color = Color(0.45, 0.95, 0.6) if i == now else Color(1, 1, 1, 0.18 if free else 0.07)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(8)
	var hot: StyleBoxFlat = sb.duplicate()
	hot.border_color = Color.WHITE
	for st: String in ["normal", "disabled", "pressed"]:
		b.add_theme_stylebox_override(st, sb)
	for st: String in ["hover", "focus"]:
		b.add_theme_stylebox_override(st, hot)
	b.pressed.connect(func() -> void:
		Sfx.ui("click")
		chosen.emit(i))
	b.focus_entered.connect(_show.bind(i))
	b.mouse_entered.connect(_show.bind(i))
	buttons[i] = b
	return b


## What vouchers can turn it into, so that the run can be planned.
func _show(i: int) -> void:
	for c in _what.get_children():
		_what.remove_child(c)
		c.queue_free()
	for g: Dictionary in Gadgets.of(i):
		var last: bool = g.lv.size() == 1
		var v := VBoxContainer.new()
		v.custom_minimum_size.x = 296
		_what.add_child(v)
		Shop._line(v, g.name + ("  (final form)" if last else ""), 17, Color(1.0, 0.8, 0.3) if last else Color(0.4, 0.8, 1.0))
		Shop._line(v, g.what, 14, Color(0.88, 0.9, 0.95))
		Shop._line(v, g.lv[0] if last else "I: %s\nII: %s" % g.lv, 13, Color(0.65, 0.7, 0.8))
