class_name CoffeeBreak
extends Control
## The pause. Alone the game stops; online it goes on, and only the hands leave the keyboard.
signal resume
signal handbook
signal settings
signal leave
signal again                       # training: this module from the beginning
signal skip                        # training: never mind

var first: Button
var _go: Button
var _over: Button
var _skip: Button
var _drill := false
var _info: Label
var _sure := false
var _plain := ""
var _full := ""


func _ready() -> void:
	theme = Ui.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(Ui.DEEP, 0.78)
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var c := CenterContainer.new()
	add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var v := Ui.panel(c)
	v.custom_minimum_size.x = 560
	Ui.label(v, L10n.text("pause.title"), 42, Ui.PAPER, true)
	_info = Ui.words(v, "", 20, Ui.MUTED)
	first = Ui.button(v, L10n.text("pause.resume"), resume.emit, "Primary")
	Ui.button(v, L10n.text("common.handbook"), handbook.emit)
	Ui.button(v, L10n.text("common.settings"), settings.emit)
	_over = Ui.button(v, L10n.text("pause.again"), again.emit)
	_skip = Ui.button(v, "", _pass)
	_go = Ui.button(v, "", _leave)


## alone: the game is really stopped. address: where colleagues can join, "" if this is not the host.
func show_for(alone: bool, address: String, drill := false) -> void:
	_sure = false
	_drill = drill
	_over.visible = drill
	_skip.visible = drill and Save.due("training")
	_skip.text = L10n.text("induction.skip")
	_skip.theme_type_variation = ""
	_go.text = L10n.text("pause.leave_drill" if drill else "pause.leave")
	_go.theme_type_variation = ""
	_plain = L10n.text("pause.alone" if alone else "pause.online")
	_full = _plain + ("\n" + L10n.text("pause.address", {"address": address}) if address != "" and not alone else "")
	_info.text = _full
	first.grab_focus()


## While a picture is taken the address stays out of it.
func discreet(on: bool) -> void:
	_info.text = _plain if on else _full


## Asks twice: the points of this floor would go.
func _leave() -> void:
	if _sure or _drill:                                   # the training goes on from the same module
		leave.emit()
		return
	_sure = true
	_go.text = L10n.text("pause.leave_sure")
	_go.theme_type_variation = "Danger"


func _pass() -> void:
	if _skip.theme_type_variation == "Danger":
		skip.emit()
		return
	_skip.text = L10n.text("pause.skip_sure")
	_skip.theme_type_variation = "Danger"
