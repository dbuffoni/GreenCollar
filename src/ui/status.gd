class_name TeamStatus
extends PanelContainer
## Team status: who is where they are, what is going on, what everyone carries. It does not stop the game.
var w: World
var _head: Label
var _sub: Label
var _rows: GridContainer
var _foot: Label
var _of := ""


func _ready() -> void:
	theme = Ui.theme()
	add_theme_stylebox_override("panel", Ui.box(Color(Ui.DEEP, 0.92), Ui.LINE, 1, 22))
	var v := Ui.col(self, 10)
	_head = Ui.label(v, "", 27, Ui.PAPER, true)
	_sub = Ui.label(v, "", 19, Ui.MUTED)
	_rows = GridContainer.new()
	_rows.columns = 5
	_rows.add_theme_constant_override("h_separation", 30)
	_rows.add_theme_constant_override("v_separation", 8)
	v.add_child(_rows)
	_foot = Ui.label(v, "", 18, Ui.MUTED)
	visible = false
	mouse_filter = MOUSE_FILTER_IGNORE


func _process(_dt: float) -> void:
	if not visible or w.room == null:
		return
	var t := w.phase_t
	var prep := w.phase == World.P.PREP
	_head.text = L10n.text("status.phase", {"n": w.level, "of": DB.LAST_FLOOR, "phase": L10n.text("status.barricade" if prep else "stage.%s" % Balance.STAGES[w.stage].id)})
	_sub.text = "   ".join([L10n.text("status.goal", {"goal": Shift.goal_text(w.goal)}),
		L10n.text("status.exit_open" if w.exit_open else "status.exit_later" if prep else "status.exit_boss") if w.exit_open or prep or w.boss > 0.0 else L10n.text("status.exit_closed", {"seconds": ceili(Balance.left_in(t))}),
		L10n.text("status.cabinet", {"state": w.dispenser.text()})])
	_foot.text = L10n.text("status.close", {"key": Ui.key("team")})
	var all := []
	for p: Player in w.players.values():
		var bag := ", ".join(p.bag.filter(func(e: Array) -> bool: return not e.is_empty()).map(func(e: Array) -> String: return Backpack.title(e))) if p.local else ""
		all.append([p.slot, p.called(), L10n.text("status.down") if p.down else L10n.text("status.treating") if w.medic.busy(p.peer) else L10n.text("status.health", {"n": ceili(p.hp)}), DB.called(p.main), L10n.text("status.ready" if w.ready_set.has(p.peer) else "status.not_ready") if prep else "", bag, p.down])
	if str(all) == _of:
		return
	_of = str(all)
	Ui.empty(_rows)
	for a: Array in all:
		Ui.label(_rows, a[1], 21, Player.RINGS[a[0]], true)
		for k in range(2, 6):
			Ui.label(_rows, a[k], 20, Color("ff8c8c") if k == 2 and a[6] else Ui.PAPER if k < 5 else Ui.MUTED)
	size = Vector2.ZERO
