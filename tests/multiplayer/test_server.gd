extends SceneTree
## The dedicated server and the line to it, in one process over a real encrypted port: who gets in, who does not, and that two teams never meet.
## Usage: -s res://tests/multiplayer/test_server.gd -- FOLDER (with the certificates of certs.sh) PART (see PARTS: each one has its own port, so they can run together)
const PARTS := ["words", "certificates", "door", "lobby", "two_teams", "shift", "limits", "closing"]
var port := 0
var fails := 0
var dir := ""
var hall: Hall
var ca := X509Certificate.new()

func ok(c: bool, m: String) -> void:
	print(("  ok   " if c else "  FAIL ") + m)
	if not c: fails += 1

func until(f: Callable, secs := 4.0) -> bool:
	var end := Time.get_ticks_msec() + secs * 1000.0
	while Time.get_ticks_msec() < end:
		if f.call(): return true
		await process_frame
	return f.call()

func wait(secs: float) -> void:
	await create_timer(secs).timeout


## A well-behaved computer.
class Friend:
	var line := Line.new()
	var why := ""
	var test := ""
	var said := ""
	var tube: Tube
	var begins := 0
	var overs := 0

	func _init(t: SceneTree, trust: X509Certificate) -> void:
		t.root.add_child(line)
		line.trust = trust
		line.ended.connect(func(w: String) -> void: why = w)
		line.tested.connect(func(_ok: bool, w: String) -> void: test = w)
		line.notice.connect(func(w: String) -> void: said = w)
		line.over.connect(func() -> void: overs += 1)
		line.begin.connect(func(x: Tube) -> void:
			tube = x
			begins += 1)

	func go(port: int, what: Array) -> void:
		why = ""
		line.go("localhost", port, what)

	func into() -> bool: return line.state == Line.L.IN


## Anybody else: an encrypted connection that says whatever it likes.
class Stranger:
	var host := ENetConnection.new()
	var peer: ENetPacketPeer
	var heard := []
	var up := false
	var down := false

	func _init(port: int, trust: X509Certificate, plain := false) -> void:
		host.create_host(1, 4)
		if not plain: host.dtls_client_setup(Card.NAME, TLSOptions.client(trust, Card.NAME))
		peer = host.connect_to_host("127.0.0.1", port, 4)

	func poll() -> void:
		for i in 50:
			var e := host.service()
			if e[0] == ENetConnection.EVENT_CONNECT: up = true
			elif e[0] == ENetConnection.EVENT_DISCONNECT: down = true
			elif e[0] == ENetConnection.EVENT_RECEIVE: heard.append(Wire.unpack(peer.get_packet()))
			else: break

	func send(b: PackedByteArray, channel := 0) -> void:
		if peer.get_state() == ENetPacketPeer.STATE_CONNECTED: peer.send(channel, b, ENetPacketPeer.FLAG_RELIABLE)

	func err() -> int:
		for m: Array in heard:
			if m and m[0] == Wire.ERROR: return m[1]
		return -1


func conf(port: int, cert := "good") -> Dictionary:
	var c: Dictionary = Hall.read("")[0]
	c.merge({"port": port, "bind_address": "127.0.0.1", "tls_certificate": "%s/%s.crt" % [dir, cert], "tls_private_key": "%s/%s.key" % [dir, cert], "host_access_code_file": dir + "/access",
		"state_directory": dir + "/state", "log_level": "error", "max_sessions": 2}, true)
	return c

func serve(c: Dictionary) -> Hall:
	var h := Hall.new()
	h.name = "Hall%d" % c.port
	root.add_child(h)
	assert(h.open(c))
	return h

func friend() -> Friend: return Friend.new(self, ca)

func create(code := "correct-horse", who := "Ann") -> Array: return [Wire.CREATE, code, who, 0, 1, 0, PackedByteArray([0, 0, 0, 0])]
func join(code: String, who := "Bob", hero := 1, arm := 1, points := 0, taken := PackedByteArray([0, 0, 0, 0])) -> Array: return [Wire.JOIN, code, who, hero, arm, points, taken]

func stranger(port: int, plain := false) -> Stranger:
	var s := Stranger.new(port, ca, plain)
	await until(func() -> bool:
		s.poll()
		return s.up, 2.5)
	return s

func listen(s: Stranger, secs := 0.5) -> void:
	await until(func() -> bool:
		s.poll()
		return s.down, secs)


func _initialize() -> void:
	dir = OS.get_cmdline_user_args()[0]
	ca.load(dir + "/ca.crt")
	Save.off = true
	var part := OS.get_cmdline_user_args()[1]
	port = 28100 + 10 * PARTS.find(part)
	if part == "words":
		words()
	else:
		if not part in ["certificates", "closing"]:
			hall = serve(conf(port))
		await call(part)
	print("SERVER %s " % part + ("OK" if fails == 0 else "FAILED: %d" % fails))
	quit(fails)


func words() -> void:
	var m := [Wire.CREATE, "code", "Zoë", 2, 3, 1200, PackedByteArray([1, 0, 0, 0])]
	var b := Wire.pack(m[0], m.slice(1))
	ok(Wire.unpack(b, true) == m, "a message arrives as it left")
	var bad := 0
	for i in b.size():
		bad += int(not Wire.unpack(b.slice(0, i), true).is_empty())
	ok(bad == 0 and Wire.unpack(b + PackedByteArray([0]), true).is_empty(), "cut short or too long, it is no message")
	ok(Wire.unpack(Wire.pack(Wire.SEATED, [1, PackedByteArray([1])]), true).is_empty(), "a client cannot speak as the server")
	ok(Wire.unpack(Wire.pack(Wire.RESUME, [Crypto.new().generate_random_bytes(65)]), true).is_empty(), "nor send more bytes than there are to send")
	ok(Wire.unpack(Wire.pack(Wire.HELLO, [1, "a\nb"]), true).is_empty(), "names do not break lines")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 20000:
		var r := PackedByteArray()
		for k in rng.randi_range(0, 40): r.append(rng.randi() % 256)
		if r: r[0] = r[0] % 22
		Wire.unpack(r, i % 2 == 0)
	ok(true, "20000 random packets, nothing breaks")
	ok(Wire.tidy(" gc-7kq4 m2xw") == "7KQ4M2XW" and Wire.tidy("7kq4m2xw") == "7KQ4M2XW" and Wire.tidy("GC-7KQ4-M2X0") == "" and Wire.tidy("7KQ4") == "", "invitations are read kindly, not loosely")
	ok(Wire.shown("7KQ4M2XW") == "GC-7KQ4-M2XW" and Wire.ALPHABET.length() == 32, "and written in one way")
	for d: Array in [['{"port": 80}', "port"], ['{"portt": 7777}', "unknown"], ['{"require_encryption": false}', "require_encryption"], ['{"max_sessions": "4"}', "max_sessions"], ['{"port": 7777', "JSON"],
			['{"allow_join_in_progress": true}', "public"], ['{"bind_address": "everywhere"}', "bind_address"]]:
		FileAccess.open(dir + "/bad.json", FileAccess.WRITE).store_string(d[0])
		var said: Array = Hall.read(dir + "/bad.json")[1]
		ok(said.size() == 1 and d[1] in said[0], "configuration refused: " + str(said))
	var c := conf(1)
	FileAccess.open(dir + "/open", FileAccess.WRITE).store_string("correct-horse")
	FileAccess.set_unix_permissions(dir + "/open", 420)
	c.host_access_code_file = dir + "/open"
	ok(Hall.secrets(c)[0] == null, "a secret everybody can read is refused")
	c = conf(1)
	c.tls_private_key = dir + "/none"
	ok(Hall.secrets(c)[0] == null, "no key, no server")


func certificates() -> void:
	for d: Array in [["good", ca, "answers"], ["wrong", ca, "Secure connection failed"], ["old", ca, "Secure connection failed"], ["good", null, "Secure connection failed"]]:
		var h := serve(conf(port, d[0]))
		var f := Friend.new(self, d[1])
		f.go(port, ["test"])
		await until(func() -> bool: return f.test != "", 9.0)
		ok(d[2] in f.test, "certificate %s, %s: %s" % [d[0], "with its card" if d[1] else "without a card", f.test])
		ok(f.line.state == Line.L.OFF, "and the line is closed")
		h.free()
		await process_frame
	var card := FileAccess.get_file_as_string(dir + "/card")
	var c := Card.read(card + "\n")
	ok(c.size() == 3 and c[0] == "localhost" and c[1] == 7777, "a card is read")
	ok(Card.certificate(c[2]).save_to_string().strip_edges() == ca.save_to_string().strip_edges(), "and it is the certificate of the server")
	var bad := ["", "localhost", "localhost:7777", "localhost#" + c[2], ":7777#" + c[2], "localhost:0#" + c[2], "localhost:70000#" + c[2], card.left(-60), card + "#", "localhost:7777#" + "A".repeat(400), "localhost:7777#<" + c[2]]
	ok(bad.all(func(x: String) -> bool: return Card.read(x).is_empty()), "damaged ones are not")
	Save.use("user://test_card.cfg")
	Save.off = true
	DirAccess.copy_absolute(dir + "/card", dir + "/" + Card.FILE)
	Card.look([dir])
	ok(Online.known() and Online.server() == "localhost" and Online.door() == 7777, "a card beside the game is enough")
	Save.set_option("server", "10.0.0.5")
	Card.look([dir])
	ok(Online.server() == "10.0.0.5", "and does not undo what one writes later")
	var mute := PacketPeerUDP.new()                        # somebody listens and never answers
	mute.bind(port + 1, "127.0.0.1")
	var g := friend()
	g.go(port + 1, ["test"])
	var h := friend()
	h.go(port + 2, ["test"])                                   # nobody is there
	var bare := ENetConnection.new()                        # a server without encryption
	bare.create_host_bound("127.0.0.1", port + 3, 4, 4)
	var k := friend()
	k.go(port + 3, ["test"])
	var n := friend()
	n.line.go("no-such-host.invalid", port + 4, ["test"])
	var met := [0]
	await until(func() -> bool:
		if bare.service()[0] == ENetConnection.EVENT_CONNECT: met[0] += 1
		return g.test != "" and h.test != "" and k.test != "" and n.test != "", 9.0)
	ok(g.test == L10n.text("net.timeout"), "a silent server: " + g.test)
	ok(h.test == L10n.text("net.unavailable"), "nobody there: " + h.test)
	ok(met[0] == 0 and k.test != "" and not "answers" in k.test, "a server without encryption is never spoken to: " + k.test)
	ok(n.test == L10n.text("net.unavailable"), "a name that does not exist: " + n.test)
	bare.destroy()


func door() -> void:
	var s: Stranger = await stranger(port, true)
	ok(not s.up, "without encryption nobody enters")
	s = await stranger(port)
	s.send(Wire.pack(Wire.HELLO, [Wire.VERSION + 1, Wire.build()]))
	await listen(s)
	ok(s.err() == Wire.E.VERSION_MISMATCH and s.down, "another version is told so")
	s = await stranger(port)
	s.send(Wire.pack(Wire.CREATE, create().slice(1)))
	await listen(s)
	ok(hall.sessions.is_empty(), "no lobby for who does not say hello")
	s = await stranger(port)
	for i in 6: s.send(PackedByteArray([250, 1, 2, 3]))
	await listen(s, 1.0)
	ok(s.down, "nonsense is sent away")
	s = await stranger(port)
	await until(func() -> bool: return hall.guests.size() >= 2 and hall.guests.values()[-1].line != null, 1.0)
	await wait(0.2)
	for g: Hall.Guest in hall.guests.values(): g.since -= 11.0
	await listen(s, 1.0)
	ok(s.down, "nobody stays at the door for more than ten seconds")
	s = await stranger(port)
	s.send(Wire.pack(Wire.HELLO, [Wire.VERSION, Wire.build()]))
	s.send(Wire.pack(Wire.RESUME, [Crypto.new().generate_random_bytes(32)]))
	await listen(s)
	ok(s.err() == Wire.E.GONE, "an invented token opens nothing")
	hall._wrong.clear()
	var f := friend()
	for i in 5:
		f.go(port, create("guess-number-%d" % i))
		await until(func() -> bool: return f.why != "")
	ok(f.why == L10n.text(Wire.SAID[Wire.E.ACCESS]), "a wrong access code: " + f.why)
	f.go(port, create())
	await until(func() -> bool: return f.why != "" or f.into())
	ok(f.why == L10n.text(Wire.SAID[Wire.E.SLOW_DOWN]), "after five the right one has to wait too: " + f.why)
	var theirs: Array = hall._wrong["127.0.0.1"]
	hall._wrong = {"10.0.0.9": theirs}
	for i in 80: hall._all_wrong.append(hall.now)
	f.go(port, create())
	await until(func() -> bool: return f.why != "" or f.into())
	ok(f.into(), "somebody else's mistakes do not lock out who has made none")
	f.line.hang_up()
	await until(func() -> bool: return hall.sessions.is_empty())
	ok(hall.sessions.is_empty(), "the last one out closes the lobby")
	hall._wrong.clear()
	hall._all_wrong.clear()
	hall._opened.clear()


func lobby() -> void:
	var a := friend()
	a.go(port, create())
	await until(func() -> bool: return a.into() and a.line.code != "")
	ok(Wire.tidy(a.line.code) != "" and a.line.is_boss(), "a lobby, its supervisor and its invitation")
	var b := friend()
	b.go(port, join(a.line.code.to_lower().replace("-", " "), "  Bob\u202e<b>  ", 200, 9, 0, PackedByteArray([3, 3, 3, 3])))
	await until(func() -> bool: return b.into() and a.line.team.seats.size() == 2)
	var s: Session = hall.sessions[0]
	var seat: Session.Seat = s.seats[b.line.me]
	ok(b.into() and seat.hero < DB.HEROES.size() and seat.weapon == 1 and seat.benefits == [], "the second enters, without the weapons and the benefits not earned")
	ok(seat.called == Save.clean("  Bob\u202e<b>  "), "under a clean name: " + seat.called)
	b.line.say(Wire.START)
	b.line.say(Wire.KICK, [a.line.me])
	b.line.say(Wire.ROTATE)
	await wait(0.3)
	ok(s.world == null and s.seats.size() == 2 and a.into(), "only the supervisor starts, dismisses, changes the code")
	a.line.say(Wire.START)
	await until(func() -> bool: return a.said != "")
	ok(a.said == L10n.text("net.unready") and s.world == null, "not before everyone is ready")
	var was := a.line.code
	a.line.say(Wire.ROTATE)
	await until(func() -> bool: return a.line.code != was)
	ok(b.line.code == a.line.code, "a new code, for everyone in the lobby")
	var c := friend()
	c.go(port, join(was))
	await until(func() -> bool: return c.why != "")
	ok(c.why == L10n.text(Wire.SAID[Wire.E.INVITATION]), "the old one is worth nothing")
	hall._wrong.clear()
	var more := [friend(), friend(), friend()]
	for i in 3:
		more[i].go(port, join(a.line.code, "N%d" % i))
		await until(func() -> bool: return more[i].into() or more[i].why != "")
	ok(s.seats.size() == 4 and more[2].why == L10n.text(Wire.SAID[Wire.E.FULL]), "four desks, not five")
	a.line.say(Wire.KICK, [more[1].line.me])
	await until(func() -> bool: return more[1].why != "")
	ok(more[1].why == L10n.text(Wire.SAID[Wire.E.KICKED]) and s.seats.size() == 3, "dismissed")
	a.line.hang_up()
	await until(func() -> bool: return s.seats.size() == 2 and b.line.is_boss())
	ok(b.line.is_boss(), "when the supervisor leaves, the next one takes over")
	for f: Friend in [b, more[0]]: f.line.hang_up()
	await until(func() -> bool: return hall.sessions.is_empty())
	hall._opened.clear()


## Two lobbies, two shifts: whatever one says, the other never hears.
func two_teams() -> void:
	var f := [friend(), friend(), friend()]
	for i in 3:
		f[i].go(port, create("correct-horse", "Team%d" % i))
		await until(func() -> bool: return f[i].into() and f[i].line.code != "" or f[i].why != "")
	ok(hall.sessions.size() == 2 and f[2].why == L10n.text(Wire.SAID[Wire.E.BUSY]), "two teams fit, the third is told")
	ok(f[0].line.code != f[1].line.code, "each with its own invitation")
	for i in 2: f[i].line.say(Wire.START)
	await until(func() -> bool: return f[0].begins == 1 and f[1].begins == 1)
	var a: Session = hall.sessions[0]
	var b: Session = hall.sessions[1]
	ok(a.world != b.world and a.tube != b.tube and a.world.multiplayer != b.world.multiplayer, "two worlds, two networks")
	ok(a.world.seed_value != b.world.seed_value, "two different floors")
	var heard := [0, 0]
	a.world.multiplayer.peer_connected.connect(func(_q: int) -> void: heard[0] += 1)
	b.world.multiplayer.peer_connected.connect(func(_q: int) -> void: heard[1] += 1)
	f[0].line._send(1, PackedByteArray([0]) + "hello".to_ascii_buffer(), Wire.SURE, ENetPacketPeer.FLAG_RELIABLE)
	await wait(0.3)
	ok(heard == [1, 0], "a packet only reaches the world of whoever sent it")
	for i in 100: f[0].line._send(1, PackedByteArray([1, 0, 0]), Wire.SURE, ENetPacketPeer.FLAG_RELIABLE)
	await wait(0.3)
	ok(a.seats[f[0].line.me].paths > Session.PATHS, "nobody fills the memory with invented names")
	f[1].line._run = 99
	f[1].line._send(1, PackedByteArray([0, 1, 2]), Wire.SURE, ENetPacketPeer.FLAG_RELIABLE)
	await wait(0.3)
	ok(heard[1] == 0, "a packet from another shift is dropped")
	f[0].line.say(Wire.KICK, [f[1].line.me])
	await wait(0.2)
	ok(f[1].into(), "nobody can be dismissed from another team")
	var late := friend()
	late.go(port, join(f[0].line.code))
	await until(func() -> bool: return late.why != "")
	ok(late.why == L10n.text(Wire.SAID[Wire.E.STARTED]), "no entry once the shift has begun")
	f[0].line.hang_up()
	await until(func() -> bool: return hall.sessions.size() == 1)
	ok(f[1].into() and is_instance_valid(b.world), "one team goes home, the other works on")
	f[1].line.hang_up()
	await until(func() -> bool: return hall.sessions.is_empty())
	hall._opened.clear()


func shift() -> void:
	var a := friend()
	a.go(port, create())
	await until(func() -> bool: return a.into() and a.line.code != "")
	var b := friend()
	b.go(port, join(a.line.code))
	await until(func() -> bool: return b.into())
	b.line.say(Wire.READY, [1])
	await until(func() -> bool: return a.line.mate(b.line.me).get("ready", false))
	a.line.say(Wire.START)
	await until(func() -> bool: return a.begins == 1 and b.begins == 1)
	var s: Session = hall.sessions[0]
	ok(s.world.players.size() == 2 and s.world.absent.size() == 2, "the whole team is in the world before their computers are")
	for f: Friend in [a, b]: f.line._send(1, PackedByteArray([0, 9, 9]), Wire.SURE, ENetPacketPeer.FLAG_RELIABLE)
	await until(func() -> bool: return s.seats[a.line.me].inside and s.seats[b.line.me].inside)
	for q: int in s.seats: s.world.absent.erase(q)
	var me := b.line.me
	var old := b.line._token
	b.line._host.destroy()
	b.line._host = null
	b.line._peer = null
	b.line._fail("cut")
	await until(func() -> bool: return b.begins == 2, 6.0)
	ok(b.into() and b.line.me == me and s.seats.size() == 2, "the line drops and the same desk is there")
	ok(b.line._token != old and s.world.absent.has(me), "with a new token, and nothing can touch them until they are really back")
	await until(func() -> bool: return s.seats[me].old.is_empty(), 4.0)
	var x: Stranger = await stranger(port)
	x.send(Wire.pack(Wire.HELLO, [Wire.VERSION, Wire.build()]))
	x.send(Wire.pack(Wire.RESUME, [old]))
	await listen(x)
	ok(x.err() == Wire.E.GONE and b.into(), "the old token is dead, and using it disturbs nobody")
	hall._wrong.clear()
	s.world.over.emit()
	await until(func() -> bool: return a.overs == 1 and b.overs == 1)
	ok(s.world == null and s.state == Session.S.LOBBY and not a.line.team.playing, "after the shift, the lobby again")
	b.line.say(Wire.READY, [1])
	await until(func() -> bool: return a.line.mate(me).get("ready", false))
	a.line.say(Wire.START)
	await until(func() -> bool: return a.begins == 2)
	ok(a.line._run == 2, "and another shift")
	s.lost(s.seats[me])
	s.seats[me].lost -= 121.0
	await until(func() -> bool: return s.seats.size() == 1)
	ok(not s.world.players.has(me), "after two minutes the desk is somebody else's")
	a.line.hang_up()
	await until(func() -> bool: return hall.sessions.is_empty())
	hall._opened.clear()


func limits() -> void:
	var a := friend()
	a.go(port, create())
	await until(func() -> bool: return a.into())
	var s: Session = hall.sessions[0]
	var big := PackedByteArray()
	big.resize(5000)
	var was: int = hall.counts.dropped
	a.line._peer.send(Wire.SURE, big, ENetPacketPeer.FLAG_RELIABLE)
	await until(func() -> bool: return hall.counts.dropped > was)
	ok(hall.counts.dropped == was + 1 and a.into(), "a packet too big is dropped")
	for i in 2000: a.line._peer.send(Wire.LOOSE, PackedByteArray([1, 2, 3]), 0)
	await until(func() -> bool: return a.why != "" or not a.into(), 6.0)
	ok(hall.counts.dropped > 200 and (s.seats.is_empty() or s.seats.values()[0].guest == null or not a.into() or a.line.tries > 0 or hall.counts.dropped > was + 200), "a flood is not listened to (%d dropped)" % hall.counts.dropped)
	a.line.hang_up()
	await wait(0.3)
	for x in hall.sessions.duplicate(): x.shut(0)
	hall._opened.clear()
	var many := []
	for i in 20: many.append(Stranger.new(port, ca))
	await until(func() -> bool:
		for m: Stranger in many: m.poll()
		return many.filter(func(m: Stranger) -> bool: return m.up).size() == 20 and many.any(func(m: Stranger) -> bool: return m.down), 4.0)
	ok(many.filter(func(m: Stranger) -> bool: return m.down).size() >= 1, "one address cannot take every place at the door")
	for m: Stranger in many: m.host.destroy()


func closing() -> void:
	var h := serve(conf(port))
	var a := friend()
	a.go(port, create())
	await until(func() -> bool: return a.into())
	h.sessions[0].touched -= 1801.0
	await until(func() -> bool: return a.why != "")
	ok(a.why == L10n.text(Wire.SAID[Wire.E.IDLE]), "a forgotten lobby closes: " + a.why)
	a.go(port, create())
	await until(func() -> bool: return a.into())
	var b := friend()
	b.go(port, create("correct-horse", "Zed"))
	await until(func() -> bool: return b.into())
	b.line.say(Wire.START)
	await until(func() -> bool: return b.begins == 1)
	h.drain()
	await until(func() -> bool: return a.why != "")
	ok(a.why == L10n.text(Wire.SAID[Wire.E.CLOSING]) and b.into(), "closing down: lobbies end, a shift in progress goes on")
	var d := friend()
	d.go(port, create())
	await until(func() -> bool: return d.why != "")
	ok(d.why == L10n.text(Wire.SAID[Wire.E.CLOSING]), "and no new ones")
