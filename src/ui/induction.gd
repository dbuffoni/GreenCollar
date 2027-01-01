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
	var body := Ui.page(self, L10n.text("office.hr"), L10n.text("induction.done" if done else "induction.title"), L10n.text("induction.done_sub" if done else "induction.sub"), 0.48)
	var v := Ui.col(body, 12)
	v.custom_minimum_size.x = 620
	v.size_flags_horizontal = SIZE_SHRINK_BEGIN
	if done:
		first = Ui.button(v, L10n.text("induction.continue"), closed.emit, "Primary")
		Ui.button(v, L10n.text("induction.replay"), begin.emit.bind(0))
	else:
		for i in Training.MODULES:
			Ui.label(v, "%d   %s" % [i + 1, Training.called(i)], 21, Ui.MUTED if i < at else Ui.PAPER)
		Ui.words(v, L10n.text("induction.note"), 19, Ui.MUTED)
		first = Ui.button(v, L10n.text("induction.start") if at == 0 else L10n.text("induction.from", {"n": at + 1}), begin.emit.bind(at), "Primary")
		if at > 0:
			Ui.button(v, L10n.text("induction.restart"), begin.emit.bind(0))
		Ui.button(v, L10n.text("induction.later"), closed.emit)
		if Save.due("training"):
			_skip = Ui.button(v, L10n.text("induction.skip"), _refuse)
	first.grab_focus()


func _refuse() -> void:
	if _sure:
		skip.emit()
		return
	_sure = true
	_skip.text = L10n.text("induction.skip_sure")
	_skip.theme_type_variation = "Danger"
