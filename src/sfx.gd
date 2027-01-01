class_name Sfx
extends Node3D
## Game sounds. Sfx.at() at a point, Sfx.ui() without a position, Sfx.hold() continuous: lasts while somebody keeps calling it.
## A sound missing from assets/sfx is simply silent. Sounds come from AssetPipeline (build_sfx.py), gc_own from tools/make_sounds.py, see README.
const GROUPS := ["gc_weapons", "gc_zombies", "gc_world", "gc_staff", "gc_own"]
const VOICES := 40
## sound -> [volume in dB, shortest gap between two starts in s, voices at once]. The others: DEFAULT.
const DEFAULT := [0.0, 0.05, 4]
const MIX := {
	"revolver": [1.0, 0.03, 4], "pistol": [-1.0, 0.03, 4], "shotgun": [2.0, 0.03, 3], "rifle": [-2.0, 0.03, 6], "smg": [-4.0, 0.03, 6],
	"dbarrel": [3.0, 0.03, 3], "sniper": [3.0, 0.03, 3], "lmg": [-2.0, 0.03, 6], "nailgun": [-4.0, 0.03, 5], "tesla": [-3.0, 0.05, 3],
	"explosion": [5.0, 0.08, 3], "shells": [-16.0, 0.12, 3], "dry": [-10.0, 0.2, 1], "swing": [-6.0, 0.05, 3],
	"hit_flesh": [-8.0, 0.05, 4], "melee_hit": [-2.0, 0.05, 3], "hit_wall": [-11.0, 0.05, 3], "hit_metal": [-11.0, 0.05, 3], "hit_wood": [-11.0, 0.05, 3],
	"groan": [-9.0, 0.35, 4], "snarl": [-7.0, 0.35, 3], "attack": [-5.0, 0.25, 3], "die": [-7.0, 0.1, 4], "brute": [-3.0, 0.8, 2],
	"scream": [2.0, 0.5, 2], "boss": [5.0, 1.0, 1], "burst": [0.0, 0.1, 3], "body_fall": [-10.0, 0.12, 3],
	"beat_wood": [-5.0, 0.16, 3], "beat_metal": [-5.0, 0.16, 3], "beat_soft": [-7.0, 0.16, 3], "door_bang": [-4.0, 0.22, 4], "door_break": [4.0, 0.1, 2],
	"break_wood": [2.0, 0.1, 3], "break_metal": [2.0, 0.1, 3], "break_plastic": [0.0, 0.1, 3], "topple": [4.0, 0.1, 2],
	"glass_crack": [-6.0, 0.1, 2], "glass_break": [-2.0, 0.1, 3],
	"step": [-17.0, 0.1, 4], "pickup": [-8.0, 0.1, 2], "place": [-7.0, 0.1, 2], "tacks": [-9.0, 0.15, 2], "splash": [-12.0, 0.2, 2],
	"shock": [-4.0, 0.15, 3], "blades": [-6.0, 0.2, 2], "laser": [-7.0, 0.12, 3], "decoy": [-3.0, 0.5, 2], "hurt": [-4.0, 0.4, 2],
	"retch": [-1.0, 0.3, 2], "vomit": [0.0, 0.1, 2], "leap": [-4.0, 0.15, 3], "sabotage": [-3.0, 0.3, 2], "cut": [0.0, 0.1, 2], "grab": [1.0, 0.1, 2], "lift": [0.0, 0.1, 2],
	"ring": [2.0, 0.3, 2], "soda": [0.0, 0.1, 2], "sticky": [-14.0, 0.09, 2], "beam": [-5.0, 0.2, 1], "stamp": [2.0, 0.1, 2], "suck": [1.0, 0.1, 2], "rise": [-3.0, 0.1, 3],
	"kick": [-5.0, 0.1, 3], "kick_body": [-2.0, 0.08, 3], "kick_thud": [1.0, 0.08, 3], "bandage": [-6.0, 0.3, 2], "treated": [-7.0, 0.2, 2], "dispense": [-1.0, 0.3, 2], "ping": [-9.0, 0.1, 2],
	"click": [-8.0, 0.03, 2], "card": [-6.0, 0.03, 2], "alarm": [-5.0, 1.0, 1], "elevator": [-6.0, 1.0, 1], "exit": [-3.0, 1.0, 1],
}
## Continuous sounds, in dB. The same ones that are .ogg in the package.
const LOOPS := {"flamer": 2.0, "extinguisher": 0.0, "drag_wood": 0.0, "drag_metal": 0.0, "drag_wheels": -3.0, "fire": 1.0, "horde": 0.0, "heart": 6.0, "office": 0.0}
## Non-violent mode (Fx.gentle): what is heard instead. "" = nothing.
const MILD := {"hit_flesh": "beat_soft", "melee_hit": "beat_soft", "burst": "soda", "die": "", "cut": "swing", "retch": "", "vomit": "splash"}

static var me: Sfx
static var count := {}                 # sound -> how many times it started (tests)
var _streams := {}
var _voices: Array[AudioStreamPlayer3D] = []
var _flat: Array[AudioStreamPlayer] = []
var _last := {}                        # sound -> instant of the last start
var _held := {}                        # key -> {node, db, until}
var _ear := AudioListener3D.new()
var _now := 0.0


func _ready() -> void:
	me = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	for d: Array in [["Room", "Master"], ["Interface", "Master"]]:
		if AudioServer.get_bus_index(d[0]) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, d[0])
			AudioServer.set_bus_send(AudioServer.bus_count - 1, d[1])
			if d[0] == "Room":                    # short reverb: carpeted offices
				var r := AudioEffectReverb.new()
				r.room_size = 0.35
				r.damping = 0.75
				r.wet = 0.12
				r.dry = 0.95
				AudioServer.add_bus_effect(AudioServer.bus_count - 1, r)
	if AudioServer.get_bus_effect_count(0) == 0:    # many weapons together: the total does not distort
		var lim := AudioEffectHardLimiter.new()
		lim.ceiling_db = -0.5
		AudioServer.add_bus_effect(0, lim)
	for i in VOICES:
		_voices.append(_voice())
	for i in 6:
		var p := AudioStreamPlayer.new()
		p.bus = "Interface"
		add_child(p)
		_flat.append(p)
	add_child(_ear)
	_ear.make_current()
	volume(Save.option("volume", 100))
	for n: String in MIX.keys() + LOOPS.keys():     # all in memory at once: no hitch on the first shot
		stream(n)


func _exit_tree() -> void:
	if me == self:
		me = null


## Before closing the game: stops everything and starts nothing else, so the audio engine releases the sounds.
static func silence() -> void:
	if me == null: return
	var s := me
	me = null
	s.set_process(false)
	for n in s.find_children("*", "", true, false):
		if n is AudioStreamPlayer3D or n is AudioStreamPlayer: n.stop()


func _voice() -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.bus = "Room"
	p.unit_size = 7.0
	p.max_distance = 45.0
	p.max_db = 6.0
	p.panning_strength = 0.7
	p.attenuation_filter_cutoff_hz = 9000.0
	add_child(p)
	return p


static func volume(percent: int) -> void:
	AudioServer.set_bus_mute(0, percent <= 0)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(percent, 1) / 100.0))


func stream(n: String) -> AudioStream:
	if not _streams.has(n):
		_streams[n] = null
		for g: String in GROUPS:
			for x: String in [".tres", ".ogg"]:
				var f := "res://assets/sfx/%s/%s%s" % [g, n, x]
				if ResourceLoader.exists(f):
					_streams[n] = load(f)
	return _streams[n]


## secs: if given, the sound fades and ends within that time.
static func at(n: String, p: Vector3, db := 0.0, pitch := 1.0, secs := 0.0) -> void:
	if me:
		me._at(n, p, db, pitch, secs)


static func at2(n: String, p: Vector2, db := 0.0, pitch := 1.0) -> void:
	at(n, Vector3(p.x, 1.0, p.y), db, pitch)


## In a moment: furniture touching the ground, a falling casing.
static func later(t: float, n: String, p: Vector3, db := 0.0, pitch := 1.0) -> void:
	if me:
		me.get_tree().create_timer(t, false).timeout.connect(func() -> void: at(n, p, db, pitch))


static func has(n: String) -> bool:
	return me != null and me.stream(n) != null


func _ok(n: String) -> bool:
	var m: Array = MIX.get(n, DEFAULT)
	if _now - _last.get(n, -9.0) < m[1]:
		return false
	_last[n] = _now
	count[n] = count.get(n, 0) + 1
	return stream(n) != null


func _at(n: String, p: Vector3, db: float, pitch: float, secs: float) -> void:
	if Fx.gentle and MILD.has(n):
		n = MILD[n]
		if n == "":
			return
	if p.distance_to(_ear.position) > 45.0 or not _ok(n):
		return
	var m: Array = MIX.get(n, DEFAULT)
	var free: AudioStreamPlayer3D = null
	var same: Array[AudioStreamPlayer3D] = []
	for v in _voices:
		if not v.playing:
			free = v
		elif v.get_meta("n") == n:
			same.append(v)
	if same.size() >= m[2] or free == null:         # the oldest voice is cut, of the same sound if that is at its limit
		var pool := same if same.size() >= m[2] else _voices
		for v in pool:
			if free == null or not v in pool or v.get_meta("t") < free.get_meta("t", 0.0) or not free.playing:
				free = v
	free.stream = _streams[n]
	free.position = p
	free.volume_db = m[0] + db
	free.pitch_scale = pitch
	free.set_meta("n", n)
	free.set_meta("t", _now)
	free.set_meta("end", _now + secs if secs > 0.0 else INF)
	free.play()


static func ui(n: String, db := 0.0) -> void:
	if me == null or not me._ok(n):
		return
	for p in me._flat:
		if not p.playing or p == me._flat[-1]:
			p.stream = me._streams[n]
			p.volume_db = MIX.get(n, DEFAULT)[0] + db
			p.play()
			return


## Continuous sound tied to a key (who makes it): must be called again within secs, otherwise it fades.
static func hold(key: String, n: String, p: Vector3, db := 0.0, secs := 0.2) -> void:
	if me:
		me._hold(key, n, p, db, secs)


func _hold(key: String, n: String, p: Vector3, db: float, secs: float) -> void:
	if not _held.has(key):
		if stream(n) == null:
			return
		var v := _voice()
		v.stream = _streams[n]
		v.volume_db = -50.0
		v.play(randf() * _streams[n].get_length())
		count[n] = count.get(n, 0) + 1
		_held[key] = {"node": v}
	var h: Dictionary = _held[key]
	h.node.position = p
	h.db = LOOPS[n] + db
	h.until = _now + secs


## The ears are near the player, turned like the camera: right and left match the screen.
static func listen(p: Vector3, yaw: float) -> void:
	if me:
		me._ear.position = p + Vector3(sin(yaw), 1.0, cos(yaw)) * 2.0
		me._ear.rotation = Vector3(-0.4, yaw, 0)


func _process(dt: float) -> void:
	_now += dt
	_hold("office", "office", _ear.position, 0.0, 0.5)
	for v in _voices:
		if v.playing and _now > v.get_meta("end", INF) - 0.12:
			v.volume_db -= dt * 300.0
			if _now > v.get_meta("end"):
				v.stop()
	for k: String in _held.keys():
		var h: Dictionary = _held[k]
		var on: bool = _now < h.until
		h.node.volume_db = move_toward(h.node.volume_db, h.db if on else -60.0, dt * (260.0 if on else 120.0))
		if not on and h.node.volume_db < -45.0:
			h.node.queue_free()
			_held.erase(k)
