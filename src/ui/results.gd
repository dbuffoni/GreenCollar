class_name Results
extends Control
## Floor cleared: the payslip and the field promotions. One card out of three, taken with the mouse, the number keys or the gamepad.
const CALM := 0.5                  # seconds before it listens: somebody was still shooting a moment ago
var w: World
var cards := HBoxContainer.new()
var _title: Label
var _sub: Label
var _slip: VBoxContainer
var _news: VBoxContainer
var _wait: Label
var _shown: Array = []
var _paid := ""
var _t := 0.0


func _ready() -> void:
	var body := Ui.page(self, L10n.text("office.review"), " ", " ", 0.0, "")
	_title = body.get_meta("title")
	_sub = body.get_meta("sub")
	_slip = Ui.panel(body)
	cards.add_theme_constant_override("separation", 20)
	cards.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(cards)
	_news = Ui.col(body, 4)
	_wait = Ui.label(body, "", 21, Ui.MUTED)
	visible = false


func _process(dt: float) -> void:
	var m := w.me()
	var on := w.phase == World.P.CLEAR and not w.gadgets.shown and m != null
	if on != visible:
		visible = on
		_t = 0.0
		_shown = []
		_paid = ""
	if not on:
		return
	_t += dt
	_title.text = L10n.text("results.title", {"n": w.level})
	var pay := str([w.kills, w.combo_best, w.points, w.share, w.promoted, w.goal_done()])
	if pay != _paid:
		_paid = pay
		_payslip()
	_table(m)
	var choosing := not m.offer.is_empty() or m.swap
	if w.players.size() > 1:
		_wait.text = L10n.text("results.pick", {"seconds": ceili(maxf(0.0, Balance.PICK_SECS - _t))}) if choosing else L10n.text("shop.wait")
	else:
		_wait.text = L10n.text("results.calm") if choosing else ""
	if _t > CALM and choosing and get_viewport().gui_get_focus_owner() == null:
		cards.get_child(0).grab_focus()


func _payslip() -> void:
	Ui.empty(_slip)
	var h := Ui.row(_slip, 20)
	Ui.figure(h, L10n.compact(w.kills), L10n.text("profile.zombies"))
	Ui.figure(h, str(w.combo_best), L10n.text("profile.streak"))
	Ui.figure(h, L10n.text("results.goal_done" if w.goal_done() else "common.not_done"), L10n.text("hud.objective"), Ui.GREEN if w.goal_done() else Ui.MUTED)
	Ui.figure(h, L10n.compact(w.points), L10n.text("results.points"))
	Ui.figure(h, L10n.compact(w.share), L10n.text("results.share"), Ui.GREEN)
	Ui.empty(_news)
	if w.promoted > 0:
		for l: String in Hud.promotion(w.promoted):
			Ui.words(_news, l, 20, Ui.AMBER)


func _table(m: Player) -> void:
	var now: Array = [m.offer, m.revealed, m.swap, m.active if m.swap else -1]
	if now == _shown:
		return
	_shown = now.duplicate(true)
	Ui.empty(cards)
	if not m.offer.is_empty():
		_sub.text = L10n.text("results.choose")
		Sfx.ui("card")
		for i in m.offer.size():
			_card(m.offer[i], str(i + 1), "", pick.bind(i))
	elif m.swap:
		_sub.text = L10n.text("results.swap")
		_card(m.revealed, "1", L10n.text("results.take_new"), pick.bind(0))
		_card(m.active, "2", L10n.text("results.keep_old"), pick.bind(1))
	elif m.revealed >= 0:
		_sub.text = L10n.text("results.yours")
		_card(m.revealed, "", "", func() -> void: pass)
	else:
		_sub.text = L10n.text("results.up")
	for b: Button in cards.get_children():
		b.disabled = m.offer.is_empty() and not m.swap


## id < 0: face down, only the category is known.
func _card(id: int, key: String, what: String, f: Callable) -> void:
	var down := id < 0
	var d: Dictionary = {} if down else Perks.LIST[id]
	var cat: int = -1 - id if down else d.cat
	var c: Dictionary = Perks.CATS[cat]
	var ink := Ui.PAPER if down else Ui.INK
	var soft := Ui.MUTED if down else Color("4b6472")
	var b := Button.new()
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for st: String in ["normal", "hover", "pressed", "disabled"]:
		var sb := Ui.box(Ui.PANEL if down else Ui.PAPER, c.color, 2, 0)
		if st == "hover":
			sb.bg_color = Ui.RAISED if down else Color.WHITE
		b.add_theme_stylebox_override(st, sb)
	cards.add_child(b)
	var v := Ui.col(b, 0)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var band := PanelContainer.new()
	var bs := Ui.box(c.color, Color.TRANSPARENT, 0, 10)
	bs.content_margin_left = 18
	bs.content_margin_right = 18
	bs.corner_radius_bottom_left = 0
	bs.corner_radius_bottom_right = 0
	band.add_theme_stylebox_override("panel", bs)
	v.add_child(band)
	var h := Ui.row(band, 12)
	h.add_child(Sign.new(cat, 26, Ui.INK))
	Ui.label(h, L10n.of("cat", str(cat)), 22, Ui.INK, true).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if key != "" and not Ui.pad:
		Ui.chip(h, key, 18)
	var pad := MarginContainer.new()
	pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for side: String in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 18)
	v.add_child(pad)
	var t := Ui.col(pad, 8)
	if down:
		Ui.gap(t)
		t.add_child(Sign.new(cat, 84, Color(c.color, 0.9)))
		Ui.gap(t)
		Ui.label(t, L10n.text("results.hidden"), 32, ink, true)
		Ui.words(t, L10n.text("results.hidden_what", {"what": L10n.of("cat", str(cat), "desc")}), 20, soft)
	else:
		if what != "":
			Ui.label(t, what, 19, Color("1f7a4d"), true)
		Ui.words(t, L10n.of("card", d.id), 32, ink, true)
		Ui.words(t, L10n.text("results.ability", {"rarity": L10n.text("rarity.%d" % d.rar)}) if d.get("active", false) else L10n.text("rarity.%d" % d.rar), 18, soft, true)
		Ui.words(t, L10n.of("card", d.id, "desc") + ".", 24, ink)
		Ui.gap(t)
		t.add_child(Sign.new(cat, 84, Color(c.color.darkened(0.15), 0.55)))
		Ui.gap(t)
		Ui.words(t, Ui.quote(L10n.of("card", d.id, "note")), 18, soft)
	Ui.ghost(v)
	b.pressed.connect(func() -> void:
		if _t > CALM:
			f.call())


func pick(i: int) -> void:
	var m := w.me()
	if w.phase != World.P.CLEAR or m == null:
		return
	if m.swap and i < 2:
		w.rpc_id(1, "sv_swap", i == 0)
	elif not m.swap and i < m.offer.size():
		w.rpc_id(1, "sv_pick", i)
	else:
		return
	Sfx.ui("click")


func _unhandled_input(e: InputEvent) -> void:
	if visible and _t > CALM and e is InputEventKey and e.pressed and not e.echo:
		var k: int = e.physical_keycode - KEY_1
		if k >= 0 and k < 3:
			pick(k)
