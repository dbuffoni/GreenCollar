class_name Settings
extends Control
## The options of this computer: general, the controls of each device (Bindings), the server for online games. Only what really works.
signal closed
signal file                        # to the personnel file, where the language is
signal detail                      # the 3D detail has changed
const DETAIL := [[800, "settings.low"], [1200, "settings.normal"], [2160, "settings.high"]]

var tabs: Array[Button] = []
var _sheet: VBoxContainer
var volume: HSlider
var full: Button
var calm: Button
var gentle: Button
var language: Button
var _detail := {}
var line: Line                     # for the connection test
var playing := false               # there is a team already: no tests meanwhile


func _ready() -> void:
	var body := Ui.page(self, L10n.text("office.portal"), L10n.text("common.settings"), L10n.text("settings.sub"))
	var h := Ui.row(body)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var left := Ui.col(h, 10)
	left.custom_minimum_size.x = 260
	for d: Array in [["general", _general], ["keys", _controls.bind(Controls.KEYS)], ["pad", _controls.bind(Controls.PAD)], ["network", _network]]:
		var i := tabs.size()
		tabs.append(Ui.button(left, L10n.text("settings." + d[0]), func() -> void: _turn(i, d[1])))
	Ui.gap(left)
	Ui.button(left, L10n.text("common.back"), closed.emit)
	_sheet = Ui.panel(h)
	(_sheet.get_parent() as Control).size_flags_vertical = Control.SIZE_EXPAND_FILL
	_turn(0, _general)
	tabs[0].grab_focus()


## Straight to the page of the line.
func network() -> void:
	_turn(3, _network)
	tabs[3].grab_focus()


func _turn(i: int, f: Callable) -> void:
	for k in tabs.size():
		tabs[k].theme_type_variation = "Primary" if k == i else ""
	Ui.empty(_sheet)
	f.call()


func _controls(dev: String) -> void:
	var b := Bindings.new()
	b.dev = dev
	_sheet.add_child(b)


func _general() -> void:
	var v := Ui.col(_sheet, 22)
	_detail.clear()
	volume = HSlider.new()
	var a := _line(v, L10n.text("settings.volume"))
	volume.max_value = 100
	volume.step = 5
	volume.value = Save.option("volume", 100)
	volume.custom_minimum_size = Vector2(440, 40)
	volume.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	a.add_child(volume)
	var pc := Ui.label(a, L10n.percent(volume.value / 100.0), 21, Ui.PAPER, true)
	volume.value_changed.connect(func(x: float) -> void:
		pc.text = L10n.percent(x / 100.0)
		Sfx.volume(int(x))
		Save.set_option("volume", int(x)))
	full = Ui.button(_line(v, L10n.text("settings.full")), "", _full)
	full.custom_minimum_size.x = 140
	var d := _line(v, L10n.text("settings.detail"))
	for x: Array in DETAIL:
		var b := Ui.button(d, L10n.text(x[1]), func() -> void:
			Save.set_option("lines", x[0])
			detail.emit()
			_show())
		b.custom_minimum_size.x = 140
		_detail[x[0]] = b
	var c := _line(v, L10n.text("settings.calm"))
	calm = Ui.button(c, "", _calm)
	calm.custom_minimum_size.x = 140
	var why := Ui.words(c, L10n.text("settings.calm_what"), 18, Ui.MUTED)
	why.custom_minimum_size.x = 290
	why.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var g := _line(v, L10n.text("settings.gentle"))
	gentle = Ui.button(g, "", _gentle)
	gentle.custom_minimum_size.x = 140
	var how := Ui.words(g, L10n.text("settings.gentle_what"), 18, Ui.MUTED)
	how.custom_minimum_size.x = 290
	how.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var t := _line(v, L10n.text("register.language"))
	language = Ui.button(t, L10n.text("settings.language_go"), file.emit)
	language.custom_minimum_size.x = 140
	language.disabled = playing
	var where := Ui.words(t, L10n.text("settings.language_what"), 18, Ui.MUTED)
	where.custom_minimum_size.x = 290
	where.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_show()


## Codes are never kept here: they are asked for each time.
func _network() -> void:
	var v := Ui.col(_sheet, 22)
	Ui.words(v, L10n.text("settings.net_what"), 20, Ui.MUTED)
	var where := _entry(_line(v, L10n.text("online.server")), "server", "", L10n.text("settings.card"), 440)
	where.max_length = Card.LONGEST
	var door := _entry(_line(v, L10n.text("settings.port")), "server_port", str(Wire.PORT), str(Wire.PORT), 140)
	var id := Ui.words(_line(v, L10n.text("settings.identity")), "", 21, Ui.MUTED)
	id.custom_minimum_size.x = 560
	id.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var who := func(damaged: bool) -> void:
		var key := str(Save.option("server_key", ""))
		var ok := not damaged and Card.certificate(key) != null
		id.text = L10n.text("settings.damaged") if damaged else L10n.text("settings.known", {"print": Card.print_of(key)}) if ok else L10n.text("settings.unknown")
		id.add_theme_color_override("font_color", Ui.PAPER if ok else Ui.AMBER)
	who.call(false)
	where.text_changed.connect(func(x: String) -> void:
		if not "#" in x:
			who.call(false)
			return
		var c := Card.read(x)
		if not c.is_empty():
			Card.keep(c)
			where.text = c[0]
			door.text = str(c[1])
		else:                                              # a card is not an address
			Save.set_option("server", "")
		who.call(c.is_empty()))
	_switch(_line(v, L10n.text("settings.again")), "reconnect", true, L10n.text("settings.again_what"))
	_switch(_line(v, L10n.text("settings.latency")), "latency", false, L10n.text("settings.latency_what"))
	_switch(_line(v, L10n.text("settings.figures")), "figures", false, L10n.text("settings.figures_what"))
	var t := _line(v, "")
	var test := Ui.button(t, L10n.text("settings.test"), func() -> void: pass)
	test.custom_minimum_size.x = 260
	var said := Ui.words(t, "", 21, Ui.MUTED)
	said.custom_minimum_size.x = 420
	said.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	test.disabled = playing or line == null
	if playing:
		said.text = L10n.text("settings.in_team")
	test.pressed.connect(func() -> void:
		where.text_changed.emit(where.text)
		if not Online.known():
			said.text = L10n.text("settings.paste_first")
			return
		said.text = L10n.text("common.looking")
		Online.call_up(line, ["test"]))
	if line:
		var tell := func(ok: bool, text: String) -> void:
			said.text = text
			said.add_theme_color_override("font_color", Ui.GREEN if ok else Ui.AMBER)
		line.tested.connect(tell)
		said.tree_exiting.connect(func() -> void: line.tested.disconnect(tell))
	door.text_changed.connect(func(x: String) -> void:
		if not x.is_valid_int() or int(x) < 1 or int(x) > 65535:
			Save.set_option("server_port", Wire.PORT))


func _entry(to: Control, what: String, plain: String, hint: String, wide: float) -> LineEdit:
	var e := LineEdit.new()
	e.text = str(Save.option(what, plain))
	e.placeholder_text = hint
	e.max_length = 253
	e.custom_minimum_size = Vector2(wide, 50)
	to.add_child(e)
	e.text_changed.connect(func(x: String) -> void: Save.set_option(what, x.strip_edges()))
	return e


func _switch(to: Control, what: String, plain: bool, why: String) -> void:
	var b := Ui.button(to, "", func() -> void: pass)
	b.custom_minimum_size.x = 140
	var show := func() -> void:
		var on: bool = Save.option(what, plain)
		b.text = L10n.text("common.on" if on else "common.off")
		b.theme_type_variation = "Primary" if on else ""
	b.pressed.connect(func() -> void:
		Save.set_option(what, not Save.option(what, plain))
		show.call())
	show.call()
	var w := Ui.words(to, why, 18, Ui.MUTED)
	w.custom_minimum_size.x = 420
	w.size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _line(to: Control, what: String) -> HBoxContainer:
	var h := Ui.row(to, 12)
	Ui.label(h, what, 23).custom_minimum_size.x = 300
	return h


func _full() -> void:
	Save.set_option("fullscreen", not Save.option("fullscreen", false))
	get_window().mode = Window.MODE_FULLSCREEN if Save.option("fullscreen", false) else Window.MODE_WINDOWED
	_show()


func _calm() -> void:
	Fx.calm = not Fx.calm
	Save.set_option("calm", Fx.calm)
	_show()


func _gentle() -> void:
	Fx.gentle = not Fx.gentle
	Save.set_option("gentle", Fx.gentle)
	_show()


func _show() -> void:
	gentle.text = L10n.text("common.on" if Fx.gentle else "common.off")
	gentle.theme_type_variation = "Primary" if Fx.gentle else ""
	calm.text = L10n.text("common.on" if Fx.calm else "common.off")
	calm.theme_type_variation = "Primary" if Fx.calm else ""
	full.text = L10n.text("common.on" if Save.option("fullscreen", false) else "common.off")
	full.theme_type_variation = "Primary" if Save.option("fullscreen", false) else ""
	for k: int in _detail:
		_detail[k].theme_type_variation = "Primary" if k == int(Save.option("lines", 1200)) else ""
