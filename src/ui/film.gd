class_name Film
extends Control
## The orientation film, shown once to whoever has just been hired. It is not in the repository: without the file nothing is shown.
signal closed
const PATH := "res://assets/film/intro.ogv"

static var path := PATH            # tests: another file, or none
var video := VideoStreamPlayer.new()
var skip: Button
var _over := false
var _still := 0.0


static func there() -> bool:
	return ResourceLoader.exists(path)


func _ready() -> void:
	theme = Ui.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fit := AspectRatioContainer.new()
	fit.ratio = 16.0 / 9.0
	add_child(fit)
	fit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	video.expand = true
	video.stream = load(path)
	video.finished.connect(end)
	fit.add_child(video)
	skip = Ui.button(self, "Skip   %s" % (Controls.label("joy:1") if Controls.pad_shown() else "Esc"), end, "", 44)
	skip.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 28)
	skip.modulate.a = 0.75
	skip.grab_focus()
	video.play()


func _process(dt: float) -> void:
	_still = 0.0 if video.is_playing() else _still + dt        # a file that does not play never keeps anybody waiting
	if _still > 1.0:
		end()


## Finished or skipped, only once.
func end() -> void:
	if _over:
		return
	_over = true
	video.stop()
	closed.emit()
