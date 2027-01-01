class_name Bindings
extends VBoxContainer
## The controls of one device: layouts, every binding, a few options, and a line to try them. Everything applies at once and is saved by Controls.
const WIDE := 190.0

var dev := Controls.KEYS
var rows := {}                 # action -> [Button, Button, Button]: first, second, clear
var ask: PanelContainer        # the question in the middle: a new key, or a key already taken
var _text: Label
var _act: HBoxContainer
var _for := ""                 # action waiting for a key
var _at := 0
var _new := ""                 # binding that is already taken by another action
var _held := 0.0               # how long B has been down: a tap cancels, holding it binds it
var _still := true             # the sticks were at rest since the question appeared
var _try: Label
var _presets := {}
var _custom: Label
var _sure := false
var _reset: Button
var _list: ScrollContainer


func _ready() -> void:
	size_flags_vertical = SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 10)
	var top := Ui.row(self, 12)
	if dev == Controls.PAD:
		Ui.label(top, L10n.text("bindings.layout"), 21)
		for k: String in ["action", "classic"]:
			_presets[k] = Ui.button(top, L10n.text("bindings." + k), func() -> void:
				Controls.use_preset(k)
				refresh(), "", 42)
		_custom = Ui.label(top, "", 19, Ui.AMBER, true)
	else:
		_choice(top, L10n.text("bind.sprint"), "toggle", [[false, L10n.text("bindings.hold")], [true, L10n.text("bindings.toggle")]])
	_choice(top, L10n.text("bindings.names"), "glyphs", [["auto", L10n.text("bindings.auto")], ["keyboard", L10n.text("bindings.keyboard")], ["xbox", "Xbox"], ["playstation", "PlayStation"], ["generic", L10n.text("bindings.other")]])
	var opt := HFlowContainer.new()                  # longer words take a second line
	opt.add_theme_constant_override("h_separation", 24)
	opt.add_theme_constant_override("v_separation", 8)
	add_child(opt)
	_choice(opt, L10n.text("bindings.hints"), "hints", [[true, L10n.text("common.on")], [false, L10n.text("common.off")]])
	if dev == Controls.PAD:
		_choice(opt, L10n.text("bindings.rumble"), "rumble", [[true, L10n.text("common.on")], [false, L10n.text("common.off")]])
		_slide(opt, L10n.text("bindings.zone"), "zone", Controls.ZONE[0], Controls.ZONE[1], 5)
		_slide(opt, L10n.text("bindings.curve"), "curve", 50, 200, 10)
	_list = ScrollContainer.new()
	_list.size_flags_vertical = SIZE_EXPAND_FILL
	_list.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_list.follow_focus = true
	add_child(_list)
	var pad := MarginContainer.new()                 # room for the focus ring, and for the scroll bar
	pad.size_flags_horizontal = SIZE_EXPAND_FILL
	for d: Array in [["left", 6], ["right", 18], ["top", 6], ["bottom", 6]]:
		pad.add_theme_constant_override("margin_" + d[0], d[1])
	_list.add_child(pad)
	var v := Ui.col(pad, 7)
	for a: Dictionary in Controls.LIST:
		if a.get("only", dev) != dev:
			continue
		var h := Ui.row(v, 10)
		Ui.label(h, L10n.text("bind." + a.id), 20).size_flags_horizontal = SIZE_EXPAND_FILL
		rows[a.id] = []
		for k in Controls.PER:
			var b := Ui.button(h, "", listen.bind(a.id, k), "Row", 36)
			b.custom_minimum_size.x = WIDE
			b.alignment = HORIZONTAL_ALIGNMENT_CENTER
			rows[a.id].append(b)
		var c := Ui.button(h, L10n.text("bindings.clear"), func() -> void:
			Controls.clear(dev, a.id, Controls.bound(dev, a.id).size() - 1)
			refresh(), "Row", 36)
		rows[a.id].append(c)
	var foot := Ui.row(self, 14)
	_try = Ui.label(foot, "", 20, Ui.GREEN, true)
	_try.size_flags_horizontal = SIZE_EXPAND_FILL
	_try.clip_text = true
	_reset = Ui.button(foot, "", _restore, "", 42)
	_build_ask()
	refresh()


func _choice(to: Node, what: String, opt: String, all: Array) -> void:
	to = Ui.row(to, 12)                              # the name and its control stay together
	Ui.label(to, what, 20).size_flags_vertical = SIZE_SHRINK_CENTER
	var b := OptionButton.new()
	b.custom_minimum_size = Vector2(128, 42)
	for d: Array in all:
		b.add_item(d[1])
		if Controls.opts[opt] == d[0]:
			b.select(b.item_count - 1)
	b.item_selected.connect(func(i: int) -> void:
		Controls.set_opt(opt, all[i][0])
		refresh())
	to.add_child(b)


func _slide(to: Node, what: String, opt: String, low: int, high: int, step: int) -> void:
	to = Ui.row(to, 12)                              # the name and its control stay together
	Ui.label(to, what, 20).size_flags_vertical = SIZE_SHRINK_CENTER
	var s := HSlider.new()
	s.min_value = low
	s.max_value = high
	s.step = step
	s.value = Controls.opts[opt]
	s.custom_minimum_size = Vector2(150, 36)
	s.size_flags_vertical = SIZE_SHRINK_CENTER
	to.add_child(s)
	var l := Ui.label(to, L10n.percent(s.value / 100.0), 20, Ui.PAPER, true)
	l.custom_minimum_size.x = 56
	s.value_changed.connect(func(x: float) -> void:
		l.text = L10n.percent(x / 100.0)
		Controls.set_opt(opt, int(x)))


## Over everything else: one question at a time.
func _build_ask() -> void:
	var cover := ColorRect.new()
	cover.color = Color(Ui.DEEP, 0.75)
	cover.top_level = true
	add_child(cover)
	var c := CenterContainer.new()
	cover.add_child(c)
	c.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var v := Ui.panel(c)
	ask = v.get_parent()
	ask.custom_minimum_size.x = 620
	_text = Ui.words(v, "", 24)
	_act = Ui.row(v, 12)
	cover.visible = false
	get_viewport().size_changed.connect(func() -> void: cover.size = get_viewport_rect().size)


func _cover() -> ColorRect:
	return ask.get_parent().get_parent()


func asking() -> bool:
	return _cover().visible


func refresh() -> void:
	_sure = false
	_reset.text = L10n.text("bindings.reset")
	_reset.theme_type_variation = ""
	for id: String in rows:
		var b := Controls.bound(dev, id)
		for k in Controls.PER:
			rows[id][k].text = Controls.label(b[k]) if k < b.size() else "\u2013"
		rows[id][2].disabled = not Controls.can_clear(dev, id)
	for k: String in _presets:
		_presets[k].theme_type_variation = "Primary" if Controls.preset() == k else ""
	if _custom:
		_custom.text = L10n.text("bindings.custom") if Controls.preset() == "custom" else ""


func _restore() -> void:
	if _sure:
		Controls.reset(dev)
		refresh()
		return
	_sure = true
	_reset.text = L10n.text("bindings.reset_sure")
	_reset.theme_type_variation = "Danger"


## Waits for the next key, button or trigger.
func listen(id: String, k: int) -> void:
	_for = id
	_at = mini(k, Controls.bound(dev, id).size())
	_new = ""
	_held = 0.0
	_still = false
	Ui.empty(_act)
	_text.text = L10n.text("bindings.ask_keys", {"action": L10n.text("bind." + id)}) if dev == Controls.KEYS else L10n.text("bindings.ask_pad", {"action": L10n.text("bind." + id), "button": Controls.label("joy:1")})
	_open(true)


func _open(on: bool) -> void:
	_cover().visible = on
	_cover().global_position = Vector2.ZERO
	_cover().size = get_viewport_rect().size
	if on:
		get_viewport().gui_release_focus()


func _close() -> void:
	var back: Button = rows[_for][mini(_at, 1)]
	_for = ""
	_open(false)
	refresh()
	back.grab_focus()
	Controls.settle()


func _input(e: InputEvent) -> void:
	if _for == "" or _new != "":
		if _new != "" and e.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			_new = ""
			_close()
		return
	if e is InputEventMouseMotion or e is InputEventJoypadMotion and not _still:
		return
	get_viewport().set_input_as_handled()
	if e is InputEventKey and e.pressed and e.physical_keycode == KEY_ESCAPE:
		_close()
	elif e is InputEventJoypadButton and e.button_index == JOY_BUTTON_B:
		if e.pressed:
			_held = 0.001
		elif _held > 0.0:
			_close()
	else:
		got(Controls.read(dev, e))


## A binding was pressed: taken at once if it is free, otherwise it asks.
func got(b: String) -> void:
	if b == "" or _for == "":
		return
	if not Controls.valid(dev, b):
		_text.text = L10n.text("bindings.reserved", {"key": Controls.label(b)})
		return
	if Controls.bind(dev, _for, _at, b):
		_close()
		return
	var other := Controls.clash(dev, _for, b)
	if other == "":                                     # it is already in the other place of the same action
		_close()
		return
	_new = b
	_text.text = L10n.text("bindings.taken", {"key": Controls.label(b), "action": L10n.text("bind." + other)})
	var yes := Ui.button(_act, L10n.text("bindings.swap"), func() -> void:
		if Controls.bind(dev, _for, _at, _new, true):
			_new = ""
			_close()
		else:
			_text.text = L10n.text("bindings.stuck"), "Primary")
	Ui.button(_act, L10n.text("common.cancel"), func() -> void:
		_new = ""
		_close())
	yes.grab_focus()


func _process(dt: float) -> void:
	if _for != "" and _new == "":
		if not _still:                                   # a stick still tilted from before does not count
			_still = range(6).all(func(a: int) -> bool: return absf(Input.get_joy_axis(Controls.device, a)) < 0.3)
		if _held > 0.0:
			_held += dt
			if _held > 0.7:
				_held = 0.0
				got("joy:1")
		return
	var on: Array = Controls.LIST.filter(func(a: Dictionary) -> bool: return a.get("only", dev) == dev and Input.is_action_pressed(a.id)).map(func(a: Dictionary) -> String: return L10n.text("bind." + a.id))
	_try.text = L10n.text("bindings.try") if on.is_empty() else ", ".join(on)
	_try.add_theme_color_override("font_color", Ui.MUTED if on.is_empty() else Ui.GREEN)
