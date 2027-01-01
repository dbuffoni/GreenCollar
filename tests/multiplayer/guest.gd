extends Node
## Tests only (debug builds, guest= on the command line): a computer that opens or joins an online game by itself and plays it with a bot.
## guest=create|join, server=HOST:PORT, ca=FILE (the certificate) or card=FILE instead of both, access=CODE, invite=FILE (written by whoever creates, awaited by whoever joins), crew=N (start with N people), called=NAME,
## look=team|create|join|wrong|network|paste|lobby|hold: no bot, only that page, for the pictures. drop=S[,S...] (the connection dies at these seconds), runs=N (shifts to play before leaving).
var o := {"guest": "create", "server": "localhost:7777", "ca": "", "card": "", "access": "correct-horse", "invite": "", "crew": "1", "called": "Bot", "drop": "", "runs": "99", "look": ""}
var line: Line
var drops: Array = []
var t := 0.0
var sat := false
var runs := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if o.has(a.get_slice("=", 0)):
			o[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	drops = Array(o.drop.split(",", false)).map(func(x: String) -> float: return float(x))
	line = get_parent().line
	if o.ca != "":
		line.trust = X509Certificate.new()
		line.trust.load(o.ca)
	if o.card != "":
		var c := Card.read(FileAccess.get_file_as_string(o.card))
		o.server = "%s:%d" % [c[0], c[1]]
		line.trust = Card.certificate(c[2])
	line.seated.connect(func() -> void: _say("SEATED"))
	line.begin.connect(func(_t: Tube) -> void: _say("BEGIN"))
	line.over.connect(func() -> void:
		runs += 1
		_say("OVER"))
	line.lost.connect(func() -> void: _say("LOST"))
	line.ended.connect(func(why: String) -> void: _say("ENDED " + why))
	line.invited.connect(func(c: String) -> void:
		if o.invite != "":
			FileAccess.open(o.invite, FileAccess.WRITE).store_string(c))


func _say(what: String) -> void:
	print("LINE %s %.1f %s" % [o.called, t, what])


func _look() -> void:
	sat = true
	var m: Node = get_parent()
	Save.set_option("server", o.server.get_slice(":", 0))
	Save.set_option("server_port", int(o.server.get_slice(":", 1)))
	if line.trust:
		Save.set_option("server_key", "".join(line.trust.save_to_string().split("\n", false).slice(1, -1)))
	match o.look:
		"team": m._go("team")
		"network":
			m._go("settings")
			m.page.network()
		"paste":                                                   # the whole card in the first field, then the test button
			Save.set_option("server", "")
			Save.set_option("server_port", Wire.PORT)
			Save.set_option("server_key", "")
			m._go("settings")
			m.page.network()
			var e: LineEdit = m.page.find_children("*", "LineEdit", true, false)[0]
			e.text = FileAccess.get_file_as_string(o.card)
			e.text_changed.emit(e.text)
			for b: Button in m.page.find_children("*", "Button", true, false):
				if b.text == L10n.text("settings.test"):
					b.pressed.emit()
		"create", "join", "wrong":
			m._go("team")
			m.page.online.emit(o.look == "create")
			m.page.called.text = o.called
			if o.look == "wrong":                               # through the page, like a person: an invitation nobody has sent
				m.page.field.text = "gc 2222 3333"
				m.page.go_button.pressed.emit()


func _process(dt: float) -> void:
	t += dt / Engine.time_scale
	if not sat and t > 0.5 and o.look in ["team", "network", "paste", "create", "join", "wrong"]:
		_look()
	if o.look in ["team", "network", "paste", "create", "join", "wrong"]:
		return
	if o.look == "hold" and line.team.playing and t > 9.0 and not get_parent().hold:
		line._gone_for = 31.0
		get_parent()._lost()
	if not sat:
		var code: String = o.access
		if o.guest == "join":
			code = FileAccess.get_file_as_string(o.invite) if FileAccess.file_exists(o.invite) else ""
		if code == "":
			return
		sat = true
		var m: Node = get_parent()
		line.go(o.server.get_slice(":", 0), int(o.server.get_slice(":", 1)), [Wire.CREATE if o.guest == "create" else Wire.JOIN, code, o.called, m.my_hero(), m.my_weapon(), 0, PackedByteArray([0, 0, 0, 0])])
	elif line.state == Line.L.IN:
		if not drops.is_empty() and t > drops[0]:
			drops.pop_front()
			_say("DROPPED")
			line._host.destroy()                            # as if the cable had been pulled: nobody is told
			line._host = null
			line._peer = null
			line._fail("test")
		elif not line.team.playing and Engine.get_process_frames() % 20 == 0:
			if runs >= int(o.runs):
				line.hang_up()
				_say("LEFT")
			elif not line.mate(line.me).get("ready", true):
				line.say(Wire.READY, [1])
			elif line.is_boss() and o.look != "lobby" and line.team.seats.size() >= int(o.crew):
				line.say(Wire.START)
