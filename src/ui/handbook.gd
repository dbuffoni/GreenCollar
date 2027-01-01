class_name Handbook
extends Control
## The company handbook: controls, house rules, the story and, if this copy has it, the orientation film.
signal closed
signal film
signal training
## The actions of each line of the controls (handbook.key1...), in this order.
const KEYS := [["move", "sprint"], ["aim", "fire"], ["use"], ["reload"], ["kick"], ["trap", "cancel"], ["next_trap", "slot1", "slot2", "slot3"], ["ability"], ["ready"],
	["cam_left", "cam_right"], ["zoom_in", "zoom_out"], ["team", "ping"], ["help", "pause"]]
const RULES := 10                  # handbook.rule1...

var in_game := false               # from the pause: no film in the middle of a shift
var tabs: Array[Button] = []
var _sheet: VBoxContainer


func _ready() -> void:
	var body := Ui.page(self, L10n.text("office.reference"), L10n.text("common.handbook"), L10n.text("handbook.sub"))
	var h := Ui.row(body)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var left := Ui.col(h, 10)
	left.custom_minimum_size.x = 300
	for d: Array in [["bind.help", _keys], ["handbook.rules", _rules], ["handbook.story_title", _story]]:
		var f: Callable = d[1]
		tabs.append(Ui.button(left, L10n.text(d[0]), func() -> void: pass))
		tabs[-1].focus_entered.connect(_turn.bind(tabs.size() - 1, f))
		tabs[-1].mouse_entered.connect(tabs[-1].grab_focus)
	if Film.there() and not in_game:
		Ui.button(left, L10n.text("handbook.film"), film.emit)
	if not in_game:
		Ui.button(left, L10n.text("common.training"), training.emit)
	Ui.gap(left)
	Ui.button(left, L10n.text("common.back"), closed.emit)
	_sheet = Ui.panel(h, "", true)
	tabs[0].grab_focus()


func _turn(i: int, f: Callable) -> void:
	for k in tabs.size():
		tabs[k].theme_type_variation = "Primary" if k == i else ""
	for c in _sheet.get_children():
		_sheet.remove_child(c)
		c.queue_free()
	Ui.label(_sheet, tabs[i].text, 30, Ui.INK, true)
	f.call()


func _keys() -> void:
	keys(_sheet)


## wide: room for what each key does; longer words take a second line.
static func keys(to: Node, wide := 440.0) -> void:
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 24)
	g.add_theme_constant_override("v_separation", 9)
	to.add_child(g)
	for t: String in ["", L10n.text("settings.keys"), L10n.text("handbook.gamepad")]:
		Ui.label(g, t, 17, Color("4b6472"), true)
	for i in KEYS.size():
		var r: Array = KEYS[i]
		var what := Ui.words(g, L10n.text("handbook.key%d" % (i + 1)), 20, Ui.INK)
		what.custom_minimum_size.x = wide
		what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for dev: String in [Controls.KEYS, Controls.PAD]:
			var all: Array = r.map(func(a: String) -> String: return Controls.all_of(a, dev) if r.size() == 1 else Controls.glyph(a, dev)).filter(func(t: String) -> bool: return t != "")
			Ui.label(g, "  /  ".join(all) if not all.is_empty() else "\u2013", 20 if dev == Controls.KEYS else 19, Ui.INK if dev == Controls.KEYS else Color("4b6472"), dev == Controls.KEYS)


func _rules() -> void:
	for i in RULES:
		Ui.words(_sheet, L10n.text("handbook.rule%d" % (i + 1)), 23, Ui.INK)


func _story() -> void:
	Ui.words(_sheet, L10n.text("handbook.story"), 23, Ui.INK)
