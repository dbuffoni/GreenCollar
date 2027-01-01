class_name Wire
## What travels between a computer and the dedicated server outside the game itself: who one is, rooms, invitations, errors. The game keeps its own calls (World), carried by Tube.
## Every message: one byte for the kind, then its fields in the order of FORM. Nothing else is accepted: wrong length, unknown kind or a text too long and the message does not exist.
## The protocol is described in docs/online.md. Raise VERSION whenever something here, or a call of the game, changes.
const VERSION := 1
const PORT := 7777
enum { HELLO, WELCOME, CREATE, JOIN, RESUME, SEATED, ROSTER, DRESS, READY, START, BEGIN, OVER, KICK, ROTATE, INVITE, LEAVE, ERROR, PING, PONG }
## s text, i whole number (4 bytes), b small number (1 byte), x bytes (up to 64 KB, towards the client only; 64 bytes the other way)
const FORM := {HELLO: "is", WELCOME: "sb", CREATE: "ssbbix", JOIN: "ssbbix", RESUME: "x", SEATED: "bx", ROSTER: "x", DRESS: "bbix", READY: "b", START: "", BEGIN: "b",
	OVER: "", KICK: "b", ROTATE: "", INVITE: "s", LEAVE: "", ERROR: "b", PING: "i", PONG: "ii"}
## What a client may say.
const ASKS := [HELLO, CREATE, JOIN, RESUME, DRESS, READY, START, KICK, ROTATE, LEAVE, PING]
const TEXT := 64
const SHORT := 64

## ENet channels: each one is ordered by itself, so a lost snapshot never holds up an order.
enum { CONTROL, SURE, STATE, LOOSE, CHANNELS }

enum E { NONE, VERSION_MISMATCH, ACCESS, INVITATION, FULL, STARTED, BUSY, SLOW_DOWN, KICKED, GONE, CLOSING, UNREADY, IDLE }
## What people read. Details stay in the log of the server.
const SAID := {
	E.VERSION_MISMATCH: "Version mismatch", E.ACCESS: "That is not the access code of this server", E.INVITATION: "Invalid or expired invitation", E.FULL: "Lobby full",
	E.STARTED: "Shift already started", E.BUSY: "The server has no room for another shift", E.SLOW_DOWN: "Too many attempts: wait a minute", E.KICKED: "The supervisor has let you go",
	E.GONE: "Connection lost", E.CLOSING: "Server restarting", E.UNREADY: "Not everyone is ready",
	E.IDLE: "The lobby closed: nobody started a shift",
}

const ALPHABET := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"      # 32 signs, without I, O, 0 and 1


static func pack(kind: int, a: Array = []) -> PackedByteArray:
	var b := StreamPeerBuffer.new()
	b.put_u8(kind)
	var form: String = FORM[kind]
	for i in form.length():
		match form[i]:
			"s":
				var t := str(a[i]).left(TEXT).to_utf8_buffer()
				b.put_u8(mini(t.size(), 255))
				b.put_data(t.slice(0, 255))
			"i": b.put_32(a[i])
			"b": b.put_u8(a[i])
			"x":
				b.put_u16((a[i] as PackedByteArray).size())
				b.put_data(a[i])
	return b.data_array


## [kind, fields...], or [] if it is not a message. asked: it comes from a client, with the shorter limits.
static func unpack(d: PackedByteArray, asked := false) -> Array:
	if d.is_empty() or not FORM.has(d[0]) or asked and not d[0] in ASKS:
		return []
	var out := [int(d[0])]
	var at := 1
	for c: String in FORM[d[0]]:
		var n := 0
		match c:
			"b", "i":
				n = 1 if c == "b" else 4
				if at + n > d.size():
					return []
				out.append(d[at] if c == "b" else d.decode_s32(at))
			"s":
				if at >= d.size() or at + 1 + d[at] > d.size():
					return []
				n = 1 + d[at]
				var raw := d.slice(at + 1, at + n)
				if not _legible(raw):
					return []
				var t := raw.get_string_from_utf8()
				if t.length() > TEXT or t.is_empty() != raw.is_empty():
					return []
				out.append(t)
			"x":
				if at + 2 > d.size() or at + 2 + d.decode_u16(at) > d.size():
					return []
				n = 2 + d.decode_u16(at)
				if asked and n - 2 > SHORT:
					return []
				out.append(d.slice(at + 2, at + n))
		at += n
	return out if at == d.size() else []


## Well-formed UTF-8 and nothing that does not print: the engine would write a line in the log for every mistake, and somebody could fill a disk with them.
static func _legible(b: PackedByteArray) -> bool:
	var left := 0
	for i in b.size():
		var x := b[i]
		if left > 0:
			if x & 0xC0 != 0x80 or b[i - 1] == 0xE0 and x < 0xA0 or b[i - 1] == 0xED and x > 0x9F or b[i - 1] == 0xF0 and x < 0x90 or b[i - 1] == 0xF4 and x > 0x8F:
				return false
			left -= 1
		elif x < 32 or x == 127 or x > 127 and x < 0xC2 or x > 0xF4:
			return false
		else:
			left = 0 if x < 128 else 1 if x < 0xE0 else 2 if x < 0xF0 else 3
	return left == 0


## "gc 7kq4-m2xw" and "7KQ4M2XW" are the same invitation. "" if it cannot be one.
static func tidy(code: String) -> String:
	var c := code.to_upper().replace(" ", "").replace("-", "")
	if c.length() == 10 and c.begins_with("GC"):
		c = c.substr(2)
	if c.length() != 8:
		return ""
	for x in c:
		if not x in ALPHABET:
			return ""
	return c


static func shown(code: String) -> String:
	return "GC-%s-%s" % [code.left(4), code.substr(4)] if code.length() == 8 else ""


## The game on both sides must speak the same language: the calls of the scripts count, not the name of the version.
static func build() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "dev"))
