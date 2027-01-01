class_name Induction
extends Control
## Before and after the training: the invitation, and the certificate.
signal closed
signal begin(from: int)
signal skip

var done := false                  # the training is over: the certificate
var at := 0                        # module where somebody had stopped
var first: Button
var _skip: Button
var _sure := false


func _ready() -> void:
	var body := Ui.page(self, "Human resources", "Mandatory Employee Training" if not done else "Orientation complete", "\u201cSurvival is not mandatory. Training is.\u201d" if not done else "You are now qualified to be underqualified.", 0.48)
	var v := Ui.col(body, 12)
	v.custom_minimum_size.x = 620
	v.size_flags_horizontal = SIZE_SHRINK_BEGIN
	if done:
		first = Ui.button(v, "Continue to Employee Portal", closed.emit, "Primary")
		Ui.button(v, "Replay training", begin.emit.bind(0))
	else:
		for i in Training.MODULES.size():
			Ui.label(v, "%d   %s" % [i + 1, Training.MODULES[i].name], 21, Ui.MUTED if i < at else Ui.PAPER)
		Ui.words(v, "About eight minutes, alone, with the real controls. Nothing here counts: no points, no records.", 19, Ui.MUTED)
		first = Ui.button(v, "Start the training" if at == 0 else "Continue from module %d" % (at + 1), begin.emit.bind(at), "Primary")
		if at > 0:
			Ui.button(v, "Start from the beginning", begin.emit.bind(0))
		Ui.button(v, "Not now", closed.emit)
		if Save.due("training"):
			_skip = Ui.button(v, "Skip the training", _refuse)
	first.grab_focus()


func _refuse() -> void:
	if _sure:
		skip.emit()
		return
	_sure = true
	_skip.text = "Sure? It will not be offered again, but it stays in the portal"
	_skip.theme_type_variation = "Danger"
