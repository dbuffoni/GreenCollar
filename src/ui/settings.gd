class_name Settings
extends Control
## The options of this computer: general, and the controls of each device (Bindings). Only what really works.
signal closed
signal detail                      # the 3D detail has changed
const DETAIL := [[800, "Low"], [1200, "Normal"], [2160, "High"]]

var tabs: Array[Button] = []
var _sheet: VBoxContainer
var volume: HSlider
var full: Button
var calm: Button
var gentle: Button
var _detail := {}


func _ready() -> void:
	var body := Ui.page(self, "Employee portal", "Settings", "They apply to this computer, whoever is on duty.")
	var h := Ui.row(body)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var left := Ui.col(h, 10)
	left.custom_minimum_size.x = 260
	for d: Array in [["General", _general], ["Keyboard and mouse", _controls.bind(Controls.KEYS)], ["Controller", _controls.bind(Controls.PAD)]]:
		var i := tabs.size()
		tabs.append(Ui.button(left, d[0], func() -> void: _turn(i, d[1])))
	Ui.gap(left)
	Ui.button(left, "Back", closed.emit)
	_sheet = Ui.panel(h)
	(_sheet.get_parent() as Control).size_flags_vertical = Control.SIZE_EXPAND_FILL
	_turn(0, _general)
	tabs[0].grab_focus()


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
	var a := _line(v, "Volume")
	volume.max_value = 100
	volume.step = 5
	volume.value = Save.option("volume", 100)
	volume.custom_minimum_size = Vector2(440, 40)
	volume.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	a.add_child(volume)
	var pc := Ui.label(a, "%d%%" % volume.value, 21, Ui.PAPER, true)
	volume.value_changed.connect(func(x: float) -> void:
		pc.text = "%d%%" % x
		Sfx.volume(int(x))
		Save.set_option("volume", int(x)))
	full = Ui.button(_line(v, "Full screen"), "", _full)
	full.custom_minimum_size.x = 140
	var d := _line(v, "3D detail")
	for x: Array in DETAIL:
		var b := Ui.button(d, x[1], func() -> void:
			Save.set_option("lines", x[0])
			detail.emit()
			_show())
		b.custom_minimum_size.x = 140
		_detail[x[0]] = b
	var c := _line(v, "Reduce flashes")
	calm = Ui.button(c, "", _calm)
	calm.custom_minimum_size.x = 140
	var why := Ui.words(c, "Weaker lights, no flickering, a steadier view", 18, Ui.MUTED)
	why.custom_minimum_size.x = 290
	why.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var g := _line(v, "Non-violent mode")
	gentle = Ui.button(g, "", _gentle)
	gentle.custom_minimum_size.x = 140
	var how := Ui.words(g, "No blood, and nobody comes apart. It changes only your screen", 18, Ui.MUTED)
	how.custom_minimum_size.x = 290
	how.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_show()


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
	gentle.text = "On" if Fx.gentle else "Off"
	gentle.theme_type_variation = "Primary" if Fx.gentle else ""
	calm.text = "On" if Fx.calm else "Off"
	calm.theme_type_variation = "Primary" if Fx.calm else ""
	full.text = "On" if Save.option("fullscreen", false) else "Off"
	full.theme_type_variation = "Primary" if Save.option("fullscreen", false) else ""
	for k: int in _detail:
		_detail[k].theme_type_variation = "Primary" if k == int(Save.option("lines", 1200)) else ""
