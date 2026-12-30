class_name Verdict
extends Control
## The last page of a run, won or lost. Alone it waits for a choice; online the next run starts by itself, and one may leave.
signal again
signal leave
var first: Button
var _wait: Label
var _t := Balance.ENDING_SECS


## run: what this player brought home since they joined: floors, points, kills.
func fill(w: World, run: Dictionary) -> void:
	var won := w.phase == World.P.WIN
	var t := w.phase_t
	var body := Ui.page(self, "Evacuation" if won else "Incident report", "Roof reached" if won else "Employment terminated",
		"The helicopter takes you away. The next evening there is another branch to clean up: the coffee was shipped to all of them." if won
		else "Head office states that it has never heard of you. The next night, it sends you back in.", 0.0, "")
	var h := Ui.row(body, 20)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_badge(h, w, won)
	var a := Ui.panel(h, "Floor %d of %d" % [w.level, DB.LAST_FLOOR])
	Ui.label(a, "Cleared" if won else "Not cleared", 19, Ui.GREEN if won else Ui.RED, true)
	_line(a, "Time under siege", "%d:%02d" % [int(t) / 60, int(t) % 60])
	_line(a, "Zombies, with the team", Balance.num(w.kills))
	_line(a, "Best streak", str(w.combo_best))
	_line(a, "Objective", "Done" if w.goal_done() else "Not done")
	if won:
		_line(a, "Your share", "%s points" % Balance.num(w.share), Ui.GREEN)
	else:
		_line(a, "Points lost", Balance.num(w.points), Ui.RED)
	var b := Ui.panel(h, "The whole run")
	Ui.label(b, "Safe in your personnel file", 19, Ui.GREEN, true)
	_line(b, "Floors cleared", str(run.floors))
	_line(b, "Zombies, with the team", Balance.num(run.kills + (0 if won else w.kills)))
	_line(b, "Points earned", Balance.num(run.points), Ui.GREEN)
	var me := w.me()
	if me:
		_line(b, "Main weapon", DB.WEAPONS[me.main].name)
		_line(b, "Promotions from the field", str(me.perks.values().reduce(func(n: int, k: int) -> int: return n + k, 0) + int(me.active >= 0)))
	if w.promoted > 0:
		var p := Ui.panel(body, "", true)
		p.add_theme_constant_override("separation", 2)
		for l: String in Hud.promotion(w.promoted):
			Ui.words(p, l, 20, Ui.INK)
	for v: VBoxContainer in [a, b]:
		v.add_theme_constant_override("separation", 18)
	var foot := Ui.row(body, 20)
	var alone := w.alone()
	if alone:
		first = Ui.button(foot, "Back to work: new run", again.emit, "Primary", 58)
		first.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		Ui.button(foot, "Employee portal", leave.emit, "", 58).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		_wait = Ui.label(foot, "", 24, Ui.PAPER, true)
		_wait.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		first = Ui.button(foot, "Leave the team", leave.emit, "", 58)
		first.custom_minimum_size.x = 420


## The badge, stamped.
func _badge(to: Node, w: World, won: bool) -> void:
	var me := w.me()
	if me == null:
		return
	var v := Ui.panel(to, "", true)
	var p: Control = v.get_parent()
	p.custom_minimum_size.x = 340
	p.size_flags_horizontal = Control.SIZE_FILL
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", Ui.box(Ui.PANEL, Color.TRANSPARENT, 0, 0))
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(frame)
	var photo := Showcase.new()
	photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(photo)
	photo.hero(me.hero)
	Ui.words(v, me.called(), 28, Ui.INK).add_theme_font_override("font", Ui.bold())
	var col := Color("1f7a4d") if won else Color("b3262e")
	var stamp := PanelContainer.new()
	var sb := Ui.box(Color(Ui.PAPER, 0.0), col, 4, 6)
	stamp.add_theme_stylebox_override("panel", sb)
	v.add_child(stamp)
	Ui.label(stamp, "EVACUATED" if won else "TERMINATED", 28, col, true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stamp.rotation_degrees = -3.0


func _line(to: Node, what: String, value: String, col := Ui.PAPER) -> void:
	var h := Ui.row(to, 10)
	Ui.label(h, what, 22, Ui.MUTED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Ui.label(h, value, 25, col, true)


func _process(dt: float) -> void:
	_t = maxf(0.0, _t - dt)
	if _wait:
		_wait.text = "The next run starts in %d s" % ceili(_t)
