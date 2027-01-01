class_name Bot
extends RefCounted
## Automatic player for network tests, balancing and regressions. It only uses the controls a real player has.
var p: Player
var leave_at := 60.0         # seconds of siege after which it takes the first lit exit
var _t := 0.0
var _plan_t := 0.0
var _next := PackedInt32Array()
var _goal := Vector2.ZERO
var _click := 0.0
var _did := 0
var _bomb_t := 0.0
var _swap_t := 0.0
var _shop_t := 0.4
var _shove := 0.0            # time left pushing a piece of furniture out of the way
var _dir := Vector2.ZERO
var _still := 0.0
var _was := Vector2.ZERO


func _init(pl: Player) -> void:
	p = pl


func _route(to: Vector2) -> void:
	_goal = to
	_next = p.world.room.way_to(to)


func _go() -> Vector2:
	var r := p.world.room
	var c := Room.cell_of(p.pos)
	if _next.size() != r.w * r.h or not r.inside(c):
		return Vector2.ZERO
	var j := _next[r.idx(c)]
	if j < 0:
		return Vector2.ZERO
	return (Room.center(Vector2i(j % r.w, j / r.w)) - p.pos).normalized()


func think(dt: float) -> Dictionary:
	var w := p.world
	_t += dt
	_plan_t -= dt
	_click -= dt
	var c := {"move": Vector2.ZERO, "fire": false, "fire_just": false, "sprint": false, "use": false, "use_just": false,
		"rotate": false, "kick": false, "reload": false, "trap": false, "ability": false, "aim": p.aim_yaw}
	if p.down or w.room == null:
		return c
	var fallen := w.downed_nearest(p)
	if w.phase == World.P.PREP:
		_prep(c)
		return c
	_shove -= dt
	_swap_t -= dt
	if p.treating():
		return c
	if p.grab >= 0:                       # moves the furniture blocking its way, then lets go
		c.move = _dir
		c.use_just = _shove <= 0.0
		return c
	var near := 99.0
	var tgt := Vector2.INF
	var light := false                    # the nearest one is somebody a kick sends away
	var push := Vector2.ZERO
	for v in w.hview.items.values():
		var d: Vector2 = v.pos - p.pos
		var l := d.length()
		if l < 3.0:
			push -= d / maxf(l * l, 0.05)
		if l < near and w.room.inside(Room.cell_of(v.pos)) and w.room.ray(p.pos, d / maxf(l, 0.01), l) >= l - 0.2:
			near = l
			tgt = v.pos
			light = DB.ZOMBIES[v.type].kick == "small"
	if tgt != Vector2.INF:
		c.aim = atan2(tgt.x - p.pos.x, tgt.y - p.pos.y)
		if near < DB.WEAPONS[p.weapon].range * (0.75 if DB.WEAPONS[p.weapon].range > 5.0 else 1.0):
			c.fire = true
			c.fire_just = _click <= 0.0
			if c.fire_just:
				_click = 0.24
	var close: bool = DB.WEAPONS[p.main].has("radius") and near < DB.WEAPONS[p.main].radius + 1.0      # a grenade there would hurt the bot too
	if close and p.weapon == p.main:
		c.fire = false
	c.kick = near < 0.9 + Horde.RADIUS and light and (p.reloading > 0.0 or p.ammo[p.weapon][0] <= 0)      # the boot buys the time of a reload: with rounds in, shooting is better
	if p.special > 0 and (near < 2.2 and p.hand_slot() < 0 or near > 2.6 and p.hand_slot() >= 0) and _swap_t <= 0.0:      # a bat comes out up close, and goes back
		_swap_t = 0.5
		p.sel = p.hand_slot() if p.hand_slot() >= 0 else Backpack.find(p.bag, "weapon")
		c.trap = true
	elif near > 4.5:
		_bandage(c)
	var to := w.room.start
	var loot := _want()
	if loot >= 0 and near > (1.2 if w.items[loot].kind == "ammo" and p.left_in(p.main) <= 0 else 2.5):      # with an empty weapon the box is worth the risk
		to = w.items[loot].pos
	if fallen and near > 1.5:
		to = fallen.pos
		c.use = p.pos.distance_to(to) < 1.3
	elif w.exit_open and w.phase_t > leave_at:            # never before the square is lit
		to = w.room.exit.pos + w.room.exit.dir * 0.6
	if _plan_t <= 0.0:
		_plan_t = 0.4
		_route(to)
	var mv := _go() if p.pos.distance_to(to) > 0.4 else Vector2.ZERO
	if c.use or w.exit_open and w.phase_t > leave_at and w.in_square(p.pos) and not fallen:
		mv = Vector2.ZERO
	elif near < 3.0:
		var dry: bool = loot >= 0 and w.items[loot].kind == "ammo" and p.left_in(p.main) <= 0      # then the box comes first
		mv = (mv * (1.5 if dry else 0.5) + push.normalized()).normalized()
	c.move = mv
	_still = _still + dt if mv != Vector2.ZERO and p.pos.distance_to(_was) < 0.02 * 60.0 * dt else 0.0
	_was = p.pos
	if _still > 0.5 and _shove < -1.0:
		c.aim = atan2(mv.x, mv.y)
		if p.hover >= 0:
			c.use_just = true
			_dir = mv if randf() < 0.6 else -mv.rotated(randf_range(-1.6, 1.6))
			_shove = 1.6
			_still = 0.0
	if c.fire and near > 1.4 and not p.in_the_way().is_empty():      # a colleague is in the way: step aside instead
		c.fire = false
		c.fire_just = false
		c.move = (c.move + Vector2(cos(c.aim), -sin(c.aim)) * (1.0 if p.peer % 2 else -1.0)).normalized()
	c.ability = near < 2.5
	_bomb_t -= dt
	if _bomb_t <= 0.0 and tgt != Vector2.INF and near > 2.5:
		_bomb_t = 0.5
		_bomb(c)
	return c


## Nobody close by: a kit for a colleague in a bad way, or for itself.
func _bandage(c: Dictionary) -> void:
	var k := Backpack.find(p.bag, "med")
	if k < 0 or p.world.phase > World.P.SIEGE:
		return
	var who: Player = p if p.hp < 55.0 else null
	for o: Player in p.world.players.values():
		if o != p and not o.down and o.hp < 45.0 and o.pos.distance_to(p.pos) < Balance.AID.reach - 0.2 and p.world.medic.by(o.peer) == 0:
			who = o
	if who == null:
		return
	if who != p:
		c.aim = atan2(who.pos.x - p.pos.x, who.pos.y - p.pos.y)
	p.aim_yaw = c.aim
	p.aided = -1
	if p.world.medic.target(p, Vector2(sin(c.aim), cos(c.aim))) == who.peer:
		p.sel = k
		c.trap = true
		c.fire = false


## A bomb where at least four of them are close together, and no colleague is.
func _bomb(c: Dictionary) -> void:
	var w := p.world
	var k := Backpack.find(p.bag, "bomb")
	if k < 0:
		return
	var r: float = DB.BOMBS[p.bag[k][1]].radius
	var all := w.hview.items.values().filter(func(v: HordeView.V) -> bool: return w.room.inside(Room.cell_of(v.pos)))
	for v: HordeView.V in all:
		var d := v.pos.distance_to(p.pos)
		if d > r + 0.5 and d < Bombs.REACH and all.filter(func(o: HordeView.V) -> bool: return o.pos.distance_to(v.pos) < r).size() >= 4 \
				and not w.players.values().any(func(o: Player) -> bool: return o.pos.distance_to(v.pos) < r + 0.5) and w.bombs.reach(p.pos, v.pos).distance_to(v.pos) < 0.6:
			p.sel = k
			c.aim = atan2(v.pos.x - p.pos.x, v.pos.y - p.pos.y)
			c.far = d
			c.trap = true
			c.fire = false
			_bomb_t = 2.0
			return


## Vouchers: one purchase at a time, then up to the next floor.
func shop(dt: float) -> void:
	_shop_t -= dt
	if _shop_t > 0.0:
		return
	_shop_t = 0.4
	var g := p.world.gadgets
	var what := g.for_bot(p.peer)
	if what != "":
		g.rpc_id(1, "sv_buy", what)
	else:
		g.rpc_id(1, "sv_done")


## Nearest useful item: ammo as soon as a whole box fits (the cabinet only works on the next one once this is gone), anything else if the backpack has room.
func _want() -> int:
	var best := -1
	var bd := 14.0
	var dry: bool = p.left_in(p.main) * 5 < Arsenal.most(p.main)      # almost nothing left: the cabinet is worth the walk, wherever it is
	for i in p.world.items:
		var it: Dictionary = p.world.items[i]
		if (it.kind == "ammo" and Arsenal.most(p.main) - p.left_in(p.main) >= DB.WEAPONS[p.main].box) or (it.kind != "ammo" and Backpack.gap(p.bag) >= 0 and it.from != p.peer):
			var d: float = it.pos.distance_to(p.pos) * (0.3 if it.kind == "ammo" and dry else 1.0)
			if d < bd:
				bd = d
				best = i
	return best


## Barricading: carries a piece of furniture to an entrance, then places traps in front.
func _prep(c: Dictionary) -> void:
	var w := p.world
	var e: Dictionary = w.room.entries[(p.peer + _did) % w.room.entries.size()]
	var front: Vector2 = e.pos + e.dir * 1.6
	var loot := _want()
	if w.phase_t < 14.0 and loot >= 0 and p.grab < 0:
		if _plan_t <= 0.0:
			_plan_t = 0.5
			_route(w.items[loot].pos)
		c.move = _go()
		if c.move == Vector2.ZERO:
			c.move = (w.items[loot].pos - p.pos).normalized()
		return
	if w.phase_t < 24.0:
		if p.grab >= 0:
			var d := front - p.pos
			c.move = d.normalized() if d.length() > 1.0 else Vector2.ZERO
		elif p.hover >= 0 and fmod(_t, 1.0) < 0.1:
			c.use_just = true
		else:
			var best := Vector2.INF
			for f in w.room.furn.values():
				var q := Room.center(f.c)
				if q.distance_to(p.pos) < best.distance_to(p.pos):
					best = q
			c.aim = atan2(best.x - p.pos.x, best.y - p.pos.y)
			c.move = (best - p.pos).normalized()
		return
	if p.grab >= 0:
		c.use_just = true
		return
	if _plan_t <= 0.0:
		_plan_t = 0.5
		_route(front)
	c.move = _go() if p.pos.distance_to(front) > 1.2 else Vector2.ZERO
	c.aim = atan2(front.x - p.pos.x, front.y - p.pos.y)
	if c.move == Vector2.ZERO and _click <= 0.0:
		_click = 0.8
		_did += 1
		var k := Backpack.find(p.bag, "trap")
		if k >= 0:
			p.sel = k
			c.trap = true
