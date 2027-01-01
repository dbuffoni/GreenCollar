class_name Horde
extends RefCounted
## Horde simulation, server only. Pure data: no nodes, no physics engine.

signal hurt(id: int, clip: String, part: int, how: String, secs: float, dir: Vector2)      # reaction to the hit and lost parts (Gore)
signal died(id: int, dir: Vector2)
signal dropped(pos: Vector2)
signal burnt(z: Z)                        # it was the fire that killed it, a green one
signal exploded(pos: Vector2, radius: float)
signal acted(z: Z, what: String)              # special action: "begin", "hit", "shot", "empty", "rage", "cancel"
signal gripped(peer: int, id: int)            # id 0: free
signal hit_player(peer: int, dmg: float, by: Z)
signal hit_furn(id: int, dmg: float)
signal kicked(id: int, dir: Vector2)          # chair or plant knocked over

enum S { BANG, ENTER, CHASE, ATTACK, BREAK, STUN, SHOCKED, FALLEN,    # SHOCKED and FALLEN: stunned, but it looks different
	BREAK_LOW, TRIP, TRIP_FALL,
	ACT, ACT2 }                                       # low furniture; trips and recovers; trips and falls; own action; second action
const RADIUS := Room.BODY
const DRAG := 16.0           # how fast a push dies out: v² / (2 * DRAG) metres
const MAX := Balance.MAX_ALIVE

class Z:
	var id: int
	var type: int
	var pos: Vector2
	var yaw := 0.0
	var hp := 1.0
	var state := S.BANG
	var entry := -1
	var lat := 0.0
	var kb := Vector2.ZERO
	var shove := Vector2.ZERO      # sent back by a kick, m/s, for shove_t seconds
	var shove_t := 0.0
	var stun := 0.0
	var timer := 0.0
	var target := 0
	var speed := 1.0
	var struck := false
	var age := 0.0                 # personal clock: no two stagger to the same rhythm
	var sway := 1.0                # width of the stagger
	var freq := 1.0
	var pause := 0.0               # stops for a moment, then moves on
	var next_pause := 0.0
	var mood := 1.0                # mood of the moment: multiplies the pace (Gait)
	var turn := -1
	var burst := 0.0               # sudden sprint
	var act := 0.0                 # seconds left of the special action
	var act_len := 1.0
	var act_cd := 0.0
	var hit := false               # the action has already taken effect
	var from := Vector2.ZERO
	var at := Vector2.ZERO         # where it jumps, vomits, throws
	var job := 0                   # trap to unplug or furniture to throw
	var held := 0                  # who it is holding
	var grip := 0.0
	var ammo := 0
	var shots := 0
	var max_hp := 1.0
	var raged := false
	var burn := 0.0
	var stun_as := S.STUN
	var slow := 0.0
	var cut := 0                   # lost parts (Gore)
	var react := 0.0               # pause before the next light reaction
	var trip := 0.0                # seconds of stumbling still to get through
	var trip_cd := 0.0
	var look := 0.0                # next look at the bodies on the floor
	var go := Vector2.ZERO         # momentum while tripping
	var mark := 0.0                # extra damage taken from everyone (Highlighter)
	var mark_t := 0.0
	var pin := 0.0                 # seconds still fixed to the floor: it bites, but does not move, and the others have to go round it
	var green := 0                 # who set it alight with green flames; for an ally, whose it is
	var foe: Z = null              # allies only
	var by_gadget := false         # the damage being dealt, or that killed it, comes from a gadget: it sets off nothing else

var room: Room
var list: Array[Z] = []
var bodies: Array[Vector2] = []      # recent bodies: they get tripped over
var players := {}              # peer -> Vector2, only those standing
var hp_scale := 1.0
var floor_n := 1
var sd := 0                     # floor seed, for Gait
var now := 0.0                 # phase clock, the same on every computer (World.phase_t)
var hold := false              # quiet time: whoever is outside stays outside
var roster: Array[int] = [0]      # types on duty (Shift.roster)
var memo := {}                 # the floor's memo (Shift)
var gear := {}                 # placed traps: id -> centre (for the Developer)
var slick: Array[Vector3] = [] # wet floors: x, y, radius
var lures := {}                # id -> {pos, r, next}: a phone is ringing there (Bombs)
var pinned: Array[Z] = []
var allies: Array[Z] = []      # converted by Project Evergreen: out of the list, so nothing counts, aims at or shoots them
var focus := 0                 # the "fired" player: the horde follows only them
var focus_t := 0.0
var _next_id := 1
var _hash := {}
var _flow_t := 0.0
var _dirty := true
var rng := RandomNumberGenerator.new()
var gore_rng := RandomNumberGenerator.new()      # kept apart: cuts do not change the rest of the game


func setup(r: Room, level: int) -> void:
	room = r
	floor_n = level
	list.clear()
	bodies.clear()
	gear.clear()
	slick.clear()
	lures.clear()
	pinned.clear()
	allies.clear()
	focus_t = 0.0
	hold = false
	hp_scale = Balance.hp_scale(level)
	_dirty = true


func mark_dirty() -> void:
	_dirty = true


func spawn(type: int, entry: int) -> Z:
	if list.size() >= MAX:
		return null
	var z := Z.new()
	z.id = _next_id
	_next_id = _next_id % 60000 + 1
	z.type = type
	z.hp = DB.ZOMBIES[type].hp * hp_scale * memo.get("hp", 1.0)
	z.max_hp = z.hp
	z.act_cd = rng.randf_range(1.0, 4.0)
	z.ammo = DB.GUARD_AMMO if DB.ZOMBIES[type].id == "guard" else 0
	z.speed = Gait.speed(type, z.id, floor_n, sd) * memo.get("speed", 1.0)
	z.age = rng.randf_range(0.0, 60.0)
	z.sway = rng.randf_range(0.25, 0.85)
	z.freq = rng.randf_range(0.6, 1.9)
	z.next_pause = rng.randf_range(0.5, 6.0)
	z.entry = entry
	z.lat = rng.randf_range(-0.5, 0.5)
	var e := room.entries[entry]
	z.pos = e.pos - e.dir * rng.randf_range(0.5, 6.0) + Vector2(-e.dir.y, e.dir.x) * z.lat
	z.state = S.ENTER if e.open else S.BANG
	z.yaw = atan2(e.dir.x, e.dir.y)
	list.append(z)
	return z


func tick(dt: float) -> void:
	_flow_t -= dt
	focus_t -= dt
	if _flow_t <= 0.0 or _dirty:
		_flow_t = 0.25
		_dirty = false
		var t := []
		var only := focus_t > 0.0 and players.has(focus)
		for p in players:
			if not only or p == focus or p < 0:              # decoys distract anyway
				t.append(Room.cell_of(players[p]))
		room.compute_flow(t)
	_hash.clear()
	for z in list:
		var k := Room.cell_of(z.pos)
		if _hash.has(k):
			_hash[k].append(z)
		else:
			_hash[k] = [z]
	pinned = list.filter(func(o: Z) -> bool: return o.pin > 0.0)
	for z: Z in list.duplicate():                      # a guard can kill while we iterate
		if z.hp > 0.0:
			_step(z, dt)
	for z in list.filter(func(o: Z) -> bool: return o.burn > 0.0):
		z.burn -= dt
		if damage(z, 22.0 * dt, Vector2.ZERO, 0.0) and z.green:
			burnt.emit(z)


## Gets up where this one fell, for player q.
func ally(z: Z, q: int) -> Z:
	var a := Z.new()
	a.id = _next_id
	_next_id = _next_id % 60000 + 1
	a.type = z.type
	a.pos = z.pos
	a.yaw = z.yaw
	a.green = q
	a.state = S.CHASE
	allies.append(a)
	return a


func _step(z: Z, dt: float) -> void:
	var want := Vector2.ZERO
	z.timer -= dt
	z.trip_cd -= dt
	z.look -= dt
	z.react -= dt
	z.mark_t -= dt
	z.pin -= dt
	if z.entry >= 0:
		var e := room.entries[z.entry]
		var depth: float = (z.pos - e.pos).dot(e.dir)
		if hold and depth <= 0.0:                  # waits, and steps back from the doorway
			z.state = S.CHASE
			if depth > -0.6 and e.open:
				want = -e.dir * 0.8
		elif not e.open:
			z.state = S.BANG
			if depth < -0.55:
				want = e.dir * minf(z.speed, 1.5)
		elif depth > 0.2:
			z.entry = -1
			z.state = S.CHASE
		else:
			z.state = S.ENTER
			var inner: Vector2 = z.pos + e.dir * maxf(0.3, 0.25 - depth)
			if depth > -0.45 and room.kind_at(inner) != Room.FREE:
				var fid := room.owner_id[room.idx(Room.cell_of(inner))]
				if fid >= 0:
					_break(z, fid)
				else:                              # a wall corner, not furniture: go back towards the middle of the door
					want = (e.pos + e.dir * 0.8 - z.pos).normalized() * z.speed
			else:
				want = e.dir * z.speed
	elif z.stun > 0.0:
		stop_act(z)
		z.stun -= dt
		z.state = z.stun_as
		if z.stun <= 0.0:
			z.stun_as = S.STUN
	elif z.trip > 0.0:
		z.trip -= dt
		want = z.go
		z.go = z.go.move_toward(Vector2.ZERO, dt * (3.5 if z.state == S.TRIP_FALL else 1.2))
	else:
		z.act_cd -= dt
		if z.act > 0.0 or (z.act_cd <= 0.0 and z.pin <= 0.0 and _special(z)):
			_acting(z, dt)
			return
		want = _stagger(z, _think(z), dt)
		if z.cut & Gore.LEGS:                       # without a leg it drags itself
			want = want.limit_length(0.65)
		if z.slow > 0.0:
			z.slow -= dt
			want *= 0.4
	if z.stun <= 0.0 and want != Vector2.ZERO:
		z.yaw = lerp_angle(z.yaw, atan2(want.x, want.y), minf(1.0, dt * 9.0))
	_move(z, want, dt)


# ---------- special actions ----------
func leaping(z: Z) -> bool:
	return z.act > 0.0 and DB.ZOMBIES[z.type].id == "junior"


func _begin(z: Z, state := S.ACT, secs := 0.0) -> bool:
	z.state = state
	z.act_len = secs if secs > 0.0 else DB.ZOMBIES[z.type].act[0]
	z.act = z.act_len
	z.act_cd = DB.ZOMBIES[z.type].act[1] * rng.randf_range(0.8, 1.4)
	z.hit = false
	z.from = z.pos
	return true


## Interrupted or dead: lets go of the grip, the furniture, the wire.
func stop_act(z: Z) -> void:
	if z.held != 0:
		gripped.emit(z.held, 0)
		z.held = 0
	if z.act > 0.0:
		z.act = 0.0
		if not z.hit:
			z.hit = true
			acted.emit(z, "cancel")


## The nearest standing player it can really see (no walls or tall furniture in between). Not decoys.
func _seen(z: Z, near: float, far: float) -> int:
	var best := 0
	for p: int in players:
		var v: Vector2 = players[p] - z.pos
		var d := v.length()
		if p > 0 and d >= near and d < far and room.ray(z.pos, v / maxf(d, 0.01), d) >= d - 0.05 and not room.walled(z.pos, players[p]):
			far = d
			best = p
	return best


## They are hurt like the others, but nobody pins them down, draws them in or talks them round.
static func steady(z: Z) -> bool:
	return DB.ZOMBIES[z.type].id in ["ceo", "janitor"]


## Whoever is within r walks towards p, around furniture and walls.
func lure(id: int, p: Vector2, r: float) -> void:
	lures[id] = {"pos": p, "r": r, "next": room.way_to(p)}


func _lured(z: Z) -> Variant:
	for l: Dictionary in lures.values():
		if z.pos.distance_to(l.pos) > l.r or steady(z):
			continue
		if z.pos.distance_to(l.pos) < 0.7:
			z.yaw = lerp_angle(z.yaw, atan2(l.pos.x - z.pos.x, l.pos.y - z.pos.y), 0.2)
			return Vector2.ZERO
		var c := Room.cell_of(z.pos)
		var j: int = l.next[room.idx(c)] if room.inside(c) else -1
		if j < 0:
			return (l.pos - z.pos).limit_length(1.0) * z.speed
		if room.kind[j] != Room.FREE:
			return _obstacle(z, j)
		return (Room.center(Vector2i(j % room.w, j / room.w)) - z.pos).normalized() * z.speed
	return null


func _trap_near(z: Z) -> int:
	if DB.ZOMBIES[z.type].id != "developer" or not Gore.able("developer", z.cut):
		return 0
	var best := 0
	var bd := 6.0
	for k: int in gear:
		var v: Vector2 = gear[k] - z.pos
		var d := v.length()
		if d < bd and room.gap(z.pos, v / maxf(d, 0.01), d) >= d - 0.6 and not room.walled(z.pos, gear[k]):
			bd = d
			best = k
	return best


## Is it time for its action? If so, starts it.
func _special(z: Z) -> bool:
	var d: Dictionary = DB.ZOMBIES[z.type]
	if not d.has("act") or not Gore.able(d.id, z.cut) or z.state == S.ATTACK and z.timer > 0.0 and d.id != "accountant":
		return false
	z.act_cd = rng.randf_range(0.3, 0.45)              # if it is not the moment, it thinks again shortly
	var who := 0
	match d.id:
		"junior":
			var to := _landing(z)
			if to == Vector2.INF:
				return false
			z.at = to
			z.yaw = atan2(to.x - z.pos.x, to.y - z.pos.y)
			return _begin(z)
		"janitor":
			who = _seen(z, 2.0, 9.0)
			z.job = _liftable(z) if who else -1
			if z.job < 0:
				return false
			z.at = players[who]
		"manager":
			who = _seen(z, 1.1, 3.3)
			if who == 0:
				return false
			z.at = z.pos + (players[who] - z.pos).limit_length(1.9)
		"cleaner":
			who = _seen(z, 1.2, 5.0)
			if who == 0:
				return false
			z.at = z.pos + (players[who] - z.pos).limit_length(2.6)
		"director":
			if in_radius(z.pos, 7.0).size() < 4:
				return false
		"ceo":
			if not z.raged and z.hp < z.max_hp * 0.5:
				z.raged = true
				_begin(z, S.ACT2, 1.8)
				acted.emit(z, "begin")
				return true
			var up := players.keys().filter(func(p: int) -> bool: return p > 0)
			if up.is_empty():
				return false
			who = up[rng.randi() % up.size()]
			z.job = who
			z.at = players[who]
		"guard":
			if z.ammo <= 0:
				z.act_cd = INF
				return false
			who = _seen(z, 1.4, 11.0)
			if who == 0:
				return false
			z.shots = mini(rng.randi_range(1, 3), z.ammo)
			z.at = Vector2(rng.randf_range(-1.5, 1.5), rng.randf_range(2.0, 5.0))      # where it looks and how much it sways: it does not aim
			z.yaw = atan2(players[who].x - z.pos.x, players[who].y - z.pos.y) + z.at.x
			_begin(z)
			acted.emit(z, "begin")
			return true
		"developer":
			z.job = _trap_near(z)
			if z.job == 0 or gear[z.job].distance_to(z.pos) > 1.0:
				return false
			z.at = gear[z.job]
		"accountant":
			who = _seen(z, 0.0, 1.25)
			if who == 0:
				return false
			z.job = who
			z.at = players[who]
	_begin(z)
	if z.at.distance_to(z.pos) > 0.05 and d.id != "director":
		z.yaw = atan2(z.at.x - z.pos.x, z.at.y - z.pos.y)
	acted.emit(z, "begin")
	return true


func _acting(z: Z, dt: float) -> void:
	var d: Dictionary = DB.ZOMBIES[z.type]
	z.act -= dt
	var u := 1.0 - z.act / z.act_len
	match d.id:
		"junior":
			z.hit = true
			z.pos = z.from.lerp(z.at, smoothstep(0.18, 0.82, u))
			if z.act <= 0.0:
				if not room.fits(z.pos, RADIUS - 0.02):          # somebody put furniture there in the meantime
					z.pos = room.settle(room.nearest_free(z.pos), RADIUS)
				z.state = S.CHASE
			return
		"guard":
			if z.state == S.ACT:
				z.yaw += sin(u * TAU * z.at.y * 0.5 + z.id) * 2.2 * dt
				var due := 0.72 - 0.2 * (z.shots - 1)                   # up to three spaced shots
				if z.shots > 0 and u > due:
					z.shots -= 1
					z.ammo -= 1
					acted.emit(z, "shot")
				z.hit = true
				if z.act <= 0.0 and z.ammo <= 0:
					_begin(z, S.ACT2, 1.7)
					acted.emit(z, "empty")
					z.hit = true
					return
		"accountant":
			if z.held != 0:
				if not players.has(z.held) or players[z.held].distance_to(z.pos) > 1.6:
					stop_act(z)
				else:
					z.timer -= dt
					z.yaw = atan2(players[z.held].x - z.pos.x, players[z.held].y - z.pos.y)
					if z.timer <= 0.0:
						z.timer = 0.5
						hit_player.emit(z.held, DB.HOLD.dps * 0.5, z)
				if z.act <= 0.0 and z.held != 0:
					gripped.emit(z.held, 0)
					z.held = 0
			elif not z.hit and u > d.act[2]:
				z.hit = true
				if players.has(z.job) and players[z.job].distance_to(z.pos) < 1.3 and not list.any(func(o: Z) -> bool: return o.held == z.job):
					z.held = z.job
					z.grip = DB.HOLD.grip
					z.timer = 0.5
					_begin(z, S.ACT2, DB.HOLD.secs)
					z.hit = true
					gripped.emit(z.held, z.id)
		_:
			if z.state == S.ACT2:
				if not z.hit and u > 0.35:
					z.hit = true
					z.speed *= 1.35
					acted.emit(z, "rage")
			elif not z.hit and u > d.act[2] - 0.001:
				z.hit = true
				acted.emit(z, "hit")
	if z.act <= 0.0:
		z.state = S.CHASE
	_move(z, Vector2.ZERO, dt)


## A useful jump: towards the player, over low furniture, to a free point closer to them.
func _landing(z: Z) -> Vector2:
	var c := Room.cell_of(z.pos)
	if not room.inside(c):
		return Vector2.INF
	var goal := Vector2.INF
	for p in players:
		if goal == Vector2.INF or z.pos.distance_to(players[p]) < z.pos.distance_to(goal):
			goal = players[p]
	if goal == Vector2.INF or z.pos.distance_to(goal) < 1.2:
		return Vector2.INF
	var now := room.dist[room.idx(c)]
	for a: float in [0.0, 0.5, -0.5]:
		var dir := (goal - z.pos).normalized().rotated(a)
		var over := false
		var t := 0.25
		while t < 3.1:
			var q := z.pos + dir * t
			t += 0.25
			var k := room.kind_at(q)
			if not room.inside(Room.cell_of(q)) or room.walled(z.pos, q):
				break
			if k != Room.FREE:
				var fid := room.owner_id[room.idx(Room.cell_of(q))]
				if fid < 0 or t > 1.3 and not over or not (room.furn[fid].toppled or DB.FURN[room.furn[fid].type].h == DB.H.LOW):
					break
				over = true
			elif over and room.fits(q, RADIUS):
				if room.dist[room.idx(Room.cell_of(q))] < now - 10:
					return q
				break
	return Vector2.INF


## The nearest furniture it can lift on its own.
func _liftable(z: Z) -> int:
	var best := -1
	var bd := 0.75
	for id: int in room.furn:
		var f: Dictionary = room.furn[id]
		if not f.type in ["chair", "plant", "partition", "cabinet"]:
			continue
		var a := room.area_of(f)
		var q := z.pos.clamp(a.position, a.end)
		if q.distance_to(z.pos) < bd and not room.walled(z.pos, a.get_center()):
			bd = q.distance_to(z.pos)
			best = id
	return best


func _think(z: Z) -> Vector2:
	var best := 0
	var bd := 1.05
	for p in players:
		var d: float = z.pos.distance_to(players[p])
		if d < bd and room.ray(z.pos, (players[p] - z.pos) / maxf(d, 0.01), d) >= d - 0.05 and not room.walled(z.pos, players[p]):      # no biting through walls
			bd = d
			best = p
	if z.state == S.ATTACK and z.timer > 0.0:          # attack under way: it lands halfway, it can be dodged
		if not z.struck and z.timer < 0.55:
			z.struck = true
			if best == z.target and best != 0:
				hit_player.emit(z.target, DB.ZOMBIES[z.type].dmg * Gore.power(z.cut), z)
		return Vector2.ZERO
	if best != 0:
		z.state = S.ATTACK
		z.target = best
		z.timer = 1.0
		z.struck = false
		var d: Vector2 = players[best] - z.pos
		z.yaw = atan2(d.x, d.y)
		return Vector2.ZERO
	z.state = S.CHASE
	if not lures.is_empty():
		var there: Variant = _lured(z)
		if there != null:
			return there
	var trap := _trap_near(z)
	if trap != 0:
		return (gear[trap] - z.pos).normalized() * z.speed
	var c := Room.cell_of(z.pos)
	if not room.inside(c):
		return Vector2.ZERO
	var i := room.idx(c)
	if room.kind[i] != Room.FREE:                      # furniture has been pushed onto it
		z.pos = room.nearest_free(z.pos)
		return Vector2.ZERO
	var j := room.next[i]
	if j < 0:                                          # same cell as the player, or nobody standing
		for p in players:
			if Room.cell_of(players[p]) == c:
				return (players[p] - z.pos).limit_length(1.0) * z.speed
		return Vector2.ZERO
	_trip_on_bodies(z)
	if z.trip > 0.0:
		return z.go
	if room.kind[j] != Room.FREE:
		return _obstacle(z, j)
	var j2 := room.next[j]                             # looks two cells ahead: smoother curves
	var goal := j
	if j2 >= 0 and not (room.kind[i] | room.kind[j] | room.kind[j2]):
		goal = _own_way(z, c, i, j)
	var v := Room.center(Vector2i(goal % room.w, goal / room.w)) - z.pos
	return v.normalized() * z.speed


## Each one prefers different cells when paths are (almost) equal: the group spreads out instead of marching in line.
func _own_way(z: Z, c: Vector2i, i: int, j: int) -> int:
	var best := j
	var bs := 1 << 30
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var q := c + Vector2i(dx, dy)
			if (dx == 0 and dy == 0) or not room.inside(q):
				continue
			var k := room.idx(q)
			if room.kind[k] | room.kind[c.y * room.w + q.x] | room.kind[q.y * room.w + c.x]:
				continue
			var s := room.dist[k] + ((z.id * 7919 + k * 104729) >> 3) % 17
			if room.dist[k] < room.dist[i] and s < bs:
				bs = s
				best = k
	return best


## Individual staggering, pauses and sprints.
func _stagger(z: Z, want: Vector2, dt: float) -> Vector2:
	z.age += dt
	if int(z.age * 4.0) != int((z.age - dt) * 4.0) or z.turn < 0:
		var n := Gait.turn(z.id, sd, now)
		if n != z.turn:
			z.turn = n
			z.mood = Gait.mood(z.type, z.id, floor_n, sd, n)
	if want == Vector2.ZERO or z.state != S.CHASE:
		return want
	z.next_pause -= dt
	if z.next_pause <= 0.0:
		z.next_pause = rng.randf_range(2.0, 8.0)
		if rng.randf() < 0.6:
			z.pause = rng.randf_range(0.2, 0.9) * (0.4 if DB.ZOMBIES[z.type].id == "junior" else 1.0)
		else:
			z.burst = rng.randf_range(0.4, 1.2)
	if z.pause > 0.0:
		z.pause -= dt
		return want * 0.08
	var k := 1.0
	if z.burst > 0.0:
		z.burst -= dt
		k = Gait.RUSH
	var a := sin(z.age * z.freq * 2.1) * 0.65 + sin(z.age * z.freq * 0.83 + z.id) * 0.6
	k *= 0.8 + 0.35 * sin(z.age * z.freq * 3.7 + z.id * 1.7)
	return want.rotated(a * z.sway) * k * z.mood


func _break(z: Z, fid: int) -> void:
	var f: Dictionary = room.furn[fid]
	z.state = S.BREAK_LOW if f.toppled or DB.FURN[f.type].h == DB.H.LOW else S.BREAK
	if z.timer <= 0.0:
		z.timer = 0.8
		hit_furn.emit(fid, DB.ZOMBIES[z.type].dmg * Gore.power(z.cut) * DB.BREAK_DMG * DB.ZOMBIES[z.type].get("brk", 1.0))


## Facing furniture that closes the way: first it walks up to it, then it hits it. Chairs and plants get trampled.
func _obstacle(z: Z, j: int) -> Vector2:
	var fid := room.owner_id[j]
	var f: Dictionary = room.furn[fid]
	var area := room.area_of(f)
	var to := z.pos.clamp(area.position, area.end) - z.pos
	var d := to.length()
	if d > RADIUS + 0.1:
		return (Room.center(Vector2i(j % room.w, j / room.w)) - z.pos).normalized() * z.speed
	z.yaw = lerp_angle(z.yaw, atan2(to.x, to.y), 0.25)
	if DB.FURN[f.type].has("light"):
		if z.trip_cd <= 0.0:
			trip(z, to / maxf(d, 0.01))
			hit_furn.emit(fid, 25.0)
			kicked.emit(fid, to)
		return Vector2.ZERO
	_break(z, fid)
	return Vector2.ZERO


## Trips: if there is room ahead and it was going fast it may end up flat on the floor.
func trip(z: Z, dir: Vector2) -> void:
	var fall := rng.randf() < (0.6 if z.speed > 2.0 or z.burst > 0.0 else 0.3) and room.gap(z.pos, dir, 1.7) > 1.5
	z.state = S.TRIP_FALL if fall else S.TRIP
	z.trip = 2.3 if fall else 1.0
	z.trip_cd = z.trip + rng.randf_range(3.0, 9.0)
	z.go = dir * clampf(z.speed, 0.7, 1.8)
	z.yaw = atan2(dir.x, dir.y)


func _trip_on_bodies(z: Z) -> void:
	if z.cut & Gore.LEGS or z.trip_cd > 0.0 or z.look > 0.0 or DB.ZOMBIES[z.type].id in ["crawler", "ceo"]:
		return
	z.look = 0.3
	if memo.get("id", "") == "wet" and rng.randf() < 0.05:
		trip(z, Vector2(sin(z.yaw), cos(z.yaw)))
		return
	for w in slick:
		if Vector2(w.x, w.y).distance_to(z.pos) < w.z and rng.randf() < 0.12 and DB.ZOMBIES[z.type].id != "cleaner":
			trip(z, Vector2(sin(z.yaw), cos(z.yaw)))
			return
	for b in bodies:
		if b.distance_squared_to(z.pos) < 0.2:
			if rng.randf() < 0.14:
				trip(z, Vector2(sin(z.yaw), cos(z.yaw)))
			return


## Furniture is about to take this space: whoever is there gets pushed away. False if there is no room (nothing moves).
func make_way(id: int, c: Vector2i, rot: int, toppled: bool, d: Vector2) -> bool:
	var f: Dictionary = room.furn[id]
	var old := [f.c, f.rot, f.toppled]
	return _part([Rect2i(c, Room.footprint(f.type, rot, toppled))], d, room.set_furn.bind(id, c, rot, toppled), room.set_furn.bind(id, old[0], old[1], old[2]))


## The same for several pieces that take one step together.
func make_way_all(ids: Array[int], d: Vector2i) -> bool:
	var rects: Array[Rect2i] = []
	for id in ids:
		var r := room.rect_of(room.furn[id])
		r.position += d
		rects.append(r)
	return _part(rects, Vector2(d), room.shift.bind(ids, d), room.shift.bind(ids, -d))


func _part(rects: Array[Rect2i], d: Vector2, place: Callable, back: Callable) -> bool:
	var moved := []
	for z in list:
		if z.entry >= 0 or leaping(z):
			continue
		for r in rects:
			if z.pos.distance_squared_to(z.pos.clamp(Vector2(r.position) * Room.CELL, Vector2(r.end) * Room.CELL)) < RADIUS * RADIUS:
				moved.append(z)
				break
	if moved.is_empty():
		return true
	if moved.size() > 5:                                 # the crush resists the push
		return false
	place.call()
	var to := []
	for z: Z in moved:
		var q := room.settle(z.pos + d * 0.1, RADIUS)
		if not room.fits(q, RADIUS - 0.01) or room.walled(z.pos, q) or q.distance_to(z.pos) > 1.2:
			back.call()
			return false
		to.append(q)
	back.call()
	for i in moved.size():
		moved[i].pos = to[i]
		moved[i].stun = maxf(moved[i].stun, 0.3)
	return true


func _move(z: Z, want: Vector2, dt: float) -> void:
	if z.shove_t > 0.0:
		_swept(z, dt)
		return
	var c := Room.cell_of(z.pos)
	var sep := Vector2.ZERO
	for y in range(c.y - 1, c.y + 2):
		for x in range(c.x - 1, c.x + 2):
			var l: Variant = _hash.get(Vector2i(x, y))
			if l == null:
				continue
			for o: Z in l:
				if o == z:
					continue
				var d := z.pos - o.pos
				var q := d.length_squared()
				var gap := 0.74 if o.state == S.BREAK or o.state == S.BREAK_LOW else 0.55      # attackers make room for themselves
				if q < gap * gap:
					if q < 0.0001:
						d = Vector2(0.01 * (1 if z.id > o.id else -1), 0.005)
						q = d.length_squared()
					var m := sqrt(q)
					sep += d / m * (gap - m)
	var v := (want + sep * 7.0).limit_length(maxf(z.speed * 1.7 * maxf(z.mood, 1.0), 2.0)) + z.kb
	for p in players:                                 # does not stand inside the one it is biting
		var d: Vector2 = z.pos - players[p]
		var m := d.length()
		if m < 0.62 and m > 0.001 and p > 0:
			v += d / m * (0.62 - m) * 14.0
	z.kb = z.kb.move_toward(Vector2.ZERO, dt * DRAG)
	if z.pin > 0.0:
		z.kb = Vector2.ZERO
		return
	var step := v * dt
	if z.entry >= 0:
		var e := room.entries[z.entry]
		var lat := Vector2(-e.dir.y, e.dir.x)
		var r: Vector2 = z.pos + step - e.pos
		var depth: float = r.dot(e.dir)
		var was: float = (z.pos - e.pos).dot(e.dir)
		if not e.open:
			depth = minf(depth, -0.5)
		elif hold and was <= 0.0:
			depth = minf(depth, maxf(was, -0.5))
		elif z.state == S.BREAK or z.state == S.BREAK_LOW:
			depth = minf(depth, -0.3)
		z.pos = e.pos + e.dir * depth + lat * clampf(r.dot(lat), -0.5, 0.5)
		return
	z.pos = room.slide(z.pos, step)
	for o in pinned:
		var d := z.pos - o.pos
		if o != z and d.length_squared() < 0.36:
			z.pos = room.slide(z.pos, (d.normalized() if d != Vector2.ZERO else Vector2.RIGHT) * (0.6 - d.length()))


## A kick: straight back over a set distance, and it ends against the first thing in the way.
func kick_back(z: Z, dir: Vector2, far: float, secs: float) -> void:
	z.kb = Vector2.ZERO
	z.trip = 0.0
	z.stun_as = S.STUN
	z.stun = maxf(z.stun, secs + 0.1)
	z.shove = dir * far / secs
	z.shove_t = secs


func _swept(z: Z, dt: float) -> void:
	var step := z.shove * minf(dt, z.shove_t)
	z.shove_t -= dt
	if z.shove_t < 0.001:
		z.shove_t = 0.0
	var n := maxi(1, ceili(step.length() / 0.06))
	for i in n:
		var q := z.pos + step / n
		if not room.fits(q, RADIUS - 0.02) or players.values().any(func(p: Vector2) -> bool: return _closer(z.pos, q, p, 0.5)) \
				or list.any(func(o: Z) -> bool: return o != z and _closer(z.pos, q, o.pos, 0.45)):
			z.shove_t = 0.0
			return
		z.pos = q


static func _closer(from: Vector2, to: Vector2, p: Vector2, gap: float) -> bool:
	var d := to.distance_squared_to(p)
	return d < gap * gap and d < from.distance_squared_to(p)


func damage(z: Z, dmg: float, dir: Vector2, kb: float, stun := 0.0, by := {}) -> bool:
	if z.hp <= 0.0:
		return false
	if z.mark_t > 0.0:
		dmg *= 1.0 + z.mark
	z.hp -= dmg
	var heavy: float = DB.ZOMBIES[z.type].get("kb", 1.0)
	z.kb += dir * kb * heavy
	z.stun = maxf(z.stun, stun * heavy)
	if z.held != 0:
		z.grip -= dmg
		if z.grip <= 0.0 and z.hp > 0.0:
			z.stun = maxf(z.stun, 1.2)
	if z.hp <= 0.0 and DB.ZOMBIES[z.type].has("boom"):      # exploders go to pieces, however they die
		by = {"how": "blast"}
	if by.get("how", "") != "":
		_gore(z, dir, by)
	if z.hp <= 0.0:
		stop_act(z)
		list.erase(z)
		bodies.append(z.pos)
		if bodies.size() > 40:
			bodies.pop_front()
		died.emit(z.id, dir)
		if z.entry < 0:
			dropped.emit(z.pos)
			if DB.ZOMBIES[z.type].has("boom"):
				exploded.emit(z.pos, DB.ZOMBIES[z.type].boom)
		return true
	return false


## The hit shows: pieces come off, the body reacts.
func _gore(z: Z, dir: Vector2, by: Dictionary) -> void:
	var dead := z.hp <= 0.0
	if not dead and (z.entry >= 0 or leaping(z)):      # on the door it only pushes; in mid-air it does not fall
		return
	var g := Gore.strike(z, dir, by, dead, gore_rng)
	if z.act > 0.0 and not g.part and not by.how in ["bat", "homer"]:      # halfway through an action an ordinary hit does not distract it
		g.clip = ""
	z.cut |= g.part
	if not dead and g.clip != "":
		z.react = g.secs + 0.5
		if g.secs > 0.5 and (g.secs > 0.8 or z.state != S.ATTACK):      # a scratch stops neither a step nor a bite
			z.stun = maxf(z.stun, g.secs * (1.0 if g.part else 0.6 * minf(1.0, DB.ZOMBIES[z.type].get("kb", 1.0) + 0.1)))
	if g.clip != "" or g.part:
		hurt.emit(z.id, g.clip, g.part, by.how, g.secs, dir)


func effects(z: Z, src: Dictionary) -> void:
	z.slow = maxf(z.slow, src.get("slow", 0.0))
	z.burn = maxf(z.burn, src.get("burn", 0.0))
	if src.has("as"):
		z.stun_as = src.as


## Jet or swing: everyone in the arc ahead, with no walls in between.
func arc(o: Vector2, d: Vector2, wpn: Dictionary, mul: float) -> Dictionary:
	var kills := 0
	var hits := 0
	var who := []
	for z in in_radius(o, wpn.range):
		var r := z.pos - o
		var l := r.length()
		if l > 0.7 and absf(rad_to_deg(r.angle_to(d))) > wpn.arc:
			continue
		if l > 0.3 and room.ray(o, r / l, l) < l - 0.3:
			continue
		hits += 1
		effects(z, wpn)
		var dead := damage(z, wpn.dmg * mul, d, wpn.kb, wpn.get("stun", 0.0), {"how": Gore.how(wpn)})
		who.append([z, dead, l])
		if dead:
			kills += 1
	return {"end": minf(wpn.range, room.ray(o, d, wpn.range)), "hits": hits, "kills": kills, "pts": PackedVector2Array(), "who": who}


## Lightning: takes the first on the line of fire (wide tolerance) and jumps to its neighbours.
func chain(o: Vector2, d: Vector2, wpn: Dictionary, mul: float) -> Dictionary:
	var reach := room.ray(o, d, wpn.range)
	var cur: Z = null
	var bt := reach + 0.3
	for z in list:
		var r := z.pos - o
		if r.dot(d) > 0.0 and r.dot(d) < bt and absf(r.cross(d)) < 0.9:
			bt = r.dot(d)
			cur = z
	var pts := PackedVector2Array()
	var done := {}
	var kills := 0
	var who := []
	while cur and done.size() < wpn.jumps:
		done[cur.id] = true
		pts.append(cur.pos)
		effects(cur, wpn)
		var dead := damage(cur, wpn.dmg * mul, d, 0.0, wpn.stun)
		who.append([cur, dead, cur.pos.distance_to(o)])
		if dead:
			kills += 1
		var nxt: Z = null
		var nd := 3.0
		for z in list:
			var q := z.pos.distance_to(cur.pos)
			if q < nd and not done.has(z.id):
				nd = q
				nxt = z
		cur = nxt
	return {"end": bt if pts.size() > 0 else reach, "hits": 0, "kills": kills, "pts": pts, "who": who}


## Instant hit: returns {"end": distance, "hits": n, "kills": n, "who": [[zombie, killed, distance], ...]}.
## punch: whoever is closer than this does not slow the bullet down. cut: how much more often pieces come off.
func shoot(o: Vector2, d: Vector2, wpn: Dictionary, dmg_mul := 1.0) -> Dictionary:
	var reach := room.ray(o, d, wpn.range, wpn.get("open", 0))
	var found: Array = []
	for z in list:
		var r := z.pos - o
		var t := r.dot(d)
		if t > 0.0 and t < reach + 0.3 and absf(r.cross(d)) < 0.36:
			found.append([t, z])
	found.sort_custom(func(a, b): return a[0] < b[0])
	var kills := 0
	var hits := 0
	var held := 0
	var who := []
	for f in found:
		var mul := pow(0.75, held) * dmg_mul
		effects(f[1], wpn)
		var dead := damage(f[1], wpn.dmg * mul, d, wpn.kb, wpn.get("stun", 0.0), {"how": Gore.how(wpn) if dmg_mul > 0.0 else "", "near": f[0], "off": -(f[1].pos - o).cross(d), "cut": wpn.get("cut", 1.0)})
		who.append([f[1], dead, f[0]])
		if dead:
			kills += 1
		hits += 1
		if f[0] > wpn.get("punch", 0.0):
			held += 1
		if held > wpn.pierce:
			reach = f[0]
			break
	return {"end": reach, "hits": hits, "kills": kills, "who": who}


func in_radius(p: Vector2, r: float) -> Array[Z]:
	var out: Array[Z] = []
	for z in list:
		if z.pos.distance_squared_to(p) < r * r:
			out.append(z)
	return out


## Type to spawn among those on duty, by floor and minutes of siege. Higher up clerks thin out; a debut gets noticed (not the colossi: that would be a spike).
func pick_type(level: int, t: float) -> int:
	var ws := PackedFloat32Array()
	var tot := 0.0
	for i in roster:
		var d: Dictionary = DB.ZOMBIES[i]
		var k := 1.0 if i == 0 else (1.0 + 0.12 * (level - 1)) * (1.5 if d.lvl == level and level > 1 and d.hp < 200.0 and d.id != "crawler" else 1.0)
		ws.append((d.w + d.ramp * t / 60.0) * k)
		tot += ws[-1]
	var r := rng.randf() * tot
	for k in roster.size():
		r -= ws[k]
		if r <= 0.0:
			return roster[k]
	return 0


func in_rect(r: Rect2) -> Array[Z]:
	var out: Array[Z] = []
	for z in list:
		if z.entry < 0 and r.has_point(z.pos):
			out.append(z)
	return out


## Network snapshots: 9 bytes per zombie, in packets below the MTU.
func snapshots() -> Array[PackedByteArray]:
	var out: Array[PackedByteArray] = []
	var i := 0
	var all := list + allies
	while i < all.size():
		var n := mini(115, all.size() - i)
		var b := PackedByteArray()
		b.resize(n * 9)
		for k in n:
			var z := all[i + k]
			b.encode_u16(k * 9, z.id)
			b.encode_u8(k * 9 + 2, z.type)
			b.encode_u8(k * 9 + 3, z.state | (HordeView.OURS if i + k >= list.size() else 0))
			b.encode_u8(k * 9 + 4, int(fposmod(z.yaw, TAU) / TAU * 255.0))
			b.encode_s16(k * 9 + 5, int(z.pos.x * 500.0))
			b.encode_s16(k * 9 + 7, int(z.pos.y * 500.0))
		out.append(b)
		i += n
	return out
