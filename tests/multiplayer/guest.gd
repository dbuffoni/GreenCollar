extends Node
## Tests only (debug builds, guest= on the command line): a computer that opens or joins an online game by itself and plays it with a bot.
## guest=create|join, server=HOST:PORT, ca=FILE, access=CODE, invite=FILE (written by whoever creates, awaited by whoever joins), crew=N (start with N people), called=NAME,
## drop=S[,S...] (the connection dies at these seconds), runs=N (shifts to play before leaving).
var o := {"guest": "create", "server": "localhost:7777", "ca": "", "access": "correct-horse", "invite": "", "crew": "1", "called": "Bot", "drop": "", "runs": "99"}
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


func _process(dt: float) -> void:
	t += dt / Engine.time_scale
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
			elif line.is_boss() and line.team.seats.size() >= int(o.crew):
				line.say(Wire.START)
