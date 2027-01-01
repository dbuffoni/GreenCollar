class_name Controls
## Every command of the game in one place: which keys and buttons give it, when it counts, and how it is written on screen.
## A binding is a short text: "key:69" (physical key), "mouse:1", "joy:0", "axis:5:1" (axis and side). The rest of the game only knows the names of the actions.
## Saved in Save.option("controls"), on this computer only.
const VERSION := 1
const KEYS := "keys"               # the two devices: each has its own list
const PAD := "pad"
const PER := 2                     # bindings for each action and device
const HOLD := 0.30                 # seconds: shorter is a tap, longer opens the wheel of signals
const ZONE := [5, 45]              # aim dead zone, percent

## in: moments in which the action counts. Two actions may share a key only if they never count at the same moment.
## free: hands empty; held: holding furniture; target: aiming an item or treating; prep: barricading. must: it can never be left without a key.
const LIST: Array[Dictionary] = [
	{"id": "up", "in": ["free", "held", "target"], "must": true, "keys": ["key:87", "key:4194320"], "pad": ["axis:1:-1"]},
	{"id": "down", "in": ["free", "held", "target"], "must": true, "keys": ["key:83", "key:4194322"], "pad": ["axis:1:1"]},
	{"id": "left", "in": ["free", "held", "target"], "must": true, "keys": ["key:65", "key:4194319"], "pad": ["axis:0:-1"]},
	{"id": "right", "in": ["free", "held", "target"], "must": true, "keys": ["key:68", "key:4194321"], "pad": ["axis:0:1"]},
	{"id": "aim_up", "in": ["free", "held", "target"], "only": PAD, "must": true, "keys": [], "pad": ["axis:3:-1"]},
	{"id": "aim_down", "in": ["free", "held", "target"], "only": PAD, "must": true, "keys": [], "pad": ["axis:3:1"]},
	{"id": "aim_left", "in": ["free", "held", "target"], "only": PAD, "must": true, "keys": [], "pad": ["axis:2:-1"]},
	{"id": "aim_right", "in": ["free", "held", "target"], "only": PAD, "must": true, "keys": [], "pad": ["axis:2:1"]},
	{"id": "fire", "in": ["free", "target"], "must": true, "keys": ["mouse:1"], "pad": ["axis:5:1"]},
	{"id": "sprint", "in": ["free", "target"], "keys": ["key:4194325"], "pad": ["joy:9"], "classic": ["joy:7"]},
	{"id": "use", "in": ["free", "held", "target"], "must": true, "keys": ["key:69"], "pad": ["joy:0"]},
	{"id": "reload", "in": ["free"], "must": true, "keys": ["key:82"], "pad": ["joy:2"]},
	{"id": "rotate", "in": ["held"], "must": true, "keys": ["key:82"], "pad": ["joy:2"]},
	{"id": "kick", "in": ["free", "held"], "must": true, "keys": ["key:70"], "pad": ["joy:1"], "classic": ["joy:3"]},
	{"id": "trap", "in": ["free", "target"], "must": true, "keys": ["mouse:2", "key:71"], "pad": ["axis:4:1"]},
	{"id": "cancel", "in": ["target"], "must": true, "keys": ["key:4194305"], "pad": ["joy:1"]},
	{"id": "next_trap", "in": ["free", "held", "target"], "must": true, "keys": ["key:84"], "pad": ["joy:3"], "classic": ["joy:12"]},
	{"id": "slot1", "in": ["free", "held", "target"], "only": KEYS, "keys": ["key:49"], "pad": []},
	{"id": "slot2", "in": ["free", "held", "target"], "only": KEYS, "keys": ["key:50"], "pad": []},
	{"id": "slot3", "in": ["free", "held", "target"], "only": KEYS, "keys": ["key:51"], "pad": []},
	{"id": "ability", "in": ["free", "target"], "must": true, "keys": ["key:32"], "pad": ["joy:10"], "classic": ["joy:11"]},
	{"id": "cam_left", "in": ["free", "held", "target"], "keys": ["key:81"], "pad": ["joy:13"], "classic": ["joy:9"]},
	{"id": "cam_right", "in": ["free", "held", "target"], "keys": ["key:67"], "pad": ["joy:14"], "classic": ["joy:10"]},
	{"id": "zoom_in", "in": ["free", "held", "target"], "keys": ["mouse:4"], "pad": ["joy:11"], "classic": []},
	{"id": "zoom_out", "in": ["free", "held", "target"], "keys": ["mouse:5"], "pad": ["joy:12"], "classic": []},
	{"id": "ready", "in": ["free", "held", "target"], "must": true, "keys": ["key:4194309", "key:4194310"], "pad": ["joy:8"], "classic": ["joy:13"]},
	{"id": "team", "in": ["free", "held", "target"], "keys": ["key:4194306"], "pad": ["joy:4"], "classic": ["joy:14"]},
	{"id": "ping", "in": ["free", "held", "target"], "keys": ["mouse:3"], "pad": []},
	{"id": "help", "in": ["free", "held", "target"], "keys": ["key:72", "key:4194332"], "pad": [], "classic": ["joy:4"]},
	{"id": "pause", "in": ["free", "held"], "must": true, "keys": ["key:4194305"], "pad": ["joy:6"]},
]
const RESERVED := ["key:4194334", "key:4194335", "key:4194336", "key:4194337", "key:4194343", "key:4194328", "key:4194326", "key:4194327"]      # F3 to F6, F12, Alt, Control, system key
## Names of the buttons for each family of controllers, by number: what is printed on them, or a text of key.* for what is not a word of the maker.
const BUTTONS := {
	"xbox": ["A", "B", "X", "Y", "View", "Guide", "Menu", "L3", "R3", "LB", "RB", "pad_up", "pad_down", "pad_left", "pad_right"],
	"playstation": ["cross", "circle", "square", "triangle", "Create", "PS", "Options", "L3", "R3", "L1", "R1", "pad_up", "pad_down", "pad_left", "pad_right"],
	"generic": ["south", "east", "west", "north", "Select", "Home", "Start", "L3", "R3", "L1", "R1", "pad_up", "pad_down", "pad_left", "pad_right"],
}
const TRIGGERS := {"xbox": ["LT", "RT"], "playstation": ["L2", "R2"], "generic": ["L2", "R2"]}
## Keys with a word on them, which changes with the language of whoever plays. Letters and signs are what is printed on this keyboard.
const KEYCAPS := {KEY_ESCAPE: "esc", KEY_SPACE: "space", KEY_ENTER: "enter", KEY_KP_ENTER: "kp_enter", KEY_TAB: "tab", KEY_SHIFT: "shift", KEY_BACKSPACE: "backspace", KEY_DELETE: "delete",
	KEY_INSERT: "insert", KEY_HOME: "home", KEY_END: "end", KEY_PAGEUP: "page_up", KEY_PAGEDOWN: "page_down", KEY_CAPSLOCK: "caps", KEY_UP: "up", KEY_DOWN: "down", KEY_LEFT: "left", KEY_RIGHT: "right"}
const FAMILIES := ["auto", "keyboard", "xbox", "playstation", "generic"]

static var _now := {}                 # {"keys": {action: [bindings]}, "pad": {...}}
static var _stale := {}               # action -> frame: held since before a menu closed, it needs a new press
static var device := 0                # the controller last used
static var opts := {}                 # the other options of this page, read once


# ---------- start, save ----------
static func start() -> void:
	for d: Array in [["ui_accept", JOY_BUTTON_A], ["ui_cancel", JOY_BUTTON_B]]:      # Godot gives the menus the stick, but no button to confirm
		var ev := InputEventJoypadButton.new()
		ev.button_index = d[1]
		ev.device = -1
		if not InputMap.action_has_event(d[0], ev):
			InputMap.action_add_event(d[0], ev)
	var saved: Variant = Save.option("controls", {})
	adopt(saved if saved is Dictionary else {})


## What is written in the file, made safe: unknown actions and broken bindings are dropped, whatever is missing comes from the standard layout.
static func adopt(saved: Dictionary) -> void:
	var old: bool = int(saved.get("v", 0)) > VERSION or not saved.get("v", 0) is int
	_now = {KEYS: standard(KEYS), PAD: standard(PAD, str(saved.get("preset", "action")))}
	for dev: String in [KEYS, PAD]:
		var mine: Variant = saved.get(dev, {})
		if old or not mine is Dictionary:
			continue
		for a: Dictionary in LIST:
			if mine.get(a.id) is Array and a.get("only", dev) == dev:
				var good: Array = mine[a.id].filter(func(b: Variant) -> bool: return b is String and valid(dev, b)).slice(0, PER)
				if not good.is_empty() or not a.has("must"):
					_now[dev][a.id] = good
		if not clashes(dev).is_empty():                 # edited by hand, or an action of a later version took the key: better a layout that works
			_now[dev] = standard(dev)
	opts = {"toggle": bool(saved.get("toggle", false)), "zone": clampi(int(saved.get("zone", 35)), ZONE[0], ZONE[1]), "curve": clampi(int(saved.get("curve", 100)), 50, 200),
		"hints": bool(saved.get("hints", true)), "rumble": bool(saved.get("rumble", true)), "glyphs": saved.get("glyphs", "auto") if saved.get("glyphs", "auto") in FAMILIES else "auto"}
	_register()


static func store() -> void:
	var out := {"v": VERSION, KEYS: _now[KEYS].duplicate(true), PAD: _now[PAD].duplicate(true), "preset": preset()}
	out.merge(opts)
	Save.set_option("controls", out)


static func set_opt(k: String, v: Variant) -> void:
	opts[k] = v
	store()


static func _register() -> void:
	for a: Dictionary in LIST:
		if InputMap.has_action(a.id):
			InputMap.action_erase_events(a.id)
		else:
			InputMap.add_action(a.id, 0.25)
		for dev: String in [KEYS, PAD]:
			for b: String in _now[dev][a.id]:
				InputMap.action_add_event(a.id, event(b))


# ---------- layouts ----------
static func entry(id: String) -> Dictionary:
	for a: Dictionary in LIST:
		if a.id == id:
			return a
	return {}


static func standard(dev: String, kind := "action") -> Dictionary:
	var out := {}
	for a: Dictionary in LIST:
		out[a.id] = (a.classic if dev == PAD and kind == "classic" and a.has("classic") else a[dev]).duplicate()
	return out


## "action", "classic" or "custom".
static func preset() -> String:
	for k: String in ["action", "classic"]:
		if str(_now[PAD]) == str(standard(PAD, k)):
			return k
	return "custom"


static func use_preset(kind: String) -> void:
	_now[PAD] = standard(PAD, kind)
	_register()
	store()


static func reset(dev: String) -> void:
	_now[dev] = standard(dev)
	_register()
	store()


static func bound(dev: String, id: String) -> Array:
	return _now.get(dev, {}).get(id, [])


# ---------- bindings ----------
static func event(b: String) -> InputEvent:
	var p := b.split(":")
	var ev: InputEvent
	match p[0]:
		"key":
			ev = InputEventKey.new()
			ev.physical_keycode = int(p[1]) as Key
		"mouse":
			ev = InputEventMouseButton.new()
			ev.button_index = int(p[1]) as MouseButton
		"joy":
			ev = InputEventJoypadButton.new()
			ev.button_index = int(p[1]) as JoyButton
		"axis":
			ev = InputEventJoypadMotion.new()
			ev.axis = int(p[1]) as JoyAxis
			ev.axis_value = float(p[2])
	ev.device = -1
	return ev


## The binding for what was just pressed, "" if it is not one. Axes only once they are pushed well beyond drift.
static func read(dev: String, e: InputEvent) -> String:
	if dev == KEYS:
		if e is InputEventKey and e.pressed and not e.echo:
			return "key:%d" % (e.physical_keycode if e.physical_keycode != 0 else e.keycode)
		if e is InputEventMouseButton and e.pressed:
			return "mouse:%d" % e.button_index
	elif e is InputEventJoypadButton and e.pressed:
		return "joy:%d" % e.button_index
	elif e is InputEventJoypadMotion and absf(e.axis_value) > 0.7:
		return "axis:%d:%d" % [e.axis, int(signf(e.axis_value))]
	return ""


static func valid(dev: String, b: String) -> bool:
	var p := b.split(":")
	if b in RESERVED or p.size() < 2 or not p[1].is_valid_int() or int(p[1]) < 0:
		return false
	match p[0]:
		"key": return dev == KEYS and p.size() == 2 and int(p[1]) > 0
		"mouse": return dev == KEYS and p.size() == 2 and int(p[1]) in range(1, 10)
		"joy": return dev == PAD and p.size() == 2 and int(p[1]) < JOY_BUTTON_MAX and int(p[1]) != JOY_BUTTON_GUIDE
		"axis": return dev == PAD and p.size() == 3 and p[2] in ["1", "-1"] and int(p[1]) < JOY_AXIS_MAX
	return false


static func meet(a: String, b: String) -> bool:
	return entry(a)["in"].any(func(k: String) -> bool: return k in entry(b)["in"])


## The action that already has this binding at the same moment, "" if it is free.
static func clash(dev: String, id: String, b: String) -> String:
	for a: Dictionary in LIST:
		if a.id != id and b in bound(dev, a.id) and meet(a.id, id):
			return a.id
	return ""


static func clashes(dev: String) -> Array:
	var out := []
	for a: Dictionary in LIST:
		for b: String in bound(dev, a.id):
			if clash(dev, a.id, b) != "":
				out.append([a.id, b])
	return out


## Gives an action a new key in place k. swap: whoever had it takes the old one. False if that would leave something without a key or in conflict.
static func bind(dev: String, id: String, k: int, b: String, swap := false) -> bool:
	if not valid(dev, b) or entry(id).get("only", dev) != dev:
		return false
	var before: Dictionary = _now[dev].duplicate(true)
	var mine: Array = _now[dev][id]
	if b in mine:
		return mine.find(b) == k
	var old: String = mine[k] if k < mine.size() else ""
	while true:
		var other := clash(dev, id, b)
		if other == "":
			break
		if not swap:
			_now[dev] = before
			return false
		var theirs: Array = _now[dev][other]
		var at := theirs.find(b)
		if old != "" and not old in theirs:
			theirs[at] = old
		else:
			theirs.remove_at(at)
		if theirs.is_empty() and entry(other).has("must"):
			_now[dev] = before
			return false
	if k < mine.size():
		mine[k] = b
	else:
		mine.append(b)
	if not clashes(dev).is_empty():
		_now[dev] = before
		return false
	_register()
	store()
	return true


static func can_clear(dev: String, id: String) -> bool:
	return bound(dev, id).size() > (1 if entry(id).has("must") else 0)


static func clear(dev: String, id: String, k: int) -> bool:
	if not can_clear(dev, id) or k >= bound(dev, id).size():
		return false
	_now[dev][id].remove_at(k)
	_register()
	store()
	return true


# ---------- on screen ----------
## Which family of names the controller wants.
static func family() -> String:
	if opts.get("glyphs", "auto") in ["xbox", "playstation", "generic"]:
		return opts.glyphs
	if Input.get_connected_joypads().is_empty():
		return "xbox"
	return family_of(Input.get_joy_name(device if device in Input.get_connected_joypads() else Input.get_connected_joypads()[0]))


static func family_of(called: String) -> String:
	var n := called.to_lower()
	for k: String in ["playstation", "dualsense", "dualshock", "sony", "ps3", "ps4", "ps5"]:
		if k in n:
			return "playstation"
	for k: String in ["xbox", "x-box", "xinput", "360", "steam"]:
		if k in n:
			return "xbox"
	return "generic"


static func label(b: String) -> String:
	var p := b.split(":")
	match p[0]:
		"key":
			var code := int(p[1]) as Key
			if DisplayServer.get_name() != "headless" and code < KEY_SPECIAL:      # the letter printed on this keyboard, not on an American one
				var here := DisplayServer.keyboard_get_keycode_from_physical(code)
				code = here if here != KEY_NONE else code
			return L10n.text("key.%s" % KEYCAPS[code]) if KEYCAPS.has(code) else OS.get_keycode_string(code)
		"mouse":
			var n := int(p[1])
			return L10n.text("key.mouse%d" % n) if n <= 5 else L10n.text("key.mouse_n", {"n": n - 4 if n >= 8 else n})      # the side buttons are 8 and 9 for the engine, 4 and 5 for people
		"joy":
			var l: Array = BUTTONS[family()]
			var name: String = l[int(p[1])] if int(p[1]) < l.size() else ""
			return L10n.text("key.button_n", {"n": p[1]}) if name == "" else name if name[0] == name[0].to_upper() else L10n.text("key." + name)
		"axis":
			if int(p[1]) >= 4:
				return TRIGGERS[family()][int(p[1]) - 4] if int(p[1]) < 6 else L10n.text("key.axis_n", {"n": p[1]})
			return L10n.text("key.stick%s_%d" % [p[1], int(p[2] == "1")])
	return "?"


static func pad_shown() -> bool:
	match opts.get("glyphs", "auto"):
		"keyboard": return false
		"auto": return Ui.pad
	return true


## How this action is given right now, with the hands in use. "" if it has no key on that device.
static func glyph(id: String, dev := "") -> String:
	if dev == "":
		dev = PAD if pad_shown() else KEYS
	if id in ["move", "aim"]:
		if dev == KEYS and id == "aim":
			return L10n.text("key.mouse")
		var four: Array = ["up", "left", "down", "right"].map(func(d: String) -> String: return ("aim_" if id == "aim" else "") + d)
		var all: Array = four.map(func(d: String) -> String: return label(bound(dev, d)[0]))
		if dev == PAD:
			var axes: Array = four.map(func(d: String) -> int: return int(bound(dev, d)[0].get_slice(":", 1)) / 2 if bound(dev, d)[0].begins_with("axis:") else -1)
			return L10n.text("key.stick_left" if axes[0] == 0 else "key.stick_right") if axes[0] in [0, 1] and axes.count(axes[0]) == 4 else " ".join(all)
		return "".join(all) if all.all(func(t: String) -> bool: return t.length() == 1) else " ".join(all)
	if id == "ping" and dev == PAD and bound(PAD, "ping").is_empty() and not bound(PAD, "team").is_empty():
		return L10n.text("key.hold", {"key": label(bound(PAD, "team")[0])})
	var b := bound(dev, id)
	return label(b[0]) if not b.is_empty() else ""


## Every key of an action, for the handbook.
static func all_of(id: String, dev: String) -> String:
	if id in ["move", "aim"] or id == "ping" and dev == PAD:
		return glyph(id, dev)
	var b: Array = bound(dev, id).map(func(x: String) -> String: return label(x))
	return L10n.text("key.or", {"a": b[0], "b": b[1]}) if b.size() == 2 else "".join(b)


# ---------- reading the hands ----------
## Whoever is playing now: the hints follow the last thing really touched, not a drifting stick or a mouse that trembles.
static func notice(e: InputEvent) -> void:
	if e is InputEventKey or e is InputEventMouseButton or e is InputEventMouseMotion and e.relative.length() > 3.0:
		Ui.pad = false
	elif e is InputEventJoypadButton or e is InputEventJoypadMotion and absf(e.axis_value) > 0.5:
		Ui.pad = true
		device = e.device


## From here on whatever is being held counts only after it has been let go: a menu has closed, an aim was called off.
static func settle(only: Array = []) -> void:
	for a: Dictionary in LIST:
		if (only.is_empty() or a.id in only) and Input.is_action_pressed(a.id) and not (a.id in ["up", "down", "left", "right"] or a.id.begins_with("aim_")):
			_stale[a.id] = Engine.get_process_frames()


## The window lost the keyboard, or the controller was unplugged: nothing stays pressed.
static func let_go() -> void:
	for a: Dictionary in LIST:
		if Input.is_action_pressed(a.id):
			Input.action_release(a.id)


static func _fresh(id: String) -> bool:
	if _stale.has(id) and (not Input.is_action_pressed(id) or Input.is_action_just_pressed(id) and Engine.get_process_frames() > _stale[id]):
		_stale.erase(id)
	return not _stale.has(id)


static func down(id: String) -> bool:
	return _fresh(id) and Input.is_action_pressed(id)


static func just(id: String) -> bool:
	return _fresh(id) and Input.is_action_just_pressed(id)


static func up(id: String) -> bool:
	var was := not _stale.has(id)
	return _fresh(id) and was and Input.is_action_just_released(id)


## The aiming stick, dead zone and curve applied: length from 0 to 1, zero inside the dead zone.
static func aim() -> Vector2:
	var v := Vector2(Input.get_action_raw_strength("aim_right") - Input.get_action_raw_strength("aim_left"), Input.get_action_raw_strength("aim_down") - Input.get_action_raw_strength("aim_up"))
	return shape(v, opts.zone / 100.0, opts.curve / 100.0)


## response above 1 reaches far sooner, below 1 later; the full tilt is always the full range.
static func shape(v: Vector2, zone: float, response: float) -> Vector2:
	var l := minf(v.length(), 1.0)
	if l <= zone:
		return Vector2.ZERO
	return v.normalized() * maxf(pow((l - zone) / (1.0 - zone), 1.0 / response), 0.02)


static func rumble(weak: float, strong: float, secs: float) -> void:
	if opts.get("rumble", true) and Ui.pad and DisplayServer.get_name() != "headless":
		Input.start_joy_vibration(device, weak, strong, secs)
