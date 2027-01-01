class_name Save
## The staff archive: a small database with every player of this computer, plus the options of the computer itself.
## options (volume, screen, last address) live in save.cfg; people live in save_staff.cfg, one record each: who, career, records, service, seen.
## Nothing here ever leaves the computer, except the name, which the colleagues of an online game can read.
const PATH := "user://save.cfg"
const MOST := 4                                # people on one computer
const LONGEST := 16                            # letters in a name
const PERSONAL := ["character", "weapon"]      # options that belong to the person, not to the computer
## Things shown once to each person: id -> only for newcomers. Ask with due(), then call mark().
const ONCE := {"story": true, "training": true}
const EDITION := {"training": 1}      # raise it when a new edition deserves to be offered to newcomers again

## Tests and bots do not write.
static var off: bool:
	get: return _state().off
	set(v): _state().off = v


## Kept in the engine, not in static variables: Godot may initialise those again when it loads other scripts, and "off" would be lost.
static func _state() -> Dictionary:
	if not Engine.has_meta("save"):
		use(PATH)
	return Engine.get_meta("save")


## Tests: read and write other files.
static func use(other: String) -> void:
	Engine.set_meta("save", {"off": false, "path": other, "file": null, "staff": null, "touched": {}})


static func paths() -> PackedStringArray:
	var p: String = _state().path
	return [p, p.get_basename() + "_staff.cfg"]


## Forgets what is in memory: the next question reads the files again. (Not "reload": every script already has one, and that one would answer.)
static func forget() -> void:
	_state().file = null
	_state().staff = null


# ---------- files ----------
static func file() -> ConfigFile:
	var s := _state()
	if s.file == null:
		s.file = _load(paths()[0])
	return s.file


static func staff() -> ConfigFile:
	var s := _state()
	if s.staff == null:
		s.staff = _load(paths()[1])
		if s.staff.get_sections().is_empty():
			_inherit(s.staff)
	return s.staff


## A damaged or missing file is replaced by the copy of the time before.
static func _load(path: String) -> ConfigFile:
	var f := ConfigFile.new()
	if off:
		return f
	if f.load(path) != OK or f.get_sections().is_empty():
		f = ConfigFile.new()
		if FileAccess.file_exists(path + ".bak") and f.load(path + ".bak") != OK:
			f = ConfigFile.new()
	return f


## Writes beside the old file and then swaps them: a crash in the middle never leaves half an archive.
static func _store(f: ConfigFile, path: String) -> void:
	var real := ProjectSettings.globalize_path(path)
	if f.save(path + ".new") != OK:
		push_warning("the archive could not be written: " + path)
		return
	var good := ConfigFile.new()
	if good.load(path) == OK and not good.get_sections().is_empty():      # a damaged file never replaces the good copy
		if FileAccess.file_exists(path + ".bak"):
			DirAccess.remove_absolute(real + ".bak")
		DirAccess.rename_absolute(real, real + ".bak")
	elif FileAccess.file_exists(path):
		DirAccess.remove_absolute(real)
	DirAccess.rename_absolute(real + ".new", real)


static func write() -> void:
	if off:
		return
	_store(file(), paths()[0])
	var s := _state()
	var now := staff()
	var disk := _load(paths()[1])                    # another window of the game may have written in the meantime: only our people are replaced
	for who: int in s.touched:
		_copy(now, disk, "%d." % who)
	disk.set_value("archive", "active", active())
	s.staff = disk
	s.touched = {}
	_store(disk, paths()[1])


static func _copy(from: ConfigFile, to: ConfigFile, start: String) -> void:
	for sec in to.get_sections():
		if sec.begins_with(start):
			to.erase_section(sec)
	for sec in from.get_sections():
		if sec.begins_with(start):
			for k in from.get_section_keys(sec):
				to.set_value(sec, k, from.get_value(sec, k))


## Before the archive there was one nameless player in save.cfg: they become the first person, and only the name is missing.
static func _inherit(to: ConfigFile) -> void:
	var old := file()
	if not old.has_section("profile") and not old.has_section("records"):
		return
	for k: String in ["points", "benefits"]:
		to.set_value("1.career", k, old.get_value("profile", k, 0 if k == "points" else []))
	if old.has_section("records"):
		for k in old.get_section_keys("records"):
			to.set_value("1.records", k, old.get_value("records", k))
	for k: String in PERSONAL:
		if old.has_section_key("options", k):
			to.set_value("1.career", k, old.get_value("options", k))
	if old.get_value("options", "story_seen", false):
		to.set_value("1.seen", "story", 1)
	to.set_value("1.who", "name", "")
	_state().touched[1] = true
	to.set_value("archive", "active", 1)


# ---------- people ----------
static func people() -> Array[int]:
	var all: Array[int] = []
	for i in range(1, MOST + 1):
		if staff().has_section("%d.who" % i):
			all.append(i)
	return all


## Who is playing. With an empty archive it is the first place, which is filled as soon as something is written.
static func active() -> int:
	var a := _int(staff().get_value("archive", "active", 0))
	var all := people()
	return a if all.has(a) else (all[0] if not all.is_empty() else 1)


static func read(part: String, k: String, d: Variant, who := 0) -> Variant:
	return staff().get_value("%d.%s" % [who if who > 0 else active(), part], k, d)


static func _put(part: String, k: String, v: Variant) -> void:
	var a := active()
	if not staff().has_section("%d.who" % a):
		staff().set_value("%d.who" % a, "name", "")
	staff().set_value("%d.%s" % [a, part], k, v)
	_state().touched[a] = true


## A name fit to be shown everywhere, on other people's screens too: one line, no markup, not too long.
static func clean(text: Variant) -> String:
	var t := ""
	for c in str(text).left(200):
		var n := c.unicode_at(0)
		if n >= 32 and n != 127 and not (n >= 0x80 and n < 0xA0) and not (n >= 0x200B and n <= 0x200F) and not (n >= 0x2028 and n <= 0x202E) and not (n >= 0x2060 and n <= 0x206F) and n != 0xFEFF and not c in "[]":
			t += c
	while t.contains("  "):
		t = t.replace("  ", " ")
	return t.strip_edges().left(LONGEST).strip_edges()


static func name_of(who := 0) -> String:
	return clean(read("who", "name", "", who))


## locale: only for somebody who had neither a name nor a language.
static func rename(text: String, locale := "") -> void:
	if clean(text) != "":
		_put("who", "name", clean(text))
		if locale != "":
			_put("who", "language", L10n.normalize(locale))
		write()


## The language of a person; English if they never chose, or if what is written makes no sense. It never goes to a server.
static func language(who := 0) -> String:
	return L10n.normalize(read("who", "language", "", who))


## False for people of before the game spoke other languages: they are asked once (main.gd).
static func has_language(who := 0) -> bool:
	return L10n.supported(read("who", "language", "", who))


static func set_language(locale: String) -> void:
	_put("who", "language", L10n.normalize(locale))
	write()


## Signs on a new person and makes them the active one. 0 if there is no place left or no name.
static func hire(text: String, locale := "en") -> int:
	if not off:
		_state().staff = null                        # the places taken by another window count too
	var all := people()
	if clean(text) == "" or all.size() >= MOST:
		return 0
	var i := 1
	while all.has(i):
		i += 1
	staff().set_value("%d.who" % i, "name", clean(text))
	staff().set_value("%d.who" % i, "language", L10n.normalize(locale))
	staff().set_value("%d.who" % i, "since", int(Time.get_unix_time_from_system()))
	_state().touched[i] = true
	choose(i)
	return i


static func choose(who: int) -> void:
	if people().has(who):
		staff().set_value("archive", "active", who)
		staff().set_value("%d.who" % who, "last", int(Time.get_unix_time_from_system()))
		_state().touched[who] = true
		write()


static func dismiss(who: int) -> void:
	for s in staff().get_sections():
		if s.begins_with("%d." % who):
			staff().erase_section(s)
	_state().touched[who] = true
	if staff().get_value("archive", "active", 0) == who:
		staff().set_value("archive", "active", active())
	write()


# ---------- newcomers and things shown once ----------
## Has never brought a run to its end, nor cleared a floor. Whoever quits halfway is still new.
static func newcomer() -> bool:
	return num("runs") == 0 and num("floors") == 0 and points() == 0


static func seen(id: String) -> bool:
	return _int(read("seen", _edition(id), 0)) > 0


## Remembers when: skipped or watched, it is not offered again.
static func mark(id: String) -> void:
	if not seen(id):
		_put("seen", _edition(id), maxi(1, int(Time.get_unix_time_from_system())))
		write()


static func _edition(id: String) -> String:
	return "%s_%d" % [id, EDITION[id]] if EDITION.has(id) else id


## The module of the training where this person stopped, and where they go on from.
static func reached() -> int:
	return _int(read("seen", "module", 0))


static func reach(module: int) -> void:
	_put("seen", "module", module)
	write()


## Should it be offered to this person now?
static func due(id: String) -> bool:
	return ONCE.has(id) and not off and not seen(id) and (newcomer() or not ONCE[id])


# ---------- records ----------
static func _int(v: Variant) -> int:
	return maxi(0, int(v)) if (v is int or v is float and is_finite(v)) else 0


static func num(k: String, who := 0) -> int:
	return _int(read("records", k, 0, who))


static func add(k: String, n: int) -> void:
	_put("records", k, num(k) + n)


static func best(k: String, n: int) -> void:
	_put("records", k, maxi(num(k), n))


## How many times each character and weapon has been taken to the end of a floor: "marine", "smg"...
static func serve(id: String) -> void:
	_put("service", id, _int(read("service", id, 0)) + 1)


## The most used among these, "" if none.
static func favourite(ids: Array) -> String:
	var top := ""
	for id: String in ids:
		if _int(read("service", id, 0)) > (_int(read("service", top, 0)) if top != "" else 0):
			top = id
	return top


# ---------- career ----------
static func points(who := 0) -> int:
	return _int(read("career", "points", 0, who))


static func add_points(n: int) -> void:
	_put("career", "points", points() + maxi(0, n))
	write()


## Levels taken in each branch. A damaged or impossible selection counts as none.
static func benefits() -> Array:
	var b: Variant = read("career", "benefits", [])
	return b.duplicate() if b is Array and Balance.valid_benefits(b, points()) else [0, 0, 0, 0]


static func set_benefits(b: Array) -> void:
	if Balance.valid_benefits(b, points()):
		_put("career", "benefits", b.duplicate())
		write()


static func rank(who := 0) -> String:
	return Balance.title(Balance.rank(points(who)))


# ---------- options ----------
static func option(k: String, d: Variant) -> Variant:
	return read("career", k, d) if k in PERSONAL else file().get_value("options", k, d)


static func set_option(k: String, v: Variant) -> void:
	if k in PERSONAL:
		_put("career", k, v)
	else:
		file().set_value("options", k, v)
	write()


# ---------- texts ----------
static func summary() -> String:
	if newcomer():
		return L10n.text("save.first_day", {"rank": rank()})
	return "   |   ".join([rank(), L10n.plural("unit.points", points()), L10n.text("register.best_floor", {"n": num("best_floor")}), L10n.text("save.zombies", {"n": L10n.num(num("zombies"))}),
		L10n.text("save.roof", {"n": num("escapes")})])
