class_name Line
extends Node
## This computer's line to a dedicated server: finds the address, opens the encrypted connection, says what it wants (a new lobby, an invitation, a test), and holds on.
## If the connection drops it tries again by itself with the token of its seat, which only lives in memory. Nothing here ever blocks the game.
signal seated                                  # in a lobby, or back in one
signal roster                                  # `team` has changed
signal invited(code: String)
signal begin(tube: Tube)                       # a shift starts, or goes on after a drop: a new world
signal over                                    # back to the lobby
signal lost                                    # trying again
signal ended(why: String)                      # for good
signal tested(ok: bool, text: String)
signal notice(text: String)                    # the server says no, and everything stays as it was

enum L { OFF, LOOKING, KNOCKING, TALKING, IN, WAITING }
const KNOCK := 6.0                # seconds for the encrypted connection
const SILENCE := 6.0              # seconds without a word: the line is dead
const PATIENCE := 120.0           # seconds the server keeps the seat

var state := L.OFF
var address := ""
var port := Wire.PORT
var want := []                    # [kind, fields...] of Wire, or ["test"]
var again := true                 # reconnect by itself
var trust: X509Certificate        # the certificate of the server, from its Card: no other is accepted
var code := ""                    # the invitation, as shown to people
var me := 0                       # my seat
var team := {"boss": 0, "most": 4, "playing": false, "seats": []}
var server := ""                  # what it calls itself
var tries := 0
var rtt := 0.0                    # milliseconds
var jitter := 0.0
var tick_ms := 0.0
var got := 0                      # bytes in the last second, for the diagnostics
var gave := 0
var snaps := 0
var _in := 0
var _out := 0
var _s := 0
var _host: ENetConnection
var _peer: ENetPacketPeer
var _ask := -1
var _t := 0.0                     # in this state
var _mute := 0.0                  # since the last word of the server
var _ping := 0.0
var _sec := 0.0
var _gone_for := 0.0
var _wait := 0.0
var _token := PackedByteArray()
var _tube: Tube
var _run := -1
var _probe: PacketPeerDTLS
var _udp: PacketPeerUDP
var _tap: PacketPeerUDP           # is there anybody at all behind that port?
var _tap_t := 0.0
var _parting: Array[Array] = []   # connections saying goodbye: [host, peer, seconds left]
var _ip := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func busy() -> bool:
	return state != L.OFF


## what: one of Wire.CREATE, Wire.JOIN with their fields, or "test".
func go(where: String, door: int, what: Array) -> void:
	hang_up()
	address = where.strip_edges()
	port = door
	want = what
	tries = 0
	_gone_for = 0.0
	_look()


func hang_up() -> void:
	if state in [L.TALKING, L.IN]:
		_part()
	_cut()
	_token = PackedByteArray()
	code = ""
	me = 0
	state = L.OFF


## The goodbye has to arrive, or the desk would stay taken for two minutes: the old connection lives on for a moment by itself.
func _part() -> void:
	say(Wire.LEAVE)
	_peer.peer_disconnect_later()
	_parting.append([_host, _peer, 2.0])
	_host = null
	_peer = null


func _goodbyes(dt: float, patience := 0) -> void:
	for e: Array in _parting.duplicate():
		e[2] -= dt
		while e[2] > 0.0:
			var got_one: int = e[0].service(patience)[0]
			if got_one == ENetConnection.EVENT_DISCONNECT or got_one == ENetConnection.EVENT_ERROR:
				e[2] = 0.0
			elif got_one == ENetConnection.EVENT_NONE:
				break
		if e[2] <= 0.0:
			e[0].destroy()
			_parting.erase(e)


## The game is being closed: a moment for the goodbye.
func _exit_tree() -> void:
	hang_up()
	for i in 10:
		if not _parting.is_empty():
			_goodbyes(0.2, 20)


func say(kind: int, a: Array = []) -> void:
	if _peer and _peer.get_state() == ENetPacketPeer.STATE_CONNECTED:
		_peer.send(Wire.CONTROL, Wire.pack(kind, a), ENetPacketPeer.FLAG_RELIABLE)


func _cut() -> void:
	if _ask >= 0:
		IP.erase_resolve_item(_ask)
		_ask = -1
	if _tube:
		_tube.out.disconnect(_send)
		_tube = null
	if _host:
		if _peer and _peer.get_state() != ENetPacketPeer.STATE_DISCONNECTED:
			_peer.peer_disconnect_now()
		_host.destroy()
	_host = null
	_peer = null
	_probe = null
	_udp = null
	_tap = null


func _to(s: L) -> void:
	state = s
	_t = 0.0


func _look() -> void:
	_cut()
	_to(L.LOOKING)
	if address == "":
		_end("Server unavailable")
	elif trust == null:                                            # never ask the authorities of the system instead
		_end("Secure connection failed")
	elif address.is_valid_ip_address():
		_knock(address)
	else:
		_ask = IP.resolve_hostname_queue_item(address, IP.TYPE_ANY if address != "localhost" else IP.TYPE_IPV4)
		if _ask == IP.RESOLVER_INVALID_ID:
			_ask = -1
			_fail("Server unavailable")


func _knock(ip: String) -> void:
	_ip = ip
	_host = ENetConnection.new()
	if _host.create_host(1, Wire.CHANNELS) != OK or _host.dtls_client_setup(Card.NAME, TLSOptions.client(trust, Card.NAME)) != OK:
		_fail("Secure connection failed")
		return
	_peer = _host.connect_to_host(ip, port, Wire.CHANNELS)
	if _peer == null:
		_fail("Server unavailable")
		return
	_peer.set_timeout(32, 4000, 8000)
	_to(L.KNOCKING)


## Something went wrong before or after sitting down. With a seat to go back to, it is only a matter of trying again.
func _fail(why: String) -> void:
	_cut()
	if want[0] is String:
		state = L.OFF
		tested.emit(false, why)
	elif _token.is_empty():
		_end(why)
	elif not again or _gone_for > PATIENCE:
		_end("Connection lost")
	else:
		if tries == 0:
			lost.emit()
		tries += 1
		_wait = minf(10.0, 0.5 * pow(2.0, mini(tries, 6) - 1)) * randf_range(0.7, 1.3)
		_to(L.WAITING)


func _end(why: String) -> void:
	_cut()
	_token = PackedByteArray()
	state = L.OFF
	if want and want[0] is String:
		tested.emit(false, why)
	else:
		ended.emit(why)


func _process(dt: float) -> void:
	_goodbyes(dt)
	if state == L.OFF:
		return
	_t += dt
	if not _token.is_empty() and state != L.IN:
		_gone_for += dt
	match state:
		L.LOOKING:
			var s := IP.get_resolve_item_status(_ask) if _ask >= 0 else IP.RESOLVER_STATUS_ERROR
			if s == IP.RESOLVER_STATUS_DONE:
				var ip := ""
				for a: String in IP.get_resolve_item_addresses(_ask):
					if a != "" and (ip == "" or ":" in ip and not ":" in a):      # IPv4 first: it is what the server is published on
						ip = a
				IP.erase_resolve_item(_ask)
				_ask = -1
				if ip == "":
					_fail("Server unavailable")
				else:
					_knock(ip)
			elif s == IP.RESOLVER_STATUS_ERROR or _t > KNOCK:
				_fail("Server unavailable")
		L.WAITING:
			if _t > _wait:
				_look()
		L.KNOCKING, L.TALKING, L.IN:
			_hear(dt)


func _hear(dt: float) -> void:
	_mute += dt
	while _host:
		var e := _host.service()
		if e[0] == ENetConnection.EVENT_NONE:
			break
		if e[0] == ENetConnection.EVENT_ERROR:                     # the handshake did not go through: which half is at fault?
			if state == L.KNOCKING:
				_examine()
			break
		if e[0] == ENetConnection.EVENT_CONNECT:
			_mute = 0.0
			_to(L.TALKING)
			say(Wire.HELLO, [Wire.VERSION, Wire.build()])
		elif e[0] == ENetConnection.EVENT_DISCONNECT:
			_fail("Connection lost" if state != L.KNOCKING else "Server unavailable")
			return
		elif e[0] == ENetConnection.EVENT_RECEIVE:
			_mute = 0.0
			var d := _peer.get_packet()
			_in += d.size()
			if e[3] == Wire.CONTROL:
				_talk(Wire.unpack(d))
			elif _tube and d.size() > 1 and d[0] == _run:
				_s += int(e[3] == Wire.LOOSE)
				_tube.deliver(1, d.slice(1), e[3])
	if _host == null:
		return
	if state == L.KNOCKING:
		if _probe:
			_probe.poll()
			if _probe.get_status() in [PacketPeerDTLS.STATUS_ERROR, PacketPeerDTLS.STATUS_ERROR_HOSTNAME_MISMATCH]:
				_tap_t += dt
				if _tap == null:                                   # a closed port fails at once too: the second knock tells
					_tap = PacketPeerUDP.new()
					_tap.connect_to_host(_ip, port)
					_tap.put_packet(PackedByteArray([0]))
					_tap_t = 0.0
				elif _tap_t > 0.3:
					var shut := _tap.put_packet(PackedByteArray([0])) != OK
					_fail("Server unavailable" if shut else "Secure connection failed")
					return
		elif _t > KNOCK * 0.4:
			_examine()
		if _t > KNOCK:
			_fail("Connection timed out")
		return
	if _mute > SILENCE:
		_fail("Connection lost")
		return
	_ping -= dt
	if _ping <= 0.0:
		_ping = 2.0
		say(Wire.PING, [Time.get_ticks_msec() & 0x7fffffff])
	_sec += dt
	if _sec >= 1.0:
		_sec = 0.0
		got = _in
		gave = _out
		snaps = _s
		_in = 0
		_out = 0
		_s = 0


## ENet does not say why a handshake fails: a second one, by itself, does.
func _examine() -> void:
	if _probe:
		return
	_udp = PacketPeerUDP.new()
	_udp.connect_to_host(_ip, port)
	_probe = PacketPeerDTLS.new()
	_probe.connect_to_peer(_udp, Card.NAME, TLSOptions.client(trust, Card.NAME))


func _talk(m: Array) -> void:
	if m.is_empty():
		return
	match m[0]:
		Wire.WELCOME:
			server = m[1].left(40)
			if want[0] is String:
				_ping = 0.0
				if m[2] & 2:
					_end("Server restarting")
				return
			if _token.is_empty():
				say(want[0], want.slice(1))
			else:
				say(Wire.RESUME, [_token])
		Wire.PONG:
			var ms := float((Time.get_ticks_msec() & 0x7fffffff) - m[1])
			jitter = lerpf(jitter, absf(ms - rtt), 0.25) if rtt > 0.0 else 0.0
			rtt = ms if rtt <= 0.0 else lerpf(rtt, ms, 0.4)
			tick_ms = m[2] / 1000.0
			if want[0] is String:
				_part()
				_cut()
				state = L.OFF
				tested.emit(true, "%s answers: %d ms" % [server, roundi(ms)])
		Wire.SEATED:
			me = m[1]
			_token = m[2]
			tries = 0
			_gone_for = 0.0
			_ping = 0.0
			_to(L.IN)
			if want[0] == Wire.JOIN and code == "":
				code = Wire.shown(Wire.tidy(want[1]))
			want = [want[0]]                                     # the access code is no longer needed: forget it
			seated.emit()
		Wire.INVITE:
			code = Wire.shown(m[1])
			invited.emit(code)
		Wire.ROSTER:
			var d: Variant = JSON.parse_string((m[1] as PackedByteArray).get_string_from_utf8())
			if d is Dictionary and d.get("seats") is Array:
				team = d
				roster.emit()
		Wire.BEGIN:
			_run = m[1]
			if _tube:
				_tube.out.disconnect(_send)
			_tube = Tube.new(me)
			_tube.out.connect(_send)
			begin.emit(_tube)
		Wire.OVER:
			_tube = null
			over.emit()
		Wire.ERROR:
			if m[1] == Wire.E.UNREADY:
				notice.emit(Wire.SAID[m[1]])
			else:
				_end(Wire.SAID.get(m[1], "Connection lost"))


func _send(_to_peer: int, packet: PackedByteArray, channel: int, flags: int) -> void:
	if state != L.IN:
		return
	var b := PackedByteArray([_run])
	b.append_array(packet)
	_out += b.size()
	_peer.send(channel, b, flags)


func loss() -> float:
	return _peer.get_statistic(ENetPacketPeer.PEER_PACKET_LOSS) / 65536.0 * 100.0 if _peer and state == L.IN else 0.0


func mate(id: int) -> Dictionary:
	for s: Dictionary in team.seats:
		if int(s.get("id", 0)) == id:
			return s
	return {}


func is_boss() -> bool:
	return me != 0 and int(team.get("boss", 0)) == me
