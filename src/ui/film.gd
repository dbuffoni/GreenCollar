class_name Film
extends Control
## The orientation film, shown once to whoever has just been hired. The files are not in the repository: without any, the same story is told on paper.
## The English film has its captions painted in a strip at the bottom: for other languages a strip of the same colour goes over it, with the same words translated.
signal closed
## locale -> film. Whoever adds a film of their own language puts it here: it has its captions already. English is for everybody else.
const MEDIA := {"en": "res://assets/film/intro.ogv", "it": "res://assets/film/intro.it.ogv", "fr": "res://assets/film/intro.fr.ogv"}
## Seconds of the English film in which each caption is there: film.cue1...
const CUES := [[5.05, 10.85], [11.1, 17.05], [17.1, 22.05], [22.1, 27.05], [27.1, 35.05], [35.1, 41.05], [41.1, 48.05], [48.1, 55.05], [55.1, 62.95], [63.05, 68.5], [68.5, 73.9], [74.0, 78.67], [78.67, 84.1], [84.1, 86.65]]
const STRIP := 0.845               # where the painted strip begins, as a part of the height
const INKY := Color8(8, 21, 38)

static var media := MEDIA          # tests: other files, or none
var video: VideoStreamPlayer
var skip: Button
var words: Label                   # the translated caption; null if the film speaks by itself
var toggle: Button
var _strip: Control
var _over := false
var _still := 0.0


## The film for this language, or the English one; "" if there is none.
static func path() -> String:
	for l: String in [L10n.current(), "en"]:
		if ResourceLoader.exists(media.get(l, "")):
			return media[l]
	return ""


static func there() -> bool:
	return path() != ""


func _ready() -> void:
	if not there():
		_paper()
		return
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
	video = VideoStreamPlayer.new()
	video.expand = true
	video.stream = load(path())
	video.finished.connect(end)
	fit.add_child(video)
	if L10n.current() != "en" and path() == media.get("en", ""):
		_captions(fit)
	skip = Ui.button(self, "%s   %s" % [L10n.text("film.skip"), Controls.label("joy:1") if Controls.pad_shown() else L10n.text("key.esc")], end, "", 44)
	skip.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 28)
	skip.modulate.a = 0.75
	skip.grab_focus()
	video.play()


func _captions(fit: Control) -> void:
	var over := Control.new()                            # as large as the picture
	over.mouse_filter = MOUSE_FILTER_IGNORE
	fit.add_child(over)
	_strip = ColorRect.new()
	_strip.color = INKY
	_strip.mouse_filter = MOUSE_FILTER_IGNORE
	over.add_child(_strip)
	_strip.set_anchors_preset(Control.PRESET_FULL_RECT)
	_strip.anchor_top = STRIP
	words = Ui.words(_strip, "", 27)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	words.set_anchors_preset(Control.PRESET_FULL_RECT)
	words.anchor_left = 0.08
	words.anchor_right = 0.92
	over.resized.connect(func() -> void: words.add_theme_font_size_override("font_size", int(clampf(over.size.y * 0.033, 20.0, 40.0))))
	toggle = Ui.button(self, "", func() -> void:
		Save.set_option("captions", not Save.option("captions", true))
		_subtitle(), "", 44)
	toggle.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE, 28)
	toggle.modulate.a = 0.75
	_subtitle()


## Follows the film, not the clock: a film that stutters keeps its words.
func _subtitle() -> void:
	var on: bool = Save.option("captions", true)
	toggle.text = L10n.text("film.captions_on" if on else "film.captions_off")
	var t := video.stream_position
	var i := CUES.find_custom(func(c: Array) -> bool: return t >= c[0] and t < c[1])
	_strip.visible = on and i >= 0
	words.text = L10n.text("film.cue%d" % (i + 1)) if i >= 0 else ""


## No film: the page that says the same.
func _paper() -> void:
	var v := Ui.col(Ui.page(self, L10n.text("office.hr"), L10n.text("film.title"), L10n.text("film.sub"), 0.48, ""), 16)
	v.custom_minimum_size.x = 820
	v.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	Ui.words(Ui.panel(v, L10n.text("handbook.story_title"), true), L10n.text("handbook.story"), 21, Ui.INK)
	skip = Ui.button(v, L10n.text("film.continue"), end, "Primary")
	skip.grab_focus()


func _process(dt: float) -> void:
	if video == null:
		return
	if words:
		_subtitle()
	_still = 0.0 if video.is_playing() else _still + dt        # a file that does not play never keeps anybody waiting
	if _still > 1.0:
		end()


## Finished or skipped, only once.
func end() -> void:
	if _over:
		return
	_over = true
	if video:
		video.stop()
	closed.emit()
