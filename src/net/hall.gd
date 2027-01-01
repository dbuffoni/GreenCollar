class_name Hall
extends Node
## The dedicated server: one encrypted UDP port, the people at the door, the teams inside. It decides who may come in and hands every packet to the team of whoever sent it.
## Rules of the door: nobody stays 10 s without a seat, codes can be guessed 5 times a minute, and nothing is believed because of what a packet says about its sender.
const DEADLINE := 10.0            # seconds to present oneself and sit down
const TRIES := 5                  # wrong codes a minute, per address
const ALL_TRIES := 60             # and altogether: beyond this, only addresses without a mistake of their own may still try
const OPENINGS := 10              # new lobbies in ten minutes, per address
const HOUSE := 16                 # connections from one address
const BIG := 1200                 # bytes: nothing a player says is longer
const PACE := [150.0, 300.0]      # packets a second, and how many may come all together
const BYTES := [48000.0, 96000.0]
const CHAT := [10.0, 40.0]        # the same for the messages of the lobby

## Everything server.json may say: default, smallest, largest (numbers only).
const CONF := {
	"server_name": ["Green Collar"], "bind_address": ["*"], "port": [Wire.PORT, 1024, 65535], "max_sessions": [4, 1, 16], "max_players_per_session": [4, 1, 4],
	"max_connections": [32, 2, 128], "tick_rate": [30, 30, 30], "snapshot_rate": [15, 15, 15], "lobby_timeout_seconds": [1800, 10, 86400],
	"reconnect_timeout_seconds": [120, 5, 600], "drain_timeout_seconds": [300, 0, 3600], "invite_code_length": [8, 8, 8], "allow_public_lobbies": [false],
	"allow_join_in_progress": [false], "require_host_access_code": [true], "require_encryption": [true], "log_level": ["info"],
	"tls_certificate": ["/etc/greencollar/tls/fullchain.pem"], "tls_private_key": ["/etc/greencollar/tls/privkey.pem"],
	"host_access_code_file": ["/etc/greencollar/host_access_code"], "state_directory": ["/var/lib/greencollar"],
}
const LEVELS := ["debug", "info", "warning", "error"]


class Guest:
	var line: ENetPacketPeer
	var who := ""                 # address
	var tag := ""                 # what the log calls it: the address never appears there
	var since := 0.0
	var met := false              # said hello in our language
	var session: Session
	var seat := 0
	var going := false
	var pace := [300.0, 96000.0, 40.0]
	var heard := 0.0
	var rude := 0


## Errors of the engine in the same log, at most a few a minute: a malformed call prints one, and somebody may send thousands.
class Scribe extends Logger:
	var hall: Hall
	var left := 20
	var lock := Mutex.new()

	func _log_error(f: String, file: String, line: int, code: String, why: String, _e: bool, kind: int, _b: Array[ScriptBacktrace]) -> void:
		lock.lock()
		left -= 1
		var ok := left >= 0
		lock.unlock()
		if ok:
			print(Hall.entry("warning" if kind == ERROR_TYPE_WARNING else "error", "engine", {"at": "%s:%d %s" % [file.get_file(), line, f], "what": (why if why != "" else code).left(200)}))


var conf := {}
var now := 0.0
var crypto := Crypto.new()
var host: ENetConnection
var guests := {}                  # ENetPacketPeer -> Guest
var sessions: Array[Session] = []
var draining := false
var bots := false                 # tests: computers play, and compare notes with the server
var first := 1                    # tests: starting floor
var counts := {"refused": 0, "dropped": 0}
var tick_us := 0.0                # how long a step of all the worlds takes, on average
var worst_us := 0.0
var _pepper := PackedByteArray()
var _access := PackedByteArray()
var _wrong := {}                  # address -> times of its mistakes
var _opened := {}                 # address -> times of its new lobbies
var _all_wrong: Array[float] = []
var _until := INF                 # draining: the last moment
var _state_t := 0.0
var _min_t := 0.0
var _scribe: Scribe
var _step := 0
var _sent := 0


# ---------- configuration ----------
## [configuration, what is wrong with it]
static func read(path: String) -> Array:
	var out := {}
	for k: String in CONF:
		out[k] = CONF[k][0]
	var bad: Array[String] = []
	if not FileAccess.file_exists(path):
		return [out, ["%s does not exist" % path]]
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(path)) != OK or not j.data is Dictionary:
		return [out, ["%s is not valid JSON (line %d)" % [path, j.get_error_line()]]]
	for k: String in j.data:
		var v: Variant = j.data[k]
		if not CONF.has(k):
			bad.append("unknown setting: %s" % k)
			continue
		var c: Array = CONF[k]
		if c[0] is int:
			if not v is float or v != floorf(v) or v < c[1] or v > c[2]:
				bad.append("%s must be a whole number between %d and %d" % [k, c[1], c[2]])
				continue
			v = int(v)
		elif typeof(v) != typeof(c[0]):
			bad.append("%s must be %s" % [k, "true or false" if c[0] is bool else "a text"])
			continue
		out[k] = v
	if not out.require_encryption:
		bad.append("require_encryption cannot be turned off")
	if out.allow_public_lobbies or out.allow_join_in_progress:
		bad.append("public lobbies and joining a shift in progress do not exist in this version")
	if not out.log_level in LEVELS:
		bad.append("log_level must be one of %s" % ", ".join(LEVELS))
	if out.bind_address != "*" and not out.bind_address.is_valid_ip_address():
		bad.append("bind_address must be * or an address")
	return [out, bad]


static func _secret(path: String, what: String) -> Array[String]:
	if not FileAccess.file_exists(path):
		return ["%s does not exist or cannot be read: %s" % [what, path]]
	if FileAccess.get_unix_permissions(path) & 7:
		return ["%s can be read by everyone on this machine: %s" % [what, path]]
	return []


## Certificate, key and access code: [TLSOptions or null, digestible access code, problems]
static func secrets(c: Dictionary) -> Array:
	var bad: Array[String] = _secret(c.tls_private_key, "private key")
	if not FileAccess.file_exists(c.tls_certificate):
		bad.append("certificate does not exist or cannot be read: %s" % c.tls_certificate)
	var code := ""
	if c.require_host_access_code:
		bad.append_array(_secret(c.host_access_code_file, "host access code"))
		code = FileAccess.get_file_as_string(c.host_access_code_file).strip_edges() if FileAccess.file_exists(c.host_access_code_file) else ""
		if code.length() < 10 or code.length() > Wire.TEXT:
			bad.append("the host access code must have 10 to %d characters" % Wire.TEXT)
	if not bad.is_empty():
		return [null, code, bad]
	var key := CryptoKey.new()
	var cert := X509Certificate.new()
	if key.load(c.tls_private_key) != OK:
		bad.append("the private key is not valid")
	if cert.load(c.tls_certificate) != OK:
		bad.append("the certificate is not valid")
	return [TLSOptions.server(key, cert) if bad.is_empty() else null, code, bad]


# ---------- life ----------
func open(c: Dictionary) -> bool:
	conf = c
	now = Time.get_ticks_msec() / 1000.0
	_scribe = Scribe.new()
	_scribe.hall = self
	OS.add_logger(_scribe)
	var s := secrets(c)
	if s[0] == null:
		for b: String in s[2]:
			note("error", "configuration", {"what": b})
		return false
	_pepper = crypto.generate_random_bytes(32)
	_access = digest(s[1].to_utf8_buffer())
	host = ENetConnection.new()
	if host.create_host_bound(c.bind_address, c.port, c.max_connections, Wire.CHANNELS) != OK:
		note("error", "port_busy", {"port": c.port})
		return false
	if host.dtls_server_setup(s[0]) != OK:
		note("error", "encryption_failed")
		return false
	busy()
	note("info", "listening", {"port": c.port, "protocol": Wire.VERSION, "max_sessions": c.max_sessions})
	_status()
	return true


## With nobody playing the machine can sleep.
func busy() -> void:
	var on := sessions.any(func(s: Session) -> bool: return is_instance_valid(s) and s.world != null)
	Engine.max_fps = 60 if on else 20
	Engine.physics_ticks_per_second = int((30 if on else 10) * Engine.time_scale)


func _exit_tree() -> void:
	if _scribe:
		OS.remove_logger(_scribe)
	if host:
		host.destroy()


func _physics_process(_dt: float) -> void:
	_step += 1


func _process(_dt: float) -> void:
	now = Time.get_ticks_msec() / 1000.0
	if host == null:
		return
	for i in 2048:
		var e := host.service()
		if e[0] == ENetConnection.EVENT_NONE or e[0] == ENetConnection.EVENT_ERROR:
			break
		match e[0]:
			ENetConnection.EVENT_CONNECT: _enter(e[1])
			ENetConnection.EVENT_DISCONNECT: _gone(e[1])
			ENetConnection.EVENT_RECEIVE: _receive(e[1], e[3])
	for g: Guest in guests.values():
		if g.session == null and not g.going and now - g.since > DEADLINE:
			close(g, Wire.E.NONE)
	for s: Session in sessions.duplicate():
		s.tick()
		if s.state == Session.S.CLOSED:
			sessions.erase(s)
	tick_us = 0.0
	for s in sessions:
		if s.world:
			tick_us += s.world.sim_ms * 1000.0
	worst_us = maxf(worst_us, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1e6)      # the slowest of the last second
	if now > _state_t:
		_state_t = now + 5.0
		_status()
	if now > _min_t:
		_minute()
	if draining and (sessions.is_empty() or now > _until):
		stop()


func _minute() -> void:
	_min_t = now + 60.0
	_scribe.left = 20
	for d: Dictionary in [_wrong, _opened]:
		for k: String in d.keys():
			if d[k].is_empty() or now - d[k][-1] > 600.0:
				d.erase(k)
	if not sessions.is_empty():
		_sent = int(host.pop_statistic(ENetConnection.HOST_TOTAL_SENT_DATA))
		note("info", "figures", {"sessions": sessions.size(), "connections": guests.size(), "tick_ms": snappedf(tick_us / 1000.0, 0.01), "worst_ms": snappedf(worst_us / 1000.0, 0.01),
			"sent_kb": _sent / 1024, "refused": counts.refused, "dropped": counts.dropped})
	worst_us = 0.0


## What the system says: a release engine does not count its own.
func _memory() -> float:
	var f := FileAccess.open("/proc/self/status", FileAccess.READ)      # its length is unknown: line by line
	while f and not f.eof_reached():
		var l := f.get_line()
		if l.begins_with("VmRSS:"):
			return snappedf(l.substr(6).strip_edges().to_float() / 1024.0, 0.1)
	return 0.0


## For `--health` and for whoever watches the machine: no names, no codes, no addresses.
func _status() -> void:
	if not DirAccess.dir_exists_absolute(conf.state_directory):
		return
	if not draining and FileAccess.file_exists(conf.state_directory.path_join("drain")):
		drain()
	var path: String = conf.state_directory.path_join("status.json")
	var f := FileAccess.open(path + ".new", FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({"time": int(Time.get_unix_time_from_system()), "version": Wire.build(), "protocol": Wire.VERSION, "port": conf.port, "sessions": sessions.size(),
		"playing": sessions.filter(func(s: Session) -> bool: return s.world != null).size(), "connections": guests.size(), "tick_ms": snappedf(tick_us / 1000.0, 0.01), "worst_ms": snappedf(worst_us / 1000.0, 0.01),
		"memory_mib": _memory(), "draining": draining}))
	f.close()
	DirAccess.rename_absolute(path + ".new", path)


## No new teams; those who are playing may finish, within reason.
func drain() -> void:
	draining = true
	_until = now + float(conf.drain_timeout_seconds)
	note("info", "draining", {"sessions": sessions.size()})
	for s: Session in sessions.duplicate():
		if s.world == null:
			s.shut(Wire.E.CLOSING)


func stop() -> void:
	for s: Session in sessions.duplicate():
		s.shut(Wire.E.CLOSING)
	sessions.clear()
	for g: Guest in guests.values():
		if not g.going:
			close(g, Wire.E.CLOSING)
	for i in 10:
		host.service(20)
	note("info", "stopped")
	set_process(false)
	get_tree().quit(0)


# ---------- log ----------
static func entry(level: String, event: String, more := {}) -> String:
	var d := {"time": Time.get_datetime_string_from_system(true) + "Z", "level": level, "version": Wire.build(), "event": event}
	d.merge(more)
	return JSON.stringify(d, "", false)


func note(level: String, event: String, more := {}) -> void:
	if LEVELS.find(level) >= LEVELS.find(conf.get("log_level", "info")):
		print(entry(level, event, more))


func digest(b: PackedByteArray) -> PackedByteArray:
	return crypto.hmac_digest(HashingContext.HASH_SHA256, _pepper, b)


# ---------- the door ----------
func _enter(p: ENetPacketPeer) -> void:
	var g := Guest.new()
	g.line = p
	g.who = p.get_remote_address()
	g.tag = digest(g.who.to_ascii_buffer()).hex_encode().left(8)
	g.since = now
	g.heard = now
	guests[p] = g
	p.set_timeout(32, 4000, 8000)
	p.ping_interval(1000)
	note("debug", "connected", {"guest": g.tag})
	if guests.values().filter(func(o: Guest) -> bool: return o.who == g.who and not o.going).size() > HOUSE:
		_refuse(g, Wire.E.SLOW_DOWN)


func _gone(p: ENetPacketPeer) -> void:
	var g: Guest = guests.get(p)
	guests.erase(p)
	if g and g.session and g.session.seats.has(g.seat) and g.session.seats[g.seat].guest == g:
		g.session.lost(g.session.seats[g.seat])


func send(g: Guest, channel: int, b: PackedByteArray, flags: int) -> void:
	if not g.going:
		g.line.send(channel, b, flags)


func say(g: Guest, kind: int, a: Array = []) -> void:
	send(g, Wire.CONTROL, Wire.pack(kind, a), ENetPacketPeer.FLAG_RELIABLE)


func close(g: Guest, why: int) -> void:
	if g.going:
		return
	if why != Wire.E.NONE:
		say(g, Wire.ERROR, [why])
	g.going = true
	g.session = null
	g.line.peer_disconnect_later()


func _refuse(g: Guest, why: int) -> void:
	counts.refused += 1
	note("info", "refused", {"guest": g.tag, "why": Wire.E.keys()[why].to_lower()})
	close(g, why)


func _spend(g: Guest, i: int, rate: Array, dt: float, n: float) -> bool:
	g.pace[i] = minf(g.pace[i] + dt * rate[0], rate[1]) - n
	if g.pace[i] >= 0.0:
		return true
	g.pace[i] = 0.0
	return false


func _receive(p: ENetPacketPeer, channel: int) -> void:
	var d := p.get_packet()
	var g: Guest = guests.get(p)
	if g == null or g.going:
		return
	var dt := now - g.heard
	g.heard = now
	g.pace[2] = minf(g.pace[2] + dt * CHAT[0], CHAT[1])
	if d.size() > BIG or not _spend(g, 0, PACE, dt, 1.0) or not _spend(g, 1, BYTES, dt, d.size()):
		_rude(g)
		return
	if channel != Wire.CONTROL:
		if g.session:
			g.session.packet(g, d, channel)
		else:
			_rude(g)
		return
	var m := Wire.unpack(d, true)
	if m.is_empty() or not _spend(g, 2, CHAT, 0.0, 1.0):
		_rude(g)
		return
	_talk(g, m)


## Nothing an honest game sends. A few may be an accident.
func _rude(g: Guest) -> void:
	counts.dropped += 1
	g.rude += 1
	if g.rude > (200 if g.session else 3):
		note("warning", "sent_away", {"guest": g.tag, "packets": g.rude})
		close(g, Wire.E.NONE)


func _talk(g: Guest, m: Array) -> void:
	match m[0]:
		Wire.PING:
			say(g, Wire.PONG, [m[1], int(tick_us)])
			if g.session:
				g.session.heard(g.session.seats[g.seat])
		Wire.HELLO when not g.met:
			if m[1] != Wire.VERSION or m[2] != Wire.build():
				_refuse(g, Wire.E.VERSION_MISMATCH)
				return
			g.met = true
			say(g, Wire.WELCOME, [conf.server_name, int(conf.require_host_access_code) + 2 * int(draining)])
		_ when not g.met:
			_rude(g)
		Wire.CREATE when g.session == null: _create(g, m)
		Wire.JOIN when g.session == null: _join(g, m)
		Wire.RESUME when g.session == null: _resume(g, m[1])
		Wire.LEAVE when g.session == null: close(g, Wire.E.NONE)
		Wire.CREATE, Wire.JOIN, Wire.RESUME, Wire.HELLO: _rude(g)
		_ when g.session: g.session.hear(g, m)
		_: _rude(g)


static func _recent(a: Array, secs: float, t: float) -> int:
	while not a.is_empty() and t - a[0] > secs:
		a.pop_front()
	return a.size()


## May this address try a code? The general limit never shuts out somebody who has not made a mistake.
func _may_try(g: Guest) -> bool:
	var mine := _recent(_wrong.get(g.who, []), 60.0, now)
	return mine < TRIES and (mine == 0 or _recent(_all_wrong, 60.0, now) < ALL_TRIES)


func _mistake(g: Guest, why: int) -> void:
	_wrong.get_or_add(g.who, []).append(now)
	_all_wrong.append(now)
	_refuse(g, why)


func _create(g: Guest, m: Array) -> void:
	if draining:
		_refuse(g, Wire.E.CLOSING)
	elif not _may_try(g):
		_refuse(g, Wire.E.SLOW_DOWN)
	elif conf.require_host_access_code and not crypto.constant_time_compare(_access, digest(m[1].strip_edges().to_utf8_buffer())):
		_mistake(g, Wire.E.ACCESS)
	elif _recent(_opened.get_or_add(g.who, []), 600.0, now) >= OPENINGS:
		_refuse(g, Wire.E.SLOW_DOWN)
	elif sessions.size() >= int(conf.max_sessions):
		_refuse(g, Wire.E.BUSY)
	else:
		_opened[g.who].append(now)
		var s := Session.new()
		s.hall = self
		s.tag = crypto.generate_random_bytes(4).hex_encode()
		s.name = "S" + s.tag
		sessions.append(s)
		add_child(s)
		note("info", "session_created", {"session": s.tag})
		s.take(g, m)
		s.new_invite()


func _join(g: Guest, m: Array) -> void:
	if not _may_try(g):
		_refuse(g, Wire.E.SLOW_DOWN)
		return
	var d := digest(Wire.tidy(m[1]).to_ascii_buffer())
	var found: Session = null
	for s in sessions:                                     # all of them, always: how long it takes says nothing
		if not s.invite.is_empty() and crypto.constant_time_compare(s.invite, d):
			found = s
	if found == null or found.state == Session.S.CLOSED:
		_mistake(g, Wire.E.INVITATION)
	elif found.world:
		_refuse(g, Wire.E.STARTED)
	elif found.full():
		_refuse(g, Wire.E.FULL)
	else:
		found.take(g, m)


func _resume(g: Guest, token: PackedByteArray) -> void:
	if token.size() == 32 and _may_try(g):
		for s in sessions:
			var seat := s.owner_of(token)
			if seat:
				s.resume(seat, g)
				return
	_mistake(g, Wire.E.GONE)
