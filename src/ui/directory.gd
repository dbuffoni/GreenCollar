class_name Directory
extends Control
## The employee directory: the ten colleagues, alive so to speak. A record opens when somebody gets to the floor where that colleague works.
signal closed
const ORDER := ["clerk", "junior", "cleaner", "janitor", "guard", "manager", "accountant", "developer", "director", "ceo"]

var rows := {}                     # id -> Button
var stage: Review
var _hold := SubViewportContainer.new()
var _sheet: VBoxContainer
var _acts: Array[Button] = []
var _seal: Control
var _drag := false
var _now := ""


static func floor_of(z: Dictionary) -> int:
	return DB.BOSS_EVERY if z.id == "ceo" else z.lvl


static func known(z: Dictionary) -> bool:
	return floor_of(z) <= maxi(1, Save.num("best_floor"))


static func of(id: String) -> Dictionary:
	return DB.ZOMBIES[DB.ZOMBIES.find_custom(func(d: Dictionary) -> bool: return d.id == id)]


func _ready() -> void:
	var open := ORDER.filter(func(id: String) -> bool: return known(of(id))).size()
	var body := Ui.page(self, L10n.text("office.records"), L10n.text("portal.directory"), L10n.text("directory.sub", {"n": open, "of": ORDER.size()}) if open < ORDER.size() else L10n.text("directory.all"))
	var h := Ui.row(body, 20)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var list := Ui.col(h, 7)
	list.custom_minimum_size.x = 290
	for id: String in ORDER:
		var z := of(id)
		var b := Ui.button(list, L10n.of("zombie", id) if known(z) else L10n.text("directory.secret"), func() -> void: pass, "", 48)
		if not known(z):
			b.add_theme_color_override("font_color", Color(Ui.MUTED, 0.55))
			b.add_theme_color_override("font_focus_color", Color(Ui.MUTED, 0.8))
		b.focus_entered.connect(_show.bind(id))
		rows[id] = b
	Ui.gap(list)
	Ui.button(list, L10n.text("common.back"), closed.emit, "", 48)
	var mid := PanelContainer.new()
	mid.add_theme_stylebox_override("panel", Ui.box(Ui.DEEP, Ui.LINE, 1, 1))
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(mid)
	_hold.stretch = true
	_hold.gui_input.connect(_turn)
	mid.add_child(_hold)
	var view := SubViewport.new()
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	_hold.add_child(view)
	stage = Review.new()
	stage.guest = true
	view.add_child(stage)
	_seal = CenterContainer.new()
	mid.add_child(_seal)
	var s := Ui.col(_seal, 8)
	Ui.label(s, L10n.text("directory.seal"), 54, Ui.RED, true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Ui.label(s, "", 21, Ui.MUTED).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sheet = Ui.panel(h)
	var p: Control = _sheet.get_parent()
	p.custom_minimum_size.x = 390
	p.size_flags_horizontal = Control.SIZE_FILL
	rows[ORDER[0]].grab_focus()


func _show(id: String) -> void:
	if id == _now:
		return
	_now = id
	for k: String in rows:
		rows[k].theme_type_variation = "Primary" if k == id and known(of(k)) else ""
	for c in _sheet.get_children():
		_sheet.remove_child(c)
		c.queue_free()
	_acts.clear()
	var z := of(id)
	var ok := known(z)
	_hold.visible = ok
	stage.process_mode = Node.PROCESS_MODE_INHERIT if ok else Node.PROCESS_MODE_DISABLED
	_seal.visible = not ok
	var at := L10n.text("directory.boss_floors") if id == "ceo" else L10n.text("directory.from", {"n": z.lvl})
	if not ok:
		_seal.get_child(0).get_child(1).text = L10n.text("directory.reach", {"n": floor_of(z)})
		Ui.words(_sheet, L10n.text("directory.withheld"), 32, Ui.PAPER, true)
		Ui.label(_sheet, at, 18, Ui.GREEN, true)
		Ui.words(_sheet, L10n.text("directory.deny"), 21, Ui.MUTED)
		return
	Ui.words(_sheet, L10n.of("zombie", id), 34, Ui.PAPER, true)
	Ui.label(_sheet, at, 18, Ui.GREEN, true)
	Ui.words(_sheet, Ui.quote(L10n.of("zombie", id, "line")), 22, Ui.PAPER)
	Ui.label(_sheet, L10n.text("directory.advice"), 17, Ui.BLUE, true)
	Ui.words(_sheet, L10n.of("zombie", id, "tip") + "." if L10n.has("zombie.%s.tip" % id) else L10n.of("zombie", id, "about"), 21, Ui.MUTED)
	Ui.gap(_sheet)
	for d: Array in [[L10n.text("directory.hp"), log(z.hp / 30.0) / log(2600.0 / 30.0)], [L10n.text("directory.speed"), z.speed / 3.5], [L10n.text("locker.damage"), z.dmg / 34.0]]:
		Ui.meter(_sheet, d[0], "", d[1])
	Ui.gap(_sheet)
	var own: bool = Catalog.OWN[z.body].has("walk_own")
	for d: Array in [["idle", L10n.text("directory.idle")], ["walk_own" if own else z.clip, L10n.text("directory.move")], ["act" if Catalog.OWN[z.body].has("act") else "attack", L10n.text("directory.act." + id if Catalog.OWN[z.body].has("act") else "directory.attack")]]:
		var b := Ui.button(_sheet, d[1], _play.bind(z.body, d[0], _acts.size()), "", 46)
		_acts.append(b)
	_play(z.body, "idle", 0)


func _play(body: String, clip: String, i: int) -> void:
	stage.view(0)
	stage.pick(body, clip)
	for k in _acts.size():
		_acts[k].theme_type_variation = "Primary" if k == i else ""


func _turn(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT:
			_drag = e.pressed
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP:
			stage.orbit(0.0, -0.08)
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			stage.orbit(0.0, 0.08)
	elif e is InputEventMouseMotion and _drag:
		stage.orbit(-e.relative.x * 0.01, 0.0)


func _process(dt: float) -> void:
	var x := Input.get_axis("aim_left", "aim_right")
	if absf(x) > 0.2:
		stage.orbit(x * dt * 3.0, 0.0)
