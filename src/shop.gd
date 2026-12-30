class_name Shop
extends Control
## The voucher screen, between two floors: the weapon, its three gadgets, the final form, the refill, and what the colleagues are choosing.
var w: World
var _cards: Array[Button] = []
var _what: Array[String] = []
var _sub: Label
var _left: Label
var _mates: Label
var _done: Button
var _was := ""


func _ready() -> void:
	var body := Ui.page(self, "Supply department", "Stationery vouchers", " ", 0.0, "")
	_sub = body.get_meta("sub")
	var row := Ui.row(body, 14)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for i in 5:
		var b := Button.new()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.x = 150
		b.pressed.connect(_buy.bind(i))
		row.add_child(b)
		_cards.append(b)
	var foot := Ui.row(body, 24)
	var say := Ui.col(foot, 2)
	say.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	say.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_left = Ui.label(say, "", 26, Ui.AMBER, true)
	_mates = Ui.words(say, "", 18, Ui.MUTED)
	_done = Ui.button(foot, "Go up", _finish, "Primary", 58)
	_done.custom_minimum_size.x = 360
	_done.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	visible = false


func _process(_dt: float) -> void:
	var g := w.gadgets
	var m := w.me()
	var on := g.shown and w.phase == World.P.CLEAR and m != null
	if on != visible:
		visible = on
		_was = ""
		_done.disabled = false
	if not on:
		return
	var n: int = g.vouchers.get(m.peer, 0)
	_left.text = "%d %s to spend%s" % [n, "voucher" if n == 1 else "vouchers", "" if w.alone() else "  \u2022  %d s" % ceili(g.secs)]
	var mates := PackedStringArray()
	for p: Player in w.players.values():
		if p != m:
			var s := g.summary(p.peer)
			mates.append("%s, %s: %s  (%d left)" % [p.called(), DB.WEAPONS[p.main].name, s if s != "" else "nothing mounted yet", g.vouchers.get(p.peer, 0)])
	_mates.text = "\n".join(mates) if not mates.is_empty() else "What you do not spend is kept for the next floor."
	_done.text = "Waiting for your colleagues" if _done.disabled else "Go up"
	var now := str([m.main, g.owned.get(m.peer), n, m.ammo.get(m.main), m.revealed])
	if now != _was:
		_was = now
		_sub.text = "Gadgets for your %s, for this run only." % DB.WEAPONS[m.main].name
		if m.revealed >= 0:
			var d: Dictionary = Perks.LIST[m.revealed]
			_sub.text = "Your promotion is %s: %s. Now the gadgets for your %s." % [d.name, d.desc, DB.WEAPONS[m.main].name]
		_what.assign(Gadgets.of(m.main).map(func(d: Dictionary) -> String: return d.id) + ["refill"])
		for i in 5:
			_fill(i, m)
	if get_viewport().gui_get_focus_owner() == null:
		var able := range(5).filter(func(i: int) -> bool: return not _cards[i].disabled)
		(_done if able.is_empty() else _cards[able[0]]).grab_focus()


func _fill(i: int, m: Player) -> void:
	var b := _cards[i]
	var why := w.gadgets.why_not(m.peer, _what[i])
	var l := 0 if i == 4 else w.gadgets.level(m.peer, _what[i])
	var last := i == 3
	var can := why == ""
	var col := Ui.AMBER if last else Ui.GREEN if i == 4 else Ui.BLUE
	b.disabled = not can
	if not can and b.has_focus():
		b.release_focus()
	for st: String in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(st, Ui.box(Ui.RAISED if st == "hover" else Ui.PANEL if can or l > 0 else Color(Ui.PANEL, 0.4), col if can or l > 0 else Ui.LINE, 1, 0))
	Ui.empty(b)
	var pad := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 16)
	b.add_child(pad)
	pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var v := Ui.col(pad, 12)
	var bright := Ui.PAPER if can or l > 0 else Color(Ui.MUTED, 0.75)
	var head := Ui.row(v, 10)
	if i < 4:
		Ui.icon(head, m.main, i, 96, col if can or l > 0 else Color(col, 0.5))
	else:
		head.custom_minimum_size.y = 96
		Ui.figure(head, "%d of %d" % [m.left_in(m.main), Arsenal.most(m.main)], "rounds now")
	var air := Control.new()
	air.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(air)
	if not Ui.pad:
		Ui.chip(head, str(i + 1), 18).size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	if i == 4:
		Ui.label(v, "Refill", 25, bright, true)
		Ui.words(v, "Ammo to the maximum, and a random item for the backpack.", 21, Ui.MUTED)
	else:
		var d: Dictionary = Gadgets.of(m.main)[i]
		Ui.words(v, d.name, 25, bright).add_theme_font_override("font", Ui.bold())
		if last:
			Ui.label(v, "Final form", 17, col, true)
		Ui.words(v, d.what + ".", 21, Ui.MUTED)
		for k in d.lv.size():
			var mine: bool = l > k
			Ui.words(v, ("" if last else ["Level I: ", "Level II: "][k]) + d.lv[k], 20, Ui.GREEN if mine else (Ui.PAPER if can and l == k else Color(Ui.MUTED, 0.75)))
	Ui.gap(v)
	var cost := w.gadgets.price(m.peer, _what[i])
	if can:
		Ui.words(v, "%s for %s" % ["Take it" if l == 0 else "Upgrade", "1 voucher" if cost == 1 else "%d vouchers" % cost], 20, Ui.GREEN).add_theme_font_override("font", Ui.bold())
	else:
		Ui.words(v, why, 18, Ui.MUTED)
	Ui.ghost(pad)


func _buy(i: int) -> void:
	if w.me() == null or i >= _what.size() or w.gadgets.why_not(w.me().peer, _what[i]) != "":
		return
	Sfx.ui("stamp" if Sfx.has("stamp") else "click")
	w.gadgets.rpc_id(1, "sv_buy", _what[i])


func _finish() -> void:
	_done.disabled = true
	w.gadgets.rpc_id(1, "sv_done")


func _unhandled_input(e: InputEvent) -> void:
	if visible and e is InputEventKey and e.pressed and not e.echo:
		var k: int = e.physical_keycode - KEY_1
		if k >= 0 and k < 5:
			_buy(k)
			get_viewport().set_input_as_handled()
