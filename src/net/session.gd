class_name Session
extends Node
## One team on the dedicated server: the lobby, the seats, and the shift while there is one. It knows nothing of the other sessions, and only hears the packets of its own people.
## Its world lives in Main/World below this node: the same path, seen from here, that it has on the computers of the players.
enum S { CREATED, LOBBY, STARTING, ACTIVE, RESULTS, CLOSED }
const PATHS := 64                 # the game has about fifteen


class Seat:
	var id := 0
	var called := ""
	var hero := 0
	var weapon := 1
	var points := 0
	var benefits := []
	var ready := false
	var guest: Hall.Guest         # null: the connection is gone, the seat is kept for a while
	var lost := 0.0               # when
	var paths := 0                # nodes it has introduced by name: the engine remembers each of them
	var inside := false           # its computer is in the world of this run
	var key := PackedByteArray()      # digest of the token that gives the seat back
	var old := PackedByteArray()      # the one before, until the new one has certainly arrived


var hall: Hall
var tag := ""                     # what the log calls it
var state := S.CREATED
var invite := PackedByteArray()   # digest of the code: the code itself is only known to those who received it
var seats := {}                   # peer -> Seat
var boss := 0
var run := 0                      # which shift: packets of an earlier one are recognised and dropped
var world: World
var tube: Tube
var api: SceneMultiplayer
var touched := 0.0                # last sign of life in the lobby
var _next := 2


func _ready() -> void:
	api = SceneMultiplayer.new()
	api.server_relay = false
	get_tree().set_multiplayer(api, get_path())
	var main := Node.new()
	main.name = "Main"
	add_child(main)
	state = S.LOBBY
	touched = hall.now


func _exit_tree() -> void:
	get_tree().set_multiplayer(null, get_path())


# ---------- seats ----------
func full() -> bool:
	return seats.size() >= int(hall.conf.max_players_per_session)


## m: CREATE or JOIN, as unpacked by Wire.
func take(g: Hall.Guest, m: Array) -> void:
	var s := Seat.new()
	s.id = _next
	_next += 1
	s.called = Save.clean(m[2])
	s.points = clampi(m[5], 0, 1 << 30)
	_dress(s, m[3], m[4], m[6])
	seats[s.id] = s
	if boss == 0:
		boss = s.id
	_sit(s, g)
	hall.note("info", "seat_taken", {"session": tag, "seat": s.id, "players": seats.size()})
	roster()


func _dress(s: Seat, hero: int, weapon: int, benefits: PackedByteArray) -> void:
	s.hero = clampi(hero, 0, DB.HEROES.size() - 1)
	s.weapon = weapon if weapon < DB.WEAPONS.size() and Arsenal.allowed(weapon, s.points) else 1
	s.benefits = Array(benefits) if Balance.valid_benefits(Array(benefits), s.points) else []


## The guest is now this seat. Every time a new token is born, and the one before only lasts until the new one is heard.
func _sit(s: Seat, g: Hall.Guest) -> void:
	var token := hall.crypto.generate_random_bytes(32)
	s.old = s.key
	s.key = hall.digest(token)
	s.guest = g
	s.inside = false
	g.session = self
	g.seat = s.id
	hall.say(g, Wire.SEATED, [s.id, token])
	touched = hall.now


func owner_of(token: PackedByteArray) -> Seat:
	var d := hall.digest(token)
	for s: Seat in seats.values():
		if hall.crypto.constant_time_compare(s.key, d) or not s.old.is_empty() and hall.crypto.constant_time_compare(s.old, d):
			return s
	return null


## Back on a new connection. The old one, if the server still believed in it, is closed.
func resume(s: Seat, g: Hall.Guest) -> void:
	if s.guest:
		var was := s.guest
		lost(s)
		hall.close(was, Wire.E.NONE)
	_sit(s, g)
	hall.note("info", "seat_resumed", {"session": tag, "seat": s.id})
	roster()
	if world:
		hall.say(g, Wire.BEGIN, [run])


func heard(s: Seat) -> void:
	s.old = PackedByteArray()


func lost(s: Seat) -> void:
	s.guest = null
	s.lost = hall.now
	s.inside = false
	s.ready = s.ready and world != null
	if world:
		world.away(s.id)
	if boss == s.id:
		_promote()
	hall.note("info", "connection_lost", {"session": tag, "seat": s.id})
	roster()


func leave(id: int, why := "left") -> void:
	var s: Seat = seats.get(id)
	if s == null:
		return
	seats.erase(id)
	if world:
		world.rpc("cl_left", id)
		tube.leave(id)
	if boss == id:
		_promote()
	touched = hall.now
	hall.note("info", "seat_freed", {"session": tag, "seat": id, "why": why, "players": seats.size()})
	if seats.is_empty():
		shut(Wire.E.NONE)
	else:
		roster()


## The longest serving of those who are connected; nobody connected: whoever it was, stays.
func _promote() -> void:
	for s: Seat in seats.values():
		if s.guest:
			boss = s.id
			return
	if not seats.has(boss):
		boss = seats.keys()[0] if not seats.is_empty() else 0


# ---------- lobby ----------
func tell(kind: int, a: Array = []) -> void:
	for s: Seat in seats.values():
		if s.guest:
			hall.say(s.guest, kind, a)


func roster() -> void:
	if state == S.CLOSED:
		return
	var list := seats.values().map(func(s: Seat) -> Dictionary: return {"id": s.id, "name": s.called, "hero": s.hero, "weapon": s.weapon, "points": s.points,
		"ready": s.ready, "on": s.guest != null})
	tell(Wire.ROSTER, [JSON.stringify({"boss": boss, "most": int(hall.conf.max_players_per_session), "playing": world != null, "seats": list}).to_utf8_buffer()])


func new_invite() -> void:
	var code := ""
	for b in hall.crypto.generate_random_bytes(int(hall.conf.invite_code_length)):
		code += Wire.ALPHABET[b % 32]
	invite = hall.digest(code.to_ascii_buffer())
	tell(Wire.INVITE, [code])


func hear(g: Hall.Guest, m: Array) -> void:
	var s: Seat = seats[g.seat]
	match m[0]:
		Wire.LEAVE:
			g.session = null
			leave(s.id)
			hall.close(g, Wire.E.NONE)
			return
		Wire.DRESS when world == null:
			s.points = clampi(m[3], 0, 1 << 30)
			_dress(s, m[1], m[2], m[4])
			s.ready = false
			roster()
		Wire.READY when world == null:
			s.ready = m[1] == 1
			roster()
		Wire.START when world == null and s.id == boss:
			_start(g)
		Wire.KICK when s.id == boss and m[1] != s.id and seats.has(m[1]):
			var out: Hall.Guest = seats[m[1]].guest
			if out:
				out.session = null
				hall.close(out, Wire.E.KICKED)
			leave(m[1], "dismissed")
		Wire.ROTATE when world == null and s.id == boss:
			new_invite()
	touched = hall.now


# ---------- shift ----------
func _start(g: Hall.Guest) -> void:
	for s: Seat in seats.values():
		if s.guest == null or not s.ready and s.id != boss:
			hall.say(g, Wire.ERROR, [Wire.E.UNREADY])
			return
	state = S.STARTING
	run = (run + 1) % 256
	tube = Tube.new()
	tube.out.connect(_send)
	api.multiplayer_peer = tube
	world = World.new()
	world.name = "World"
	world.paper = true
	world.bot_mode = hall.bots
	world.first = hall.first
	for s: Seat in seats.values():
		s.lost = hall.now
		s.inside = false
		world.cast[s.id] = {"hero": s.hero, "weapon": s.weapon, "name": s.called, "points": s.points, "benefits": s.benefits}
	world.over.connect(_over, CONNECT_DEFERRED | CONNECT_ONE_SHOT)
	$Main.add_child(world)
	hall.busy()
	tell(Wire.BEGIN, [run])
	roster()
	hall.note("info", "shift_started", {"session": tag, "players": seats.size()})
	state = S.ACTIVE


func _over() -> void:
	if world == null:
		return
	hall.note("info", "shift_over", {"session": tag, "floor": world.level, "won": world.phase == World.P.WIN} if not hall.bots else {"session": tag, "sync_ok": world.sync[0], "sync_failed": world.sync[1], "pulls": world.ref.pulls})
	_dismiss()
	state = S.LOBBY
	touched = hall.now
	for s: Seat in seats.values():
		s.ready = false
		s.inside = false
	tell(Wire.OVER)
	roster()


func _dismiss() -> void:
	if world == null:
		return
	world.process_mode = Node.PROCESS_MODE_DISABLED
	world.name = "Left"
	world.queue_free()
	world = null
	tube.close()
	api.multiplayer_peer = OfflineMultiplayerPeer.new()
	hall.busy.call_deferred()


## From the world to the players who are in it.
func _send(to: int, packet: PackedByteArray, channel: int, flags: int) -> void:
	var b := PackedByteArray([run])
	b.append_array(packet)
	for s: Seat in seats.values():
		if s.guest and s.inside and (to == 0 or to == s.id or to < 0 and s.id != -to):
			hall.send(s.guest, channel, b, flags)


## From a player to the world. The first packet of a run says that their computer is ready for it.
func packet(g: Hall.Guest, d: PackedByteArray, channel: int) -> void:
	if world == null or d.size() < 2 or d[0] != run or d[1] & 7 > 2:      # calls and their paths: the rest of Godot's protocol is not for players
		return
	var s: Seat = seats[g.seat]
	if not s.inside:
		s.inside = true
		s.paths = 0
		tube.seat(s.id)
	if d[1] & 7 == 1:
		s.paths += 1
		if s.paths > PATHS:
			return
	tube.deliver(s.id, d.slice(1), channel)


func tick() -> void:
	if world and state == S.ACTIVE and world.phase > World.P.CLEAR:
		state = S.RESULTS
	for s: Seat in seats.values():
		if s.guest == null and hall.now - s.lost > float(hall.conf.reconnect_timeout_seconds):
			leave(s.id, "did not come back")
			if state == S.CLOSED:
				return
	if world == null and hall.now - touched > float(hall.conf.lobby_timeout_seconds):
		shut(Wire.E.IDLE)


func shut(why: int) -> void:
	if state == S.CLOSED:
		return
	state = S.CLOSED
	for s: Seat in seats.values():
		if s.guest:
			s.guest.session = null
			hall.close(s.guest, why)
	seats.clear()
	invite = PackedByteArray()
	_dismiss()
	hall.note("info", "session_closed", {"session": tag})
	queue_free()
