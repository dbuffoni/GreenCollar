class_name Locker
extends Control
## The stationery cupboard: the main weapon for the run, and everything else one may find on the way. Locked weapons can be looked at and say which promotion opens them.
signal chosen(weapon: int)
signal closed

var now := 1
var buttons := {}                  # weapon index -> Button
var _tabs: Array[Button] = []
var _list: VBoxContainer
var _stage: Showcase
var _side: VBoxContainer
var _what := HBoxContainer.new()   # the gadgets of the weapon shown
var _shown := -1


func _ready() -> void:
	var body := Ui.page(self, L10n.text("office.equipment"), L10n.text("locker.title"), L10n.text("locker.sub"))
	var tabs := Ui.row(body.get_parent(), 10)             # beside the title: the list needs all the height
	body.get_parent().move_child(tabs, 2)
	var title: Label = body.get_parent().get_child(3)
	title.reparent(tabs)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for d: Array in [[L10n.text("locker.mains"), _mains], [L10n.text("locker.finds"), _finds]]:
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
	Ui.button(left, L10n.text("common.back"), closed.emit, "", 46)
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
		buttons[i].text = DB.called(i)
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
	_head(DB.called(i), L10n.text("locker.yours" if i == now else "locker.free" if free else "locker.locked"), Ui.GREEN if free else Ui.AMBER, L10n.of("weapon", d.id, "note") + ".")
	var every := func(i2: int) -> float: return DB.WEAPONS[i2].dmg * DB.WEAPONS[i2].pellets
	for r: Array in [[L10n.text("locker.damage"), "%s%s" % [L10n.compact(d.dmg), " x %d" % d.pellets if d.pellets > 1 else ""], sqrt(every.call(i) / 280.0)],
			[L10n.text("locker.rate"), L10n.num(1.0 / _beat(i), 1), sqrt((1.0 / _beat(i)) / 20.0)], [L10n.text("locker.mag"), str(d.mag), sqrt(d.mag / 120.0)],
			[L10n.text("locker.reload"), L10n.seconds(d.reload, 1), 1.0 / d.reload], [L10n.text("locker.range"), L10n.text("unit.metres", {"n": L10n.compact(d.range)}), d.range / 30.0], [L10n.text("locker.rounds"), str(Arsenal.most(i)), sqrt(Arsenal.most(i) / 540.0)]]:
		Ui.meter(_side, r[0], r[1], r[2])
	Ui.gap(_side)
	if free:
		var b := Ui.button(_side, L10n.text("locker.equipped" if i == now else "locker.equip"), _equip.bind(i), "" if i == now else "Primary")
		b.disabled = i == now
	else:
		Ui.words(_side, L10n.text("locker.opens_at", {"rank": Balance.title(d.rank), "points": L10n.num(Balance.RANKS[d.rank])}), 21, Ui.AMBER)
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
		var t := Ui.words(h, L10n.of("gadget", g.id), 18, Ui.AMBER if last else Ui.PAPER)
		t.add_theme_font_override("font", Ui.bold())
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		Ui.words(v, L10n.of("gadget", g.id, "what"), 16, Ui.MUTED)


# ---------- everything else ----------
func _finds() -> void:
	_wipe(1)
	_what.visible = false
	var first: Button
	var melee := DB.WEAPONS.filter(func(d: Dictionary) -> bool: return d.get("melee", false))
	for g: Array in [["locker.pocket", [DB.WEAPONS[0]], "weapon"], ["locker.melee", melee, "weapon"], ["locker.traps", DB.TRAPS, "trap"], ["locker.bombs", DB.BOMBS, "bomb"]]:
		Ui.label(_list, L10n.text(g[0]), 17, Ui.BLUE, true)
		for d: Dictionary in g[1]:
			var b := Ui.button(_list, L10n.of(g[2], d.id), func() -> void: pass, "Row", 38)
			b.focus_entered.connect(_find.bind(d, g[2], b))
			if first == null:
				first = b
	first.grab_focus()


func _find(d: Dictionary, kind: String, b: Button) -> void:
	for c in _list.get_children():
		if c is Button:
			c.theme_type_variation = "RowOn" if c == b else "Row"
	_stage.prop(d.get("prop", d.id), kind == "trap")
	_head(L10n.of(kind, d.id), L10n.text("locker.tag_sidearm" if d.id == "revolver" else "locker.tag_" + kind), Ui.GREEN, L10n.text("about." + d.id))
	if d.get("dmg", 0.0) > 0.0:
		Ui.meter(_side, L10n.text("locker.damage"), L10n.compact(d.dmg), sqrt(d.dmg / 320.0))
	if d.get("radius", 0.0) > 0.0:
		Ui.meter(_side, L10n.text("locker.blast"), L10n.text("unit.metres", {"n": L10n.num(d.radius, 1)}), d.radius / 4.0)
	if kind == "weapon" and d.id != "revolver":
		Ui.meter(_side, L10n.text("locker.lasts"), L10n.text("locker.puffs" if d.id == "extinguisher" else "locker.hits", {"n": d.mag}), sqrt(d.mag / 160.0))
	if kind == "trap" and d.get("charges", 0) > 1:
		Ui.meter(_side, L10n.text("locker.lasts"), L10n.text("locker.times", {"n": d.charges}), sqrt(d.charges / 60.0))
	if d.lvl > 1:
		Ui.words(_side, L10n.text("locker.found", {"n": d.lvl}), 19, Ui.AMBER)


func _head(title: String, tag: String, col: Color, text: String) -> void:
	for c in _side.get_children():
		_side.remove_child(c)
		c.queue_free()
	Ui.words(_side, title, 30, Ui.PAPER, true)
	Ui.words(_side, tag, 18, col, true)
	Ui.words(_side, text, 20, Ui.MUTED)
	Ui.gap(_side).custom_minimum_size.y = 4
