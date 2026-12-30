class_name Locker
extends Control
## The stationery cupboard: the main weapon for the run, and everything else one may find on the way. Locked weapons can be looked at and say which promotion opens them.
signal chosen(weapon: int)
signal closed
## What each thing of the backpack does, in one line.
const ABOUT := {
	"revolver": "Always with you, and it never runs out. It takes over when the main weapon is empty.",
	"extinguisher": "A cold cloud that slows and pushes back. Left on the floor, one shot makes it explode.",
	"bat": "Short reach, long flight. The third hit in a row counts double.",
	"axe": "The strongest hit there is, for whoever can stand that close. Takes limbs off.",
	"electric": "Shocks and stuns whoever walks on it. Works better on a wet floor.",
	"mine": "Goes off under the first foot. Staples everywhere.",
	"water": "Slows them down, and carries electricity.",
	"oil": "They slip and fall. It also burns very well.",
	"tacks": "Small damage at every step, and a slower step.",
	"tripwire": "Drops whoever crosses it, eight times.",
	"copybomb": "A wide blast. Keep your distance, and your colleagues' too.",
	"vending": "Falls on whoever comes near. Exact change only.",
	"fan": "Cuts and pushes back whoever touches it.",
	"sentry": "Shoots by itself for forty seconds.",
	"decoy": "Rings until they break it. They all want to answer.",
	"laser": "A beam that burns whoever crosses it.",
}

var now := 1
var buttons := {}                  # weapon index -> Button
var _tabs: Array[Button] = []
var _list: VBoxContainer
var _stage: Showcase
var _side: VBoxContainer
var _what := HBoxContainer.new()   # the gadgets of the weapon shown
var _shown := -1


func _ready() -> void:
	var body := Ui.page(self, "Issued equipment", "Stationery cupboard", "One weapon for the whole run. The revolver always comes with you.")
	var tabs := Ui.row(body.get_parent(), 10)             # beside the title: the list needs all the height
	body.get_parent().move_child(tabs, 2)
	var title: Label = body.get_parent().get_child(3)
	title.reparent(tabs)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for d: Array in [["Main weapons", _mains], ["Found on the way", _finds]]:
		var b := Ui.button(tabs, d[0], d[1], "", 44)
		b.custom_minimum_size.x = 240
		_tabs.append(b)
	var h := Ui.row(body, 20)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var left := Ui.col(h, 10)
	left.custom_minimum_size.x = 340
	var sc := ScrollContainer.new()
	sc.follow_focus = true
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(sc)
	var pad := MarginContainer.new()                       # room for the focus ring
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for s: String in ["left", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + s, 7)
	pad.add_theme_constant_override("margin_right", 9)
	sc.add_child(pad)
	_list = Ui.col(pad, 5)
	Ui.button(left, "Back", closed.emit, "", 46)
	var mid := Ui.col(h, 14)
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", Ui.box(Ui.DEEP, Ui.LINE, 1, 1))
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.add_child(box)
	_stage = Showcase.new()
	box.add_child(_stage)
	_what.add_theme_constant_override("separation", 10)
	_what.custom_minimum_size.y = 160
	mid.add_child(_what)
	_side = Ui.panel(h)
	var p: Control = _side.get_parent()
	p.custom_minimum_size.x = 370
	p.size_flags_horizontal = Control.SIZE_FILL
	_mains()


func _wipe(tab: int) -> void:
	for k in _tabs.size():
		_tabs[k].theme_type_variation = "Primary" if k == tab else ""
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	buttons = {}


# ---------- main weapons ----------
func _mains() -> void:
	_wipe(0)
	_what.visible = true
	for i in Arsenal.mains():
		var b := Ui.button(_list, "", _equip.bind(i), "Row", 38)
		b.focus_entered.connect(_show.bind(i))
		buttons[i] = b
	_mark()
	buttons[now if buttons.has(now) else 1].grab_focus()


func _mark() -> void:
	for i: int in buttons:
		var free := Arsenal.allowed(i, Save.points())
		buttons[i].text = DB.WEAPONS[i].name
		buttons[i].theme_type_variation = "RowOn" if i == now else "Row"
		buttons[i].icon = null
		if not free:
			buttons[i].add_theme_color_override("font_color", Color(Ui.MUTED, 0.55))
			buttons[i].add_theme_color_override("font_focus_color", Color(Ui.MUTED, 0.85))


func _equip(i: int) -> void:
	if not Arsenal.allowed(i, Save.points()):
		return
	now = i
	chosen.emit(i)
	_mark()
	_show(i)


func _show(i: int) -> void:
	_shown = i
	var d := DB.WEAPONS[i]
	var free := Arsenal.allowed(i, Save.points())
	_stage.prop(d.id)
	_head(d.name, "Yours for the next run" if i == now else "Available" if free else "Opens with a promotion", Ui.GREEN if free else Ui.AMBER, d.note + ".")
	var every := func(i2: int) -> float: return DB.WEAPONS[i2].dmg * DB.WEAPONS[i2].pellets
	for r: Array in [["Damage", "%s%s" % [Balance.num(d.dmg), " x %d" % d.pellets if d.pellets > 1 else ""], sqrt(every.call(i) / 280.0)],
			["Shots per second", "%.1f" % (1.0 / _beat(i)), sqrt((1.0 / _beat(i)) / 20.0)], ["Magazine", str(d.mag), sqrt(d.mag / 120.0)],
			["Reload", "%.1f s" % d.reload, 1.0 / d.reload], ["Range", "%s m" % Balance.num(d.range), d.range / 30.0], ["Rounds in all", str(Arsenal.most(i)), sqrt(Arsenal.most(i) / 540.0)]]:
		Ui.meter(_side, r[0], r[1], r[2])
	Ui.gap(_side)
	if free:
		var b := Ui.button(_side, "Equipped" if i == now else "Equip", _equip.bind(i), "" if i == now else "Primary")
		b.disabled = i == now
	else:
		Ui.words(_side, "%s, at %s points" % [Balance.RANKS[d.rank][1], Balance.num(Balance.RANKS[d.rank][0])], 21, Ui.AMBER)
	_gadgets(i)


## Seconds between two shots, bursts included.
static func _beat(i: int) -> float:
	var d := DB.WEAPONS[i]
	return d.rate if not d.has("burst") else (d.rate + d.gap * (d.burst - 1)) / d.burst


## What vouchers can turn it into, so that the run can be planned.
func _gadgets(i: int) -> void:
	for c in _what.get_children():
		_what.remove_child(c)
		c.queue_free()
	for k in Gadgets.of(i).size():
		var g: Dictionary = Gadgets.of(i)[k]
		var last: bool = k == 3
		var v := Ui.panel(_what)
		(v.get_parent() as Control).add_theme_stylebox_override("panel", Ui.box(Ui.PANEL, Ui.AMBER if last else Ui.LINE, 1, 12))
		v.add_theme_constant_override("separation", 4)
		var h := Ui.row(v, 8)
		Ui.icon(h, i, k, 30, Ui.AMBER if last else Ui.BLUE)
		var t := Ui.words(h, g.name, 18, Ui.AMBER if last else Ui.PAPER)
		t.add_theme_font_override("font", Ui.bold())
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		Ui.words(v, g.what, 16, Ui.MUTED)


# ---------- everything else ----------
func _finds() -> void:
	_wipe(1)
	_what.visible = false
	var first: Button
	var melee := DB.WEAPONS.filter(func(d: Dictionary) -> bool: return d.get("melee", false))
	for g: Array in [["In your pocket", [DB.WEAPONS[0]], "weapon"], ["Melee, until it breaks", melee, "weapon"], ["Traps", DB.TRAPS, "trap"], ["Bombs", DB.BOMBS, "bomb"]]:
		Ui.label(_list, g[0], 17, Ui.BLUE, true)
		for d: Dictionary in g[1]:
			var b := Ui.button(_list, d.name, func() -> void: pass, "Row", 38)
			b.focus_entered.connect(_find.bind(d, g[2], b))
			if first == null:
				first = b
	first.grab_focus()


func _find(d: Dictionary, kind: String, b: Button) -> void:
	for c in _list.get_children():
		if c is Button:
			c.theme_type_variation = "RowOn" if c == b else "Row"
	_stage.prop(d.get("prop", d.id), kind == "trap")
	_head(d.name, {"weapon": "Sidearm" if d.id == "revolver" else "Melee: takes a place in the backpack", "trap": "Trap: takes a place in the backpack", "bomb": "Bomb: takes a place in the backpack"}[kind],
		Ui.GREEN, ABOUT.get(d.id, str(d.get("tip", "")).left(1).to_upper() + str(d.get("tip", "")).substr(1) + "."))
	if d.get("dmg", 0.0) > 0.0:
		Ui.meter(_side, "Damage", Balance.num(d.dmg), sqrt(d.dmg / 320.0))
	if d.get("radius", 0.0) > 0.0:
		Ui.meter(_side, "Blast", "%.1f m" % d.radius, d.radius / 4.0)
	if kind == "weapon" and d.id != "revolver":
		Ui.meter(_side, "Lasts", "%d %s" % [d.mag, "puffs" if d.id == "extinguisher" else "hits"], sqrt(d.mag / 160.0))
	if kind == "trap" and d.get("charges", 0) > 1:
		Ui.meter(_side, "Lasts", "%d times" % d.charges, sqrt(d.charges / 60.0))
	if d.lvl > 1:
		Ui.words(_side, "Found from floor %d on" % d.lvl, 19, Ui.AMBER)


func _head(title: String, tag: String, col: Color, text: String) -> void:
	for c in _side.get_children():
		_side.remove_child(c)
		c.queue_free()
	Ui.words(_side, title, 30).add_theme_font_override("font", Ui.bold())
	Ui.words(_side, tag, 18, col).add_theme_font_override("font", Ui.bold())
	Ui.words(_side, text, 20, Ui.MUTED)
	Ui.gap(_side).custom_minimum_size.y = 4
