class_name Player
extends Node3D
## Player. The local one reads controls (or a bot) and decides its own movement; the others are interpolated.

const Props := preload("res://assets/characters/props.gd")
const SPEED := 3.3
const SPRINT := 4.8
const BORE := {"pistol": 0.07, "nailgun": 0.03, "flamer": 0.05, "bat": 0.0, "axe": 0.0}      # height of the barrel above the grip
const R := Room.BODY
const RINGS: Array[Color] = [Color(0.4, 1, 0.6), Color(0.4, 0.7, 1), Color(1, 0.5, 0.35), Color(1, 0.9, 0.3)]      # who is who, even with the same character

var world: World
var peer := 1
var slot := 0                 # place in the team: gives the ring its colour
var hero := 0                 # index in DB.HEROES
var local := false
var bot: Bot
var pos := Vector2.ZERO
var vel := Vector2.ZERO
var _ring: StandardMaterial3D
var _ring_col := Color.WHITE
var held := 0                # zombie holding them
var sacked := 0.0             # seconds during which the horde hunts only them
var aim_yaw := 0.0
var body_yaw := 0.0
var hp := 100.0
var down := false
var revive := 0.0
var weapon := 0
var ammo := {}            # weapon index -> [magazine, reserve]
var main := 1             # weapon chosen for the whole run (Arsenal)
var bag: Array = [[], [], []]      # the places of the backpack (Backpack): [] or [kind, type, uses, number]
var sel := 0              # selected place, empty or not
var in_hand := 0          # number of the melee weapon being held
var special: int:         # first melee weapon in the backpack, -1 = none
	get:
		var i := Backpack.find(bag, "weapon")
		return bag[i][1] if i >= 0 else -1
var benefits: Array = []  # levels taken in each branch (Balance.BENEFITS)
var perks := {}           # card index -> copies
var active := -1          # active ability (card index)
var active_cd := 0.0
var adren := 0.0
var offer: Array[int] = []      # reward cards on the table: card index, or -1 - category if face down
var revealed := -1        # the card just taken
var swap := false         # it is an ability and there is already one: keep or swap?
var espresso := 0.0       # the Triple Espresso card; adren is the milder one from kill streaks
var _dash := 0.0
var surge := 0.0          # Quarterly Results: seconds without pauses
var _swing := 0.0           # swing under way: the torso sweeps from right to left
var _dash_dir := Vector2.ZERO
var msg := ""
var msg_t := 0.0
var _ask_t := 0.0
var cooldown := 0.0
var _burst := 0              # shots still to fire in the burst
var _spin := 0.0             # machine gun spin, 0..1
var reloading := 0.0
var grab := -1
var using := false
var sprinting := false
var hover := -1
var stats := {"shots": 0, "moves": 0}
var _next_push := 0.0
var _turn_t := 0.0                  # a turn asked for while the furniture is still moving waits this long
var _tpos := Vector2.ZERO
var _tree: AnimationTree
var _aim: AimModifier
var _model: Node3D
var _gun: Node3D
var _form := false        # the weapon in hand shows its final form
var _gun_id := -1
var _fingers: Node                  # fingers closed on the weapon
var _hands: GripModifier
var _feet: StepModifier
var badge := ""                     # the name of whoever is playing; empty = the number of the intern
var _pace := Vector2.ZERO           # speed of the body along with the furniture
var _beat := 0                      # steps already heard while moving furniture
var _stance: StanceModifier
var _left: SkeletonModifier3D
var _hold := {}                     # grip: {id, n (normal of the face), rel (from the furniture's centre), t}
var _moving := 0.0                  # the furniture moved a moment ago
var _push_dir := 1.0                # 1 pushes, -1 pulls
var _kick_t := 0.0                  # seconds left before the foot is back down
var _kick_cd := 0.0
var _kick_yaw := 0.0
var _asked := 0                     # number of the last request that must not be served twice
var aided := -1                     # aiming a first aid kit: who it would go to
var _settle := 0.0                 # time to get into the new pose even when still
var _shift := Vector2.ZERO          # offset of the body from the game position while holding furniture
var _families := {}                 # families of push animations available
var recoil := 0.0
var _upper := 1.0
var _send := 0.0
var _anim := ""
var ghost: MeshInstance3D
var _aim_trap := false        # choosing where to put the trap
var _full := "alive"
var _reload_on := false
var _reload_len := {}
var _act := ""              # full-body gesture under way (trap, dodge, getting up)
var _act_t := 0.0
var _run := false           # running, when one press is enough
var _none_t := 0.0
var _down_t := 0.0
## gesture -> [animation, speed, time on screen]
const ACTS := {"death": ["death", 1.8, 0.0], "down_idle": ["x/down_idle", 1.0, 0.0], "get_up": ["x/get_up", 2.4, 1.1],
	"place": ["x/place_trap", 2.8, 0.9], "revive": ["x/revive", 1.0, 0.0], "dodge": ["x/dodge", 3.6, 0.5],
	"spin": ["x/spin", 1.8, 0.5]}
var line: MeshInstance3D       # red, only while a colleague is in the way of the shot
var _box := BoxMesh.new()
var _disc := CylinderMesh.new()
var _slung := false
var _turning := false        # standing, the feet are stepping round towards the aim
var _askew := 0.0            # seconds the torso has been twisted away from the feet
var _stride := 0.0           # distance covered since the last step
var _raise := 0.0
var _clip_speed := {}


func _ready() -> void:
	refill()
	slot = maxi(0, world.players.size() - 1) % RINGS.size()
	var body: String = "res://assets/characters/" + DB.HEROES[hero].id
	_model = load(body + ".glb").instantiate()
	add_child(_model)
	var ap: AnimationPlayer = _model.find_children("*", "AnimationPlayer", true, false)[0]
	for l in ap.get_animation_library_list():
		ap.remove_animation_library(l)
	var lib: AnimationLibrary = load(body + "_animations.tres").duplicate()
	lib.add_animation("aim", _freeze(lib.get_animation("pistol_shoot"), 1.6))
	ap.add_animation_library("", lib)
	var extra: AnimationLibrary = load(body + "_extra.res").duplicate()
	extra.add_animation("aim2", _freeze(extra.get_animation("rifle_aim"), 1.0))
	ap.add_animation_library("x", extra)
	_measure(ap)
	_build_tree(ap)
	var sk: Skeleton3D = _model.find_children("*", "Skeleton3D", true, false)[0]
	_aim = AimModifier.new()
	_aim.socket = _model.find_child("socket_hand_r", true, false)
	sk.add_child(_aim)
	_stance = StanceModifier.new()
	_stance.socket = _aim.socket
	sk.add_child(_stance)
	_feet = StepModifier.new()
	sk.add_child(_feet)
	_hands = GripModifier.new()
	sk.add_child(_hands)
	_left = Props.Grip.new()                               # fingers of the left hand, which supports long weapons
	_left.side = "Left"
	sk.add_child(_left)
	var ring := MeshInstance3D.new()           # visible even through the crush
	var tm := TorusMesh.new()
	tm.inner_radius = 0.40
	tm.outer_radius = 0.46
	tm.ring_segments = 4
	ring.mesh = tm
	ring.scale.y = 0.1
	ring.position.y = 0.03
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm.no_depth_test = true
	var rc := RINGS[slot]
	rm.albedo_color = Color(rc, 0.75)
	ring.material_override = rm
	_ring = rm
	_ring_col = rm.albedo_color
	add_child(ring)
	var torch := SpotLight3D.new()
	torch.position = Vector3(0, 1.5, 0.35)
	torch.rotation = Vector3(-0.16, PI, 0)
	torch.spot_range = 13.0
	torch.spot_angle = 30.0
	torch.light_energy = 5.0
	torch.light_color = Color(1.0, 0.95, 0.85)
	torch.shadow_enabled = true
	torch.name = "Torch"
	add_child(torch)
	if local:
		ghost = MeshInstance3D.new()
		_box.size = Vector3(1, 0.04, 1)
		_disc.height = 0.03
		_disc.top_radius = 1.0
		_disc.bottom_radius = 1.0
		var gm := StandardMaterial3D.new()
		gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ghost.material_override = gm
		ghost.top_level = true
		add_child(ghost)
		line = MeshInstance3D.new()
		var lm := BoxMesh.new()
		lm.size = Vector3(0.05, 0.02, 1.0)
		line.mesh = lm
		var red: StandardMaterial3D = gm.duplicate()
		red.albedo_color = Color(1.0, 0.08, 0.04, 0.75)
		line.material_override = red
		line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		line.top_level = true
		line.visible = false
		add_child(line)


func refill() -> void:
	ammo = {0: [mag_of(0), -1], main: Arsenal.full(main, mag_of(main))}
	weapon = main
	reloading = 0.0
	bag = [[], [], []]                                     # the host fills it straight away (Backpack.send)
	sel = 0
	set_bag(bag)


## One rule for all bonuses: cards, character and benefits of the same kind add up, then apply to the base value.
func stat(k: String) -> float:
	var s: float = DB.HEROES[hero].mod.get(k, 0.0) + Balance.benefit(benefits, k)
	for i in perks:
		s += Perks.LIST[i].get("mod", {}).get(k, 0.0) * perks[i]
	return s


func left_in(w: int) -> int:
	return ammo[w][0] + ammo[w][1] if ammo.has(w) else 0


func mag_of(w: int) -> int:
	var base: int = DB.WEAPONS[w].mag
	if w == main and world and world.gadgets.level(peer, "golden"):
		base = 4
	return ceili(base * (1.0 + stat("mag")))


func _ability(c: Dictionary) -> void:
	if not c.get("ability", false) or active < 0 or active_cd > 0.0 or grab >= 0 or treating():
		return
	var a: Dictionary = Perks.LIST[active]
	active_cd = a.cd
	if a.id == "dash":
		_dash = 0.2
		act("dodge")
		_dash_dir = c.move.normalized() if c.move.length() > 0.2 else Vector2(sin(aim_yaw), cos(aim_yaw))
	elif a.id == "adren":
		espresso = 8.0
	world.rpc_id(1, "sv_ability", Vector2(sin(aim_yaw), cos(aim_yaw)))


## The host says what the backpack holds. The selection stays where it is, unless its item was used up or the backpack was empty.
func set_bag(b: Array) -> void:
	var had := Backpack.count(bag)
	var gone: bool = not bag[sel].is_empty() and b[sel].is_empty()
	bag = b.duplicate(true)
	if gone or had == 0 and bag[sel].is_empty():
		sel = Backpack.after(bag, sel)
	_arm_melee()


## Rounds of the melee weapon in hand: of that very one, not of another of the same kind.
func _arm_melee() -> void:
	for i in DB.WEAPONS.size():
		if DB.WEAPONS[i].has("melee"):
			ammo.erase(i)
	var k := hand_slot()
	if k >= 0:
		ammo[bag[k][1]] = [bag[k][2], 0]
	else:
		in_hand = 0
	if not ammo.has(weapon):
		weapon = main if left_in(main) > 0 else 0
		cooldown = 0.25


## Place of the melee weapon in hand, -1 if there is none.
func hand_slot() -> int:
	return bag.find_custom(func(e: Array) -> bool: return not e.is_empty() and e[0] == "weapon" and e[3] == in_hand)


## Takes a melee weapon of the backpack in hand, or puts it back.
func wield(k: int) -> void:
	var same: bool = in_hand == bag[k][3] and weapon == bag[k][1]
	reloading = 0.0
	_burst = 0
	_spin = 0.0
	weapon = (main if left_in(main) > 0 else 0) if same else bag[k][1]
	in_hand = 0 if same else bag[k][3]
	_arm_melee()


## The selected item, [] if that place is empty.
func held_item() -> Array:
	return bag[sel]


## Halfway through a kick, or a treatment: the hands are busy.
func kicking() -> bool:
	return _kick_t > 0.0


func treating() -> bool:
	return world.medic.busy(peer)


## Aiming an item, or treating somebody: Esc and B call it off instead of opening the menu.
func occupied() -> bool:
	return _aim_trap or treating()


func reviving() -> bool:
	return using and world.downed_near(self) != null


func say(t: String) -> void:
	msg = t
	msg_t = 2.5


## The server has confirmed the pick-up.
func got(k: String, type: int, _am: Array) -> void:
	if k != "ammo" and not (k == "weapon" and Arsenal.is_main(type)):
		var tip := "%s.%s.tip" % [k, Backpack.data([k, type]).id]
		say(L10n.text("say.item", {"item": Backpack.title([k, type]), "tip": L10n.text(tip)}) if k in ["bomb", "med"] else Backpack.title([k, type]))
		return
	if k == "ammo":
		ammo[main][1] += type                              # back to the main weapon as soon as it is safe: see _rearm
		say(L10n.text("say.ammo", {"weapon": DB.called(main), "n": type}))
		return
	ammo.erase(main)                                       # another main weapon: only in the hit test
	main = type
	ammo[type] = Arsenal.full(type, mag_of(type))
	weapon = type
	reloading = 0.0
	if world.server:
		world.arsenal.begin(peer)
	say(DB.called(type))


## Everything is picked up by walking over it if there is room. With a full backpack, E exchanges the selected item with it: true if E was used for this.
func _pickup(use: bool) -> bool:
	if _ask_t > 0.0 or _aim_trap or treating() or kicking():
		return false
	var all := world.items_near(pos)
	for i: int in all:
		var it: Dictionary = world.items[i]
		if it.kind == "ammo" and left_in(main) >= Arsenal.most(main) or it.kind == "weapon" and Arsenal.is_main(it.type) and (it.type == main or not use):
			continue
		if it.kind != "ammo" and not (it.kind == "weapon" and Arsenal.is_main(it.type)):
			if Backpack.gap(bag) < 0 or it.from == peer and (world.clock < it.until or not it.away and not use):      # what one has just put down stays down
				continue
		_ask_t = 0.4
		world.rpc_id(1, "sv_take", i)
		return use
	var i := swap_near()
	if not use or i < 0:
		return false
	_ask_t = 0.4
	_asked += 1
	world.backpack.rpc_id(1, "sv_exchange", i, sel, bag[sel][3], _asked)
	return true


## The item that could take the place of the selected one, -1 if there is none or there is still room.
func swap_near() -> int:
	if Backpack.gap(bag) >= 0 or grab >= 0 or down or treating() or kicking() or _aim_trap:
		return -1
	for i: int in world.items_near(pos):
		var it: Dictionary = world.items[i]
		if it.kind != "ammo" and not (it.kind == "weapon" and Arsenal.is_main(it.type)) and not (it.from == peer and world.clock < it.until):
			return i
	return -1


static func _freeze(src: Animation, t: float) -> Animation:
	var a := Animation.new()
	a.length = 1.0
	a.loop_mode = Animation.LOOP_LINEAR
	for i in src.get_track_count():
		var ty := src.track_get_type(i)
		if ty != Animation.TYPE_ROTATION_3D:
			continue
		var k := a.add_track(ty)
		a.track_set_path(k, src.track_get_path(i))
		a.rotation_track_insert_key(k, 0.0, src.rotation_track_interpolate(i, t))
	return a


func _node(bt: AnimationNodeBlendTree, id: String, anim: String) -> void:
	var n := AnimationNodeAnimation.new()
	n.animation = anim
	bt.add_node(id, n)


func _switch(bt: AnimationNodeBlendTree, id: String, inputs: Array, fade: float) -> void:
	var t := AnimationNodeTransition.new()
	t.input_count = inputs.size()
	t.xfade_time = fade
	bt.add_node(id, t)
	for i in inputs.size():
		t.set_input_name(i, inputs[i])
		t.set_input_reset(i, true)


static func legs(bone: String) -> bool:
	return bone in ["Hips", "Root"] or bone.ends_with("Leg") or bone.ends_with("Shin") or bone.contains("Foot") or bone.contains("Toe")


## Legs (loco) -> aiming torso (up) -> reload on the torso only (rel) -> first aid (care) -> kick (boot) -> full-body gestures (full).
func _build_tree(ap: AnimationPlayer) -> void:
	var bt := AnimationNodeBlendTree.new()
	var loco := {"pistol_idle": "pistol_idle", "walk": "walk", "run": "run", "rifle_run": "x/rifle_run", "push": "x/push"}
	for k: String in _families:
		loco["push_" + k] = "x/push_" + k
		loco["pull_" + k] = "x/pull_" + k
	_switch(bt, "loco", loco.keys(), 0.18)
	for k: String in loco:
		_node(bt, "l_" + k, loco[k])
		bt.connect_node("loco", loco.keys().find(k), "l_" + k)
	bt.add_node("ts", AnimationNodeTimeScale.new())
	bt.connect_node("ts", 0, "loco")
	_switch(bt, "aim", ["one", "two"], 0.15)
	_node(bt, "aim1", "aim")
	_node(bt, "aim2", "x/aim2")
	bt.connect_node("aim", 0, "aim1")
	bt.connect_node("aim", 1, "aim2")
	var up := AnimationNodeBlend2.new()
	var rel := AnimationNodeOneShot.new()
	rel.fadein_time = 0.15
	rel.fadeout_time = 0.2
	for n: AnimationNode in [up, rel]:
		n.filter_enabled = true
		var src := ap.get_animation("aim")
		for i in src.get_track_count():
			var p := src.track_get_path(i)
			var b := String(p.get_concatenated_subnames())
			if not legs(b):
				n.set_filter_path(p, true)
	bt.add_node("up", up)
	bt.connect_node("up", 0, "ts")
	bt.connect_node("up", 1, "aim")
	bt.add_node("rel", rel)
	_switch(bt, "reload", ["one", "two"], 0.0)
	_node(bt, "rel1", "pistol_reload")
	_node(bt, "rel2", "x/rifle_reload")
	bt.connect_node("reload", 0, "rel1")
	bt.connect_node("reload", 1, "rel2")
	_reload_len = {"one": ap.get_animation("pistol_reload").length, "two": ap.get_animation("x/rifle_reload").length}
	bt.add_node("rts", AnimationNodeTimeScale.new())
	bt.connect_node("rts", 0, "reload")
	bt.connect_node("rel", 0, "up")
	bt.connect_node("rel", 1, "rts")
	var care := AnimationNodeOneShot.new()               # first aid: arms and torso, the legs may walk
	care.fadein_time = 0.25
	care.fadeout_time = 0.25
	var boot := AnimationNodeOneShot.new()               # the kick: hips and legs, the arms keep the weapon close
	boot.fadein_time = 0.05
	boot.fadeout_time = 0.14
	for n: AnimationNode in [care, boot]:
		n.filter_enabled = true
		var src := ap.get_animation("x/heal_self" if n == care else "x/kick")
		for i in src.get_track_count():
			if legs(String(src.track_get_path(i).get_concatenated_subnames())) == (n == boot):
				n.set_filter_path(src.track_get_path(i), true)
	bt.add_node("care", care)
	_switch(bt, "aid", ["self", "mate"], 0.0)
	_node(bt, "aid1", "x/heal_self")
	_node(bt, "aid2", "x/heal_mate")
	bt.connect_node("aid", 0, "aid1")
	bt.connect_node("aid", 1, "aid2")
	bt.connect_node("care", 0, "rel")
	bt.connect_node("care", 1, "aid")
	bt.add_node("boot", boot)
	_node(bt, "kick", "x/kick")
	bt.connect_node("boot", 0, "care")
	bt.connect_node("boot", 1, "kick")
	_switch(bt, "full", ["alive"] + ACTS.keys(), 0.2)
	bt.connect_node("full", 0, "boot")
	for k: String in ACTS:
		_node(bt, "f_" + k, ACTS[k][0])
		bt.add_node("t_" + k, AnimationNodeTimeScale.new())
		bt.connect_node("t_" + k, 0, "f_" + k)
		bt.connect_node("full", ACTS.keys().find(k) + 1, "t_" + k)
	bt.connect_node("output", 0, "full")
	_tree = AnimationTree.new()
	_tree.tree_root = bt
	_model.add_child(_tree)
	_tree.anim_player = _tree.get_path_to(ap)
	_tree.active = true
	for k: String in ACTS:
		_tree.set("parameters/t_%s/scale" % k, ACTS[k][1])


## Full-body gesture: trap, dodge, getting up.
func act(k: String) -> void:
	if local and k != "get_up":
		world.rpc_id(1, "sv_act", k, reloading)
	if k == "reload":
		return
	_act = k
	_act_t = ACTS[k][2]
	if k == "dodge":
		Sfx.at2("swing", pos)


## The kick begins: the direction no longer changes until the foot is back down.
func boot(yaw: float) -> void:
	_kick_t = Balance.KICK.busy
	_kick_yaw = yaw
	aim_yaw = yaw
	_tree.set("parameters/boot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
	Sfx.at2("kick", pos)


## The host says what the boot found.
func landed(what: int) -> void:
	if not local:
		return
	if what == Kick.HEAVY:
		say(L10n.text("hint.heavy"))
	elif what == Kick.STUCK:
		say(L10n.text("say.no_topple_here" if grab >= 0 and _can_topple(grab) else "say.no_topple"))
	elif what == Kick.TOPPLE and grab >= 0:
		grab = -1


func care(mate: bool) -> void:
	_tree.set("parameters/aid/transition_request", "mate" if mate else "self")
	_tree.set("parameters/care/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)


func care_over() -> void:
	_tree.set("parameters/care/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)


func _two_handed() -> bool:
	var w: Dictionary = DB.WEAPONS[weapon]
	return w.muzzle > 0.4 and w.get("mode", "") != "melee"


func pose_ok() -> bool:
	return not down and _dash <= 0.0


func _pose(dt: float) -> String:
	_act_t -= dt
	if down:
		_down_t += dt
		_act = ""
		return "death" if _down_t < 1.5 else "down_idle"
	if _down_t > 0.0:
		_down_t = 0.0
		act("get_up")
	if _act_t > 0.0 and (_act in ["dodge", "spin"] or vel.length() < 0.5):      # moving interrupts the gesture
		return _act
	_act_t = 0.0
	if vel.length() < 0.3 and reviving():
		return "revive"
	return "alive"


func teleport(p: Vector2) -> void:
	pos = p
	_tpos = p
	grab = -1
	_hold = {}
	_kick_t = 0.0


## Where whoever runs the game knows them to be: on a screen the others slide there a moment later.
func stood() -> Vector2:
	return pos if local else _tpos


## The referee has put them back.
func put_back(at: Vector2) -> void:
	pos = at
	_tpos = at
	grab = -1                                             # what was being held would carry them off again
	_hold = {}
	_dash = 0.0
	vel = Vector2.ZERO


## The real tip of the barrel. If it is too close to a wall the shot starts further back.
func muzzle() -> Vector3:
	var a := Vector3(sin(aim_yaw), 0, cos(aim_yaw))
	var m: float = DB.WEAPONS[weapon].muzzle
	var at := global_position + Vector3(0, 1.38, 0) + a * (0.55 + m)
	if _gun and is_instance_valid(_gun) and _gun.is_inside_tree() and not _slung and _gun_id == weapon and _upper > 0.5:
		at = _gun.global_position - _gun.global_basis.z * m + _gun.global_basis.y * BORE.get(DB.WEAPONS[weapon].id, 0.057)
	var flat := Vector2(at.x, at.z) - pos
	var free := world.room.ray(pos, flat.normalized(), 1.8) - 0.06
	if flat.length() > free:
		at = Vector3(pos.x, at.y, pos.y) + Vector3(flat.x, 0, flat.y).normalized() * maxf(free, 0.2)
	return at


# ---------- local player ----------
func _human() -> Dictionary:
	var c := {"move": Vector2.ZERO, "fire": false, "fire_just": false, "sprint": false, "use": false, "use_just": false, "rotate": false, "kick": false,
		"reload": false, "trap": false, "trap_aim": false, "cancel": false, "ability": false, "aim": aim_yaw, "far": 5.0}
	if world.hushed():                        # a menu is open over an online game
		return c
	var basis2 := world.cam_axes()
	var mv := Input.get_vector("left", "right", "up", "down")
	c.move = (basis2[0] * mv.x + basis2[1] * mv.y).limit_length(1.0)
	c.fire = Controls.down("fire")
	c.fire_just = Controls.just("fire")
	if Controls.opts.toggle:                  # pressed once it lasts until one stops, or shoots
		if Controls.just("sprint"):
			_run = not _run
		_run = _run and mv.length() > 0.2 and not c.fire
	else:
		_run = Controls.down("sprint")
	c.sprint = _run
	c.use = Controls.down("use")
	c.use_just = Controls.just("use")
	c.ability = Controls.just("ability")
	if grab >= 0:                             # the same key reloads and rotates: never both
		c.rotate = Controls.just("rotate")
	else:
		c.reload = Controls.just("reload")
	c.cancel = occupied() and not world.wheel and Controls.just("cancel")
	c.kick = not occupied() and not world.wheel and Controls.just("kick")
	var was := _aim_trap
	c.trap_aim = Controls.down("trap") and not c.cancel
	c.trap = Controls.up("trap") and was and not c.cancel
	if not world.wheel:
		var st := Controls.aim()
		if st != Vector2.ZERO:
			var d: Vector2 = basis2[0] * st.x + basis2[1] * st.y
			c.aim = atan2(d.x, d.y)
			c.far = st.length() * Bombs.REACH
		elif world.mouse_active:
			var d := world.mouse_ground(1.38) - pos
			if d.length() > 0.2:
				c.aim = atan2(d.x, d.y)
				c.far = (world.mouse_ground(0.0) - pos).length()
	if Controls.just("ready") and world.phase == World.P.PREP:
		world.rpc_id(1, "sv_barricaded", not world.ready_set.has(peer))
	if not treating():
		if Controls.just("next_trap"):
			select(Backpack.after(bag, sel))
		for i in Backpack.PLACES:
			if Controls.just("slot%d" % (i + 1)):
				select(i)
	return c


## Another place of the backpack: an aim under way starts again from scratch.
func select(i: int) -> void:
	if i != sel and _aim_trap:
		Controls.settle(["trap"])
		_aim_trap = false
	sel = i


## Calls off the item being aimed, or the treatment. The key still held does nothing more until it is pressed again.
func _call_off() -> void:
	Controls.settle(["trap", "cancel", "kick", "pause"])
	_aim_trap = false
	aided = -1
	if treating():
		world.medic.rpc_id(1, "sv_stop")


func _local(dt: float) -> void:
	cooldown -= dt
	_ask_t -= dt
	msg_t -= dt
	active_cd -= dt
	_kick_cd -= dt
	adren -= dt
	espresso -= dt
	surge -= dt
	var c: Dictionary = bot.think(dt) if bot else _human()
	if down or world.phase >= World.P.CLEAR:
		grab = -1
		vel = Vector2.ZERO
		using = false
		_aim_trap = false
		aided = -1
		ghost.visible = false
		line.visible = false
		if bot and not offer.is_empty():
			world.rpc_id(1, "sv_pick", randi() % offer.size())
			offer = Perks.NONE
		elif bot and swap:
			world.rpc_id(1, "sv_swap", randf() < 0.5)
			swap = false
		elif bot and world.phase == World.P.CLEAR and world.gadgets.shown:
			bot.shop(dt)
		return
	if c.get("cancel", false):
		_call_off()
	var treat := treating()
	if c.kick and _kick_cd <= 0.0 and not treat and not _aim_trap and not reviving() and _dash <= 0.0:
		_kick_cd = Balance.KICK.cool
		_asked += 1
		world.kick.rpc_id(1, "sv_kick", _asked, c.aim, grab)
		boot(c.aim)
	if treat or kicking():
		for k: String in ["fire", "fire_just", "sprint", "use", "use_just", "rotate", "reload", "trap", "trap_aim", "ability"]:
			c[k] = false
		_burst = 0
	aim_yaw = _kick_yaw if kicking() else c.aim
	using = c.use
	if reloading > 0.0 and not kicking():
		reloading -= dt
		if reloading <= 0.0:
			var a: Array = ammo[weapon]
			var need: int = maxi(0, mag_of(weapon) - a[0])
			if a[1] >= 0:
				need = mini(need, a[1])
				a[1] -= need
			a[0] += need
			if weapon == main:
				world.arsenal.rpc_id(1, "sv_reloaded", need)
	_rearm()
	if weapon > 0 and reloading <= 0.0 and left_in(weapon) <= 0:      # empty: the main weapon waits for a box, the others are thrown away
		if weapon == main:
			say(L10n.text("say.dry"))
			weapon = 0
			_burst = 0
			_spin = 0.0
		else:
			say(L10n.text("say.empty" if DB.WEAPONS[weapon].get("mode", "") == "cone" else "say.broke", {"item": DB.called(weapon)}))
			var worn := bag.duplicate(true)
			if hand_slot() >= 0:
				worn[hand_slot()] = []
			set_bag(worn)
		cooldown = 0.25
	if grab < 0 and not reviving() and _pickup(c.use_just):
		c.use_just = false
	hover = world.furn_near(pos, aim_yaw) if grab < 0 else grab
	if grab >= 0 and (held != 0 or not world.room.furn.has(grab)):
		grab = -1
	if c.use_just and world.downed_near(self) == null:
		if grab >= 0:
			grab = -1
		elif hover >= 0:
			_take(hover)
	if grab >= 0 and not kicking():
		if c.rotate:
			_turn_t = maxf(0.45, world.until.get(grab, 0.0) - world.clock + 0.1)      # a long row takes its time
		if _turn_t > 0.0:
			_turn(dt)
		else:
			_push(c.move)
	sprinting = c.sprint and c.move.length() > 0.3 and grab < 0 and not c.fire
	if grab < 0:
		var sp := (SPRINT if sprinting else SPEED) * (1.0 + stat("speed")) * (1.25 if maxf(adren, espresso) > 0.0 else 1.0)
		if cooldown > -0.1:                                   # still shooting
			sp *= DB.WEAPONS[weapon].get("walk", 1.0)
		if kicking():
			sp *= Balance.KICK.walk
		elif treat:
			sp *= Balance.AID.walk if world.medic.on[peer].to == peer else 0.0
		var go := _around_zombies(c.move * sp, dt)
		vel = vel.lerp(go, 1.0 - pow(Staff.SLOPE, dt * 2.2)) if world.staff.slippery(pos) else go      # wet floor is slippery
		if held != 0:
			vel = Vector2.ZERO
			_dash = 0.0
		if _dash > 0.0:
			_dash -= dt
			vel = _dash_dir * 15.0
		if world.room.kind_at(pos) != Room.FREE:
			pos = world.room.nearest_free(pos)
		pos = world.room.slide(pos, vel * dt)
	else:
		vel = Vector2.ZERO
	_ability(c)
	_shoot(c)
	_secondary(c)
	_warn()


## Zombies are bodies: you step around them, not through them.
func _around_zombies(v: Vector2, _dt: float) -> Vector2:
	for z: HordeView.V in world.hview.items.values():
		var d := z.pos - pos
		var m := d.length()
		if m < 0.55 and m > 0.01 and v.dot(d) > 0.0:
			v -= d / m * v.dot(d / m) * 0.8
	return v


## Rounds for the main weapon again: it comes back by itself, as soon as the hands are free and no menu is open.
func _rearm() -> void:
	if weapon == 0 and left_in(main) > 0 and grab < 0 and not (_aim_trap or treating() or kicking() or reviving() or world.hushed()):
		weapon = main
		reloading = 0.0
		cooldown = maxf(cooldown, 0.25)
		say(L10n.text("say.restored"))


# ---------- grabbing furniture ----------
func _can_topple(id: int) -> bool:
	var f: Dictionary = world.room.furn.get(id, {})
	return not f.is_empty() and DB.FURN[f.type].topple and not f.toppled


func _take(id: int) -> bool:
	var h := _hold_for(id, pos)
	if h.is_empty():
		say(L10n.text("say.no_grab"))
		return false
	_hold = h
	grab = id
	_turn_t = 0.0
	var f: Dictionary = world.room.furn[id]
	if f.type == "chair":                                  # chairs are held by the back
		var rot := Room.DIRS.find(Vector2i(-h.n))
		if rot >= 0 and rot != f.rot:
			world.rpc_id(1, "sv_face", id, rot)
	return true


## The furniture was rotated or changed: get back to the right place.
func regrip() -> void:
	if grab >= 0:
		_hold = _hold_for(grab, pos)
		if _hold.is_empty():
			grab = -1


## The best place to hold furniture: facing one side, arms comfortable, touching nothing else.
func _hold_for(id: int, from: Vector2) -> Dictionary:
	var f: Dictionary = world.room.furn.get(id, {})
	if f.is_empty():
		return {}
	var d: Dictionary = DB.FURN[f.type]
	var area := world.room.area_of(f)
	var mid := area.get_center()
	var skin := RoomView.skin(f)                           # real size of the model, not of the cells
	var best := {}
	var bs := 1.5
	for n: Vector2 in [Vector2(0, 1), Vector2(1, 0), Vector2(0, -1), Vector2(-1, 0)]:
		var lat := Vector2(-n.y, n.x)
		var half := absf(area.size.dot(lat)) * 0.5
		var room_side := maxf(0.0, half - minf(half, maxf(d.w, 0.25)))
		var dist := maxf(d.d, absf(area.size.dot(n)) * 0.5 - skin.face(n) + R + 0.01)
		var want := clampf((from - mid).dot(lat), -room_side, room_side)
		for k in [want, 0.0, -room_side, room_side]:
			var rel: Vector2 = n * (skin.face(n) + dist) + lat * k
			var score := (mid + rel).distance_to(from) + absf(k - want) * 0.2
			if score < bs and world.room.fits(mid + rel, R - 0.015) and not world.room.walled(from, mid + rel):
				bs = score
				best = {"id": id, "n": n, "rel": rel, "face": skin.face(n), "lat": k, "t": 0.10, "dist": dist}
	return best


func _family(d: Dictionary, toppled: bool) -> String:
	return "sofa" if toppled else d.anim


## How far to move the body back (or closer) for head, torso and knees to brush the furniture without going in.
func _stand_off(clip: String) -> Vector2:
	var f: Dictionary = world.room.furn.get(grab, {})
	if _hold.is_empty() or f.is_empty() or not _far().has(clip):
		return Vector2.ZERO
	var high: float = 0.5 if f.toppled else RoomView.box_of(f.type).size.y
	var i := 0
	while i < 3 and high > TIERS[i]:
		i += 1
	return _hold.n * (clampf(_far()[clip][i] + 0.03, 0.32, 0.85) - _hold.dist)


func _follow(dt: float) -> void:
	if grab < 0 or _hold.is_empty() or not world.view.furn.has(grab):
		_moving = 0.0
		_pace = Vector2.ZERO
		return
	var c: Vector3 = world.view.furn[grab].position
	var to: Vector2 = Vector2(c.x, c.z) + _hold.rel
	var step := to - pos
	if _hold.t > 0.0:                                     # walks up and takes position
		pos = pos.lerp(to, clampf(dt / _hold.t, 0.0, 1.0))
		_hold.t -= dt
		vel = Vector2.ZERO
		_pace = Vector2.ZERO
		return
	pos = to
	if step.length() > 0.0005:
		_moving = 0.22
		var side: float = step.dot(_hold.n)
		if absf(side) > step.length() * 0.5:
			_push_dir = -1.0 if side > 0.0 else 1.0
		_pace = _pace.lerp(step / maxf(dt, 0.001), 1.0 - exp(-dt * 20.0))
	else:
		_moving -= dt
		if _moving <= 0.0:
			_pace = Vector2.ZERO
	vel = _pace                                           # its own memory: the controls set vel to zero while holding furniture


## This furniture's own push or pull animation.
func _haul() -> String:
	var f: Dictionary = world.room.furn.get(grab, {})
	if f.is_empty():
		return "pistol_idle"
	var n := ("push_" if _push_dir > 0.0 else "pull_") + _family(DB.FURN[f.type], f.toppled)
	return n if _clip_speed.has(n) else "push"


func _place_hands() -> void:
	var f: Dictionary = world.room.furn.get(grab, {})
	if f.is_empty() or not world.view.furn.has(grab):
		return
	var d: Dictionary = DB.FURN[f.type]
	var n: Vector2 = _hold.n
	var lat := Vector2(-n.y, n.x)                          # towards the left of whoever faces the furniture
	var c: Vector3 = world.view.furn[grab].position
	var half: float = RoomView.skin(f).face(lat)
	var w := minf(d.w, half - 0.04)
	var k := clampf(_hold.lat, -(half - w), half - w)
	var h: float = 0.44 if f.toppled else d.hand
	for i in 2:
		var q: Vector2 = n * _hold.face + lat * (k + (w if i == 0 else -w))
		_hands.points[i] = c + Vector3(q.x, h, q.y)
	_hands.out = Vector3(n.x, 0, n.y)
	_hands.over = f.toppled or d.hand < 0.6 and f.type != "plant" or f.type in ["desk", "chair", "sofa", "counter", "table"]


func _sling() -> void:
	var s := _model.find_child("socket_back", true, false) as Node3D
	if _fingers:
		_fingers.set("active", not _slung)
	_gun.get_parent().remove_child(_gun)
	(s if _slung and s else Props.find_socket(_model, "hand_r")).add_child(_gun)
	_gun.transform = Transform3D.IDENTITY
	if _slung and s:                                       # across the back, barrel down
		var up := Basis(Vector3.UP, body_yaw) * Basis(Vector3.BACK, 0.5) * Basis(Vector3.RIGHT, -PI / 2)
		_gun.basis = s.global_basis.orthonormalized().inverse() * up


func _measure(ap: AnimationPlayer) -> void:
	var sk: Skeleton3D = _model.find_children("*", "Skeleton3D", true, false)[0]
	var lib := ap.get_animation_library("x")
	for full: String in lib.get_animation_list():
		if not (full.begins_with("push_") or full.begins_with("pull_")):
			continue
		var an := lib.get_animation(full)
		_clip_speed[full] = absf(an.get_meta("speed", 0.8))
		_families[full.substr(5)] = true
		if _far().has(full):
			continue
		ap.play("x/" + full)
		var far: Array[float] = [0.0, 0.0, 0.0, 0.0]
		for k in 12:
			ap.seek(an.length * k / 12.0, true)
			for b: String in BULK:
				var q := sk.get_bone_global_pose(sk.find_bone(b)).origin
				for i in 4:                                # only what is below the furniture's height counts
					if q.y - BULK[b] < TIERS[i]:
						far[i] = maxf(far[i], q.z + BULK[b])
		_far()[full] = far
		ap.stop()


const TIERS := [0.62, 0.9, 1.2, 9.0]
const BULK := {"Head": 0.14, "Neck1": 0.1, "Chest": 0.17, "Spine2": 0.17, "Hips": 0.15, "LeftShin": 0.09, "RightShin": 0.09, "LeftToeBase": 0.09, "RightToeBase": 0.09}


static var _cache := {}            # per character: clip -> forward reach


func _far() -> Dictionary:
	return _cache.get_or_add(hero, {})


func _turn(dt: float) -> void:
	_turn_t -= dt
	if _turn_t > -dt and world.clock >= world.until.get(grab, 0.0) + 0.01:
		_turn_t = 0.0
		if world.room.rotated_cell(grab).x < 0:
			say(L10n.text("say.no_turn"))
		else:
			world.rpc_id(1, "sv_rotate", grab)
			act("spin")


## Push: one-cell steps requested from the server, each just before the previous one ends. Blocked diagonally, it slides along the obstacle;
## blocked by a wall right next to a doorway, it slips into the doorway.
func _push(mv: Vector2) -> void:
	var now := world.clock
	if mv.length() < 0.4 or now < _next_push or now < world.until.get(grab, 0.0) - World.LEAD + 0.005:
		return
	var a := Vector2i(int(signf(mv.x)), 0)
	var b := Vector2i(0, int(signf(mv.y)))
	if absf(mv.y) > absf(mv.x):
		var swap := a
		a = b
		b = swap
	var opts: Array[Vector2i] = [a]
	if minf(absf(mv.x), absf(mv.y)) > maxf(absf(mv.x), absf(mv.y)) * 0.41:       # within 22 degrees of an axis: straight
		opts = [a + b, a, b]
	elif _at_wall(a):
		opts.append_array([a + Vector2i(a.y, a.x), a - Vector2i(a.y, a.x)])
	_next_push = now + 0.04
	world.rpc_id(1, "sv_push", grab, opts)


## Only walls ahead of the furniture, no other furniture: there may be a doorway one cell to the side.
func _at_wall(d: Vector2i) -> bool:
	var room := world.room
	var r := room.rect_of(room.furn[grab])
	var hit := false
	for y in range(r.position.y + d.y, r.end.y + d.y):
		for x in range(r.position.x + d.x, r.end.x + d.x):
			var c := Vector2i(x, y)
			if not room.inside(c):
				return false
			var i := room.idx(c)
			if room.owner_id[i] >= 0 and room.owner_id[i] != grab:
				return false
			hit = hit or room.kind[i] == Room.WALL
	return hit


## The server accepted the push: the position follows the furniture (_follow).
func slide(_d: Vector2, _dur: float) -> void:
	stats.moves += 1


func _shoot(c: Dictionary) -> void:
	var w := world.gadgets.handling(self)
	var a: Array = ammo[weapon]
	if (c.reload or a[0] == 0) and reloading <= 0.0 and a[0] < mag_of(weapon) and a[1] != 0:
		reloading = w.reload / (1.0 + stat("reload"))
	if c.fire_just and grab < 0 and (reloading > 0.0 or a[0] <= 0):
		Sfx.at2("dry", pos)
	if cooldown < -0.12:                                   # trigger released: the spin drops
		_spin = maxf(0.0, _spin - get_process_delta_time() * 1.6)
	if grab >= 0 or sprinting or reloading > 0.0 or a[0] <= 0:
		_burst = 0
		return
	if cooldown > 0.0 or not (_burst > 0 or (c.fire if w.auto else c.fire_just)):
		return
	a[0] -= 1
	if w.has("melee"):
		if hand_slot() >= 0:
			bag[hand_slot()][2] = a[0]
	var wait: float = w.rate
	if w.has("burst"):
		_burst = (_burst if _burst > 0 else int(w.burst)) - 1
		if _burst > 0:
			wait = w.gap
	if w.has("spin"):
		wait *= lerpf(w.spin, 1.0, _spin)
		_spin = minf(1.0, _spin + 0.075)
	cooldown = maxf(cooldown, -0.02) + wait / (1.0 + stat("rate")) / (2.0 if espresso > 0.0 else 1.6 if adren > 0.0 else 1.0)      # the rest of the frame is not lost
	stats.shots += 1
	var dirs := PackedVector2Array()
	fired(Vector2(sin(aim_yaw), cos(aim_yaw)))
	for i in w.pellets:
		var y: float = aim_yaw + deg_to_rad(randf_range(-w.spread, w.spread))
		dirs.append(Vector2(sin(y), cos(y)))
	world.rpc_id(1, "sv_fire", weapon, pos, dirs, in_hand if w.has("melee") else 0)
	var back := Vector2(sin(aim_yaw), cos(aim_yaw)) * -1.0
	if weapon == main and world.gadgets.level(peer, "exit") and vel.length() > 0.5 and vel.normalized().dot(back) > 0.4 and held == 0:
		_dash_dir = back                               # Early Exit: the recoil throws you away
		_dash = world.gadgets.num(peer, "exit", "far") / 15.0
		Sfx.at2("leap", pos, -4.0)


## The shot goes off: flash, casing and recoil (for team-mates too).
func fired(d: Vector2) -> void:
	var id: String = DB.WEAPONS[weapon].id
	world.fx.shot(id, muzzle(), d)
	if DB.WEAPONS[weapon].get("mode", "") == "melee":
		Sfx.at2("swing", pos)
	elif DB.WEAPONS[weapon].get("mode", "") != "cone":        # continuous jets are kept alive by cl_shot
		Sfx.at(id, muzzle(), 0.0, 1.0 + _spin * 0.06)
	if Fx.GUNS.get(id, {}).has("sh"):
		Sfx.later(0.45, "shells", position)
	var k: float = Fx.GUNS.get(id, {}).get("k", 0.0)
	recoil = minf(recoil + k, 2.2)
	if local:
		world.fx.kick -= d * k * 0.07


## Bat and axe stay raised and come down on the swing.
func _tilt() -> float:
	return StanceModifier.tilt_of(DB.WEAPONS[weapon].id) * (1.0 - sin(clampf(_swing / 0.28, 0.0, 1.0) * PI))


func swing() -> void:
	_swing = 0.28


func trap_cell(type: int) -> Vector2i:
	var s := World.trap_size(type, trap_rot())
	var p := pos + Vector2(sin(aim_yaw), cos(aim_yaw)) * (0.8 + maxi(s.x, s.y) * 0.17)
	return Room.cell_of(p - Vector2(s - Vector2i.ONE) * Room.CELL * 0.5)


## The front of the trap follows the aim, in 90° steps.
func trap_rot() -> int:
	return posmod(roundi(aim_yaw / (PI / 2)), 4)


## Colleagues this shot would hurt.
func in_the_way() -> Array[int]:
	if world.players.size() < 2:
		return []
	var w: Dictionary = DB.WEAPONS[weapon]
	var d := Vector2(sin(aim_yaw), cos(aim_yaw))
	if w.has("arc"):
		if w.get("mode", "") == "cone" and not w.has("burn"):      # foam hurts nobody. Not a one-line "[] if": that loses the type
			return []
		return Friendly.ahead(world, peer, pos, d, w.range, w.arc)
	var wide := Friendly.HALF + tan(deg_to_rad(float(w.spread))) * 2.0
	var out: Array[int] = []
	for q in Friendly.between(world, peer, pos, pos + d * world.room.ray(pos, d, w.range), wide):
		if world.hview.nearest_ahead(pos, d) > world.players[q].pos.distance_to(pos) or int(w.pierce) > 0:      # a zombie in between takes it
			out.append(q)
	return out


func _warn() -> void:
	var who: Array[int] = []
	if grab < 0 and not _aim_trap and not treating():     # the weapon is not what the hands are about to use
		who = in_the_way()
	line.visible = not who.is_empty()
	if who.is_empty():
		return
	var far := 0.0
	for q: int in who:
		far = maxf(far, world.players[q].pos.distance_to(pos))
	var d := Vector2(sin(aim_yaw), cos(aim_yaw))
	line.global_transform = Transform3D(Basis(Vector3.UP, aim_yaw).scaled_local(Vector3(1, 1, far)), Vector3(pos.x + d.x * far * 0.5, 0.06, pos.y + d.y * far * 0.5))


## The selected item: held, it shows where it goes; released, a trap is placed, a bomb thrown, a melee weapon taken in hand (or put back).
func _secondary(c: Dictionary) -> void:
	var e := held_item()
	var on: bool = c.get("trap_aim", false) and grab < 0 and not reviving()
	if on and e.is_empty() and not _aim_trap and _none_t <= 0.0:
		say(L10n.text("say.slot"))
	_none_t = 0.3 if on and e.is_empty() else _none_t - get_process_delta_time()
	_aim_trap = on and not e.is_empty()
	aided = world.medic.target(self, Vector2(sin(aim_yaw), cos(aim_yaw))) if _aim_trap and e[0] == "med" else -1
	ghost.visible = _aim_trap and e[0] != "weapon"
	if e.is_empty() or grab >= 0:
		return
	match e[0]:
		"trap": _place(c, e[1])
		"bomb": _throw(c, e[1])
		"weapon":
			if c.trap:
				wield(sel)
		"med": _treat(c)


func _place(c: Dictionary, type: int) -> void:
	var cell := trap_cell(type)
	var s := World.trap_size(type, trap_rot())
	var good := world.trap_ok(type, cell, trap_rot())
	if ghost.visible:
		_show_ghost(_box, Vector3(cell.x + s.x * 0.5, 0.04, cell.y + s.y * 0.5) * Vector3(Room.CELL, 1, Room.CELL), Vector3(s.x, 1, s.y) * Vector3(Room.CELL, 1, Room.CELL), good)
	if c.trap and not good:
		say(L10n.text("aim.cannot"))
	elif c.trap:
		var n: int = bag[sel][3]
		world.rpc_id(1, "sv_trap", sel, n, cell, trap_rot())
		if bag[sel].size() > 3 and bag[sel][3] == n:      # alone, the host has answered already
			_use_up()
		act("place")


func _throw(c: Dictionary, type: int) -> void:
	if not ghost.visible and not c.trap:
		return
	var at := world.bombs.reach(pos, pos + Vector2(sin(aim_yaw), cos(aim_yaw)) * float(c.get("far", 5.0)))
	if ghost.visible:
		var r: float = DB.BOMBS[type].radius
		_show_ghost(_disc, Vector3(at.x, 0.05, at.y), Vector3(r, 1, r), at.distance_to(pos) > r)      # red: it would hurt you too
	if c.trap:
		var n: int = bag[sel][3]
		world.backpack.rpc_id(1, "sv_throw", sel, n, at)
		if bag[sel].size() > 3 and bag[sel][3] == n:
			_use_up()


## A first aid kit: a ring under whoever would get it, red if they do not need it. It leaves the backpack only when the treatment is complete.
func _treat(c: Dictionary) -> void:
	var to := aided if aided >= 0 else world.medic.target(self, Vector2(sin(aim_yaw), cos(aim_yaw)))
	if not world.players.has(to):
		return
	var need := not Medic.well(world, to)
	if ghost.visible:
		var at: Vector2 = world.players[to].pos
		_show_ghost(_disc, Vector3(at.x, 0.05, at.y), Vector3(0.6, 1, 0.6), need)
	if c.trap and not need:
		say(L10n.text("say.well"))
	elif c.trap:
		world.medic.rpc_id(1, "sv_treat", sel, bag[sel][3], to)


## Leaves the backpack at once; the host has the last word (Backpack.cl_bag).
func _use_up() -> void:
	bag[sel] = []
	sel = Backpack.after(bag, sel)


func _show_ghost(mesh: Mesh, at: Vector3, size: Vector3, good: bool) -> void:
	ghost.mesh = mesh
	ghost.global_position = at
	ghost.scale = size
	(ghost.material_override as StandardMaterial3D).albedo_color = Color(0.2, 1, 0.5, 0.38) if good else Color(1, 0.2, 0.1, 0.38)


# ---------- shared ----------
func net_state(p: Vector2, yaw: float, wpn: int, g: int, u: bool, spr: bool) -> void:
	_tpos = p
	aim_yaw = yaw
	weapon = wpn
	grab = g
	using = u
	sprinting = spr


func _process(dt: float) -> void:
	if world.room == null:
		return
	sacked -= dt
	_kick_t = maxf(0.0, _kick_t - dt)
	_ring.albedo_color = Color(1.0, 0.12, 0.08) if held != 0 or sacked > 0.0 and fmod(sacked, 0.5) > 0.2 else _ring_col      # you can see who is in trouble
	if local:
		_local(dt)
		_follow(dt)
		_send -= dt
		if _send <= 0.0:
			_send = 0.05
			world.rpc_id(1, "sv_state", world._stamp, pos, aim_yaw, weapon, grab, using, sprinting)
	else:
		var old := pos
		if grab >= 0 and _hold.get("id", -1) != grab:
			_hold = _hold_for(grab, _tpos)
		if grab < 0:
			_hold = {}
			pos = pos.lerp(_tpos, 1.0 - exp(-dt * 16.0))
			vel = vel.lerp((pos - old) / maxf(dt, 0.001), 0.3)
		_follow(dt)
	_animate(dt)


func _animate(dt: float) -> void:
	position = Vector3(pos.x, 0, pos.y)
	var sp := vel.length()
	var ty := aim_yaw
	var back := 1.0
	if sp > 0.3 and not kicking():
		ty = atan2(vel.x, vel.y)
		if not sprinting and absf(angle_difference(ty, aim_yaw)) > PI * 0.55:    # walking backwards: legs in reverse
			ty += PI
			back = -1.0
	if grab >= 0 and world.room.furn.has(grab):                       # looks at the furniture being pushed
		if not _hold.is_empty():
			ty = atan2(-_hold.n.x, -_hold.n.y)
	var standing := sp <= 0.3 and grab < 0 and not down and _act_t <= 0.0 and not kicking()
	if standing:
		_turn_on_spot(dt)
	elif not down:
		_turning = false
		body_yaw = lerp_angle(body_yaw, ty, 1.0 - exp(-dt * (28.0 if kicking() else 12.0)))
	_model.rotation.y = body_yaw
	($Torch as Node3D).rotation.y = PI + aim_yaw
	($Torch as Node3D).position = Vector3(sin(aim_yaw) * 0.95, 1.5, cos(aim_yaw) * 0.95)
	_stride += sp * dt if pose_ok() else 0.0
	if (_feet.landings != _beat and sp > 0.3) if grab >= 0 else _stride > (1.15 if sp > 2.0 else 0.72):
		_stride = 0.0
		_beat = _feet.landings
		Sfx.at("step", position, 3.0 if sprinting else 0.0)
	var pose := _pose(dt)
	var pushing := grab >= 0
	_settle -= dt
	var a := _haul() if pushing else ("pistol_idle" if sp < 0.3 else ("walk" if sp < 2.0 else ("rifle_run" if sprinting and _two_handed() else "run")))
	if a != _anim:
		_anim = a
		_tree.set("parameters/loco/transition_request", a)
		_settle = 0.3
	_tree.set("parameters/ts/scale", (clampf(sp / maxf(_clip_speed.get(a, 0.9), 0.3), 1.0 if _settle > 0.0 else 0.0, 1.5) if pushing else (1.0 if sp < 0.3 else back * (sp / 1.42 if a == "walk" else sp / 4.0))))
	_upper = move_toward(_upper, 0.0 if sprinting or pushing or pose != "alive" or reloading > 0.0 or treating() else 1.0, dt * 6.0)
	_tree.set("parameters/up/blend_amount", _upper)
	_aim.weight = _upper
	var on: bool = pushing and (_settle <= 0.05 or _hands.weight > 0.5) and not _hold.is_empty() and _hold.t <= 0.0 and pose in ["alive", "spin"]
	_hands.weight = move_toward(_hands.weight, 1.0 if on else 0.0, dt * (7.0 if on else 10.0))
	if pushing and not _hold.is_empty():
		_place_hands()
	_shift = _shift.lerp(_stand_off(a) if pushing else Vector2.ZERO, 1.0 - exp(-dt * 10.0))
	_model.position = Vector3(_shift.x, 0, _shift.y)
	var planted := standing and pose == "alive"
	if kicking():                                      # one foot is in the air
		_feet.weight = 0.0
	_feet.weight = move_toward(_feet.weight, 0.0 if kicking() else 1.0 if planted or on or pushing and pose == "alive" and sp > 0.3 else 0.0, dt * 8.0)
	_feet.vel = Vector2.ZERO if planted else vel
	_feet.spot = planted
	_feet.lead = move_toward(_feet.lead, clampf(angle_difference(body_yaw, aim_yaw), -0.3, 0.3) if _turning else 0.0, dt * 5.0)
	_feet.look = angle_difference(body_yaw, aim_yaw)
	if planted and _feet.landings != _beat:
		_beat = _feet.landings
		if _turning: Sfx.at("step", position, -6.0)
	_feet.front = _hold.dist + _shift.dot(_hold.n) if pushing and not _hold.is_empty() else 9.0
	_swing = maxf(0.0, _swing - dt)
	_aim.yaw = clampf(angle_difference(body_yaw, aim_yaw), -1.75, 1.75) + (sin((_swing / 0.28 - 0.5) * PI) * 1.3 if _swing > 0.0 else 0.0)
	_stance.id = DB.WEAPONS[weapon].id
	_stance.weight = _upper * (1.0 - _hands.weight)
	_stance.yaw = _aim.yaw
	_left.influence = _stance.left_curl()
	if pose != _full:
		_full = pose
		_tree.set("parameters/full/transition_request", pose)
	if not local:
		reloading -= dt
	if reloading > 0.0 and not _reload_on:
		world.fx.dump_shells(DB.WEAPONS[weapon].id, muzzle() - Vector3(sin(aim_yaw), 0.15, cos(aim_yaw)) * 0.3)
		act("reload")
		if DB.WEAPONS[weapon].get("mode", "") != "melee":
			Sfx.at({"revolver": "reload_revolver", "shotgun": "reload_shell", "dbarrel": "reload_shell", "launcher": "reload_shell"}.get(DB.WEAPONS[weapon].id, "reload_mag"),
				Vector3(pos.x, 1.0, pos.y), -7.0, clampf(3.6 / reloading, 1.0, 1.3), reloading)       # ends with the gesture
		_tree.set("parameters/rts/scale", _reload_len["two" if _two_handed() else "one"] / maxf(reloading, 0.3))
		_tree.set("parameters/rel/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
	elif reloading <= 0.0 and _reload_on:
		_tree.set("parameters/rel/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)
	_reload_on = reloading > 0.0
	var hung: bool = pushing or _hands.weight > 0.3 or treating()
	if _gun and hung != _slung:               # with hands on the furniture the weapon stays on the back
		_slung = hung
		_sling()
	recoil = move_toward(recoil, 0.0, dt * (4.0 + recoil * 14.0))
	if _gun and not _slung and _upper > 0.01:                # barrel level: the aiming pose would tilt it
		var hand := (_gun.get_parent() as Node3D).global_basis.orthonormalized()
		var w: Dictionary = DB.WEAPONS[weapon]           # facing a wall the barrel goes up instead of in
		var need: float = 0.62 + w.muzzle
		var room_ahead := world.room.ray(pos, Vector2(sin(aim_yaw), cos(aim_yaw)), need)
		_raise = lerpf(_raise, acos(clampf((room_ahead - 0.45) / (need - 0.45), 0.15, 1.0)), 1.0 - exp(-dt * 14.0))
		var level := Basis(Vector3.UP, body_yaw + _aim.yaw + PI) * Basis(Vector3.RIGHT, _raise + recoil * 0.22 + _tilt())
		_stance.pitch = _raise + recoil * 0.22 + _tilt()
		_gun.position = hand.inverse() * (level.z * recoil * 0.07)
		_gun.basis = Basis((hand.inverse() * level).get_rotation_quaternion().slerp(Quaternion.IDENTITY, 1.0 - _upper))
	var form := weapon == main and Gadgets.final(main).size() > 0 and world.gadgets.level(peer, Gadgets.final(main).id) > 0
	if _gun_id != weapon or form != _form:
		_gun_id = weapon
		_form = form
		for n: String in ["aim", "reload"]:
			_tree.set("parameters/%s/transition_request" % n, "two" if _two_handed() else "one")
		if _gun:
			_gun.queue_free()
		_gun = RoomView.prop(DB.WEAPONS[weapon].id)
		_slung = false
		_fingers = Props.equip(_model, _gun, "hand_r", {"trigger_finger": true})
		if form:
			_gun.add_child(FinalForm.build(DB.WEAPONS[weapon].id))
		_stance.gun = _gun


## Aiming while standing: the torso follows the aim and the feet stay put. Past a certain twist, or after a while, the body steps round.
func _turn_on_spot(dt: float) -> void:
	var off := angle_difference(body_yaw, aim_yaw)
	var lean: float = StanceModifier.face_of(DB.WEAPONS[weapon].id) * 0.5      # the chest is already turned: less room on that side, more on the other
	_askew = _askew + dt if absf(off) > 0.2 else 0.0
	if absf(off - lean) > 0.5 or _askew > 0.5:
		_turning = true
	if not _turning:
		return
	var rate := 4.5 + maxf(0.0, absf(off) - 0.6) * 9.0            # the further behind, the faster
	body_yaw += clampf(off, -rate * dt, rate * dt)
	if absf(off) < 0.06:
		_turning = false
		_askew = 0.0


## How colleagues call them.
func called() -> String:
	return badge if badge != "" else L10n.of("hero", DB.HEROES[hero].code)
