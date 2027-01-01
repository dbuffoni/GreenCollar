class_name Training
extends Node
## Mandatory Employee Training: seven short modules on a floor of its own, always the same. It uses the real game, with World.drill on: no clock, no arrivals, nothing counted.
## A module is a list of steps {say, done, [go], [each], [need]}: what to do, whether it is done, what to prepare, what to keep true meanwhile, actions without which it is skipped.
## Whoever goes down starts the module again. Child of World, named "Training".
signal finished

const SEED := 150                # a hall with an entrance, the exit and the cabinet, all in sight
const HALL := Rect2(0.5, 0.5, 12.5, 9.0)
const MID := Vector2(6.5, 5.5)
const AHEAD := 0.9               # seconds to enjoy a finished step
const MODULES: Array[Dictionary] = [
	{"name": "Office Navigation", "line": "Attendance is mandatory. Direction is appreciated."},
	{"name": "Equipment Familiarisation", "line": "Your emergency revolver is issued without a requisition form."},
	{"name": "Personal Space Policy", "line": "Please maintain a two-metre distance from colleagues."},
	{"name": "Office Rearrangement", "line": "Rearrange the office. Management will not be consulted."},
	{"name": "Stationery Safety", "line": "Company property must be accounted for. Even during an apocalypse."},
	{"name": "Employee Welfare", "line": "First aid is a team responsibility. So is surviving until lunch."},
	{"name": "Emergency Drill", "line": "This is a drill. The zombies have not been informed."},
]

var w: World
var hud: Hud
var module := 0
var step := 0
var steps: Array = []
var _wait := 0.0                 # a finished step is still on screen
var _t := 0.0                    # seconds in this step
var _note := {}                  # what a step wants to remember
var _over := false
var _mark := MeshInstance3D.new()
var _arrow := MeshInstance3D.new()
var _goal := Vector2.INF         # where the marker stands
var _panel: PanelContainer
var _head: Label
var _text: Label
var _foot: Label
var _bar: ProgressBar


func _ready() -> void:
	var ring := TorusMesh.new()                       # a ring on the floor, and an arrow over it
	ring.inner_radius = 0.48
	ring.outer_radius = 0.58
	_mark.mesh = ring
	var cone := CylinderMesh.new()
	cone.top_radius = 0.2
	cone.bottom_radius = 0.0
	cone.height = 0.42
	_arrow.mesh = cone
	_mark.add_child(_arrow)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.25, 1.0, 0.55)
	for n: MeshInstance3D in [_mark, _arrow]:
		n.material_override = m
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mark.visible = false
	add_child(_mark)
	_build()
	begin(clampi(module, 0, MODULES.size() - 1))


func _build() -> void:
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", Hud._pane(Ui.GREEN))
	_panel.custom_minimum_size.x = 760
	hud._play.add_child(_panel)
	hud._place(_panel, Control.PRESET_CENTER_TOP)
	var v := Ui.col(_panel, 7)
	_head = Ui.label(v, "", 18, Ui.GREEN, true)
	_text = Ui.words(v, "", 25)
	_bar = Hud._bar(v, 5)
	_foot = Ui.label(v, "", 17, Ui.MUTED)
	Ui.ghost(_panel)


# ---------- the run of the modules ----------
## A module from its beginning, whatever the last one left behind.
func begin(i: int) -> void:
	module = i
	_over = false
	_clean()
	steps = [_office, _equipment, _space, _furniture, _stationery, _welfare, _emergency][i].call()
	_enter(0)


func again() -> void:
	begin(module)


func _enter(i: int) -> void:
	step = i
	_wait = 0.0
	_t = 0.0
	_goal = Vector2.INF
	_note = {}
	while step < steps.size() and steps[step].has("need") and steps[step].need.any(func(a: String) -> bool: return Ui.key(a) == ""):
		step += 1                                      # nothing is bound to it: nothing to learn
	if step >= steps.size():
		_next()
		return
	if steps[step].has("go"):
		steps[step].go.call()


func _next() -> void:
	if module + 1 < MODULES.size():
		begin(module + 1)
	elif not _over:
		_over = true
		finished.emit()


func _process(dt: float) -> void:
	var p := w.me()
	if _over or p == null or w.room == null:
		return
	_t += dt
	if p.down or not w._vit.has(1):
		begin(module)
		p.say("Nobody is fired. Once more, from the top")
		return
	var s: Dictionary = steps[step]
	if _wait > 0.0:
		_wait -= dt
		if _wait <= 0.0:
			_enter(step + 1)
			return
	else:
		if s.has("each"):
			s.each.call(dt)
		if s.done.call():
			_wait = AHEAD
			Sfx.ui("card")
	_show(steps[step])


func _show(s: Dictionary) -> void:
	_head.text = "MODULE %d OF %d   %s" % [module + 1, MODULES.size(), MODULES[module].name.to_upper()]
	var say: Variant = s.say
	_text.text = "Done." if _wait > 0.0 else tell(say.call() if say is Callable else say)
	_text.add_theme_color_override("font_color", Ui.GREEN if _wait > 0.0 else Ui.PAPER)
	_bar.value = 100.0 * (step + (1.0 if _wait > 0.0 else 0.0)) / steps.size()
	_foot.text = MODULES[module].line
	_mark.visible = _goal != Vector2.INF and _wait <= 0.0
	if _mark.visible:
		_mark.position = Vector3(_goal.x, 0.03, _goal.y)
		_arrow.position.y = 1.0 + (0.0 if Fx.calm else 0.12 * sin(_t * 5.0))


## "{kick}" becomes the key of whoever is reading.
static func tell(t: String) -> String:
	for id: String in ["move", "aim", "fire", "sprint", "use", "reload", "rotate", "kick", "trap", "cancel", "next_trap", "slot1", "slot2", "slot3", "ability", "cam_left", "cam_right", "zoom_in", "zoom_out", "ready", "team", "ping"]:
		if "{%s}" % id in t:
			t = t.replace("{%s}" % id, "[%s]" % Ui.key(id))
	return t


# ---------- tools ----------
## An empty hall, full pockets, nobody around.
func _clean() -> void:
	var p := w.me()
	w.medic.stop_all()
	w.horde.list.clear()
	w.horde.hold = true
	w.hview.clear()
	w.kick.run.clear()
	for i: int in w.items.keys():
		w.rpc("cl_item_gone", i)
	for i: int in w.traps.keys():
		w.rpc("cl_trap_fire", i, true, Vector2.ZERO)
	for id: int in w.room.furn.keys():
		if HALL.grow(0.5).intersects(w.room.area_of(w.room.furn[id])):
			w.rpc("cl_furn_gone", id)
	if w.players.has(2):
		w.rpc("cl_left", 2)
	w.fx.clear()
	w.ready_set.clear()
	w.rpc("cl_phase", World.P.PREP, 0.0, false)
	w.dispenser.cl_cabinet(Dispenser.S.REFILL, 99.0, 40.0)
	w.rpc("cl_perks", 1, {}, -1)
	_health(1, 100.0)
	p.main = DB.weapon("pistol")
	w.arsenal.begin(1)
	p.refill()
	p.active_cd = 0.0
	p._kick_cd = 0.0
	_bag([])
	if not HALL.has_point(p.pos):
		p.teleport(MID)
	p.grab = -1
	hud.fold()


func _bag(all: Array) -> void:
	var b := [[], [], []]
	for i in all.size():
		b[i] = Backpack.item(all[i][0], all[i][1], all[i][2] if all[i].size() > 2 else 1)
	w.backpack.bags[1] = b
	w.backpack.send(1)
	w.me().sel = 0


func _health(q: int, hp: float) -> void:
	w._vit[q].hp = hp
	w._vit[q].down = false
	w._push_vitals()


func _drop(k: String, type: int, at: Vector2) -> void:
	w._new_item(k, type, w.room.nearest_free(at), [])


func _has(k: String, type := -1) -> bool:
	return Backpack.find(w.me().bag, k, type) >= 0


## A clerk who stands there, and does not bite.
func _clerk(at: Vector2, hp := 70.0) -> Horde.Z:
	var z := w.horde.spawn(0, 0)
	z.entry = -1
	z.pos = w.room.nearest_free(at)
	z.hp = hp
	z.speed = 0.0
	z.stun = 9999.0
	z.yaw = atan2(w.me().pos.x - z.pos.x, w.me().pos.y - z.pos.y)
	return z


## Away from the player, but inside the hall.
func _away(far: float) -> Vector2:
	var p := w.me().pos
	var best := MID
	for i in 16:
		var q := p + Vector2.from_angle(i * TAU / 16.0) * far
		if HALL.grow(-1.2).has_point(q) and w.room.ray(p, (q - p).normalized(), far) >= far - 0.1 and q.distance_to(MID) < best.distance_to(MID) + (100.0 if i == 0 else 0.0):
			best = q
	return best


func _furn(type: String, c: Vector2i, rot := 0) -> int:
	w._furn_id += 1
	w.rpc("cl_furn_new", {"id": w._furn_id, "type": type, "c": c, "rot": rot, "toppled": false, "hp": float(DB.FURN[type].hp)})
	return w._furn_id


func _there(far := 0.7) -> bool:
	return w.me().pos.distance_to(_goal) < far


# ---------- 1: moving ----------
func _office() -> Array:
	return [
		{"say": "Walk to the green marker: {move}", "go": func() -> void: _goal = _away(3.0), "done": _there},
		{"say": func() -> String: return "%s {sprint} to run, as far as the next marker" % ("Press" if Controls.opts.toggle else "Hold"), "need": ["sprint"],
			"go": func() -> void: _goal = Vector2(2.0, 8.0) if w.me().pos.distance_to(Vector2(2.0, 8.0)) > 4.0 else Vector2(11.0, 3.0),
			"each": func(dt: float) -> void: _note["run"] = _note.get("run", 0.0) + (dt if w.me().sprinting else 0.0),
			"done": func() -> bool: return _there() and _note.get("run", 0.0) > 0.4},
		{"say": "Look around the corner: turn the view with {cam_left} and {cam_right}", "need": ["cam_left"], "go": func() -> void: _note["yaw"] = w.cam_target,
			"done": func() -> bool: return w.cam_target != _note.yaw},
		{"say": "Look closer, or further: {zoom_in} and {zoom_out}", "need": ["zoom_in"], "go": func() -> void: _note["size"] = w.cam.size,
			"done": func() -> bool: return w.cam.size != _note.size},
		{"say": func() -> String: return "Point somewhere and %s. Colleagues will see your signal" % ("tap {ping} to mark it, or hold it to choose what to say" if Ui.key("ping") != "" else "hold {team}, then choose what to say"), "need": ["team"],
			"done": func() -> bool: return not w.pings.list.is_empty()},
		{"say": "{team} shows how the team is doing. It does not stop the game", "need": ["team"], "go": func() -> void: hud.status.visible = false,
			"done": func() -> bool: return hud.status.visible},
	]


# ---------- 2: weapons and the cabinet ----------
func _equipment() -> Array:
	var target := func(n: int) -> void:
		for i in n:
			_clerk(_away(3.5) + Vector2(i * 1.1, 0), 60.0)
	return [
		{"say": "Aim with {aim} and shoot with {fire}. These volunteers will not move", "go": target.bind(2), "done": func() -> bool: return w.horde.list.is_empty(),
			"each": func(_dt: float) -> void: _stock(6)},
		{"say": "Reload: {reload}", "go": func() -> void: _rounds(4, 40), "done": func() -> bool: return w.me().ammo[w.me().main][0] > 10},
		{"say": "Your main weapon is almost empty. Shoot until nothing comes out", "go": func() -> void: _rounds(4, 0), "done": func() -> bool: return w.me().weapon == 0},
		{"say": "Main weapon empty: the revolver comes out by itself, and never runs out. Try it on this colleague", "go": target.bind(1), "done": func() -> bool: return w.horde.list.is_empty()},
		{"say": "A green light on the cabinet means that a box of ammunition is ready. Walk over it", "go": func() -> void:
				w.dispenser._out()
				_goal = w.room.depot.out,
			"done": func() -> bool: return w.me().weapon == w.me().main},
		{"say": func() -> String: return "Main weapon restored. One box at a time, for the whole team: the next one comes in %d s (on duty, 40 s alone)" % ceili(w.dispenser.left),
			"go": func() -> void: w.dispenser.left = 8.0, "done": func() -> bool: return w.dispenser.state == Dispenser.S.READY or w.dispenser.left > 8.0},      # or already in the pocket of whoever was standing there
	]


func _rounds(mag: int, rest: int) -> void:
	var p := w.me()
	p.reloading = 0.0
	p.ammo[p.main] = [mag, rest]
	w.arsenal.kit[1].ammo = [mag, rest]


## Never out of ammunition while it is not the lesson.
func _stock(least: int) -> void:
	if w.me().left_in(w.me().main) < least:
		_rounds(6, 30)


# ---------- 3: kicking ----------
func _space() -> Array:
	var near := func() -> void:
		if _note.get("z") == null or not w.horde.list.has(_note.z):
			_note["z"] = _clerk(_away(2.6), 9000.0)
			_note["from"] = _note.z.pos
	return [
		{"say": "Go up to the clerk, face them, and kick: {kick}", "go": near, "each": func(_dt: float) -> void: near.call(),
			"done": func() -> bool: return _note.z.pos.distance_to(_note.from) > 1.0 and _note.z.shove_t <= 0.0},
		{"say": func() -> String: return "Two metres, and not a scratch. A kick takes a second to come back: give two more (%d of 2)" % mini(2, _note.get("n", 0)), "go": near,
			"each": func(_dt: float) -> void:
				near.call()
				var on: bool = w.me()._kick_cd > 0.5
				_note["n"] = _note.get("n", 0) + int(on and not _note.get("on", false))
				_note["on"] = on,
			"done": func() -> bool: return _note.get("n", 0) >= 2 and not w.me().kicking()},
	]


# ---------- 4: furniture ----------
func _furniture() -> Array:
	var id := [-1, -1]
	var desk := func() -> Dictionary: return w.room.furn.get(id[0], {})
	return [
		{"say": "Stand next to the desk, face it, and grab it: {use}", "go": func() -> void:
				id[0] = _furn("desk", Vector2i(12, 10))
				if w.me().pos.distance_to(MID) < 2.0:
					w.me().teleport(Vector2(6.75, 7.2)),
			"done": func() -> bool: return w.me().grab == id[0]},
		{"say": "Push it or pull it with {move}", "go": func() -> void: _note["c"] = desk.call().c,
			"done": func() -> bool: return Vector2(desk.call().c - _note.c).length() >= 2.0},
		{"say": func() -> String: return "Rotate it: {rotate}" if w.me().grab >= 0 else "Grab it again with {use}, then rotate it: {rotate}", "go": func() -> void: _note["rot"] = desk.call().rot,
			"done": func() -> bool: return desk.call().rot != _note.rot},
		{"say": "Let go: {use}", "done": func() -> bool: return w.me().grab < 0},
		{"say": "Tall furniture can also be toppled. Stand in front of the cabinet and kick it: {kick}", "go": func() -> void:
				var c := Vector2i(6, 8) if w.me().pos.x > 6.0 else Vector2i(19, 8)
				id[1] = _furn("cabinet", c)
				_goal = w.room.area_of(w.room.furn[id[1]]).get_center() + Vector2(0, 1.0),
			"each": func(_dt: float) -> void:
				if _there(1.2):
					_goal = Vector2.INF,
			"done": func() -> bool: return w.room.furn.get(id[1], {"toppled": true}).toppled},
	]


# ---------- 5: the backpack ----------
func _stationery() -> Array:
	var bat := DB.weapon("bat")
	var axe := DB.weapon("axe")
	var mine := DB.TRAPS.find_custom(func(t: Dictionary) -> bool: return t.id == "mine")
	var refit := func() -> void:
		if not _has("bomb") or not _has("trap"):
			_bag([["bomb", 0], ["trap", mine], ["weapon", bat, 8]])
	return [
		{"say": "You begin every shift with a Stapler Mine. The backpack has three slots, and equal items take one each: walk over the other two", "go": func() -> void:
				_bag([["trap", mine]])
				_drop("trap", mine, _away(2.0))
				_drop("weapon", bat, MID + (MID - w.me().pos).limit_length(1.0) + Vector2(1.6, 1.4)),
			"done": func() -> bool: return Backpack.count(w.me().bag) == 3},
		{"say": func() -> String: return "Choose another slot: {next_trap}" + (", or straight away with {slot1} {slot2} {slot3}" if Ui.key("slot1") != "" and not Controls.pad_shown() else ""), "go": func() -> void: _note["sel"] = w.me().sel,
			"done": func() -> bool: return w.me().sel != _note.sel},
		{"say": "The backpack is full. Select the worn bat, stand on the axe, and exchange them: {use}", "go": func() -> void:
				_bag([["trap", mine], ["trap", mine], ["weapon", bat, 8]])
				_drop("weapon", axe, _away(2.0)),
			"each": func(_dt: float) -> void:
				if not _has("weapon", bat) and not _has("weapon", axe) or Backpack.gap(w.me().bag) >= 0:      # a mine went off by mistake, or stayed on the floor
					_bag([["trap", mine], ["trap", mine], ["weapon", bat, 8]]),
			"done": func() -> bool: return _has("weapon", axe)},
		{"say": "What you leave stays on the floor, as worn as it was. Take the bat back: select the axe and press {use}",
			"done": func() -> bool: return _has("weapon", bat)},
		{"say": "Select the bomb or the mine, hold {trap} to aim, and change your mind: {cancel}", "go": func() -> void: _bag([["bomb", 0], ["trap", mine], ["weapon", bat, 8]]),
			"each": func(_dt: float) -> void:
				var p := w.me()
				var n := Backpack.count(p.bag)
				if _note.get("aim", false) and not p._aim_trap:
					_note["off"] = n == 3
				_note["aim"] = p._aim_trap and p.held_item()[0] != "weapon"
				refit.call(),
			"done": func() -> bool: return _note.get("off", false)},
		{"say": "Now throw the bomb: select it, hold {trap}, aim, let go. The other items stay in their slots", "go": refit, "done": func() -> bool: return not _has("bomb")},
		{"say": "Place the mine, far from the crowd: select it, hold {trap}, let go", "done": func() -> bool: return not _has("trap")},
		{"say": "Select the bat and press {trap} to take it in hand. Then swing it: {fire}", "go": func() -> void:
				if not _has("weapon"):
					_bag([["weapon", bat, 8]]),
			"each": func(_dt: float) -> void:
				if not _has("weapon"):
					_bag([["weapon", bat, 8]]),
			"done": func() -> bool: return w.me().weapon == bat and w.me().ammo[bat][0] < 8},
	]


# ---------- 6: first aid ----------
func _welfare() -> Array:
	var kit := func() -> void:
		if not _has("med"):
			_bag([["med", 0]])
	var hurt := func() -> void:
		if w._vit[1].hp > 75.0:
			_health(1, 55.0)
	var mate := func() -> void:
		if not w.players.has(2):
			w.rpc("cl_spawn", 2, (w.me().hero + 1) % DB.HEROES.size(), [], 1, "Colleague")
			w.players[2].teleport(w.room.nearest_free(_away(2.5)))
			w.players[2].aim_yaw = atan2(w.me().pos.x - w.players[2].pos.x, w.me().pos.y - w.players[2].pos.y)
		_health(2, 40.0)
	var by := func() -> bool: return w.medic.by(2) == 1
	return [
		{"say": "A first aid kit is on the floor. Take it now, even if you feel fine", "go": func() -> void:
				_drop("med", 0, _away(2.2))
				_goal = w.items.values()[-1].pos,
			"done": func() -> bool: return _has("med")},
		{"say": "You have been hurt, for educational purposes. Hold {trap}, let go to start the treatment, then call it off: {cancel}", "go": func() -> void:
				w._hurt(1, 45.0)
				kit.call(),
			"each": func(_dt: float) -> void:
				var on := w.medic.busy(1)
				if _note.get("on", false) and not on:
					_note["off"] = _has("med")
				_note["on"] = on
				hurt.call()
				kit.call(),
			"done": func() -> bool: return _note.get("off", false)},
		{"say": "The kit is still yours. Now do it properly: two and a half seconds, and no blows", "go": func() -> void:
				hurt.call()
				kit.call()
				_note["hp"] = w._vit[1].hp,
			"done": func() -> bool: return w._vit[1].hp > _note.hp + 20.0},
		{"say": "This colleague is hurt too. Go close, aim at them, hold {trap} and let go", "go": func() -> void:
				mate.call()
				kit.call()
				_health(1, 100.0),
			"each": func(_dt: float) -> void:
				if by.call():
					_note["on"] = true
					if w.medic.on[1].t > 1.0 and not _note.get("gone", false):
						_note["gone"] = true
						var c: Player = w.players[2]
						c.net_state(w.room.nearest_free(c.pos + (c.pos - w.me().pos).normalized() * (2.6 if HALL.grow(-2.0).has_point(c.pos) else -3.4)), c.aim_yaw, c.weapon, -1, false, false),
			"done": func() -> bool: return _note.get("gone", false) and not w.medic.busy(1)},
		{"say": "They walked away: too far, and the treatment stops. The kit is not lost. Move closer and try again", "go": kit, "each": func(_dt: float) -> void: kit.call() if w._vit[2].hp < 60.0 else null,
			"done": func() -> bool: return w._vit[2].hp > 60.0},
		{"say": "Now they are on the floor, and no kit will help: stand next to them and hold {use}", "go": func() -> void:
				w._hurt(2, 999.0),
			"done": func() -> bool: return not w._vit[2].down},
		{"say": func() -> String: return "Some reward cards give you an ability. This one is %s: {ability}" % Perks.LIST[w.me().active].name, "go": func() -> void:
				w.rpc("cl_perks", 1, {}, Perks.LIST.find_custom(func(c: Dictionary) -> bool: return c.id == "dash")),
			"done": func() -> bool: return w.me().active_cd > 0.0},
	]


# ---------- 7: everything together ----------
func _emergency() -> Array:
	var door := w.room.entries.find_custom(func(e: Dictionary) -> bool: return HALL.grow(0.6).has_point(e.pos))
	var e: Dictionary = w.room.entries[door]
	return [
		{"say": "They will come through the red entrance. Push some heavy furniture in front of it: {use}, then {move}", "go": func() -> void:
				_goal = e.pos + e.dir * 0.6
				_furn("desk", Vector2i(6, 7))
				_furn("sofa", Vector2i(12, 10))
				_bag([["trap", 1], ["bomb", 0], ["med", 0]]),
			"done": func() -> bool: return w.room.propped(e)},
		{"say": "Say that you are done: {ready}. When the whole team is ready, the siege begins at once", "done": func() -> bool: return w.ready_set.has(1)},
		{"say": func() -> String: return "Five colleagues would like a word. Left: %d" % w.horde.list.size(), "go": func() -> void:
				w.me().grab = -1
				w.horde.hold = false
				w.rpc("cl_phase", World.P.SIEGE, 0.0, false)
				if not w.room.entries[door].open:
					w.rpc("cl_open", door)
				for i in 5:
					w.horde.spawn(0, door),
			"each": func(_dt: float) -> void: _stock(4) if w.dispenser.left > 20.0 and w.me().weapon == 0 and w.me().left_in(0) < 1 else null,
			"done": func() -> bool: return w.horde.list.is_empty()},
		{"say": "The exit is lit. Everyone stands in the square for three seconds, and the shift is over", "go": func() -> void:
				w.horde.hold = true
				w.rpc("cl_phase", World.P.SIEGE, w.phase_t, true)
				_goal = w.room.exit.pos + w.room.exit.dir * 0.8,
			"each": func(dt: float) -> void:
				var was: float = _note.get("in", 0.0)
				_note["in"] = was + dt if w.in_square(w.me().pos) else 0.0
				if (was > 0.0) != (_note["in"] > 0.0):
					w.rpc("cl_leaving", Balance.LEAVE_SECS if was == 0.0 else -1.0),
			"done": func() -> bool: return _note.get("in", 0.0) >= Balance.LEAVE_SECS},
	]
