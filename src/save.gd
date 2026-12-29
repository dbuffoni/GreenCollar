class_name Save
## This player's profile, records and options, on this computer only.
const PATH := "user://save.cfg"

## Tests and bots do not write.
static var off: bool:
	get: return _state().off
	set(v): _state().off = v


## Kept in the engine, not in static variables: Godot may initialise those again when it loads other scripts, and "off" would be lost.
static func _state() -> Dictionary:
	if not Engine.has_meta("save"):
		Engine.set_meta("save", {"off": false, "path": PATH, "file": null})
	return Engine.get_meta("save")


static func file() -> ConfigFile:
	var s := _state()
	if s.file == null:
		s.file = ConfigFile.new()
		if not s.off:
			s.file.load(s.path)
	return s.file


## Tests: read and write another file.
static func use(other: String) -> void:
	Engine.set_meta("save", {"off": false, "path": other, "file": null})


## Forget what is in memory: the next question reads the file again.
static func reload() -> void:
	_state().file = null


static func num(k: String) -> int:
	return int(file().get_value("records", k, 0))


static func add(k: String, n: int) -> void:
	file().set_value("records", k, num(k) + n)


static func best(k: String, n: int) -> void:
	file().set_value("records", k, maxi(num(k), n))


static func points() -> int:
	return maxi(0, int(file().get_value("profile", "points", 0)))


static func add_points(n: int) -> void:
	file().set_value("profile", "points", points() + maxi(0, n))
	write()


## Levels taken in each branch. A damaged or impossible selection counts as none.
static func benefits() -> Array:
	var b: Variant = file().get_value("profile", "benefits", [])
	return b.duplicate() if b is Array and Balance.valid_benefits(b, points()) else [0, 0, 0, 0]


static func set_benefits(b: Array) -> void:
	if Balance.valid_benefits(b, points()):
		file().set_value("profile", "benefits", b.duplicate())
		write()


static func option(k: String, d: Variant) -> Variant:
	return file().get_value("options", k, d)


static func set_option(k: String, v: Variant) -> void:
	file().set_value("options", k, v)
	write()


static func write() -> void:
	if not off:
		file().save(_state().path)


static func rank() -> String:
	return Balance.RANKS[Balance.rank(points())][1]


static func summary() -> String:
	if num("runs") == 0 and points() == 0:
		return "First day at work: %s" % rank()
	return "%s   |   %s points   |   best floor %d   |   zombies %s   |   roof reached %d" % [rank(), Balance.num(points()), num("best_floor"), Balance.num(num("zombies")), num("escapes")]
