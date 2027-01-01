class_name Paper
## The dedicated server has no screen: the same floor, effects, crowd and people, drawn on paper. They keep only what the rules read (where a moving piece of furniture is,
## where a zombie fell) and cost nothing. World puts them in place of the real ones when `paper` is on.


class Place extends RoomView:
	func build(r: Room) -> void:
		room = r
		for c in get_children():
			c.queue_free()
		furn.clear()
		for f: Dictionary in r.furn.values():
			add_furn(f)

	func add_furn(f: Dictionary) -> void:
		var n := Node3D.new()
		add_child(n)
		furn[f.id] = n
		place_furn(f, 0.0)

	func place_furn(f: Dictionary, dur: float) -> void:
		var n: Node3D = furn[f.id]
		var r := room.rect_of(f)
		var mid := (Vector2(r.position) + Vector2(r.size) * 0.5) * Room.CELL
		if n.has_meta("tw") and n.get_meta("tw").is_valid():
			n.get_meta("tw").kill()
		if dur <= 0.0:
			n.position = Vector3(mid.x, 0, mid.y)
			return
		var tw := create_tween()
		n.set_meta("tw", tw)
		tw.tween_property(n, "position", Vector3(mid.x, 0, mid.y), dur)

	func remove_furn(id: int) -> void:
		if furn.has(id):
			furn[id].queue_free()
			furn.erase(id)

	func _process(_dt: float) -> void: pass
	func cabinet(_ready: bool, _out: bool) -> void: pass
	func cabinet_text(_t: String) -> void: pass
	func hurt_furn(_id: int, _left: float, _dir := Vector2.ZERO) -> void: pass
	func batter(_i: int, _amount: float, _fx: Fx = null) -> void: pass
	func open_entry(_i: int, _fx: Fx = null) -> void: pass
	func lights_out() -> void: pass
	func light_exit(_on: bool) -> void: pass
	func open_exit() -> void: pass
	func add_trap(_id: int, _type: int, _c: Vector2i, _rot: int) -> void: pass
	func burn_trap(_id: int) -> void: pass
	func fall_trap(_id: int) -> void: pass
	func add_item(_id: int, _k: String, _type: int, _p: Vector2) -> void: pass
	func add_turret(_id: int, _p: Vector2) -> void: pass
	func aim_turret(_id: int, _d: Vector2) -> void: pass
	func remove_turret(_id: int) -> void: pass
	func remove_item(_id: int) -> void: pass
	func remove_trap(_id: int) -> void: pass


class Shards extends Debris:
	func _ready() -> void: pass
	func _process(_dt: float) -> void: pass
	func clear() -> void: pass
	func add(_p: Vector3, _v: Vector3, _s: Vector3, _c: Color, _life := 10.0, _air := 0.0) -> Bit: return Bit.new()


class Effects extends Fx:
	func _init() -> void:
		debris.free()
		debris = Shards.new()

	func _ready() -> void:
		add_child(debris)

	func _process(_dt: float) -> void: pass
	func clear() -> void: pass
	func sheets(_p: Vector3, _n: int, _force := 1.0) -> void: pass
	func puff(_kind: String, _p: Vector3, _dir := Vector3.UP, _size := 1.0) -> void: pass
	func shot(_id: String, _at: Vector3, _dir: Vector2) -> void: pass
	func dump_shells(_id: String, _p: Vector3) -> void: pass
	func tracer(_a: Vector3, _b: Vector3, _electric := false, _proj := "", _stick := false, _gun := "") -> void: pass
	func grenade(_a: Vector3, _b: Vector3, _t: float) -> void: pass
	func impact(_p: Vector3, _normal: Vector3, _mat: String, _size := 1.0) -> void: pass
	func chips(_p: Vector3, _dir: Vector2, _mat: String, _n: int) -> void: pass
	func blood(_p: Vector3, _dir: Vector2, _size := 1.0) -> void: pass
	func mark(_p: Vector3, _normal: Vector3, _kind: int, _s: float) -> void: pass
	func stain(_p: Vector2, _s: float) -> void: pass
	func flash(_p: Vector3, _col := Color(1, 0.75, 0.4), _e := 3.0, _dur := 0.06) -> void: pass
	func sweep(_p: Vector3, _dir: Vector2, _reach: float) -> void: pass
	func boom(_p: Vector3, _size := 1.0) -> void: pass
	func wreck(_f: Dictionary, _area: Rect2) -> void: pass
	func glass(_p: Vector3, _dir: Vector2, _size: Vector2, _n: int) -> void: pass
	func door_burst(_p: Vector3, _dir: Vector2) -> void: pass
	func stream(_key: int, _from: Vector3, _dir: Vector2, _hot: bool, _reach: float, _green := false) -> void: pass
	func ignite(_v: HordeView.V, _secs: float) -> void: pass
	func arc(_a: Vector3, _b: Vector3) -> void: pass


class Crowd extends HordeView:
	func _ready() -> void: pass
	func _process(_dt: float) -> void: pass
	func clear() -> void: items.clear()
	func apply_snapshot(_b: PackedByteArray) -> void: pass
	func flash_at(_p: Vector2) -> void: pass
	func arm_yaw(id: int) -> float: return sin(id * 1.7 + Time.get_ticks_msec() * 0.0021) * 0.4      # the arm of the guard sways: here nobody sees it, but it decides where the shot goes

	func target(id: int, type: int, state: int, yaw: float, pos: Vector2) -> void:
		var v: V = items.get(id)
		if v == null:
			v = V.new()
			v.type = type
			items[id] = v
		v.state = state & ~OURS
		v.yaw = yaw
		v.pos = pos

	func kill(id: int, _dir: Vector2) -> Vector2:
		var v: V = items.get(id)
		items.erase(id)
		return v.pos if v else Vector2.INF

	func hurt(_id: int, _clip: String, _part: int, _how: String, _secs: float, _dir: Vector2) -> Vector2:
		return Vector2.INF

	func muzzle(id: int) -> Vector3:
		var v: V = items.get(id)
		return Vector3(v.pos.x, 1.3, v.pos.y) if v else Vector3.ZERO


class Person extends Player:
	func _ready() -> void:
		refill()
		slot = maxi(0, world.players.size() - 1) % RINGS.size()

	func _process(dt: float) -> void:
		sacked -= dt
		position = Vector3(pos.x, 0, pos.y)

	func act(_k: String) -> void: pass
	func boot(yaw: float) -> void: aim_yaw = yaw
	func care(_mate: bool) -> void: pass
	func care_over() -> void: pass
	func fired(_d: Vector2) -> void: pass
	func swing() -> void: pass
	func muzzle() -> Vector3: return Vector3(pos.x, 1.38, pos.y)

	func net_state(p: Vector2, yaw: float, wpn: int, g: int, u: bool, spr: bool) -> void:
		super(p, yaw, wpn, g, u, spr)
		pos = p
