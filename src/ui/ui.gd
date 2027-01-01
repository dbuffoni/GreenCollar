class_name Ui
## The look of the interface: Overmore's colours, the font, the theme, and the pieces every screen is made of.
const BG := Color("102337")
const DEEP := Color("0b1828")
const PANEL := Color("203d54")
const LINE := Color("36576d")
const RAISED := Color("2f556f")     # buttons: they must stand out on a panel too
const GREEN := Color("76dea4")
const PAPER := Color("e7e3d0")
const RED := Color("e15b61")
const MUTED := Color("b5c9cd")
const BLUE := Color("89bcd7")
const AMBER := Color("e7be63")
const INK := Color("102337")
const MARGIN := 48
const WIDEST := 1700.0             # on very wide screens a page stays in the middle

static var pad := false            # the last thing touched was a gamepad: the hints speak its language
static var _theme: Theme


static func theme() -> Theme:
	if _theme == null:
		_theme = _make()
	return _theme


static func bold() -> Font:
	return load("res://assets/fonts/Lato-Bold.ttf")


static func box(fill: Color, edge := Color.TRANSPARENT, wide := 1, pad := 16) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = edge
	sb.set_border_width_all(wide if edge.a > 0.0 else 0)
	sb.set_corner_radius_all(5)
	sb.set_content_margin_all(pad)
	return sb


static func _make() -> Theme:
	var t := Theme.new()
	t.default_font = load("res://assets/fonts/Lato-Regular.ttf")
	t.default_font_size = 21
	t.set_color("font_color", "Label", PAPER)
	var ring := box(Color.TRANSPARENT, PAPER, 3, 0)          # where the keyboard or the gamepad is
	ring.draw_center = false
	ring.set_expand_margin_all(4)
	for d: Array in [["Button", RAISED, Color("55809b"), PAPER], ["Primary", GREEN, GREEN, INK], ["Danger", Color("5a2a35"), RED, PAPER], ["Row", RAISED, Color("55809b"), PAPER], ["RowOn", GREEN, GREEN, INK]]:
		var id: String = d[0]
		if id != "Button":
			t.set_type_variation(id, "Button")
		var fill: Color = d[1]
		for st: Array in [["normal", fill, d[2]], ["hover", fill.lightened(0.13), GREEN if id in ["Button", "Row"] else d[2]], ["pressed", fill.darkened(0.2), d[2]], ["disabled", Color(PANEL, 0.35), Color(LINE, 0.5)]]:
			var sb := box(st[1], st[2], 1, 10)
			if id.begins_with("Row"):                    # long lists
				sb.content_margin_top = 4
				sb.content_margin_bottom = 4
			sb.content_margin_left = 18
			sb.content_margin_right = 18
			t.set_stylebox(st[0], id, sb)
		t.set_stylebox("focus", id, ring)
		for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			t.set_color(c, id, d[3])
		t.set_color("font_disabled_color", id, Color(MUTED, 0.5))
		t.set_font("font", id, bold())
		t.set_font_size("font_size", id, 19 if id.begins_with("Row") else 21)
	t.set_stylebox("normal", "LineEdit", box(DEEP, LINE, 1, 10))
	t.set_stylebox("focus", "LineEdit", ring)
	t.set_color("font_color", "LineEdit", PAPER)
	t.set_color("font_placeholder_color", "LineEdit", Color(MUTED, 0.6))
	t.set_color("caret_color", "LineEdit", GREEN)
	t.set_stylebox("panel", "PanelContainer", box(PANEL, LINE, 1, 24))
	t.set_type_variation("Paper", "PanelContainer")
	t.set_stylebox("panel", "Paper", box(PAPER, Color("c9c3aa"), 1, 24))
	t.set_stylebox("background", "ProgressBar", box(LINE, Color.TRANSPARENT, 0, 0))
	t.set_stylebox("fill", "ProgressBar", box(GREEN, Color.TRANSPARENT, 0, 0))
	t.set_stylebox("slider", "HSlider", box(LINE, Color.TRANSPARENT, 0, 4))
	t.set_stylebox("grabber_area", "HSlider", box(GREEN, Color.TRANSPARENT, 0, 4))
	t.set_stylebox("grabber_area_highlight", "HSlider", box(GREEN, Color.TRANSPARENT, 0, 4))
	t.set_stylebox("focus", "HSlider", ring)
	var dot := Gradient.new()
	dot.colors = PackedColorArray([PAPER, PAPER, Color(PAPER, 0.0)])
	dot.offsets = PackedFloat32Array([0.0, 0.9, 1.0])
	var knob := GradientTexture2D.new()
	knob.gradient = dot
	knob.fill = GradientTexture2D.FILL_RADIAL
	knob.fill_from = Vector2(0.5, 0.5)
	knob.fill_to = Vector2(1.0, 0.5)
	knob.width = 26
	knob.height = 26
	for n: String in ["grabber", "grabber_highlight", "grabber_disabled"]:
		t.set_icon(n, "HSlider", knob)
	var rule := StyleBoxLine.new()
	rule.color = LINE
	t.set_stylebox("separator", "HSeparator", rule)
	return t


# ---------- pieces ----------
static func label(to: Node, text: String, px := 21, col := PAPER, heavy := false) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", col)
	if heavy:
		l.add_theme_font_override("font", bold())
	to.add_child(l)
	return l


## A label that goes to a new line when it needs to.
static func words(to: Node, text: String, px := 21, col := PAPER, bold := false) -> Label:
	var l := label(to, text, px, col, bold)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## kind: "" plain, "Primary" the one thing to do here, "Danger" what cannot be undone.
static func button(to: Node, text: String, f: Callable, kind := "", tall := 52.0) -> Button:
	var b := Button.new()
	b.text = text
	b.theme_type_variation = kind
	b.custom_minimum_size.y = tall
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.pressed.connect(func() -> void: Sfx.ui("click"))
	b.pressed.connect(f)
	to.add_child(b)
	return b


static func col(to: Node, gap := 12) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", gap)
	to.add_child(v)
	return v


static func row(to: Node, gap := 24) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", gap)
	to.add_child(h)
	return h


## A panel with a column inside: returns the column.
static func panel(to: Node, title := "", paper := false) -> VBoxContainer:
	var p := PanelContainer.new()
	if paper:
		p.theme_type_variation = "Paper"
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	to.add_child(p)
	var v := col(p)
	if title != "":
		label(v, title, 26, INK if paper else PAPER, true)
	return v


## A name, a figure and a bar underneath. part: from 0 to 1.
static func meter(to: Node, what: String, figure: String, part: float, col_of := GREEN) -> void:
	var v := col(to, 5)
	var h := row(v, 8)
	label(h, what, 18, MUTED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if figure != "":
		label(h, figure, 19, PAPER, true)
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size.y = 6
	b.value = clampf(part, 0.03, 1.0) * 100.0
	if col_of != GREEN:
		b.add_theme_stylebox_override("fill", box(col_of, Color.TRANSPARENT, 0, 0))
	v.add_child(b)


## The drawing of a gadget: k = its place among the four of that weapon.
static func icon(to: Node, weapon: int, k: int, px: float, tint: Color) -> TextureRect:
	var a := AtlasTexture.new()
	a.atlas = load("res://assets/gadgets.png")
	a.region = Gadgets.icon(weapon, k)
	var t := TextureRect.new()
	t.texture = a
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(px, px)
	t.modulate = tint
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	to.add_child(t)
	return t


## How an action is given right now, in the words of the last thing touched.
static func key(action: String) -> String:
	return Controls.glyph(action)


## The languages, one button each with its own name for itself; the one in use stands out. Returns locale -> button.
static func tongues(to: Node, chosen: String, f: Callable, tall := 48.0) -> Dictionary:
	var h := row(to, 10)
	var out := {}
	var one := ButtonGroup.new()
	for l: String in L10n.LOCALES:
		var b := button(h, L10n.NATIVE[l], f.bind(l), "Primary" if l == chosen else "", tall)
		b.toggle_mode = true
		b.button_group = one
		b.set_pressed_no_signal(l == chosen)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		out[l] = b
	return out


## What somebody says, between the quotation marks of the language.
static func quote(t: String) -> String:
	return "\u00ab\u00a0%s\u00a0\u00bb" % t if L10n.current() == "fr" else "\u201c%s\u201d" % t


## A key as it looks on the keyboard.
static func chip(to: Node, text: String, px := 17) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := box(PAPER, Color.TRANSPARENT, 0, 1)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	p.add_theme_stylebox_override("panel", sb)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	to.add_child(p)
	label(p, text, px, INK, true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return p


## Nothing in here is for the mouse: it goes through to the game.
static func ghost(n: Node) -> void:
	if n is Control:
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		n.focus_mode = Control.FOCUS_NONE
	for c in n.get_children():
		ghost(c)


static func empty(n: Node) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()


## A figure with its name underneath.
static func figure(to: Node, value: String, what: String, col_of := PAPER) -> void:
	var v := col(to, 0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label(v, value, 26, col_of, true)
	label(v, what, 17, MUTED)


static func gap(to: Node) -> Control:
	var c := Control.new()
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	to.add_child(c)
	return c


## Fills "root" with the company stationery: header, title, footer. Returns the column where the page goes.
## night: where the picture of the branch begins, from 0 to 1 of the width, to the right of the words; 0 = no picture.
static func page(root: Control, office: String, title: String, sub := "", night := 0.0, hint := "-") -> VBoxContainer:
	if hint == "-":
		hint = "%s   %s" % [Controls.label("joy:1") if Controls.pad_shown() else L10n.text("key.esc"), L10n.text("common.back")]
	root.theme = theme()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = BG
	root.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if night > 0.0:
		var t := TextureRect.new()
		t.texture = load("res://assets/portal.jpg")
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		root.add_child(t)
		t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		t.anchor_left = night                            # the sign of the company stays clear of the buttons
		var g := Gradient.new()                          # dark where the words are
		g.colors = PackedColorArray([BG, Color(BG, 0.9), Color(BG, 0.0)])
		g.offsets = PackedFloat32Array([night, night + 0.1, night + 0.36])
		var gt := GradientTexture2D.new()
		gt.gradient = g
		var shade := TextureRect.new()
		shade.texture = gt
		shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		root.add_child(shade)
		shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var m := MarginContainer.new()
	root.add_child(m)
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fit := func() -> void:
		var side := int(maxf(MARGIN, (root.size.x - WIDEST) * 0.5))
		for d: Array in [["left", side], ["right", side], ["top", 26], ["bottom", 22]]:
			m.add_theme_constant_override("margin_" + d[0], d[1])
	root.resized.connect(fit)
	fit.call()
	var v := col(m, 10)
	var head := row(v)
	label(head, "OVERMORE  /  " + office.to_upper(), 17, GREEN, true).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if night == 0.0:                                     # over a picture they would not be read
		label(head, L10n.text("page.stamp"), 16, MUTED)
	v.add_child(HSeparator.new())
	var top := label(v, title, 46, PAPER, true)
	var under: Label = words(v, sub, 21, MUTED) if sub != "" else null
	var air := Control.new()
	air.custom_minimum_size.y = 6
	v.add_child(air)
	var body := col(v, 16)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.set_meta("title", top)                          # for the pages whose words change
	body.set_meta("sub", under)
	v.add_child(HSeparator.new())
	var foot := row(v)
	foot.name = "Foot"
	label(foot, hint, 15, MUTED, true)
	var mark := label(foot, "GREEN COLLAR" if night == 0.0 else "", 15, MUTED, true)
	mark.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return body
