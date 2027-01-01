class_name World
extends Node3D
## A game. Peer 1 (the host, or a dedicated server where nobody plays) simulates zombies, furniture, traps and damage; the others receive events and snapshots.

enum P { PREP, SIEGE, CLEAR, OVER, WIN }
enum SAY { COFFEE, NO_DROP, LATE }      # what the server tells one player: see cl_say
const BLEED := 30.0
const REVIVE := 2.5

var room: Room
var level := 1
var seed_value := 0
var phase := P.PREP
var phase_t := 0.0
var exit_open := false
var kills := 0
var points := 0.0              # at stake on this floor, for the whole team (the server counts)
var share := 0                 # what this player took home when the floor was cleared
var promoted := 0              # new rank reached with that share, 0 = none
var benefits: Array = []       # chosen in this computer's profile (Balance.BENEFITS)
var total := 0                 # career points of this computer's profile
var _paid := false
var _points_sent := 0.0
var _points_t := 0.0
var alive_z := 0
var players := {}
var hero := 0                               # character chosen on this computer (DB.HEROES)
var traps := {}               # id -> {type,c,charges,cd}
var items := {}               # id -> {kind,type,pos,ammo, from (who put it down, 0 = nobody), until (when they may have it back), away (they have moved off since)}
var _item_id := 0
var turrets := {}             # id -> {pos,t,cd,owner}
var offers := {}              # server: peer -> {cards, taken (card waiting for "keep or swap", else -1)}
var decks := {}               # server: peer -> copies left in this run
var boss := -1.0              # boss health 0..1, -1 = no boss
var _boss_z: Horde.Z
var _leech := {}
var _furn_id := 10000
var view := RoomView.new()
var hview := HordeView.new()
var staff := Staff.new()
var arsenal := Arsenal.new()
var backpack := Backpack.new()
var bombs := Bombs.new()
var zones := Zones.new()
var gadgets := Gadgets.new()
var medic := Medic.new()
var kick := Kick.new()
var dispenser := Dispenser.new()
var pings := Pings.new()
var wheel := false             # the wheel of signals is open on this computer
var drill := false             # the training: no clock, no arrivals, nothing counted (Training)
var main_weapon := 1          # chosen on this computer (Arsenal.mains)
var fx := Fx.new()
var horde: Horde
var cam := Camera3D.new()
var cam_yaw := PI / 4
var cam_target := PI / 4
var mouse_active := true
var bot_mode := false
var god := false               # for measurements only
var bench := 0
var badge := ""                # name of whoever plays on this computer
var trial := ""                # hit test (developer mode)
var _refill_t := 0.0
var _hot := {}                 # id of what is smoking -> about to blow up
var first := 1
var server := false
var paper := false             # a dedicated server: no screen, no player of its own (Paper, Shift room in src/net)
var cast := {}                 # dedicated server: peer -> {hero, weapon, name, points, benefits}, as agreed in the lobby. Nobody else gets in
var absent := {}               # peer -> true: the connection is gone, the place is kept. Nothing can happen to them
var ref: Referee               # whoever runs the game checks what the others say they did
var fixes := 0                 # times this computer was put back by the referee
var _stamp := 0                # the last time that happened: see Referee.pull
var done := {}                 # paid, recorded -> seed of the floor already counted on this computer: coming back to it must not count twice
var _pay := []                 # server: what cl_paid said on this floor, for whoever comes back a moment later
signal over                    # dedicated server: the run is finished and its last page has been read
var doors := PackedFloat32Array()      # assault each door can still take, in seconds
var coffee := true              # alone: you get back up once per floor
var _vit := {}                 # peer -> {hp,down,bleed,revive}
var flicker := 0.0             # seconds of lights trembling (Blackout)
var _menu_open := false
var _hush := 0.0
var clock := 0.0               # game seconds: unlike the wall clock it follows pauses and speed=
var _busy := {}                # furniture -> instant it becomes free again
var until := {}                # the same, as seen by every computer: when its current movement ends
const LEAD := 0.08             # the next push is accepted this early, so that one cell runs into the next without stopping
var _spawn := 0.0
var _wave := 0.4                # pace of arrivals: below 1 calm, above 1 a wave
var _wave_t := 0.0
var _pack := 1.0                # how many arrive together
var _left := 0
var _gate := 0
var _snap := 0.0
var _exit_t := 0.0
var stage := 0                 # phase of the siege (Balance.STAGES), the same on every computer
var leaving := -1.0            # seconds left on the exit countdown, -1 = nobody is leaving
var ready_set := {}            # peers who are done barricading
var arrived := 0               # arrivals of this floor, before the alive limit (tests)
var _waves: Array = []         # calm and rush pairs, still to come
var _trap_id := 0
var _hl := -1
var _vit_t := 0.0
var sim_ms := 0.0
var sync := [0, 0]             # sync checks passed / failed (bot tests only)
var _hist := []
var _chk := 0.0
var _groan_t := 0.0
var memo: Dictionary = Shift.MEMOS[0]      # the floor's memo
var roster: Array[int] = [0]               # zombie types on duty on this floor
var goal: Dictionary = Shift.GOALS[0]      # optional objective
var goal_n := 0                            # progress; -1 = failed
var combo := 0
var combo_best := 0
var combo_t := 0.0
var _homers := {}                          # peer -> [consecutive hits, instant]
var _by := ""                              # who is killing right now: "trap", "crush" or other (server only)
var _env: Environment
var _moon: DirectionalLight3D
const TRAP_SOUND := {"mine": "explosion", "copybomb": "explosion", "electric": "shock", "laser": "laser", "vending": "topple", "tacks": "tacks",
	"tripwire": "snap", "fan": "blades", "water": "splash", "oil": "splash"}


func _ready() -> void:
	server = multiplayer.is_server()
	ref = Referee.new(self)
	if paper:
		for n: Node in [view, hview, fx]:
			n.free()
		view = Paper.Place.new()
		hview = Paper.Crowd.new()
		fx = Paper.Effects.new()
	staff.name = "Staff"
	staff.w = self
	arsenal.name = "Arsenal"
	arsenal.w = self
	backpack.name = "Backpack"
	backpack.w = self
	bombs.name = "Bombs"
	bombs.w = self
	zones.name = "Zones"
	zones.w = self
	gadgets.name = "Gadgets"
	gadgets.w = self
	for d: Array in [[medic, "Medic"], [kick, "Kick"], [dispenser, "Dispenser"], [pings, "Pings"]]:
		d[0].name = d[1]
		d[0].w = self
	for n in [view, hview, fx, cam, staff, arsenal, backpack, bombs, zones, gadgets, medic, kick, dispenser, pings]:
		add_child(n)
	if not paper:
		_scene()
	if server:
		_serve()
	else:
		rpc_id(1, "sv_ready", hero, total, benefits, main_weapon, badge)


## Camera and lights.
func _scene() -> void:
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 11.5
	cam.far = 120.0
	cam.look_at_from_position(Vector3(20, 40, 20), Vector3.ZERO)     # never horizontal: mouse_ground divides by the slope
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.012, 0.014, 0.02)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.42, 0.52, 0.72)
	env.ambient_light_energy = 0.26
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.25
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.ssao_enabled = true
	env.ssao_intensity = 2.5
	we.environment = env
	_env = env
	add_child(we)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-58, 160, 0)
	moon.light_color = Color(0.6, 0.72, 1.0)
	moon.light_energy = 0.32
	moon.shadow_enabled = true
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	moon.directional_shadow_max_distance = 60.0
	add_child(moon)
	_moon = moon


func _serve() -> void:
	horde = Horde.new()
	horde.rng.randomize()
	horde.died.connect(func(id: int, d: Vector2) -> void:
		rpc("cl_died", id, d)
		points += Balance.points(phase_t if phase == P.SIEGE else 0.0)
		if _by != "" and goal.id == _by:
			_goal(1))
	horde.hurt.connect(func(id: int, clip: String, part: int, how: String, secs: float, d: Vector2) -> void:
		rpc("cl_hurt", id, Gore.CLIPS.find(clip), part, Gore.HOWS.find(how), secs, d))
	horde.dropped.connect(_loot)
	horde.burnt.connect(func(z: Horde.Z) -> void:
		if gadgets.kits.has(z.green):
			gadgets.kits[z.green].rise(z))
	horde.exploded.connect(func(p: Vector2, r: float) -> void: _explode.call_deferred(p, r))
	horde.acted.connect(staff.acted)
	horde.gripped.connect(func(q: int, id: int) -> void: staff.rpc("cl_held", q, id))
	horde.hit_player.connect(_bitten)
	horde.hit_furn.connect(_hurt_furn)
	horde.kicked.connect(_kicked)
	if paper:                                            # the whole team is known already: each one is absent until their computer is ready
		for q: int in cast:
			absent[q] = true
			cl_spawn(q, cast[q].hero, cast[q].benefits, cast[q].weapon, cast[q].name)
	else:
		multiplayer.peer_disconnected.connect(func(id: int) -> void: rpc("cl_left", id))
		cl_spawn(1, hero, benefits if Balance.valid_benefits(benefits, total) else [], main_weapon, badge)
	new_room(first)


func me() -> Player:
	return players.get(multiplayer.get_unique_id())


# ---------- players joining ----------
## Dedicated server: the connection of this player is gone. Their place, their things and their character wait for them.
func away(q: int) -> void:
	if not players.has(q) or absent.has(q):
		return
	absent[q] = true
	medic.stop(q, "stop")
	medic.stop(medic.by(q), "stop")
	kick.forget(q)
	if players[q].held != 0:
		staff.rpc("cl_held", q, 0)
	players[q].grab = -1
	players[q].using = false
	rpc("cl_away", q, true)


@rpc("authority", "call_local", "reliable")
func cl_away(q: int, on: bool) -> void:
	if on:
		absent[q] = true
	else:
		absent.erase(q)
	if players.has(q):
		players[q].visible = not on


@rpc("any_peer", "reliable")
func sv_ready(who: int, their_points: int, taken: Array, arm: int, called: String) -> void:
	var id := multiplayer.get_remote_sender_id()
	var back := players.has(id)                        # a place kept for them: nothing is given twice
	if back and not absent.has(id) or paper and not back:
		return
	for q in players:
		rpc_id(id, "cl_spawn", q, players[q].hero, players[q].benefits, players[q].main, players[q].badge)
		rpc_id(id, "cl_perks", q, players[q].perks, players[q].active)
	for z in horde.list:                               # late joiners see the maimed as they are
		if z.cut:
			rpc_id(id, "cl_hurt", z.id, 0, z.cut, 0, 0.0, Vector2.ZERO)
	if not back:
		rpc("cl_spawn", id, clampi(who, 0, DB.HEROES.size() - 1), taken if Balance.valid_benefits(taken, their_points) else [],      # more than the rank allows: none
			arm if Arsenal.allowed(arm, their_points) else 1, Save.clean(called))
		arsenal.begin(id)
		backpack.begin(id)
	for q: int in gadgets.owned:
		gadgets.rpc_id(id, "cl_gear", q, gadgets.owned[q], gadgets.vouchers[q])
	if not back:
		gadgets.begin(id, level - 1 + int(phase == P.CLEAR))      # one voucher for every floor already cleared
	var fs := room.furn.values()
	rpc_id(id, "cl_room", seed_value, level, fs)
	backpack.send(id)
	if back:
		ref.guns.erase(id)                                # their weapon is at the ready again, as on their screen
		rpc_id(id, "cl_ammo_of", arsenal.kit[id].ammo)
	for i in room.entries.size():
		if room.entries[i].open:
			rpc_id(id, "cl_open", i)
	for t in traps:
		rpc_id(id, "cl_trap", t, traps[t].type, traps[t].c, traps[t].rot)
	for t in items:
		rpc_id(id, "cl_item", t, items[t].kind, items[t].type, items[t].pos, items[t].ammo)
	zones.tell(id)
	dispenser.tell(id)
	for q: int in medic.on:
		medic.rpc_id(id, "cl_treat", q, medic.on[q].to, medic.on[q].t)
	rpc_id(id, "cl_phase", phase, phase_t, exit_open)
	for q in ready_set:
		rpc_id(id, "cl_ready", q, true)
	rpc_id(id, "cl_goal", goal_n)
	rpc_id(id, "cl_points", points)
	rpc_id(id, "cl_tally", kills)
	for q: int in absent:
		if q != id:
			rpc_id(id, "cl_away", q, true)
	if back:
		rpc("cl_away", id, false)
		if offers.has(id) and offers[id].taken < 0:
			rpc_id(id, "cl_offer", Perks.masked(offers[id].cards, Balance.STAGES[stage].up))
		elif offers.has(id):
			rpc_id(id, "cl_revealed", offers[id].taken, true)
		gadgets.again(id)
		if phase >= P.CLEAR and not _pay.is_empty():
			rpc_id(id, "cl_paid", _pay[0], _pay[1])
	for q: int in players:                             # everybody where they really are, this one included
		if q != id:
			rpc_id(id, "cl_state", q, players[q].stood(), players[q].aim_yaw, players[q].weapon, players[q].grab, false, false)
	ref.pull(id, players[id].stood())
	_push_vitals()


@rpc("authority", "call_remote", "reliable")
func cl_tally(n: int) -> void:
	kills = n


@rpc("authority", "call_remote", "reliable")
func cl_ammo_of(a: Array) -> void:
	arsenal.cl_ammo(a)


@rpc("authority", "call_local", "reliable")
func cl_spawn(id: int, who: int, taken: Array, arm := 1, called := "") -> void:
	if players.has(id):
		return
	var p: Player = Paper.Person.new() if paper else Player.new()
	p.world = self
	p.peer = id
	p.hero = who
	p.benefits = taken
	p.main = arm
	p.badge = Save.clean(called)
	p.name = str(id)
	p.local = id == multiplayer.get_unique_id()
	if p.local and bot_mode:
		p.bot = Bot.new(p)
	players[id] = p
	add_child(p)
	if room:
		p.teleport(_start_pos(id))
	if server and not _vit.has(id):
		_vit[id] = {"hp": _max_hp(id), "down": false, "bleed": 0.0, "revive": 0.0}


@rpc("authority", "call_local", "reliable")
func cl_left(id: int) -> void:
	if players.has(id):
		players[id].queue_free()
		players.erase(id)
	_vit.erase(id)
	medic.forget(id)
	kick.forget(id)
	arsenal.kit.erase(id)
	backpack.bags.erase(id)
	gadgets.owned.erase(id)
	gadgets.vouchers.erase(id)
	gadgets.open.erase(id)
	ready_set.erase(id)
	offers.erase(id)
	decks.erase(id)
	absent.erase(id)
	ref.forget(id)


func _start_pos(id: int) -> Vector2:
	var k := players.keys().find(id)
	return room.nearest_free(room.start + Vector2.from_angle(k * TAU / 4) * 1.0)


# ---------- room and phases ----------
func new_room(lvl: int) -> void:
	for q in _vit:
		var v: Dictionary = _vit[q]
		if lvl == 1:
			rpc("cl_perks", q, {}, -1)
			decks[q] = Perks.deck()
		if lvl == 1 or not arsenal.kit.has(q):
			arsenal.begin(q)
			backpack.begin(q)
			gadgets.begin(q, lvl - 1)                  # more than none only when a test starts higher up (floor=)
		v.hp = _max_hp(q) if lvl == 1 else minf(_max_hp(q), maxf(v.hp, 0.0) + 35.0)
		v.down = false
		v["self"] = 0.0
	coffee = true
	_pay = []
	rpc("cl_room", Training.SEED if drill else randi() if bench == 0 else 7, lvl, [])
	for q: int in backpack.bags:
		if players.has(q):
			if not absent.has(q):
				backpack.send(q)
			if q != 1 and not absent.has(q):
				ref.pull(q, players[q].stood())
	horde.setup(room, lvl)
	arrived = 0
	_waves.clear()
	_wave_t = 0.0
	_spawn = 0.0
	_left = 0                                             # the next floor may have fewer entrances than the last _gate
	_pack = 1.0
	_exit_t = 0.0
	_door_reset()
	horde.sd = seed_value
	horde.memo = memo
	horde.roster = roster
	if trial != "":                                      # every weapon around the starting player
		for i in range(1, DB.WEAPONS.size()):
			_new_item("weapon", i, room.nearest_free(room.start + Vector2.from_angle(i * TAU / DB.WEAPONS.size() * 2.0) * (1.5 if i % 2 else 2.4)), [])
		var arm := DB.WEAPONS.find_custom(func(w: Dictionary) -> bool: return w.id == trial)
		if arm > 0:
			if Arsenal.is_main(arm):
				cl_got.call_deferred("weapon", arm, [])
			else:
				(func() -> void:
					backpack.put(1, "weapon", arm, DB.WEAPONS[arm].mag)
					me().wield(Backpack.find(me().bag, "weapon", arm))).call_deferred()
		for type: String in ["canister", "canister", "canister", "canister", "copier", "rack"]:      # and something to blow up
			for attempt in 60:
				var c := Room.cell_of(room.start + Vector2.from_angle(horde.rng.randf() * TAU) * horde.rng.randf_range(3.0, 5.5))
				if room.can_place(-1, type, c, 0, false):
					_furn_id += 1
					rpc("cl_furn_new", {"id": _furn_id, "type": type, "c": c, "rot": 0, "toppled": false, "hp": float(DB.FURN[type].hp)})
					break
	elif not drill:
		for i in room.items:
			_new_item(i.kind, i.type, i.pos, [])
	dispenser.begin(players.size())
	if trial == "" and not drill:
		medic.stock(players.size())
	gadgets.deliver()
	if memo.id == "stock":
		for i in 5:
			var p := room.nearest_free(Vector2(horde.rng.randf_range(1.0, room.w * Room.CELL - 1.0), horde.rng.randf_range(1.0, room.h * Room.CELL - 1.0)))
			_supply(p)
	rpc("cl_phase", P.PREP, 0.0, false)
	for i in room.entries.size() if not drill else 0:
		for k in int(Balance.TUNE.outside):
			horde.spawn(0, i)
	_push_vitals()


@rpc("authority", "call_local", "reliable")
func cl_room(s: int, lvl: int, fs: Array) -> void:
	seed_value = s
	level = lvl
	room = Room.new()
	room.generate(s, lvl)
	if not fs.is_empty():                       # late joiners receive the furniture as it is now
		for id in room.furn.keys():
			room.remove_furn(id)
		for f in fs:
			room.add_furn(f)
	traps.clear()
	items.clear()
	turrets.clear()
	boss = -1.0
	_busy.clear()
	until.clear()
	kills = 0
	points = 0.0
	_points_sent = 0.0
	share = 0
	promoted = 0
	_paid = false
	memo = Shift.memo(s, lvl) if bench == 0 and not drill else Shift.MEMOS[0]
	roster = Shift.roster(s, lvl)
	hview.staff = roster
	hview.level = lvl
	hview.sd = seed_value
	hview.hurry = memo.get("speed", 1.0)
	goal = Shift.goal(s, lvl)
	goal_n = 0
	ready_set.clear()
	leaving = -1.0
	combo = 0
	combo_best = 0
	_hl = -1
	hview.clear()
	staff.clear()
	bombs.clear()
	zones.clear()
	gadgets.clear()
	medic.clear_all()
	kick.run.clear()
	pings.clear()
	fx.clear()
	_hot.clear()
	fx.room = room
	hview.room = room
	hview.fx = fx
	_note_state()
	view.build(room)
	fx.walls = view.walls
	_lights(memo.id == "blackout")
	for q in players:
		players[q].teleport(_start_pos(q))
		if lvl == 1 or players[q].ammo.is_empty():      # ammo and backpack stay between floors
			players[q].refill()


@rpc("authority", "call_local", "reliable")
func cl_phase(p: int, t: float, ex: bool) -> void:
	if room == null:            # just joined: broadcasts arrive before this computer gets its floor (cl_room)
		return
	if server and bot_mode and p >= P.CLEAR and phase == P.SIEGE:
		if not paper or bot_mode: print("OUTCOME %s floor=%d players=%d t=%.0f stage=%s killed=%d streak=%d goal=%s %d/%d memo=%s" % ["fallen" if p == P.OVER else "cleared", level, players.size(), t, Balance.STAGES[Balance.stage_at(t)].id, kills, combo_best, goal.id, goal_n, goal.n, memo.id if memo.id != "" else "none"])
	if p != phase and server:
		medic.stop_all()
	if p != phase and p >= P.CLEAR and trial == "" and not drill:
		_record(p)
	if p != phase:
		match p:
			P.SIEGE: Sfx.ui("alarm")
			P.CLEAR, P.WIN: Sfx.ui("elevator")
			P.OVER: Sfx.ui("powerdown")
	phase = p as P
	phase_t = t
	stage = Balance.stage_at(t) if p >= P.SIEGE else 0
	if ex != exit_open and p <= P.SIEGE:
		if ex:
			Sfx.ui("exit")
		view.light_exit(ex)
	elif p == P.CLEAR or p == P.WIN:
		view.open_exit()
	exit_open = ex
	if p != P.SIEGE:
		leaving = -1.0


@rpc("authority", "call_local", "reliable")
func cl_leaving(secs: float) -> void:
	leaving = secs


@rpc("authority", "call_local", "reliable")
func cl_ready(q: int, on: bool) -> void:
	if on:
		ready_set[q] = true
	else:
		ready_set.erase(q)
	if players.has(q):
		Sfx.at2("click", players[q].pos)


## Done barricading: when everyone says so the siege starts at once.
@rpc("any_peer", "call_local", "reliable")
func sv_barricaded(on: bool) -> void:
	var q := _caller()
	if phase == P.PREP and players.has(q) and on != ready_set.has(q):
		rpc("cl_ready", q, on)


## Who can act right now: everyone, except those whose connection is gone.
func present() -> Array:
	return players.keys().filter(func(q: int) -> bool: return not absent.has(q))


func all_ready() -> bool:
	return not present().is_empty() and present().all(func(q: int) -> bool: return ready_set.has(q))


## Is this spot inside the lit square in front of the exit?
func in_square(p: Vector2) -> bool:
	var d: Vector2 = p - room.exit.pos
	return d.dot(room.exit.dir) < Balance.SQUARE.y and absf(d.cross(room.exit.dir)) < Balance.SQUARE.x * 0.5


@rpc("authority", "call_local", "unreliable_ordered")
func cl_points(n: float) -> void:
	points = n


## The team made it out: each computer saves only its own player's share, once.
@rpc("authority", "call_local", "reliable")
func cl_paid(n: float, each: int) -> void:
	if server:
		_pay = [n, each]
	if _paid or room == null or paper or done.get("paid", 0) == seed_value:
		return
	done["paid"] = seed_value
	_paid = true
	points = n
	share = each
	var was := Balance.rank(Save.points())
	Save.add_points(each)
	if Balance.rank(Save.points()) > was:
		promoted = Balance.rank(Save.points())


func _record(p: int) -> void:
	if paper or done.get("recorded", 0) == seed_value:    # careers live on the computers of the players
		return
	done["recorded"] = seed_value
	Save.add("zombies", kills)
	Save.best("best_floor", level)
	Save.best("best_streak", combo_best)
	if me():
		Save.serve(DB.HEROES[me().hero].id)
		Save.serve(DB.WEAPONS[me().main].id)
	if p != P.OVER:
		Save.add("floors", 1)
	if p != P.CLEAR:
		Save.add("runs", 1)
	if p == P.WIN:
		Save.add("escapes", 1)
	Save.write()


@rpc("authority", "call_local", "reliable")
func cl_open(i: int) -> void:
	if room == null:
		return
	room.entries[i].open = true
	view.open_entry(i, fx)
	Sfx.at2("door_break", room.entries[i].pos)


func _server_phase(dt: float) -> void:
	if drill:
		return
	if present().is_empty() and paper:                    # everybody is trying to come back: the floor waits for them
		return
	match phase:
		P.PREP:
			if phase_t >= (2.0 if bench > 0 else 5.0 if trial != "" else Balance.BARRICADE) or all_ready():
				rpc("cl_phase", P.SIEGE, 0.0, false)
				_door_reset()
				_boss_z = null
				if level % DB.BOSS_EVERY == 0 and bench == 0:
					_boss_z = horde.spawn(DB.BOSS, 0)
					_boss_z.hp *= 1.0 + Balance.BOSS_TEAM * (players.size() - 1)
					_boss_z.speed = DB.ZOMBIES[DB.BOSS].speed
					_boss_z.set_meta("max", _boss_z.hp)
		P.SIEGE:
			_goal_clock()
			horde.hold = Balance.quiet(phase_t) and bench == 0 and trial == ""
			if not horde.hold:
				for i in room.entries.size():
					if not room.entries[i].open:
						_assault(i, dt)
				_spawner(dt)
			if _boss_z:
				var b := maxf(0.0, _boss_z.hp / _boss_z.get_meta("max"))
				if absf(b - boss) > 0.004:
					rpc("cl_boss", b)
			_server_exit(dt)
			if phase == P.SIEGE and not present().any(func(q: int) -> bool: return not _vit[q].down or _vit[q].get("self", 0.0) > 0.0):
				rpc("cl_phase", P.OVER, phase_t, false)
		_:
			_exit_t += dt
			if phase == P.CLEAR and not offers.is_empty():
				if players.size() == 1 or _exit_t < Balance.PICK_SECS:
					return
				_choose_for_the_late()
			if phase == P.CLEAR and not gadgets.open.is_empty():
				if _exit_t < Gadgets.SECS and not gadgets.all_done():
					return
				gadgets.close()
				_exit_t = 2.0
			if phase > P.CLEAR and alone():                       # nobody is waiting: whoever plays decides, see again()
				return
			if _exit_t > (2.5 if phase == P.CLEAR else Balance.ENDING_SECS):
				_exit_t = 0.0
				if paper and phase > P.CLEAR:
					over.emit()
				else:
					new_room(level + 1 if phase == P.CLEAR else 1)


## The exit: lit only in its windows, and never while the CEO is alive. Everyone, standing, in the square for three seconds.
func _server_exit(dt: float) -> void:
	var n := Balance.stage_at(phase_t)
	var ceo := _boss_z != null and _boss_z.hp > 0.0
	var lit: bool = trial == "" and bench == 0 and not ceo and (Balance.STAGES[n].exit or _exit_t > 0.0)      # a countdown that has started may finish
	if n != stage or lit != exit_open:
		rpc("cl_phase", P.SIEGE, phase_t, lit)
	var here := lit and not present().is_empty() and present().all(func(q: int) -> bool: return not _vit[q].down and in_square(players[q].pos))
	if not here:
		if _exit_t > 0.0:
			_exit_t = 0.0
			rpc("cl_leaving", -1.0)
		return
	if _exit_t == 0.0:
		rpc("cl_leaving", Balance.LEAVE_SECS)
	_exit_t += dt
	if _exit_t >= Balance.LEAVE_SECS:
		_exit_t = 0.0
		if goal.id == "safe":                                 # nobody went down: it is true only now that they leave
			_goal(1)
		rpc("cl_paid", points, Balance.share(points, goal_done(), players.size()))
		if level >= DB.LAST_FLOOR:
			rpc("cl_phase", P.WIN, phase_t, true)
		else:
			rpc("cl_phase", P.CLEAR, phase_t, true)
			_deal()


func _spawner(dt: float) -> void:
	if trial != "":
		for i in room.entries.size():
			if not room.entries[i].open:
				rpc("cl_open", i)
		_refill_t -= dt
		if _refill_t <= 0.0:
			_refill_t = 0.8
			for k: int in me().ammo:                       # reserve always full; bat and extinguisher do not wear out
				if DB.WEAPONS[k].reserve > 0: me().ammo[k][1] = DB.WEAPONS[k].reserve
				elif DB.WEAPONS[k].reserve == 0: me().ammo[k][0] = DB.WEAPONS[k].mag
			for e: Array in backpack.bags[me().peer]:
				if e[0] == "weapon": e[2] = DB.WEAPONS[e[1]].mag
			if horde.list.size() < 16:
				var t := horde.rng.randi() % DB.ZOMBIES.size()      # half clerks, half everyone else
				horde.spawn(0 if t == DB.BOSS or horde.rng.randf() < 0.45 else t, horde.rng.randi() % room.entries.size())
		return
	if bench > 0:
		while horde.list.size() < bench:
			if horde.spawn(horde.rng.randi() % 2, horde.rng.randi() % room.entries.size()) == null:
				break
		return
	var secs := Balance.shift_secs(phase_t)
	var due: float = Balance.arrivals(level, secs, players.size()) * memo.get("spawn", 1.0)
	_wave_t -= dt
	if _wave_t <= 0.0:                                    # calm and rush come in pairs of equal length: on average exactly the formula
		if _waves.is_empty():
			var calm := horde.rng.randf_range(0.2, 0.55)
			var length := horde.rng.randf_range(4.0, 9.0)
			_waves = [[calm, length], [2.0 - calm, length]]
			if horde.rng.randf() < 0.5:
				_waves.reverse()
		var next: Array = _waves.pop_front()
		_wave = next[0]
		_wave_t += next[1]
	var cap := Balance.alive_limit(due)
	_spawn += dt * due / 10.0 * _wave
	while _spawn >= _pack:                                # small groups, each from one entrance
		_spawn -= 1.0
		_left -= 1
		_pack = 1.0
		if _left <= 0:
			_left = horde.rng.randi_range(1, 5)
			_pack = float(_left)
			_gate = horde.rng.randi() % room.entries.size()
		arrived += 1
		if horde.list.size() < cap:
			horde.spawn(BRUTE if memo.id == "promo" and horde.rng.randf() < 0.07 else horde.pick_type(level, secs), _gate)


# ---------- damage ----------
func _hurt(q: int, dmg: float, from := Vector2.INF) -> void:
	if q < 0 and traps.has(-q):
		traps[-q].hp -= dmg
		if traps[-q].hp <= 0.0:
			rpc("cl_trap_fire", -q, true, Vector2.ZERO)
		return
	if god or not _vit.has(q) or _vit[q].down or absent.has(q):
		return
	if from != Vector2.INF and gadgets.kits.has(q):
		dmg = gadgets.kits[q].guard(dmg, from)
	var v: Dictionary = _vit[q]
	v.hp -= dmg
	if dmg > 0.0:
		medic.hurt(q)
	if v.hp <= 0.0:
		v.hp = 0.0
		v.down = true
		v.bleed = BLEED
		v.revive = 0.0
		if goal.id == "safe":
			_goal(0, true)
		if coffee and players.size() == 1 and not drill:
			coffee = false
			v["self"] = 2.2
			rpc("cl_ability", q, "coffee")
	_push_vitals()


## Hit up close by a zombie: the Formal Complaint answers whoever did it.
func _bitten(q: int, dmg: float, z: Horde.Z) -> void:
	if players.has(q) and not _vit[q].down and players[q].stat("thorns") > 0.0:
		horde.damage.call_deferred(z, players[q].stat("thorns"), (z.pos - players[q].pos).normalized(), 5.0, 0.4)
	_hurt(q, dmg, z.pos)
	if gadgets.kits.has(q):
		gadgets.kits[q].bitten(z)


func _second_coffee(q: int, dt: float) -> void:
	var v: Dictionary = _vit[q]
	if v.get("self", 0.0) <= 0.0:
		return
	v.self -= dt
	v.bleed = BLEED
	if v.self <= 0.0:
		v.down = false
		v.hp = 60.0
		var at: Vector2 = players[q].pos
		for z in horde.in_radius(at, 3.4):
			horde.damage(z, 15.0, (z.pos - at).normalized(), 9.0, 1.5)
		rpc("cl_ability", q, "shock")
		rpc("cl_say", q, SAY.COFFEE)
		_push_vitals()


## Something for one player only. Codes and items travel, never words: every computer writes them in its own language.
@rpc("authority", "call_local", "reliable")
func cl_say(q: int, what: int, kind := "", type := 0) -> void:
	if players.has(q) and players[q].local:
		match what:
			SAY.COFFEE: players[q].say(L10n.text("say.coffee"))
			SAY.NO_DROP: players[q].say(L10n.text("say.no_drop"))
			SAY.LATE: players[q].say(L10n.text("say.late", {"item": Backpack.title([kind, type])}))


func _max_hp(q: int) -> float:
	return 100.0 + (players[q].stat("hp") if players.has(q) else 0.0)


func _heal(q: int, n: float) -> void:
	if _vit.has(q) and not _vit[q].down:
		_vit[q].hp = minf(_max_hp(q), _vit[q].hp + n)
		_push_vitals()


func _explode(p: Vector2, r: float) -> void:
	rpc("cl_boom", p)
	for z in horde.in_radius(p, r):
		horde.damage(z, 70.0, (z.pos - p).normalized(), 6.0, 0.5)
	for q in players:
		if players[q].pos.distance_to(p) < r:
			_hurt(q, 24.0)
	for f in room.furn.values():
		if Room.center(f.c).distance_to(p) < r:
			_hurt_furn.call_deferred(f.id, 80.0)
	_shake_props(p, r, 80.0)


@rpc("authority", "call_local", "reliable")
func cl_boom(p: Vector2) -> void:
	if room == null:
		return
	fx.boom(Vector3(p.x, 0.4, p.y))
	Sfx.at2("explosion", p)


@rpc("authority", "call_local", "unreliable")
func cl_scream(p: Vector2) -> void:
	if room == null:
		return
	fx.flash(Vector3(p.x, 1.8, p.y), Color(0.8, 0.4, 1.0), 7.0, 0.7)
	Sfx.at2("boss" if hview.items.values().any(func(v: HordeView.V) -> bool: return DB.ZOMBIES[v.type].id == "ceo" and v.pos.distance_to(p) < 1.5) else "scream", p)


@rpc("authority", "call_local", "reliable")
func cl_boss(v: float) -> void:
	boss = v


# ---------- memo, objective and streak ----------
const BRUTE := 3


func _lights(off: bool) -> void:
	if paper:
		return
	_env.ambient_light_energy = 0.07 if off else 0.26
	_moon.light_energy = 0.12 if off else 0.32
	if off:
		view.lights_out()


func goal_done() -> bool:
	return goal_n >= goal.n


func _goal(add: int, failed := false) -> void:
	if goal_n >= 0 and not goal_done() and phase == P.SIEGE:
		rpc("cl_goal", -1 if failed else mini(goal_n + add, goal.n))


## The door objective counts the seconds of siege.
func _goal_clock() -> void:
	if goal.id == "door" and room.entries.any(func(e: Dictionary) -> bool: return e.open):
		_goal(0, true)
	elif goal.id == "door" and int(phase_t) > goal_n:
		_goal(1)


@rpc("authority", "call_local", "reliable")
func cl_goal(n: int) -> void:
	var was := goal_done()
	goal_n = n
	if goal_done() and not was and me():
		me().say(L10n.text("say.goal"))
		Sfx.ui("elevator")


## Every team kill extends the streak; certain thresholds reward everyone.
func _streak() -> void:
	combo += 1
	combo_best = maxi(combo_best, combo)
	combo_t = Shift.window(combo)
	combo_t += best_stat("combo")
	if server and goal.id == "combo" and combo > goal_n:
		_goal(combo - goal_n)
	for i in Shift.STREAK.size():
		if combo == Shift.STREAK[i] and me():
			me().say(L10n.text("streak.%d" % combo))
			Sfx.ui("card")
			if i == 1:
				me().active_cd = 0.0
				me().adren = maxf(me().adren, 5.0)
			if server:
				_prize.call_deferred(i)
		if combo == Shift.STREAK[i] and i == 1 and server:
			ref.ready.clear()
			for q: int in players:
				ref.hurry(q, 6.0)


func _prize(i: int) -> void:
	match i:
		0:
			for q in players:
				_heal(q, 10.0)
		2:
			var up := players.values().filter(func(p: Player) -> bool: return not p.down)
			if not up.is_empty():
				var by: Vector2 = up.pick_random().pos
				var way := Vector2.from_angle(randf() * TAU)
				dispenser.hurry()
				_secondary(room.nearest_free(by - way))
		3:
			for q in players:
				if not _vit[q].down:
					var at: Vector2 = players[q].pos
					for z in horde.in_radius(at, 4.5):
						horde.damage(z, 60.0, (z.pos - at).normalized(), 9.0, 1.5)
					rpc("cl_ability", q, "shock")


## Half the time there is nothing: ammunition only comes from its cabinet.
func _supply(p: Vector2) -> void:
	if horde.rng.randf() >= 0.5:
		_secondary(p)


func _secondary(p: Vector2) -> void:
	var s := DB.secondary(horde.rng, level)
	_new_item(s[0], s[1], p, [])


## What the dead leave behind, according to the memo.
func _last_gift(type: int, p: Vector2) -> void:
	if not Rect2(0, 0, room.w * Room.CELL, room.h * Room.CELL).has_point(p):
		return
	if memo.id == "promo" and type == BRUTE:
		_supply.call_deferred(room.nearest_free(p))
	elif memo.id == "gas" and not DB.ZOMBIES[type].has("boom") and horde.rng.randf() < 0.166:
		_explode.call_deferred(p, 1.5)


# ---------- reward cards and abilities ----------
## The team left: one card each. Later exits show more cards face up, nothing else changes.
func _deal() -> void:
	offers.clear()
	gadgets.reward()
	for q: int in players:
		if not decks.has(q):
			decks[q] = Perks.deck()
		var cards := Perks.draw(horde.rng, decks[q], players[q].active)
		if cards.is_empty():
			continue
		offers[q] = {"cards": cards, "taken": -1}
		rpc_id(q, "cl_offer", Perks.masked(cards, Balance.STAGES[stage].up))


## cards: LIST index if face up, -1 - category if face down.
@rpc("authority", "call_local", "reliable")
func cl_offer(cards: Array[int]) -> void:
	if me():
		me().offer = cards
		me().revealed = -1
		me().swap = false


## Which of the three cards on the table, not which card: a client does not know what the face-down ones are.
@rpc("any_peer", "call_local", "reliable")
func sv_pick(slot: int) -> void:
	_take_card(_caller(), slot)


func _take_card(q: int, slot: int) -> void:
	if phase != P.CLEAR or not offers.has(q) or not players.has(q) or offers[q].taken >= 0 or slot < 0 or slot >= offers[q].cards.size():
		return
	var card: int = offers[q].cards[slot]
	offers[q].taken = card
	var ask: bool = Perks.is_active(card) and players[q].active >= 0      # only one ability can be carried: keep or swap?
	rpc_id(q, "cl_revealed", card, ask)
	if not ask:
		_get_card(q, card)


@rpc("authority", "call_local", "reliable")
func cl_revealed(card: int, ask: bool) -> void:
	if me():
		me().offer = Perks.NONE
		me().revealed = card
		me().swap = ask
		Sfx.ui("card")


## Answer to "keep or swap". The refused ability goes back to the deck.
@rpc("any_peer", "call_local", "reliable")
func sv_swap(yes: bool) -> void:
	_swap_card(_caller(), yes)


func _swap_card(q: int, yes: bool) -> void:
	if not offers.has(q) or offers[q].taken < 0 or not players.has(q):
		return
	if yes:
		decks[q].append(players[q].active)
		_get_card(q, offers[q].taken)
	else:
		_close_offer(q)


func _get_card(q: int, card: int) -> void:
	var p: Player = players[q]
	var owned := p.perks.duplicate()
	decks[q].erase(card)
	if Perks.is_active(card):
		rpc("cl_perks", q, owned, card)
	else:
		owned[card] = owned.get(card, 0) + 1
		rpc("cl_perks", q, owned, p.active)
		if Perks.LIST[card].id == "hp":
			_heal(q, 25.0)
	_close_offer(q)


func _close_offer(q: int) -> void:
	offers.erase(q)
	rpc_id(q, "cl_chosen")
	gadgets.welcome(q)
	if offers.is_empty():
		_exit_t = 0.0
		gadgets.start_clock()


@rpc("authority", "call_local", "reliable")
func cl_chosen() -> void:
	if me():
		me().swap = false


## Time is up for whoever has not chosen: a card at random, and the ability in hand stays.
func _choose_for_the_late() -> void:
	for q: int in offers.keys():
		_take_card(q, horde.rng.randi() % offers[q].cards.size())
		if offers.has(q):
			_swap_card(q, false)


@rpc("authority", "call_local", "reliable")
func cl_perks(q: int, owned: Dictionary, act: int) -> void:
	if players.has(q):
		players[q].perks = owned
		players[q].active = act
		if owned.is_empty() and act < 0:
			players[q].offer = Perks.NONE
			players[q].revealed = -1
			players[q].swap = false


@rpc("any_peer", "call_local", "reliable")
func sv_ability(dir: Vector2) -> void:
	var q := _caller()
	if not players.has(q) or _vit[q].down or players[q].active < 0 or not dir.is_finite() or q != 1 and not ref.ability(q):
		return
	var p: Vector2 = players[q].pos
	var id: String = Perks.LIST[players[q].active].id
	var ahead := p + dir.normalized() * 1.1
	match id:
		"shock":
			for z in horde.in_radius(p, 3.4):
				horde.damage(z, 25.0, (z.pos - p).normalized(), 9.0, 1.3)
		"heal":
			for o in players:
				if players[o].pos.distance_to(p) < 4.0:
					_heal(o, 60.0)
		"wall":
			var had := room.furn.size()
			var rot: int = 0 if absf(dir.y) > absf(dir.x) else 1
			var c := Room.cell_of(ahead) - Room.footprint("cabinet", rot, false) / 2
			for o in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
				var r := Rect2i(c + o, Room.footprint("cabinet", rot, false))
				if room.can_place(-1, "cabinet", c + o, rot, false) and not players.values().any(func(w: Player) -> bool: return r.has_point(Room.cell_of(w.pos))):
					_furn_id += 1
					rpc("cl_furn_new", {"id": _furn_id, "type": "cabinet", "c": c + o, "rot": rot, "toppled": false, "hp": float(DB.FURN.cabinet.hp)})
					_shove(_furn_id)
					break
			if room.furn.size() == had:
				ref.ready.erase(q)
				rpc_id(q, "cl_refund")
				return
		"turret":
			_trap_id += 1
			rpc("cl_turret", _trap_id, room.nearest_free(ahead), q, 15.0)
	match id:
		"dash": ref.allow(q, 3.6)
		"adren": ref.hurry(q, 9.0)
	rpc("cl_ability", q, id)


## The cabinet did not fit: the ability is not used up.
@rpc("authority", "call_local", "reliable")
func cl_refund() -> void:
	me().active_cd = 0.5
	me().say(L10n.text("say.no_front"))


@rpc("authority", "call_local", "reliable")
func cl_furn_new(f: Dictionary) -> void:
	if room == null:
		return
	room.add_furn(f)
	view.add_furn(f)


@rpc("authority", "call_local", "reliable")
func cl_turret(id: int, p: Vector2, q: int, time: float) -> void:
	if room == null:
		return
	turrets[id] = {"pos": p, "t": time, "cd": 0.5, "owner": q}
	view.add_turret(id, p)
	Sfx.at2("place", p)


@rpc("authority", "call_local", "unreliable")
func cl_turret_shot(id: int, dir: Vector2, dist: float) -> void:
	if room == null:
		return
	if turrets.has(id):
		var p: Vector2 = turrets[id].pos
		view.aim_turret(id, dir)
		var e := p + dir * dist
		var from := Vector3(p.x + dir.x * 0.4, 0.75, p.y + dir.y * 0.4)
		fx.shot("smg", from, dir)
		Sfx.at("smg", from, -3.0, 1.12)
		fx.tracer(from, Vector3(e.x, 1.1, e.y), false, "", false, "smg")
		fx.blood(Vector3(e.x, 1.1, e.y), dir, 0.7)


@rpc("authority", "call_local", "reliable")
func cl_turret_gone(id: int) -> void:
	if room == null:
		return
	turrets.erase(id)
	view.remove_turret(id)


@rpc("authority", "call_local", "reliable")
func cl_ability(q: int, id: String) -> void:
	if room == null:
		return
	if not players.has(q):
		return
	var at: Vector3 = players[q].position + Vector3(0, 0.8, 0)
	Sfx.at(id, at)
	match id:
		"shock":
			fx.flash(at, Color(0.6, 0.8, 1.0), 10.0, 0.4)
			fx.shake = 0.3
		"heal": fx.flash(at, Color(0.3, 1.0, 0.45), 7.0, 0.8)
		"adren": fx.flash(at, Color(1.0, 0.7, 0.2), 6.0, 0.5)


func _server_turrets(dt: float) -> void:
	for id in turrets.keys():
		var t: Dictionary = turrets[id]
		if phase == P.SIEGE:
			t.t -= dt
		t.cd -= dt
		if t.t <= 0.0:
			rpc("cl_turret_gone", id)
			continue
		if t.cd > 0.0:
			continue
		var best: Horde.Z = null
		var bd := 8.0
		for z in horde.list:
			var d: float = z.pos.distance_to(t.pos)
			if z.entry < 0 and d < bd and room.ray(t.pos, (z.pos - t.pos).normalized(), d) >= d - 0.2:
				bd = d
				best = z
		if best:
			t.cd = 0.2
			var dir: Vector2 = (best.pos - t.pos).normalized()
			horde.damage(best, 16.0, dir, 0.6, 0.0, {"how": "auto"})
			rpc("cl_turret_shot", id, dir, bd)


func _push_vitals() -> void:
	for q in _vit:
		rpc("cl_vital", q, _vit[q].hp, _vit[q].down, _vit[q].revive / REVIVE)


@rpc("authority", "call_local", "reliable")
func cl_vital(q: int, hp: float, down: bool, rev: float) -> void:
	var p: Player = players.get(q)
	if p:
		if down != p.down:
			Sfx.at2("down" if down else "revive", p.pos)
		elif hp < p.hp - 0.5 and not down:
			Sfx.at2("hurt", p.pos)
		if hp < p.hp and p.local:
			fx.shake = maxf(fx.shake, 0.12)
		p.hp = hp
		p.down = down
		p.revive = rev


func _server_vitals(dt: float) -> void:
	var dirty := false
	for q in _vit:
		var v: Dictionary = _vit[q]
		if not v.down or absent.has(q):
			continue
		_second_coffee(q, dt)
		dirty = true
		var helped := false
		for o in players:
			if o != q and not _vit[o].down and players[o].using and players[o].pos.distance_to(players[q].pos) < 1.4:
				helped = true
		v.revive = v.revive + dt if helped else 0.0
		if v.revive >= REVIVE:
			v.down = false
			v.hp = 40.0
			v.revive = 0.0
	_vit_t -= dt
	if dirty and _vit_t <= 0.0:
		_vit_t = 0.15
		_push_vitals()


## Does a player's shot pass through something explosive?
func _shot_props(o: Vector2, d: Vector2, reach: float, dmg: float) -> void:
	for id: int in room.furn.keys():
		var f: Dictionary = room.furn.get(id, {})
		if f.is_empty() or not DB.FURN[f.type].has("boom"):
			continue
		var a := room.area_of(f).grow(0.06)
		var t := clampf((a.get_center() - o).dot(d), 0.0, reach)
		if (o + d * t).distance_to(a.get_center()) > 1.0:
			continue
		var k := maxf(0.0, t - 1.0)
		while k <= minf(reach, t + 1.0):
			if a.has_point(o + d * k):
				_hurt_prop(id, dmg)
				break
			k += 0.06


## Burns the fuse: at half it smokes, at the end it sizzles and blows up. Extinguishers go at once.
func _hurt_prop(id: int, dmg: float) -> void:
	var f: Dictionary = room.furn.get(id, {})
	if f.is_empty() or f.has("lit"):
		return
	var b: Dictionary = DB.FURN[f.type].boom
	f["fuse"] = f.get("fuse", b.fuse) - dmg
	if f.fuse > 0.0:
		if f.fuse < b.fuse * 0.6 and not f.has("hot"):
			f["hot"] = true
			rpc("cl_hot", id, false)
		return
	f["lit"] = true
	var here := room
	if b.fuse > 0.0:
		rpc("cl_hot", id, true)
	get_tree().create_timer(DB.FUSE_TIME if b.fuse > 0.0 else 0.06, false).timeout.connect(func() -> void:
		if room == here:
			_prop_boom(id))


## The blast: sweeps zombies, wounds anyone near and not sheltered by a wall, sets off the rest.
func _prop_boom(id: int) -> void:
	if not room.furn.has(id):
		return
	var f: Dictionary = room.furn[id]
	var b: Dictionary = DB.FURN[f.type].boom.duplicate()
	var p := room.area_of(f).get_center()
	if f.type == "canister":
		var pile := [id]
		var mid := p
		for k: int in pile:                              # the list grows as we go: the whole chain of neighbours
			for o: int in room.furn:
				if room.furn[o].type == "canister" and not o in pile and room.area_of(room.furn[o]).get_center().distance_to(room.area_of(room.furn[k]).get_center()) <= DB.PILE.near:
					pile.append(o)
		mid = pile.reduce(func(s: Vector2, o: int) -> Vector2: return s + room.area_of(room.furn[o]).get_center(), Vector2.ZERO) / pile.size()
		p = mid
		var more: int = mini(pile.size(), DB.PILE.max) - 1
		for k in ["r", "dmg", "hurt", "size"]:
			b[k] += DB.PILE[k] * more
		for o: int in pile:
			rpc("cl_furn_broken", o)
	else:
		rpc("cl_furn_broken", id)
	horde.mark_dirty()
	rpc("cl_bang", p, b.size, f.type)
	for z in horde.in_radius(p, b.r):
		if not room.walled(p, z.pos):
			var v := z.pos - p
			horde.damage(z, b.dmg * (1.0 - 0.5 * v.length() / b.r), v.normalized(), 5.0 + 4.0 * b.size, 0.8, {"how": "blast"})
	for q: int in players:
		var far: float = players[q].pos.distance_to(p)
		if far < b.r and not room.walled(p, players[q].pos):
			_hurt(q, b.hurt * (1.0 - 0.6 * far / b.r))
	for o: Dictionary in room.furn.values():
		if room.area_of(o).get_center().distance_to(p) < b.r and not DB.FURN[o.type].has("boom"):
			_hurt_furn.call_deferred(o.id, b.dmg * 0.5)
	for t in traps.values():
		if DB.TRAPS[t.type].id == "oil" and _trap_area(t).grow(b.r * 0.5).has_point(p):
			_burn_oil(t)
	_shake_props(p, b.r, b.dmg)


## Any explosion sets off what is near it, with a slight delay.
func _shake_props(p: Vector2, r: float, dmg: float) -> void:
	zones.ignite(p, r)
	var here := room
	for f: Dictionary in room.furn.values():
		if DB.FURN[f.type].has("boom") and room.area_of(f).get_center().distance_to(p) < r + 0.3:
			var id: int = f.id
			get_tree().create_timer(randf_range(0.10, 0.22), false).timeout.connect(func() -> void:
				if room == here:
					_hurt_prop(id, dmg))


@rpc("authority", "call_local", "reliable")
func cl_hot(id: int, lit: bool) -> void:
	if room == null:
		return
	_hot[id] = lit
	if room.furn.has(id) and lit:
		Sfx.at2("shock", room.area_of(room.furn[id]).get_center())


@rpc("authority", "call_local", "reliable")
func cl_bang(p: Vector2, size: float, type: String) -> void:
	if room == null:
		return
	fx.boom(Vector3(p.x, 0.5, p.y), size)
	for i in int(3 + size * 4):
		var o := Vector2.from_angle(randf() * TAU) * randf() * size
		var at := Vector3(p.x + o.x, randf_range(0.3, 1.4), p.y + o.y)
		if type == "canister":
			fx.puff("cloud", at, Vector3.UP, 0.7 + size * 0.5)
		else:
			fx.puff("volts", at, Vector3.UP, 1.2)
	Sfx.at2("explosion", p, clampf(size * 3.0 - 3.0, -2.0, 5.0), 1.25 - 0.28 * size)


## Smoke and sparks from what is about to blow up.
func _smoulder() -> void:
	for id: int in _hot.keys():
		if not room.furn.has(id):
			_hot.erase(id)
		elif randf() < (0.5 if _hot[id] else 0.05):
			var a := room.area_of(room.furn[id])
			var at := Vector3(randf_range(a.position.x, a.end.x), randf_range(0.6, 1.3), randf_range(a.position.y, a.end.y))
			fx.puff("sparks", at, Vector3(randf_range(-1, 1), 1, randf_range(-1, 1)), 1.0)
			if _hot[id] or randf() < 0.5:
				fx.puff("volts", at, Vector3.UP, 0.9)


## For bonuses of the whole team: only the player with the best total counts.
func best_stat(k: String) -> float:
	var best := 0.0
	for p: Player in players.values():
		best = maxf(best, p.stat(k))
	return best


func _hurt_furn(id: int, dmg: float) -> void:
	if not room.furn.has(id):
		return
	room.furn[id].hp -= dmg * (1.0 - best_stat("tough"))
	if room.furn[id].hp <= 0.0 and DB.FURN[room.furn[id].type].get("boom", {}).get("fuse", 0.0) > 0.0:      # zombies too set them off if they hit long enough
		_hurt_prop(id, INF)
	elif room.furn[id].hp <= 0.0:
		rpc("cl_furn_broken", id)
		horde.mark_dirty()
	else:
		rpc("cl_furn_hit", id, room.furn[id].hp / DB.FURN[room.furn[id].type].hp)


@rpc("authority", "call_local", "unreliable")
func cl_furn_hit(id: int, left: float) -> void:
	if room == null:
		return
	if not room.furn.has(id):
		return
	var f: Dictionary = room.furn[id]
	var a := room.area_of(f)
	Sfx.at2({"wood": "beat_wood", "metal": "beat_metal"}.get(DB.FURN[f.type].mat, "beat_soft"), a.get_center())
	var from := Vector2.INF                          # splinters fly from the hitter's side
	for v in hview.items.values():
		if v.state in [Horde.S.BREAK, Horde.S.BREAK_LOW] and v.pos.distance_squared_to(v.pos.clamp(a.position, a.end)) < 0.2 and (from == Vector2.INF or randf() < 0.4):
			from = v.pos
	view.hurt_furn(id, left, (from.clamp(a.position, a.end) - from).normalized() if from != Vector2.INF else Vector2.ZERO)
	if from != Vector2.INF:
		var at := from.clamp(a.position, a.end)
		fx.chips(Vector3(at.x, 0.55 if f.toppled or DB.FURN[f.type].h == DB.H.LOW else 1.15, at.y), from - at, DB.FURN[f.type].mat, 4)


## Repaired by the Handyman.
@rpc("authority", "call_local", "unreliable")
func cl_furn_fixed(id: int, left: float) -> void:
	if room == null or not room.furn.has(id):
		return
	var a := room.area_of(room.furn[id])
	view.hurt_furn(id, left)
	fx.puff("sparks", Vector3(a.get_center().x, 0.7, a.get_center().y), Vector3.UP, 0.4)
	Sfx.at2("hit_wood", a.get_center(), 2.0, 1.2)


## Furniture gives way under the hits: it goes to pieces.
@rpc("authority", "call_local", "reliable")
func cl_furn_broken(id: int) -> void:
	if room == null:
		return
	if room.furn.has(id):
		var f: Dictionary = room.furn[id]
		fx.wreck(f, room.area_of(f))
		Sfx.at2({"wood": "break_wood", "metal": "break_metal", "cloth": "break_wood"}.get(DB.FURN[f.type].mat, "break_plastic"), room.area_of(f).get_center())
		cl_furn_gone(id)


@rpc("authority", "call_local", "reliable")
func cl_furn_gone(id: int) -> void:
	if room == null:
		return
	room.remove_furn(id)
	view.remove_furn(id)
	_note_state()


## A visible hit (Gore): the reaction, the flying pieces, the blood.
@rpc("authority", "call_local", "reliable")
func cl_hurt(id: int, clip: int, part: int, how: int, secs: float, dir: Vector2) -> void:
	var p := hview.hurt(id, Gore.CLIPS[clip], part, Gore.HOWS[how], secs, dir)
	if part and p != Vector2.INF:
		var m := me()
		if m and m.pos.distance_to(p) < 9.0:
			fx.shake = maxf(fx.shake, 0.16 if Gore.HOWS[how] in ["homer", "axe", "blast"] else 0.10)


@rpc("authority", "call_local", "reliable")
func cl_died(id: int, dir: Vector2) -> void:
	if room == null:
		return
	kills += 1
	_streak()
	var dead: HordeView.V = hview.items.get(id)
	var p := hview.kill(id, dir)
	if p != Vector2.INF:
		Sfx.at2("burst" if DB.ZOMBIES[dead.type].has("boom") else "die", p, 0.0, 1.0 / DB.ZOMBIES[dead.type].scale)
		if server:
			_last_gift(dead.type, p)
		Sfx.later(0.55, "body_fall", Vector3(p.x, 0, p.y))
		fx.stain(p + dir * 0.4, randf_range(0.7, 1.5))
		fx.puff("drops", Vector3(p.x, 1.2, p.y), Vector3(dir.x, 0.5, dir.y), 1.0)


# ---------- furniture ----------
func furn_at(p: Vector2) -> int:
	var c := Room.cell_of(p)
	return room.owner_id[room.idx(c)] if room.inside(c) and room.kind[room.idx(c)] in [Room.LOW, Room.HIGH] else -1


func furn_near(p: Vector2, yaw: float) -> int:
	for d in [0.4, 0.65, 0.9, 0.25]:
		var c := Room.cell_of(p + Vector2(sin(yaw), cos(yaw)) * d)
		if room.inside(c) and room.owner_id[room.idx(c)] >= 0:
			return room.owner_id[room.idx(c)]
	return -1


func _caller() -> int:
	var s := multiplayer.get_remote_sender_id()
	return s if s != 0 else 1


func _may(id: int, q: int, early := 0.0) -> bool:
	if not room.furn.has(id) or not players.has(q) or _vit[q].down or clock < _busy.get(id, 0) - early:
		return false
	var r := room.rect_of(room.furn[id])
	return Rect2(Vector2(r.position) * Room.CELL, Vector2(r.size) * Room.CELL).grow(1.3).has_point(players[q].pos)


@rpc("any_peer", "call_local", "reliable")
func sv_push(id: int, opts: Array[Vector2i]) -> void:
	var q := _caller()
	if not _may(id, q, LEAD) or opts.size() > 5:
		return
	var movers := PackedInt32Array([q])
	for o in players:
		if o != q and players[o].grab == id and not _vit[o].down:
			movers.append(o)
	var f: Dictionary = room.furn[id]
	var at: Vector3 = view.furn[id].position
	var rest := room.area_of(f).get_center() - Vector2(at.x, at.z)      # what is left of the previous step: the pushers are not there yet either
	if clock >= _busy.get(id, 0.0) or rest.length() > Room.CELL:
		rest = Vector2.ZERO
	for d in opts:
		if d == Vector2i.ZERO or maxi(absi(d.x), absi(d.y)) != 1:
			continue
		var all := room.train(id, d)
		if all.is_empty() or not _train_free(all, d, movers, rest + Vector2(d) * Room.CELL) or not horde.make_way_all(all, d):
			continue
		var speed: float = Balance.HAUL * pow(Balance.HAUL_MORE, all.size() - 1) * pow(movers.size(), 0.8) * (1.0 + players[q].stat("push"))
		var dur: float = DB.FURN[f.type].push * Vector2(d).length() / speed
		dur += maxf(0.0, _busy.get(id, 0.0) - clock)
		for o in all:
			_busy[o] = clock + dur
		rpc("cl_train", all, d, dur, movers)
		_shove(id)
		return


## The pieces may take this step: nobody else is moving them, no player is in the way, and whoever holds one has room to go with it.
func _train_free(all: Array[int], d: Vector2i, movers: PackedInt32Array, delta: Vector2) -> bool:
	for id in all:
		if clock < _busy.get(id, 0.0) - LEAD:
			return false
	room.shift(all, d)
	var good := true
	for q in players:
		var p: Player = players[q]
		if movers.has(q) or all.has(p.grab):
			good = good and room.fits(p.pos + (delta if movers.has(q) else Vector2(d) * Room.CELL), 0.17, p.grab)
		else:
			good = good and not all.any(func(id: int) -> bool: return _touches(room.rect_of(room.furn[id]), p.pos))
	room.shift(all, -d)
	return good


func _touches(r: Rect2i, p: Vector2) -> bool:
	var a := Rect2(Vector2(r.position) * Room.CELL, Vector2(r.size) * Room.CELL)
	return p.distance_squared_to(p.clamp(a.position, a.end)) < 0.2 * 0.2


func _clear_of_players(id: int, type: String, c: Vector2i, rot: int, top: bool, movers: PackedInt32Array, delta: Vector2) -> bool:
	var r := Rect2i(c, Room.footprint(type, rot, top))
	for q in players:
		if movers.has(q):
			if not room.fits(players[q].pos + delta, 0.17, id):       # the pusher must fit there
				return false
		elif _touches(r, players[q].pos):
			return false
	return true


## A chair or plant trampled by a zombie slides away.
func _kicked(id: int, dir: Vector2) -> void:
	if not room.furn.has(id):
		return
	var d := Vector2i(int(signf(dir.x)), 0) if absf(dir.x) > absf(dir.y) else Vector2i(0, int(signf(dir.y)))
	for k in 2:
		var f: Dictionary = room.furn.get(id, {})
		if f.is_empty() or not room.can_place(id, f.type, f.c + d, f.rot, false) or not _clear_of_players(id, f.type, f.c + d, f.rot, false, PackedInt32Array(), Vector2.ZERO) or not horde.make_way(id, f.c + d, f.rot, false, Vector2(d)):
			return
		rpc("cl_furn", id, f.c + d, (f.rot + k) % 4, false, 0.18, PackedInt32Array(), Vector2.ZERO)
	horde.mark_dirty()


func _door_reset() -> void:
	doors.resize(room.entries.size())
	for k in doors.size():
		doors[k] = DB.DOOR_TIME + k * DB.DOOR_STEP


## Zombies break down a door: if furniture props it they take much longer.
func _assault(i: int, dt: float) -> void:
	if doors.size() != room.entries.size():
		_door_reset()
	var held := room.propped(room.entries[i])
	doors[i] -= dt * (DB.DOOR_HELD if held else 1.0)
	if doors[i] <= 0.0:
		rpc("cl_open", i)


## Whoever grabs a chair turns its back towards themselves.
@rpc("any_peer", "call_local", "reliable")
func sv_face(id: int, rot: int) -> void:
	if not _may(id, _caller()) or room.furn[id].type != "chair" or rot < 0 or rot > 3:
		return
	var f: Dictionary = room.furn[id]
	rpc("cl_furn", id, f.c, rot, false, 0.15, PackedInt32Array(), Vector2.ZERO)


@rpc("any_peer", "call_local", "reliable")
func sv_rotate(id: int) -> void:
	if not _may(id, _caller()):
		return
	var c := room.rotated_cell(id)
	if c.x < 0:
		return
	var f: Dictionary = room.furn[id]
	var nr := Rect2i(c, Room.footprint(f.type, f.rot + 1, f.toppled))
	for q in players:
		if players[q].grab != id and _touches(nr, players[q].pos):
			return
	if not horde.make_way(id, c, (f.rot + 1) % 4, f.toppled, Vector2.ZERO):
		return
	_busy[id] = clock + 0.22
	rpc("cl_furn", id, c, (f.rot + 1) % 4, f.toppled, 0.2, PackedInt32Array(), Vector2.ZERO)
	_shove(id)


## Topples it away from this player. False if it cannot fall.
func _topple(id: int, q: int) -> bool:
	if not _may(id, q):
		return false
	var t := room.topple_result(id, players[q].pos)
	if t.is_empty():
		return false
	var r := Rect2i(t.c, Room.footprint(room.furn[id].type, t.rot, true))
	for o in players:
		if o != q and _touches(r, players[o].pos):
			return false
	_busy[id] = clock + 0.5
	rpc("cl_furn", id, t.c, t.rot, true, 0.45, PackedInt32Array(), Vector2.ZERO)
	var d := Vector2(Room.DIRS[t.rot])               # crushes whoever is below
	_by = "crush"
	for z in horde.in_rect(Rect2(Vector2(r.position) * Room.CELL, Vector2(r.size) * Room.CELL)):
		horde.damage(z, 120.0 * (1.0 + players[q].stat("crush")), d, 3.0, 1.2)
	_by = ""
	return true


func kicking(q: int) -> bool:
	return kick.busy(q)


func _shove(_id: int) -> void:
	horde.mark_dirty()


@rpc("authority", "call_local", "reliable")
func cl_furn(id: int, c: Vector2i, rot: int, top: bool, dur: float, movers: PackedInt32Array, d: Vector2) -> void:
	if room == null:
		return
	if not room.furn.has(id):
		return
	_furn_sound(room.furn[id], top, dur)
	until[id] = clock + dur
	room.set_furn(id, c, rot, top)
	_note_state()
	view.place_furn(room.furn[id], dur)
	var m := me()
	if m and movers.has(m.peer):
		m.slide(d, dur)
	elif m and m.grab == id:
		m.regrip()
	if top and dur > 0.4:
		fx.shake = maxf(fx.shake, 0.1)


## One step of the furniture somebody pushes and of everything it shoves along.
@rpc("authority", "call_local", "reliable")
func cl_train(all: Array[int], d: Vector2i, dur: float, movers: PackedInt32Array) -> void:
	if room == null or not all.all(func(id: int) -> bool: return room.furn.has(id)):
		return
	room.shift(all, d)
	_note_state()
	for id in all:
		_furn_sound(room.furn[id], room.furn[id].toppled, dur)
		until[id] = clock + dur
		view.place_furn(room.furn[id], dur)
	var m := me()
	if m and movers.has(m.peer):
		m.slide(Vector2(d) * Room.CELL, dur)


func _furn_sound(f: Dictionary, top: bool, dur: float) -> void:
	var d: Dictionary = DB.FURN[f.type]
	var at := room.area_of(f).get_center()
	var p := Vector3(at.x, 0.3, at.y)
	if top and not f.toppled:
		Sfx.later(dur * 0.8, "topple", p, 0.0, 1.0 if d.mat == "metal" else 0.85)
	elif dur > 0.0:
		Sfx.hold("drag%d" % f.id, "drag_wheels" if d.has("light") else ("drag_metal" if d.mat == "metal" else "drag_wood"), p, 0.0, dur + 0.06)


# ---------- weapons and traps ----------
@rpc("any_peer", "call_local", "reliable")
func sv_fire(wpn: int, o: Vector2, dirs: PackedVector2Array, number := 0) -> void:
	var q := _caller()
	if wpn < 0 or wpn >= DB.WEAPONS.size() or dirs.size() > DB.WEAPONS[wpn].pellets or not _vit.has(q):
		return
	if q != 1:
		if not ref.shot(q, wpn, dirs):
			if arsenal.kit.has(q) and wpn == arsenal.kit[q].main:
				arsenal.refuse(q, "shot too soon")
			return
		o = ref.muzzle(q, o)
	if not arsenal.spend(q, wpn, number):
		return
	if _vit[q].down or medic.busy(q):                                   # fired before hearing of the fall: the round is gone all the same, or the two counts drift apart
		return
	if gadgets.level(q, "exit") and wpn == players[q].main:      # Early Exit throws them back
		ref.allow(q, gadgets.num(q, "exit", "far") + 0.5)
	var ends := PackedFloat32Array()
	var hits := PackedByteArray()
	var pl: Player = players[q]
	var w := DB.WEAPONS[wpn].duplicate()
	w.pierce += int(pl.stat("pierce"))
	w.kb *= 1.0 + pl.stat("kb")
	var kills_now := 0
	var kit := gadgets.kit(q, wpn)
	w["base"] = w.dmg                                  # what counts for colleagues: no cards, no gadgets
	if kit:
		dirs = kit.prepare(w, o, dirs)
	var all: Array[Dictionary] = []
	var pts := PackedVector2Array()
	var mates := {}
	for d in dirs:
		var mul := bonus(q) + (pl.stat("intern") if wpn == 0 else 0.0)
		if horde.rng.randf() < pl.stat("crit"):
			mul *= 2.5
		var r: Dictionary
		match w.get("mode", ""):
			"cone":
				r = horde.arc(o, d.normalized(), w, mul)
				if w.has("burn"):
					_ignite(o, d.normalized(), w.range)
			"melee":
				var home := _homer(q, w)
				r = horde.arc(o, d.normalized(), w, mul * (2.0 if home else 1.0))
				if r.hits > 0 and w.has("homer"):
					_homers[q] = [0 if home else _homers.get(q, [0, 0.0])[0] + 1, clock]
					if home:
						rpc("cl_homer", q, o + d.normalized())
			"chain": r = horde.chain(o, d.normalized(), w, mul)
			"blast":
				var probe := w.duplicate()                  # the grenade in flight moves nobody: the blast does the pushing
				probe.kb = 0.0
				probe.pierce = 0
				r = horde.shoot(o, d.normalized(), probe, 0.0)
				var at := o + d.normalized() * maxf(0.0, r.end - 0.15)
				r["pts"] = PackedVector2Array([at])
				var here := room
				get_tree().create_timer(_flight(o.distance_to(at))).timeout.connect(func() -> void:
					if room == here and not (kit and players.has(q) and kit.arrived(w, at, mul, r)):      # the grenade blows up on arrival
						_blast(at, w.radius, w.dmg * mul, w.kb)
						Friendly.blast(self, at, w.radius, w.dmg)
						rpc("cl_boom", at))
			_: r = horde.shoot(o, d.normalized(), w, mul)
		if w.get("mode", "") != "blast" and not w.has("gentle") and (w.get("mode", "") != "cone" or w.has("burn")):
			_shot_props(o, d.normalized(), r.end + 0.35, w.dmg * mul)
		Friendly.shot(self, q, w, o, d.normalized(), r, mates)
		pts.append_array(r.get("pts", PackedVector2Array()))
		kills_now += r.kills
		ends.append(r.end)
		hits.append(r.hits)
		all.append(r)
		if kit:
			kit.landed(w, o, d.normalized(), r)
	Friendly.settle(self, mates)
	rpc("cl_shot", q, wpn, o, dirs, ends, hits, pts)
	if kit:
		kit.fired(w, o, dirs, all)
	credit(q, kills_now)


## Damage multiplier of a player's cards. Critical hits are up to whoever shoots.
func bonus(q: int) -> float:
	var pl: Player = players[q]
	return 1.0 + pl.stat("dmg") + (pl.stat("rage") if _vit[q].hp < 40.0 else 0.0)


## Kills of a player, by weapon or gadget.
func credit(q: int, n: int) -> void:
	var pl: Player = players[q]
	if n > 0 and pl.stat("leech") > 0.0:
		_leech[q] = _leech.get(q, 0) + n
		if _leech[q] >= 10:
			_leech[q] -= 10
			_heal(q, pl.stat("leech"))


## Home run: the third consecutive hit counts double and sends everyone flying.
func _homer(q: int, w: Dictionary) -> bool:
	if not w.has("homer"):
		return false
	var h: Array = _homers.get(q, [0, 0.0])
	if clock - h[1] > 2.5:
		_homers[q] = [0, 0.0]
		return false
	if h[0] < w.homer - 1:
		return false
	w.kb *= 1.8
	w["stun"] = 1.8
	w["flying"] = true
	return true


@rpc("authority", "call_local", "unreliable")
func cl_homer(q: int, at: Vector2) -> void:
	if room == null:
		return
	fx.flash(Vector3(at.x, 1.2, at.y), Color(1.0, 0.85, 0.5), 9.0, 0.25)
	Sfx.at2("explosion", at, -12.0, 1.7)
	if players.has(q) and players[q].local:
		fx.shake = maxf(fx.shake, 0.22)
		players[q].say(L10n.text("say.homer"))


@rpc("authority", "call_local", "unreliable")
func cl_shot(q: int, wpn: int, o: Vector2, dirs: PackedVector2Array, ends: PackedFloat32Array, hits: PackedByteArray, pts: PackedVector2Array) -> void:
	if room == null or paper:
		return
	var p: Player = players.get(q)
	if p == null:
		return
	var from := p.muzzle()
	if not p.local and p.weapon == wpn:
		p.fired(dirs[0] if not dirs.is_empty() else Vector2(sin(p.aim_yaw), cos(p.aim_yaw)))
	var w: Dictionary = DB.WEAPONS[wpn]
	var mode: String = w.get("mode", "")
	for i in dirs.size():
		var e := o + dirs[i] * ends[i]
		match mode:
			"cone":
				var hot: bool = w.has("burn")
				var clear := room.ray(o, dirs[i], w.range)
				fx.stream(q, from, dirs[i], hot, clear, hot and gadgets.level(q, "evergreen") > 0)
				Sfx.hold("jet%d" % q, w.id, from, 0.0, w.rate + 0.12)
				if hot:
					for v: HordeView.V in hview.items.values():
						var to := v.pos - o
						if to.length() < w.range and absf(to.angle_to(dirs[i])) < deg_to_rad(w.arc) and room.ray(o, to.normalized(), to.length()) >= to.length() - 0.1:
							fx.ignite(v, w.burn)
			"melee":
				p.swing()
				fx.sweep(Vector3(o.x, 1.15, o.y), dirs[i], w.range)
				if hits[i] > 0:
					fx.blood(Vector3(e.x, 1.2, e.y), dirs[i])
					Sfx.at2("melee_hit", e)
			"chain":
				var a := from
				for q2 in pts:
					var b := Vector3(q2.x, 1.1, q2.y)
					fx.arc(a, b)
					a = b
				if pts.is_empty():                            # a miss: the discharge is lost in the air
					fx.arc(from, Vector3(e.x, 1.1, e.y))
				fx.flash(a, Color(0.4, 0.75, 1.0), 6.0, 0.2)
			"blast":
				fx.grenade(from, Vector3(pts[i].x, 0.5, pts[i].y), _flight(o.distance_to(pts[i])))
			_:
				_bullet(from, o, dirs[i], ends[i], hits[i], Fx.GUNS.get(w.id, {}).get("proj", ""), dirs.size(), w.id)
	if p.local:
		fx.shake = maxf(fx.shake, 0.035 * pow(Fx.GUNS.get(w.id, {}).get("k", 0.4), 1.4))


## A bullet: streak, then the impact on whatever it found, when it gets there.
func _bullet(from: Vector3, o: Vector2, dir: Vector2, dist: float, hit: int, proj: String, pellets: int, gun := "") -> void:
	var e := o + dir * dist
	var s := {"mat": ""} if hit > 0 and proj != "" else fx.surface(o, dir, dist)
	var to := Vector3(e.x, 1.22 + randf_range(-0.12, 0.12), e.y)
	if s.mat != "":
		to = Vector3(s.p.x, to.y + (randf_range(-0.22, 0.3) if s.mat == "wall" else 0.0), s.p.y)
	fx.tracer(from, to, false, proj, s.mat != "" and proj != "", gun)
	if hit > 0:
		fx.blood(Vector3(e.x, 1.2, e.y), dir, 0.7 if pellets > 1 else 1.0)
		hview.flash_at(e)
		Sfx.at2("hit_flesh", e)
	elif s.mat != "":
		fx.impact(to, Vector3(s.n.x, 0, s.n.y), s.mat, 0.6 if pellets > 1 else 1.0)
		Sfx.at({"metal": "hit_metal", "wall": "hit_wall"}.get(s.mat, "hit_wood"), to)


static func _flight(d: float) -> float:
	return d / 20.0


func _new_item(k: String, type: int, p: Vector2, ammo: Array, from := 0) -> void:
	_item_id += 1
	rpc("cl_item", _item_id, k, type, p, ammo, from)


## Now and then a zombie drops something: holding out pays.
func _loot(p: Vector2) -> void:
	if not drill and horde.rng.randf() < DB.DROP_CHANCE and room.kind_at(p) == Room.FREE:
		_supply(p)


@rpc("authority", "call_local", "reliable")
func cl_item(id: int, k: String, type: int, p: Vector2, ammo: Array, from := 0) -> void:
	if room == null:
		return
	items[id] = {"kind": k, "type": type, "pos": p, "ammo": ammo, "from": from, "until": clock + Backpack.SHY, "away": false}
	_note_state()
	view.add_item(id, k, type, p)


## Close enough, standing, and it is still there.
func near_item(q: int, id: int) -> bool:
	return items.has(id) and players.has(q) and not _vit[q].down and players[q].pos.distance_to(items[id].pos) <= 2.0


## Uses left in an item on the ground.
func uses_of(q: int, it: Dictionary) -> int:
	return 1 if it.kind != "weapon" else players[q].mag_of(it.type) if it.ammo.is_empty() else it.ammo[0]


## First come, first served, as long as there is room.
@rpc("any_peer", "call_local", "reliable")
func sv_take(id: int) -> void:
	var q := _caller()
	if not near_item(q, id) or medic.busy(q):
		return
	var it: Dictionary = items[id]
	if it.kind == "ammo":
		var n := arsenal.box(q)
		if n > 0:
			dispenser.taken(id)
			rpc("cl_item_gone", id)
			rpc_id(q, "cl_got", "ammo", n, [])
		return
	if it.from == q and clock < it.until - 0.1:
		return
	if (not Arsenal.is_main(it.type) or it.kind != "weapon") and not backpack.put(q, it.kind, it.type, uses_of(q, it)):
		return
	rpc("cl_item_gone", id)
	rpc_id(q, "cl_got", it.kind, it.type, it.ammo)


## Where an exchanged item can be left: where the other one was, or a free spot right next to it. INF if there is none.
func drop_spot(p: Vector2) -> Vector2:
	var best := Vector2.INF
	var c := Room.cell_of(p)
	for y in range(-2, 3):
		for x in range(-2, 3):
			var at := p if x == 0 and y == 0 else Room.center(c + Vector2i(x, y))
			if room.kind_at(at) == Room.FREE and at.distance_to(p) < best.distance_to(p) and not room.walled(p, at) and not dispenser.covers(at) \
					and not items.values().any(func(o: Dictionary) -> bool: return o.pos != p and o.pos.distance_to(at) < 0.4):
				best = at
	return best


@rpc("authority", "call_local", "reliable")
func cl_item_gone(id: int) -> void:
	if room == null:
		return
	items.erase(id)
	view.remove_item(id)


@rpc("authority", "call_local", "reliable")
func cl_got(k: String, type: int, ammo: Array) -> void:
	if me():
		me().got(k, type, ammo)
		Sfx.at2("pickup", me().pos)


## Everything within reach, nearest first.
func items_near(p: Vector2) -> Array:
	var out := items.keys().filter(func(i: int) -> bool: return items[i].pos.distance_to(p) < Backpack.REACH)
	out.sort_custom(func(a: int, b: int) -> bool: return items[a].pos.distance_squared_to(p) < items[b].pos.distance_squared_to(p))
	return out


func item_near(p: Vector2) -> int:
	var all := items_near(p)
	return all[0] if not all.is_empty() else -1


static func trap_size(type: int, rot: int) -> Vector2i:
	var s: Vector2i = DB.TRAPS[type].size
	return Vector2i(s.y, s.x) if rot % 2 == 1 else s


func trap_ok(type: int, c: Vector2i, rot := 0) -> bool:
	var r := Rect2i(c, trap_size(type, rot))
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var k := Vector2i(x, y)
			if not room.inside(k) or room.kind[room.idx(k)] != Room.FREE:
				return false
	var liquid := [DB.TRAPS[type].id, ""]
	for t in traps.values():
		liquid[1] = DB.TRAPS[t.type].id
		if "water" in liquid and "electric" in liquid:      # the electric floor can be placed in water
			continue
		if r.intersects(Rect2i(t.c, trap_size(t.type, t.rot))):
			return false
	return true


@rpc("any_peer", "call_local", "reliable")
func sv_trap(slot: int, number: int, c: Vector2i, rot: int) -> void:
	var q := _caller()
	if rot < 0 or rot > 3 or not players.has(q) or _vit[q].down:
		return
	if medic.busy(q) or not backpack.has(q, slot, number, "trap") or not trap_ok(backpack.bags[q][slot][1], c, rot):
		if backpack.bags.has(q):
			backpack.send(q)
		return
	_put_trap(q, backpack.take(q, slot, number, "trap")[1], c, rot)


func _put_trap(q: int, type: int, c: Vector2i, rot: int) -> void:
	_trap_id += 1
	if DB.TRAPS[type].kind == "sentry":
		rpc("cl_turret", _trap_id, (Vector2(c) + Vector2(trap_size(type, rot)) * 0.5) * Room.CELL, q, DB.TRAPS[type].time)
		return
	rpc("cl_trap", _trap_id, type, c, rot)
	traps[_trap_id]["mul"] = 1.0 + players[q].stat("trap")


@rpc("authority", "call_local", "reliable")
func cl_trap(id: int, type: int, c: Vector2i, rot: int) -> void:
	if room == null:
		return
	traps[id] = {"type": type, "c": c, "rot": rot, "charges": DB.TRAPS[type].charges, "cd": 0.8, "hp": DB.TRAPS[type].get("hp", 0.0), "fire": 0.0}
	view.add_trap(id, type, c, rot)
	Sfx.at2({"water": "splash", "oil": "splash", "tacks": "tacks"}.get(DB.TRAPS[type].id, "place"), (Vector2(c) + Vector2(trap_size(type, rot)) * 0.5) * Room.CELL)


func _trap_area(t: Dictionary) -> Rect2:
	return Rect2(Vector2(t.c) * Room.CELL, Vector2(trap_size(t.type, t.rot)) * Room.CELL)


func _server_traps(dt: float) -> void:
	for id in traps.keys():
		if not traps.has(id):
			continue
		var t: Dictionary = traps[id]
		var d: Dictionary = DB.TRAPS[t.type]
		var mul: float = t.get("mul", 1.0)
		var area := _trap_area(t)
		_by = "crush" if d.kind == "fall" else "trap"
		if t.fire > 0.0:                                 # burning oil
			t.fire -= dt
			for z in horde.in_rect(area.grow(0.2)):
				z.burn = maxf(z.burn, 2.0)
			if t.fire <= 0.0:
				rpc("cl_trap_fire", id, true, Vector2.ZERO)
				continue
		t.cd -= dt
		if t.cd > 0.0 or phase != P.SIEGE:
			continue
		var mid := area.get_center()
		var dir := Vector2(Room.DIRS[t.rot])
		var end := Vector2.ZERO
		match d.kind:
			"area":
				var on := horde.in_rect(area.grow(d.get("reach", 0.0)))
				if d.id == "electric":                      # connected water spreads the shock
					for w in traps.values():
						if DB.TRAPS[w.type].id == "water" and _trap_area(w).grow(0.3).intersects(area):
							for z in horde.in_rect(_trap_area(w)):
								if not on.has(z):
									on.append(z)
					for z in staff.wired(area):              # and so does the floor mopped by the Cleaner
						if not on.has(z):
							on.append(z)
				on = on.filter(func(z: Horde.Z) -> bool: return DB.ZOMBIES[z.type].id != "developer")      # knows where to step
				if on.is_empty():
					continue
				t.cd = d.period
				for z in on:
					horde.effects(z, d)
					horde.damage(z, d.dmg * mul, (z.pos - mid).normalized(), d.get("kb", 0.0), d.get("stun", 0.0))
				if d.charges == 0:
					continue
			"mine":
				if horde.in_rect(area.grow(d.get("reach", 0.0))).is_empty():
					continue
				_blast(mid, d.radius, d.dmg * mul, d.kb)
				for f in room.furn.values():
					if Room.center(f.c).distance_to(mid) < d.radius * 0.7:
						_hurt_furn.call_deferred(f.id, 60.0)
			"fall":
				var hitbox := Rect2(mid + dir * 1.3 - Vector2(0.9, 0.9), Vector2(1.8, 1.8))
				var under := horde.in_rect(hitbox)
				if under.size() < 2 and not under.any(func(z: Horde.Z) -> bool: return DB.ZOMBIES[z.type].has("brk")):
					continue
				for z in under:
					horde.damage(z, d.dmg * mul, dir, 2.0, d.stun)
			"laser":
				var reach := room.ray(mid + dir * 0.3, dir, 16.0)
				var hit := false
				for z in horde.list.duplicate():
					var r: Vector2 = z.pos - mid
					if r.dot(dir) > 0.0 and r.dot(dir) < reach and absf(r.cross(dir)) < 0.35:
						hit = true
						horde.damage(z, d.dmg * mul, dir, 0.0)
				if not hit:
					continue
				t.cd = d.period
				end = mid + dir * reach
			_: continue
		t.charges -= 1
		rpc("cl_trap_fire", id, t.charges <= 0, end)


## Explosion: what it does to players is up to Friendly.blast. Sets oil on fire. Returns the kills.
func _blast(p: Vector2, r: float, dmg: float, kb: float) -> int:
	var n := 0
	for z in horde.in_radius(p, r):
		var v := z.pos - p
		if horde.damage(z, dmg * (1.0 - 0.5 * v.length() / r), v.normalized(), kb, 0.6, {"how": "blast"}):
			n += 1
	for t in traps.values():
		if DB.TRAPS[t.type].id == "oil" and _trap_area(t).grow(r * 0.5).has_point(p):
			_burn_oil(t)
	_shake_props(p, r, dmg)
	return n


func _ignite(o: Vector2, d: Vector2, reach: float) -> void:
	for t in traps.values():
		if DB.TRAPS[t.type].id == "oil" and t.fire <= 0.0:
			for k in range(1, int(reach) + 1):
				if _trap_area(t).has_point(o + d * k):
					_burn_oil(t)
					break
	for k in range(1, int(reach) + 1):
		zones.ignite(o + d * k, 0.2)


func _burn_oil(t: Dictionary) -> void:
	if t.fire <= 0.0:
		t.fire = 7.0
		rpc("cl_oil", traps.find_key(t))


@rpc("authority", "call_local", "reliable")
func cl_oil(id: int) -> void:
	if room == null:
		return
	view.burn_trap(id)
	if traps.has(id):
		var p := _trap_area(traps[id]).get_center()
		Sfx.hold("oil%d" % id, "fire", Vector3(p.x, 0.2, p.y), 0.0, 7.0)


@rpc("authority", "call_local", "reliable")
func cl_trap_fire(id: int, gone: bool, end: Vector2) -> void:
	if room == null:
		return
	if not traps.has(id):
		return
	var t: Dictionary = traps[id]
	var mid := _trap_area(t).get_center()
	var p := Vector3(mid.x, 0, mid.y)
	var snd: String = TRAP_SOUND.get(DB.TRAPS[t.type].id, "")
	if snd != "":
		Sfx.at(snd, p)
	match DB.TRAPS[t.type].id:
		"mine", "copybomb": fx.boom(p)
		"electric":
			for k in 4:
				fx.arc(p + Vector3(randf_range(-0.5, 0.5), 0.05, randf_range(-0.5, 0.5)), p + Vector3(randf_range(-0.6, 0.6), randf_range(0.3, 1.4), randf_range(-0.6, 0.6)))
			fx.flash(p + Vector3(0, 0.6, 0), Color(0.4, 0.8, 1.0), 6.0, 0.3)
		"laser": fx.tracer(p + Vector3(0, 0.42, 0), Vector3(end.x, 0.42, end.y), false, "", false, "laser")
		"vending":
			fx.shake = 0.25
			view.fall_trap(id)
			traps.erase(id)
			return
	if gone:
		traps.erase(id)
		view.remove_trap(id)


# ---------- continuous network ----------
## Gestures others can see too: reload, trap, dodge.
@rpc("any_peer", "call_local", "unreliable")
func sv_act(k: String, t: float) -> void:
	var q := _caller()
	if players.has(q) and is_finite(t) and (k == "reload" or Player.ACTS.has(k)):
		for o in multiplayer.get_peers():
			if o != q:
				rpc_id(o, "cl_act", q, k, t)
		if q != 1:
			cl_act(q, k, t)


@rpc("authority", "unreliable")
func cl_act(q: int, k: String, t: float) -> void:
	var p: Player = players.get(q)
	if p == null or p.local:
		return
	if k == "reload":
		p.reloading = clampf(t, 0.0, 6.0)
	elif Player.ACTS.has(k):
		p.act(k)


## Where a player is, what they look at and hold. The referee decides, then everyone else hears of it.
@rpc("any_peer", "call_local", "unreliable_ordered")
func sv_state(said: int, p: Vector2, yaw: float, wpn: int, g: int, u: bool, spr: bool) -> void:
	var q := _caller()
	if room == null or not players.has(q) or absent.has(q) or wpn < 0 or wpn >= DB.WEAPONS.size() or not p.is_finite() or not is_finite(yaw) or g >= 0 and not room.furn.has(g):
		return
	if q != 1:
		if not ref.step(q, p, said, g):
			return
		players[q].net_state(p, yaw, wpn, g, u, spr)
	for o in multiplayer.get_peers():
		if o != q:
			rpc_id(o, "cl_state", q, p, yaw, wpn, g, u, spr)


@rpc("authority", "call_remote", "unreliable_ordered")
func cl_state(q: int, p: Vector2, yaw: float, wpn: int, g: int, u: bool, spr: bool) -> void:
	if players.has(q) and not players[q].local:
		players[q].net_state(p, yaw, wpn, g, u, spr)


## The referee does not agree with where this computer puts its player.
@rpc("authority", "call_remote", "reliable")
func cl_pull(at: Vector2, n: int) -> void:
	if room == null or me() == null:
		return
	_stamp = n
	if me().pos.distance_to(at) > 0.05:
		fixes += 1
		me().put_back(at)


@rpc("authority", "call_remote", "unreliable")
func cl_horde(b: PackedByteArray) -> void:
	if room:
		hview.apply_snapshot(b)


func _physics_process(dt: float) -> void:
	if room == null:
		return
	if phase <= P.SIEGE and not (paper and present().is_empty()):
		phase_t += dt
	if phase == P.SIEGE and not server:
		stage = Balance.stage_at(phase_t)
	if leaving > 0.0:
		leaving = maxf(0.0, leaving - dt)
	hview.now = phase_t
	if server:
		horde.now = phase_t
	combo_t -= dt
	if combo_t <= 0.0:
		combo = 0
	if bot_mode:
		_sync_check(dt)
	if not server:
		alive_z = hview.items.size()
		return
	var t0 := Time.get_ticks_usec()
	_server_phase(dt)
	horde.players.clear()
	for q in players:
		if not _vit[q].down and not absent.has(q):
			horde.players[q] = players[q].pos
	if phase == P.SIEGE:                          # decoys count as targets, with a negative id
		for id in traps:
			if DB.TRAPS[traps[id].type].kind == "decoy":
				horde.players[-id] = _trap_area(traps[id]).get_center()
	horde.gear.clear()
	if phase == P.SIEGE:
		for id in traps:
			if DB.TRAPS[traps[id].type].id not in ["water", "oil"]:
				horde.gear[id] = _trap_area(traps[id]).get_center()
		for id in turrets:
			horde.gear[id] = turrets[id].pos
	if phase <= P.SIEGE and not (paper and present().is_empty()):
		kick.tick(dt)
		horde.tick(dt)
		staff.tick(dt)
		zones.tick(dt)
		bombs.tick(dt)
		gadgets.tick(dt)
		_server_traps(dt)
		_by = ""
		_server_turrets(dt)
		_server_vitals(dt)
		dispenser.tick(dt)
		medic.tick(dt)
	for z in horde.list:
		hview.target(z.id, z.type, z.state, z.yaw, z.pos)
	for z in horde.allies:
		hview.target(z.id, z.type, z.state | HordeView.OURS, z.yaw, z.pos)
	alive_z = horde.list.size()
	_snap -= dt
	if _snap <= 0.0 and multiplayer.get_peers().size() > 0:
		_snap = 1.0 / 15.0
		for b in horde.snapshots():
			rpc("cl_horde", b)
	_points_t -= dt
	if _points_t <= 0.0 and points != _points_sent:
		_points_t = 0.25
		_points_sent = points
		rpc("cl_points", points)
	sim_ms = lerpf(sim_ms, (Time.get_ticks_usec() - t0) / 1000.0, 0.05)


## Test: clients send the fingerprint of their state; it must match a recent state of the server.
func _print_of() -> int:
	return hash([level, room.kind, room.furn.keys(), traps.keys(), items.keys(), room.entries.map(func(e: Dictionary) -> bool: return e.open)])


## Several changes in one tick (a new floor, two moves): a client may receive them in two frames and be checked in between.
func _note_state() -> void:
	if server and bot_mode:
		_hist.append(_print_of())


func _sync_check(dt: float) -> void:
	var h := _print_of()
	if server:
		_hist.append(h)
		if _hist.size() > 900:
			_hist.pop_front()
		return
	_chk -= dt
	if _chk <= 0.0:
		_chk = 2.0
		rpc_id(1, "sv_check", h, _state_text())


func _state_text() -> String:
	return "floor %d phase %d t=%.1f furniture=%s traps=%s items=%s open=%s grid=%d" % [level, phase, phase_t, hash(room.furn.keys()), traps.keys(), items.keys(), room.entries.map(func(e: Dictionary) -> int: return int(e.open)), hash(room.kind)]


@rpc("any_peer", "reliable")
func sv_check(h: int, info: String) -> void:
	if not bot_mode:                                  # only tests compare notes: nobody else may write in the log of a server
		return
	var good := _hist.has(h) or h == _print_of()      # the current state too: it may have changed after the last tick
	sync[0 if good else 1] += 1
	var late := _hist.size() - 1 - _hist.rfind(h)
	if good and h != _print_of() and late > 45:
		print("SYNC %d ticks late: %s" % [late, info])
	if not good:
		print("SYNC mismatch\n  client: %s\n  server: %s" % [info, _state_text()])


# ---------- camera and helpers ----------
func cam_axes() -> Array[Vector2]:
	return [Vector2(cos(cam_yaw), -sin(cam_yaw)), Vector2(sin(cam_yaw), cos(cam_yaw))]


func mouse_ground(y: float) -> Vector2:
	var m := get_viewport().get_mouse_position()
	var o := cam.project_ray_origin(m)
	var d := cam.project_ray_normal(m)
	if absf(d.y) < 0.01:
		return me().pos if me() else Vector2.ZERO
	var t := (y - o.y) / d.y
	return Vector2(o.x + d.x * t, o.z + d.z * t)


func downed_near(p: Player) -> Player:
	var d := downed_nearest(p)
	return d if d and d.pos.distance_to(p.pos) < 1.4 else null


func downed_nearest(p: Player) -> Player:
	var best: Player = null
	for o: Player in players.values():
		if o != p and o.down and (best == null or o.pos.distance_to(p.pos) < best.pos.distance_to(p.pos)):
			best = o
	return best


## While a menu is open the character stands still, and for a moment afterwards: the key that closed it must not reach the game.
func hands_off(on: bool) -> void:
	_menu_open = on
	_hush = 0.15
	Controls.settle()


## One person and no network: no clock ever chooses for them.
func alone() -> bool:
	return multiplayer.multiplayer_peer is OfflineMultiplayerPeer and not bot_mode


## A new run, from the last page.
func again() -> void:
	if phase > P.CLEAR and alone():
		_exit_t = 0.0
		new_room(1)


func hushed() -> bool:
	return _menu_open or _hush > 0.0


func _unhandled_input(e: InputEvent) -> void:
	if hushed():
		return
	if e is InputEventMouseMotion and e.relative.length() > 3.0:
		mouse_active = true
	elif e is InputEventJoypadMotion and absf(e.axis_value) > 0.5:
		mouse_active = false
	if e.is_action_pressed("cam_left"):
		cam_target -= PI / 2
	elif e.is_action_pressed("cam_right"):
		cam_target += PI / 2
	elif e.is_action_pressed("zoom_in"):
		cam.size = maxf(7.0, cam.size - 1.0)
	elif e.is_action_pressed("zoom_out"):
		cam.size = minf(18.0, cam.size + 1.0)


## The glass of closed doors suffers from whoever is really hitting it, much faster once the siege has begun.
func _batter(dt: float) -> void:
	if phase >= P.CLEAR or view == null:
		return
	var busy := PackedInt32Array()
	busy.resize(room.entries.size())
	for v: HordeView.V in hview.items.values():
		if v.state == Horde.S.BANG and v.clip in HordeView.SMASH:
			var near := 0
			for i in room.entries.size():
				if v.pos.distance_squared_to(room.entries[i].pos) < v.pos.distance_squared_to(room.entries[near].pos):
					near = i
			busy[near] += 1
	for i in busy.size():
		if busy[i] > 0:
			view.batter(i, dt * minf(busy[i], 3.0) / DB.GLASS_TIME * (3.0 if phase == P.SIEGE else 1.0), fx)


## Groans, hits on doors, horde murmur, decoy phones and heartbeat: they come from what is visible, on every computer independently.
func _voices(dt: float, m: Player) -> void:
	if phase >= P.CLEAR:
		return
	var n := hview.items.size()
	if n > 6:
		Sfx.hold("horde", "horde", Vector3(m.pos.x, 1, m.pos.y), clampf(n / 6.0, 0.0, 12.0) - 8.0, 0.5)
	if m.hp < 30.0 and not m.down:
		Sfx.hold("heart", "heart", Vector3(m.pos.x, 1, m.pos.y), 0.0, 0.5)
	_groan_t -= dt
	if _groan_t > 0.0:
		return
	_groan_t = randf_range(0.18, 0.5)
	for id in traps:
		if DB.TRAPS[traps[id].type].kind == "decoy" and phase == P.SIEGE:
			Sfx.at2("decoy", _trap_area(traps[id]).get_center())
	if n == 0:
		return
	var all := hview.items.values()
	var v: HordeView.V = all.pick_random()
	for i in 3:                                      # the near ones more often
		var o: HordeView.V = all.pick_random()
		if o.pos.distance_squared_to(m.pos) < v.pos.distance_squared_to(m.pos):
			v = o
	if v.state == Horde.S.BANG:
		Sfx.at2("door_bang", v.pos)
	elif randf() < 0.25 + 0.5 / (1.0 + n * 0.1):
		var d: Dictionary = DB.ZOMBIES[v.type]
		Sfx.at2("brute" if d.id in ["janitor", "ceo", "manager"] else ("snarl" if d.id == "junior" else "groan"), v.pos, 0.0, 1.0 / (d.scale * v.size))


func _process(dt: float) -> void:
	clock += dt
	_hush -= dt
	for it: Dictionary in items.values():
		if it.from != 0 and not it.away and (not players.has(it.from) or players[it.from].pos.distance_to(it.pos) > Backpack.REACH + 0.25):
			it.away = true
	var m := me()
	if m == null or room == null:
		return
	cam_yaw = lerpf(cam_yaw, cam_target, 1.0 - exp(-dt * 9.0))
	var focus := Vector3(m.pos.x, 0.8, m.pos.y)
	if mouse_active and not bot_mode:
		var look := (mouse_ground(0.8) - m.pos).limit_length(8.0) * 0.16
		focus += Vector3(look.x, 0, look.y)
	var off := Vector3(sin(cam_yaw) * cos(0.82), sin(0.82), cos(cam_yaw) * cos(0.82))
	var prev: Vector3 = cam.get_meta("f", focus)
	focus = prev.lerp(focus, 1.0 - exp(-dt * 7.0))
	cam.set_meta("f", focus)
	Sfx.listen(Vector3(m.pos.x, 0.8, m.pos.y), cam_yaw)
	_voices(dt, m)
	_batter(dt)
	if flicker > 0.0:
		flicker -= dt
		var full := 0.07 if memo.get("id", "") == "blackout" else 0.26
		_env.ambient_light_energy = full * (randf_range(0.1, 1.3) if flicker > 0.0 else 1.0)
	_smoulder()
	fx.shake = maxf(0.0, fx.shake - dt * 0.7)
	var jit := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * fx.shake * (0.25 if Fx.calm else 1.0)
	jit += Vector3(fx.kick.x, 0, fx.kick.y)
	cam.look_at_from_position(focus + off * 40.0 + jit, focus + jit, Vector3.UP)
	view.cutaway(Vector2(sin(cam_target), cos(cam_target)), m.pos, dt)
	view.floor_mat.set_shader_parameter("grid", 1.0 if m.grab >= 0 else (0.35 if phase == P.PREP else 0.0))
	if _hl != m.hover:
		view.highlight(_hl, false)
		_hl = m.hover
		view.highlight(_hl, true)
