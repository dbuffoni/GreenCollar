class_name Online
extends Control
## The way into an online game: a new lobby with the access code of the server, or somebody's invitation. The address of the server is in Settings > Network.
## Codes stay in this page: never saved, never shown in clear unless asked.
signal closed
signal network                     # to the settings of the line

var line: Line
var making := true                 # a new lobby; otherwise an invitation
var wear := [0, 1]                 # character, weapon
var moving := false
var field: LineEdit
var called: LineEdit
var go_button: Button
var note: Label
var seen: Label                    # whether the server answers


func _ready() -> void:
	var body := Ui.page(self, L10n.text("office.night"), L10n.text("team.create" if making else "team.join_online"), L10n.text("online.make_sub" if making else "online.join_sub"))
	var h := Ui.row(body)
	var a := Ui.panel(h, L10n.text("online.access" if making else "lobby.invitation"))
	Ui.words(a, L10n.text("online.access_what" if making else "online.code_what"), 20, Ui.MUTED)
	field = _field(a, "" if making else "GC-XXXX-XXXX")
	if making:
		field.secret = true
		var show := CheckButton.new()
		show.text = L10n.text("online.show")
		show.toggled.connect(func(on: bool) -> void: field.secret = not on)
		a.add_child(show)
	Ui.gap(a)
	Ui.label(a, L10n.text("register.name"), 17, Ui.BLUE, true)
	called = _field(a, L10n.text("common.nobody"))
	called.text = Save.name_of()
	called.max_length = Save.LONGEST
	var b := Ui.panel(h, L10n.text("online.server"))
	Ui.label(b, server() if server() != "" else L10n.text("common.none_yet"), 26, Ui.PAPER, true).text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	seen = Ui.words(b, "", 20, Ui.MUTED)
	Ui.gap(b)
	Ui.words(b, L10n.text("online.hidden"), 20, Ui.MUTED)
	var set_up := Ui.button(b, L10n.text("online.network"), network.emit)
	for x: Control in [a, b]:
		x.get_parent().custom_minimum_size.y = 350
	note = Ui.words(body, "", 22, Ui.AMBER)
	Ui.gap(body)
	var foot := Ui.row(body)
	var back := Ui.button(foot, L10n.text("common.back"), closed.emit)
	back.custom_minimum_size.x = 260
	go_button = Ui.button(foot, "", _go, "Primary")
	go_button.custom_minimum_size.x = 340
	_busy(false)
	line.tested.connect(_answer)
	if not known():
		seen.text = L10n.text("online.card_first")
		go_button.disabled = true
		set_up.grab_focus()
	else:
		field.grab_focus()
		_probe()


static func server() -> String:
	return str(Save.option("server", "")).strip_edges()


static func door() -> int:
	return clampi(int(Save.option("server_port", Wire.PORT)), 1, 65535)


## Address and certificate are both there.
static func known() -> bool:
	return server() != "" and Card.certificate(str(Save.option("server_key", ""))) != null


static func call_up(l: Line, what: Array) -> void:
	l.trust = Card.certificate(str(Save.option("server_key", "")))
	l.go(server(), door(), what)


func _field(to: Control, hint: String) -> LineEdit:
	var e := LineEdit.new()
	e.placeholder_text = hint
	e.max_length = Wire.TEXT
	e.custom_minimum_size.y = 50
	to.add_child(e)
	e.text_submitted.connect(func(_t: String) -> void: _go())
	return e


func _probe() -> void:
	seen.text = L10n.text("common.looking")
	seen.add_theme_color_override("font_color", Ui.MUTED)
	call_up(line, ["test"])


func _answer(ok: bool, text: String) -> void:
	seen.text = text
	seen.add_theme_color_override("font_color", Ui.GREEN if ok else Ui.AMBER)


func _busy(on: bool) -> void:
	go_button.text = L10n.text("common.cancel" if on else "online.open" if making else "team.join")
	field.editable = not on
	called.editable = not on


func _go() -> void:
	if line.busy() and not (line.want and line.want[0] is String):
		line.hang_up()
		_busy(false)
		note.text = ""
		return
	if not known():
		return
	var what := field.text.strip_edges()
	if what == "":
		note.text = L10n.text("online.no_access" if making else "online.no_code")
	elif not making and Wire.tidy(what) == "":
		note.text = L10n.text("online.bad_code")
	else:
		note.text = L10n.text("common.connecting")
		if line.busy():                                    # the question to the server gives way to this
			seen.text = ""
		line.again = Save.option("reconnect", true)
		call_up(line, [Wire.CREATE if making else Wire.JOIN, what, Save.clean(called.text), wear[0], wear[1], Save.points(), PackedByteArray(Save.benefits())])
		_busy(true)


func failed(why: String) -> void:
	note.text = why
	_busy(false)
	field.grab_focus()


## Over the game while the connection is being looked for again.
static func holding(l: Line, leave: Callable) -> Control:
	var root := Control.new()
	root.theme = Ui.theme()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(Ui.DEEP, 0.72)
	root.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var c := CenterContainer.new()
	root.add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var v := Ui.panel(c)
	v.custom_minimum_size.x = 560
	Ui.label(v, L10n.text("common.reconnecting"), 42, Ui.PAPER, true)
	var t := Ui.words(v, "", 20, Ui.MUTED)
	Ui.button(v, L10n.text("online.give_up"), leave).grab_focus.call_deferred()
	var say := func() -> void: t.text = L10n.text("online.holding", {"seconds": maxi(0, ceili(Line.PATIENCE - l._gone_for))})
	say.call()
	var clock := Timer.new()
	clock.timeout.connect(say)
	root.add_child(clock)
	clock.autostart = true
	clock.wait_time = 0.5
	return root


## The numbers of the line. Never an address, never a code.
static func figures(l: Line, w: World) -> Array:
	return ["online, %d ms, jitter %.0f ms" % [roundi(l.rtt), l.jitter], "loss %.1f%%" % l.loss(), "in %.1f KB/s  out %.1f KB/s" % [l.got / 1024.0, l.gave / 1024.0],
		"%d loose packets/s" % l.snaps, "server step %.1f ms" % l.tick_ms, "put back %d times" % w.fixes]
