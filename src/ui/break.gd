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
	Ui.label(v, "Coffee break", 42, Ui.PAPER, true)
	_info = Ui.words(v, "", 20, Ui.MUTED)
	first = Ui.button(v, "Resume", resume.emit, "Primary")
	Ui.button(v, "Company handbook", handbook.emit)
	Ui.button(v, "Settings", settings.emit)
	_over = Ui.button(v, "Restart this module", again.emit)
	_skip = Ui.button(v, "", _pass)
	_go = Ui.button(v, "", _leave)


## alone: the game is really stopped. address: where colleagues can join, "" if this is not the host.
func show_for(alone: bool, address: String, drill := false) -> void:
	_sure = false
	_drill = drill
	_over.visible = drill
	_skip.visible = drill and Save.due("training")
	_skip.text = "Skip the training"
	_skip.theme_type_variation = ""
	_go.text = "Leave the training" if drill else "Leave the shift"
	_go.theme_type_variation = ""
	_plain = "The game is paused." if alone else "Online, the game goes on: find somewhere safe."
	_full = _plain + ("\nColleagues can join at: " + address if address != "" and not alone else "")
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
	_go.text = "Sure? The points of this floor are lost"
	_go.theme_type_variation = "Danger"


func _pass() -> void:
	if _skip.theme_type_variation == "Danger":
		skip.emit()
		return
	_skip.text = "Sure? It will not be offered again"
	_skip.theme_type_variation = "Danger"
