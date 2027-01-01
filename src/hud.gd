class_name Hud
extends CanvasLayer
## What is on screen during a shift. Between floors and at the end it leaves the place to the pages: Results, Shop, Verdict.
signal leave
const SHEET_SECS := 22.0           # the internal memo folds up by itself: barricading lasts 45 s and hands are busy
var world: World
var results := Results.new()
var verdict: Verdict
var fps := Label.new()
signal reading(on: bool)           # the controls open or close: alone the game stops with them
var help := CenterContainer.new()
var _halt: Label
var _help_col: VBoxContainer
var _rim: Gradient
var mates := {}                    # peer -> {"box", "name", "bar", "hp"}
var hushed := false                # the pause is open: no big words behind it
var run := {"floors": 0, "points": 0, "kills": 0}      # what this player brought home since they joined
var _play := Control.new()         # everything that belongs to the shift
var _hurt := TextureRect.new()
var _hp := 100.0
var _phase := -1
var _pop := 0.0
var _combo := 0

var _name: Label
var _time: Label
var _line := ShiftLine.new()
var _what: Label
var _top: PanelContainer
var _boss: PanelContainer
var _boss_bar: ProgressBar
var _boss_note: Label
var _points: Label
var _rate: Label
var _streak: Label
var _goal: Label
var _goal_n: Label
var _goal_bar: ProgressBar
var _memo: Label
var _sheet: PanelContainer
var _sheet_col: VBoxContainer
var _sheet_of := ""
var _team: VBoxContainer
var _gun: Label
var _rounds: Label
var _more: Label
var _duty: Control
var _badge: Label                  # the revolver is standing in for the main weapon
var _boot_bar: ProgressBar
var _boot_chip: Label
var _swap: PanelContainer          # backpack full: what would be left, what would be taken
var _swap_of := ""
var _swap_col: VBoxContainer
var _care: PanelContainer          # a treatment or a revival under way
var _care_text: Label
var _care_bar: ProgressBar
var wheel := Wheel.new()
var status := TeamStatus.new()
var marker: Marker
@onready var _wire: Line = get_node_or_null("../Line")
var _delay: Label              # online: how far the server is, if the settings ask for it
var _diag := {}                    # developer mode: key -> Label
var _gear: HBoxContainer
var _gear_of := ""
var _skill: HBoxContainer
var _skill_chip: Label
var _skill_name: Label
var _skill_bar: ProgressBar
var _thumbs: Array[Dictionary] = []
var _bag_chip: Label
var _bag_name: Label
var _hint: HBoxContainer
var _hint_box: PanelContainer
var _hint_of := ""
var _toast: Label
var _toast_box: PanelContainer
var _big: Label
var _note: Label


static func _pane(edge := Color.TRANSPARENT) -> StyleBoxFlat:
	var sb := Ui.box(Color(Ui.DEEP, 0.8), edge, 2, 14)
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb


## A see-through panel in a corner; it grows away from that corner.
func _corner(preset: int, wide: float, gap := 6) -> VBoxContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _pane())
	p.custom_minimum_size.x = wide
	_play.add_child(p)
	_place(p, preset)
	return Ui.col(p, gap)


func _place(c: Control, preset: int, margin := 24) -> void:
	c.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE, margin)
	c.grow_vertical = Control.GROW_DIRECTION_BEGIN if preset in [Control.PRESET_BOTTOM_LEFT, Control.PRESET_BOTTOM_RIGHT, Control.PRESET_CENTER_BOTTOM] else Control.GROW_DIRECTION_END
	c.grow_horizontal = Control.GROW_DIRECTION_BEGIN if preset in [Control.PRESET_TOP_RIGHT, Control.PRESET_BOTTOM_RIGHT] else Control.GROW_DIRECTION_END if preset in [Control.PRESET_TOP_LEFT, Control.PRESET_BOTTOM_LEFT] else Control.GROW_DIRECTION_BOTH


static func _bar(to: Node, tall: float, col := Ui.GREEN) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size.y = tall
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.step = 0.1
	b.add_theme_stylebox_override("fill", Ui.box(col, Color.TRANSPARENT, 0, 0))
	b.add_theme_stylebox_override("background", Ui.box(Color(Ui.LINE, 0.8), Color.TRANSPARENT, 0, 0))
	to.add_child(b)
	return b


static func _paint(b: ProgressBar, col: Color) -> void:
	(b.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = col


func _ready() -> void:
	var g := Gradient.new()                                # only the edges turn red: the middle is where one aims
	_rim = g
	g.offsets = PackedFloat32Array([0.45, 1.0])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.05, 1.05)
	_hurt.texture = gt
	_hurt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hurt.modulate.a = 0.0
	add_child(_hurt)
	_hurt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_play.theme = Ui.theme()
	add_child(_play)
	marker = Marker.new()
	marker.w = world
	world.add_child(marker)
	_play.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_top()
	_build_left()
	_build_gun()
	_build_middle()
	status.w = world
	_play.add_child(status)
	_place(status, Control.PRESET_CENTER)
	status.grow_vertical = Control.GROW_DIRECTION_BOTH
	Ui.ghost(_play)
	Ui.ghost(_hurt)
	wheel.w = world
	add_child(wheel)
	wheel.status.connect(func() -> void: status.visible = not status.visible)
	results.w = world
	add_child(results)
	var shop := Shop.new()
	shop.w = world
	add_child(shop)
	_build_help()
	fps.theme = Ui.theme()
	fps.add_theme_font_size_override("font_size", 16)
	fps.add_theme_color_override("font_outline_color", Color.BLACK)
	fps.add_theme_constant_override("outline_size", 6)
	add_child(fps)
	fps.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT, Control.PRESET_MODE_MINSIZE, 24)
	fps.visible = false
	Ui.ghost(fps)


func _build_top() -> void:
	var v := _corner(Control.PRESET_CENTER_TOP, 600, 8)
	_top = v.get_parent()
	var h := Ui.row(v, 12)
	_name = Ui.label(h, "", 25, Ui.PAPER, true)
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_time = Ui.label(h, "", 32, Ui.PAPER, true)
	_line.custom_minimum_size.y = 8
	v.add_child(_line)
	_what = Ui.label(v, "", 19, Ui.MUTED)
	_boss = PanelContainer.new()
	_boss.add_theme_stylebox_override("panel", _pane(Ui.RED))
	_boss.custom_minimum_size.x = 600
	_play.add_child(_boss)
	_place(_boss, Control.PRESET_CENTER_TOP)
	var b := Ui.col(_boss, 6)
	var r := Ui.row(b, 12)
	Ui.label(r, L10n.of("zombie", "ceo"), 21, Ui.PAPER, true).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_boss_note = Ui.label(r, L10n.text("hud.boss_note"), 18, Color("f0a0a0"))
	_boss_bar = _bar(b, 12, Ui.RED)
	var p := _corner(Control.PRESET_TOP_RIGHT, 230, 0)
	_points = Ui.label(p, "", 32, Ui.PAPER, true)
	_rate = Ui.label(p, "", 18, Ui.MUTED)
	for l: Label in [_points, _rate]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_streak = _loud(48)
	_streak.custom_minimum_size.x = 260
	_streak.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_place(_streak, Control.PRESET_TOP_RIGHT, 38)
	_streak.offset_top += 100


## Words straight over the game: they need an outline.
func _loud(px: int) -> Label:
	var l := Ui.label(_play, "", px, Ui.PAPER, true)
	l.add_theme_color_override("font_outline_color", Color(Ui.DEEP, 0.95))
	l.add_theme_constant_override("outline_size", 12)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _build_left() -> void:
	var v := Ui.col(_play, 10)
	v.custom_minimum_size.x = 370
	_place(v, Control.PRESET_TOP_LEFT)
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", _pane())
	v.add_child(box)
	_duty = box
	var o := Ui.col(box, 6)
	var h := Ui.row(o, 8)
	Ui.label(h, L10n.text("hud.objective"), 18, Ui.BLUE, true)
	Ui.label(h, L10n.text("hud.bonus"), 18, Ui.MUTED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_goal_n = Ui.label(h, "", 20, Ui.PAPER, true)
	_goal = Ui.words(o, "", 20)
	_goal_bar = _bar(o, 6)
	_memo = Ui.words(o, "", 18, Ui.AMBER)
	_sheet = PanelContainer.new()
	var sb := Ui.box(Ui.PAPER, Color.TRANSPARENT, 0, 16)
	_sheet.add_theme_stylebox_override("panel", sb)
	v.add_child(_sheet)
	_sheet_col = Ui.col(_sheet, 4)
	_sheet.visible = false
	_team = _corner(Control.PRESET_BOTTOM_LEFT, 330, 8)


func _build_gun() -> void:
	var v := _corner(Control.PRESET_BOTTOM_RIGHT, 330, 6)
	_skill = Ui.row(v, 10)
	_skill_chip = Ui.chip(_skill, "").get_child(0)
	var s := Ui.col(_skill, 3)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_skill_name = Ui.label(s, "", 18, Ui.PAPER, true)
	_skill_bar = _bar(s, 5, Ui.AMBER)
	_gear = Ui.row(v, 8)
	var top := Ui.row(v, 8)
	_gun = Ui.label(top, "", 20, Ui.BLUE, true)
	_gun.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_badge = Ui.chip(top, L10n.text("hud.reserve"), 15).get_child(0)
	(_badge.get_parent().get_theme_stylebox("panel") as StyleBoxFlat).bg_color = Ui.AMBER
	var h := Ui.row(v, 8)
	_rounds = Ui.label(h, "", 46, Ui.PAPER, true)
	_more = Ui.label(h, "", 25, Ui.MUTED)
	_more.size_flags_vertical = Control.SIZE_SHRINK_END
	var o := Ui.row(v, 10)
	_boot_chip = Ui.chip(o, "").get_child(0)
	Ui.label(o, L10n.text("action.kick"), 18, Ui.MUTED)
	_boot_bar = _bar(o, 5, Ui.BLUE)
	_boot_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var bag := Ui.row(v, 8)
	for i in Backpack.PLACES:
		var p := PanelContainer.new()
		var sb := Ui.box(Color(Ui.PANEL, 0.9), Ui.LINE, 2, 2)
		p.add_theme_stylebox_override("panel", sb)
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bag.add_child(p)
		var t := Thumb.new(Vector2(88, 58))
		p.add_child(t)
		var n := Ui.label(p, "", 17, Ui.PAPER, true)
		n.size_flags_horizontal = Control.SIZE_SHRINK_END
		n.size_flags_vertical = Control.SIZE_SHRINK_END
		var num := Ui.label(p, " %d" % (i + 1), 16, Ui.MUTED, true)
		num.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		num.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		_thumbs.append({"box": sb, "pic": t, "n": n, "num": num})
	var g := Ui.row(v, 8)
	_bag_chip = Ui.chip(g, "").get_child(0)
	_bag_name = Ui.label(g, "", 19)


func _build_middle() -> void:
	_hint_box = PanelContainer.new()
	_hint_box.add_theme_stylebox_override("panel", _pane())
	_play.add_child(_hint_box)
	_place(_hint_box, Control.PRESET_CENTER_BOTTOM)
	_hint = Ui.row(_hint_box, 10)
	_toast_box = PanelContainer.new()
	_toast_box.add_theme_stylebox_override("panel", _pane())
	_play.add_child(_toast_box)
	_place(_toast_box, Control.PRESET_CENTER_BOTTOM, 92)
	_toast = Ui.label(_toast_box, "", 23, Ui.AMBER, true)
	_care = PanelContainer.new()
	_care.add_theme_stylebox_override("panel", _pane(Ui.GREEN))
	_care.custom_minimum_size.x = 380
	_play.add_child(_care)
	_place(_care, Control.PRESET_CENTER_BOTTOM, 160)
	var c := Ui.col(_care, 6)
	_care_text = Ui.label(c, "", 21, Ui.PAPER, true)
	_care_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_care_bar = _bar(c, 10)
	_swap = PanelContainer.new()
	_swap.add_theme_stylebox_override("panel", _pane(Ui.AMBER))
	_play.add_child(_swap)
	_place(_swap, Control.PRESET_CENTER_BOTTOM, 92)
	_swap_col = Ui.col(_swap, 8)
	_big = _loud(60)
	_place(_big, Control.PRESET_CENTER_TOP, 210)
	_note = _loud(25)
	_place(_note, Control.PRESET_CENTER_TOP, 288)


func _process(dt: float) -> void:
	var m := world.me()
	if m == null or world.room == null:
		return
	fps.text = "%d fps\n%d zombies\nsimulation %.1f ms" % [Engine.get_frames_per_second(), world.alive_z, world.sim_ms]
	if world.phase != _phase:
		_turn(world.phase)
		if help.visible and world.phase >= World.P.CLEAR:
			show_help(false)
	_play.visible = world.phase <= World.P.SIEGE
	if m.hp < _hp - 0.01:
		var c := Color(0.55, 0.72, 0.85) if Fx.gentle else Color(0.75, 0.02, 0.02)
		_rim.colors = PackedColorArray([Color(c, 0.0), c])
		_hurt.modulate.a = 0.3 if Fx.calm else 0.75
	_hp = m.hp
	_hurt.modulate.a = move_toward(_hurt.modulate.a, 0.45 if m.down else 0.0, dt * 1.4)
	_hurt.visible = _play.visible
	if not _play.visible:
		return
	_big.text = ""
	_note.text = ""
	if world.phase == World.P.PREP:
		_prep(m)
	else:
		_siege()
	if hushed:
		_big.text = ""
		_note.text = ""
	if world.drill:                                       # the training has its own sheet, and nothing counts
		for c: Control in [_top, _points.get_parent().get_parent(), _boss, _duty]:
			c.visible = false
	else:
		_objective()
		_memo_sheet(dt)
	_combo_line(dt)
	_squad()
	_weapon(m)
	_backpack(m)
	_toast_box.visible = m.msg_t > 0.0 and m.msg != ""
	_toast.text = m.msg
	_toast_box.self_modulate.a = clampf(m.msg_t * 2.0, 0.0, 1.0)
	_toast.modulate.a = _toast_box.self_modulate.a
	_exchange(m)
	_caring(m)
	_toast_box.offset_bottom = -92.0 - (_swap.size.y + 12.0 if _swap.visible else 0.0) - (_care.size.y + 12.0 if _care.visible else 0.0)
	_hints(m)
	_diagnose()


## A new phase: what was brought home is counted here, because the world only knows about this floor.
func _turn(p: int) -> void:
	if p == World.P.PREP and world.level == 1:
		run = {"floors": 0, "points": 0, "kills": 0}
	elif p in [World.P.CLEAR, World.P.WIN] and _phase >= 0:
		run.floors += 1
		run.points += world.share
		run.kills += world.kills
	_phase = p
	if verdict:
		verdict.queue_free()
		verdict = null
	if p >= World.P.CLEAR and p != World.P.CLEAR:
		verdict = Verdict.new()
		add_child(verdict)
		move_child(verdict, help.get_index())
		verdict.fill(world, run)
		verdict.leave.connect(leave.emit)
		verdict.again.connect(world.again)
		get_tree().create_timer(0.8).timeout.connect(_offer_focus)      # not under the finger that was still shooting


func _offer_focus() -> void:
	if verdict and not hushed:
		verdict.first.grab_focus()


## The pause opens or closes over this.
func hush(on: bool) -> void:
	hushed = on
	if not on:
		_offer_focus()


func _prep(m: Player) -> void:
	var left := maxf(0.0, Balance.BARRICADE - world.phase_t)
	_name.text = L10n.text("hud.prep", {"n": world.level, "of": DB.LAST_FLOOR})
	_time.text = _clock(left)
	_time.add_theme_color_override("font_color", Ui.AMBER if left < 10.0 else Ui.PAPER)
	_line.set_to(0.0, false)
	_boss.visible = false
	_edge(Color.TRANSPARENT)
	var n := world.ready_set.size()
	var all := world.players.size()
	if all > 1 and world.ready_set.has(m.peer):
		_say(L10n.text("hud.waiting", {"n": n, "of": all}), Ui.GREEN)
	else:
		_say(L10n.text("hud.prep_do") + ("   (%s)" % L10n.text("hud.ready_n", {"n": n, "of": all}) if all > 1 else ""), Ui.MUTED)


static func _clock(secs: float) -> String:
	return "%d:%02d" % [ceili(secs) / 60, ceili(secs) % 60]


func _say(t: String, col: Color) -> void:
	_what.text = t
	_what.add_theme_color_override("font_color", col)


func _edge(col: Color) -> void:
	var sb: StyleBoxFlat = _top.get_theme_stylebox("panel")
	if sb.border_color != col:
		sb.border_color = col
		sb.set_border_width_all(2 if col.a > 0.0 else 0)


## What phase it is, how long it lasts and whether the team can leave.
func _siege() -> void:
	var t := world.phase_t
	var g := Balance.STAGES[world.stage]
	var left := Balance.left_in(t)
	var ceo := world.boss > 0.0
	_name.text = L10n.text("stage.%s" % g.id)
	_time.text = "" if left == INF else _clock(left)
	_time.add_theme_color_override("font_color", Ui.PAPER)
	_line.set_to(t, true)
	_edge(Color.TRANSPARENT)
	_boss.visible = ceo
	_boss.position.y = _top.position.y + _top.size.y + 10
	_boss_bar.value = world.boss * 100.0
	if world.trial != "":
		_name.text = "Hit test"
		_time.text = str(world.kills)
		_say("%s swaps weapon, %s leaves" % [Ui.key("use"), Ui.key("pause")], Ui.MUTED)
	elif world.leaving >= 0.0:
		_say(L10n.text("hud.stay"), Ui.GREEN)
		_edge(Ui.GREEN)
		_big.text = L10n.text("hud.leaving", {"seconds": ceili(world.leaving)})
	elif world.exit_open:
		_say(L10n.text("hud.exit_open" if g.id != "open" else "hud.exit_last"), Ui.GREEN)
		_edge(Ui.GREEN)
	elif ceo and g.exit:
		_say(L10n.text("hud.exit_blocked"), Color("f0a0a0"))
		_edge(Ui.RED)
	elif Balance.quiet(t):
		_say(L10n.text("hud.quiet"), Ui.BLUE)
	else:
		_say(L10n.text("hud.need_boss") if ceo else L10n.text("hud.exit_in", {"seconds": ceili(left)}), Ui.MUTED)
	if world.leaving < 0.0 and world.stage > 0 and world.trial == "" and t - Balance.starts_at(world.stage) < 2.5:
		_big.text = _name.text


func _objective() -> void:
	var g := world.goal
	var n := world.goal_n
	var done := world.goal_done()
	_goal.text = Shift.goal_text(g)
	_goal_n.text = L10n.text("common.done") if done else (L10n.text("hud.failed") if n < 0 else ("" if g.n == 1 or g.id == "door" else L10n.text("common.of", {"n": n, "of": g.n})))
	_goal_n.add_theme_color_override("font_color", Ui.GREEN if done else (Color("f0a0a0") if n < 0 else Ui.PAPER))
	_goal.add_theme_color_override("font_color", Ui.MUTED if done or n < 0 else Ui.PAPER)
	_goal_bar.visible = not done and n >= 0 and g.n > 1 and g.id != "door"
	_goal_bar.value = 100.0 * n / g.n
	_memo.visible = world.memo.id != ""
	_memo.text = L10n.of("memo", world.memo.id, "line") if world.memo.id != "" else ""
	_points.text = L10n.compact(world.points)
	var rate := Balance.points(world.phase_t) if world.phase == World.P.SIEGE else 1.0
	_rate.text = L10n.text("hud.team_points") + ("  x%s" % L10n.compact(rate) if rate > 1.0 else "")
	_rate.add_theme_color_override("font_color", Ui.AMBER if rate > 1.0 else Ui.MUTED)


## Internal memo and new colleagues, on paper, for the first part of the barricade.
func _memo_sheet(dt: float) -> void:
	var on := world.phase == World.P.PREP and world.phase_t > 0.4 and world.phase_t < SHEET_SECS and world.trial == ""
	var key := "%d %s" % [world.level, world.memo.id]
	if on and key != _sheet_of:
		_sheet_of = key
		_sheet.modulate.a = 0.0
		_write_sheet()
	_sheet.modulate.a = move_toward(_sheet.modulate.a, 1.0 if on else 0.0, dt * 3.0)
	_sheet.visible = _sheet.modulate.a > 0.0 and _sheet_of != ""
	if not on and not _sheet.visible:
		_sheet_of = ""


func _write_sheet() -> void:
	Ui.empty(_sheet_col)
	var soft := Color("4b6472")
	if world.memo.id != "":
		Ui.label(_sheet_col, L10n.text("hud.memo"), 17, soft, true)
		Ui.label(_sheet_col, L10n.of("memo", world.memo.id), 25, Ui.INK, true)
		Ui.words(_sheet_col, Ui.quote(L10n.of("memo", world.memo.id, "text")), 19, Ui.INK)
	var known: Array[String] = []
	var fresh: Array[Dictionary] = []
	for i in world.roster:
		var z: Dictionary = DB.ZOMBIES[i]
		if z.id == "crawler":
			continue
		if z.lvl == world.level:
			fresh.append(z)
		else:
			known.append(L10n.of("zombie", z.id))
	if world.level % DB.BOSS_EVERY == 0:
		fresh.append(DB.ZOMBIES[DB.BOSS])
	for z in fresh:
		if _sheet_col.get_child_count() > 0:
			_sheet_col.add_child(HSeparator.new())
		Ui.label(_sheet_col, L10n.text("hud.on_duty" if z.id == "ceo" else "hud.new_colleague"), 17, soft, true)
		Ui.words(_sheet_col, L10n.of("zombie", z.id), 25, Ui.INK, true)
		Ui.words(_sheet_col, Ui.quote(L10n.of("zombie", z.id, "line_again" if z.id == "ceo" and world.level == DB.LAST_FLOOR else "line")), 19, Ui.INK)
		if L10n.has("zombie.%s.tip" % z.id):
			var tip := Ui.words(_sheet_col, L10n.of("zombie", z.id, "tip"), 19, Color("1f7a4d"))
			tip.add_theme_font_override("font", Ui.bold())
	if not known.is_empty():
		if _sheet_col.get_child_count() > 0:
			_sheet_col.add_child(HSeparator.new())
		Ui.words(_sheet_col, L10n.text("hud.also" if not fresh.is_empty() else "hud.tonight", {"names": ", ".join(known)}), 18, soft)
	Ui.ghost(_sheet_col)


## The streak pulses with every kill and fades when it is about to end.
func _combo_line(dt: float) -> void:
	if world.combo > _combo:
		_pop = 1.0
	_combo = world.combo
	_pop = move_toward(_pop, 0.0, dt * 5.0)
	_streak.visible = _combo >= 3 and world.phase == World.P.SIEGE and not help.visible
	_streak.text = "x%d" % _combo
	_streak.pivot_offset = Vector2(_streak.size.x, _streak.size.y * 0.5)
	_streak.scale = Vector2.ONE * (1.0 + minf(_combo / 90.0, 0.6) + _pop * 0.3)
	_streak.modulate = Color.WHITE.lerp(Color(1.0, 0.45, 0.35), minf(_combo / 50.0, 1.0))
	_streak.modulate.a = clampf(world.combo_t / 1.2, 0.15, 1.0)


func _squad() -> void:
	for q: int in mates.keys():
		if not world.players.has(q):
			mates[q].box.queue_free()
			mates.erase(q)
	for p: Player in world.players.values():
		if not mates.has(p.peer):
			var v := Ui.col(_team, 3)
			var h := Ui.row(v, 8)
			var ring := Ui.label(h, "\u2022", 26, Player.RINGS[p.slot], true)
			ring.custom_minimum_size.y = 24
			ring.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			var who := Ui.label(h, "", 20 if p.local else 18, Ui.PAPER, true)
			who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			who.clip_text = true
			mates[p.peer] = {"box": v, "name": who, "hp": Ui.label(h, "", 20, Ui.PAPER, true), "bar": _bar(v, 12 if p.local else 7)}
			if p.local:
				_team.move_child(v, 0)
			Ui.ghost(v)
		var r: Dictionary = mates[p.peer]
		var most: float = 100.0 + p.stat("hp")
		var weak := p.hp < 35.0
		r.name.text = L10n.text("hud.you", {"name": p.called()}) if p.local else p.called()
		var bad := L10n.text("hud.down", {"percent": L10n.percent(floorf(p.revive * 100.0) / 100.0)}) if p.down else L10n.text("hud.sacked", {"seconds": ceili(p.sacked)}) if p.sacked > 0.0 else L10n.text("hud.held") if p.held != 0 else ""
		r.hp.text = bad if bad != "" else str(ceili(p.hp))
		r.hp.add_theme_color_override("font_color", Color("ff8c8c") if bad != "" or weak else Ui.PAPER)
		r.bar.value = p.revive * 100.0 if p.down else 100.0 * p.hp / most
		_paint(r.bar, Ui.AMBER if p.down else Ui.RED if weak else Ui.GREEN)


func _weapon(m: Player) -> void:
	_skill.visible = m.active >= 0
	if m.active >= 0:
		var d: Dictionary = Perks.LIST[m.active]
		var ready := m.active_cd <= 0.0
		_skill_chip.text = Ui.key("ability")
		_skill_name.text = L10n.of("card", d.id) + ("" if ready else "  " + L10n.seconds(ceilf(m.active_cd)))
		_skill_name.add_theme_color_override("font_color", Ui.AMBER if ready else Ui.MUTED)
		_skill_bar.value = 100.0 if ready else 100.0 * (1.0 - m.active_cd / maxf(d.cd, 0.1))
	_mounted(m)
	var w: Dictionary = DB.WEAPONS[m.weapon]
	var a: Array = m.ammo[m.weapon]
	var melee: bool = w.has("melee")
	_gun.text = DB.called(m.weapon)
	var spray: bool = melee and w.mag > 60                # an extinguisher is a tank, not so many hits
	_rounds.text = "..." if m.reloading > 0.0 and not melee else L10n.percent(float(a[0]) / w.mag) if spray else str(a[0])
	_more.text = (L10n.text("hud.left") if spray else L10n.text("hud.hits_left") if melee else L10n.text("hud.no_limit") if a[1] < 0 else "/ %d" % a[1])
	var low: bool = m.weapon == m.main and Arsenal.low(m.main, m.left_in(m.main)) or not melee and a[0] == 0
	_rounds.add_theme_color_override("font_color", Color("ff8c8c") if low else Ui.PAPER)
	_badge.get_parent().visible = m.weapon == 0 and m.main != 0
	_boot_chip.text = Ui.key("kick")
	_boot_bar.value = 100.0 * (1.0 - clampf(m._kick_cd / Balance.KICK.cool, 0.0, 1.0))


## Gadgets mounted, with their level, and vouchers put aside.
func _mounted(m: Player) -> void:
	var g := world.gadgets
	var n: int = g.vouchers.get(m.peer, 0)
	var key := str([m.main, g.owned.get(m.peer), n])
	if key == _gear_of:
		return
	_gear_of = key
	Ui.empty(_gear)
	var all := Gadgets.of(m.main)
	for i in all.size():
		var l := g.level(m.peer, all[i].id)
		if l > 0:
			Ui.icon(_gear, m.main, i, 30, Ui.AMBER if i == 3 else Ui.BLUE)
			if i < 3:
				Ui.label(_gear, "I".repeat(l), 17, Ui.MUTED, true)
	if n > 0:
		Ui.label(_gear, L10n.plural("unit.vouchers", n), 18, Ui.AMBER, true)
	_gear.visible = _gear.get_child_count() > 0
	Ui.ghost(_gear)


## The three places of the backpack, each with its number; the selected one has a border and its name written underneath.
func _backpack(m: Player) -> void:
	for i in Backpack.PLACES:
		var s: Dictionary = _thumbs[i]
		var e: Array = m.bag[i]
		var full := not e.is_empty()
		s.pic.put(str(Backpack.data(e).id) if full else "", full and e[0] == "trap")
		var most: int = DB.WEAPONS[e[1]].mag if full and e[0] == "weapon" else 0
		s.n.text = "" if most == 0 else L10n.percent(float(e[2]) / most) + " " if most > 60 else "%d " % e[2]
		s.box.border_color = (Ui.GREEN if full else Ui.MUTED) if i == m.sel else Ui.LINE
		s.num.add_theme_color_override("font_color", Ui.GREEN if i == m.sel else Ui.MUTED)
	var it := m.held_item()
	_bag_chip.get_parent().visible = not it.is_empty()
	_bag_chip.text = Ui.key("trap")
	_bag_name.text = Backpack.title(it) if not it.is_empty() else L10n.text("hud.slot_empty", {"n": m.sel + 1}) if Backpack.count(m.bag) > 0 else L10n.text("hud.bag_empty")
	_bag_name.add_theme_color_override("font_color", Ui.PAPER if not it.is_empty() else Ui.MUTED)


## The backpack is full and something lies here: what would be left and what would be taken, side by side.
func _exchange(m: Player) -> void:
	var i := m.swap_near() if world.downed_near(m) == null else -1
	var key := "" if i < 0 else str([i, m.sel, m.bag[m.sel], Ui.pad, Controls.opts.glyphs])
	_swap.visible = i >= 0
	if key == _swap_of:
		return
	_swap_of = key
	Ui.empty(_swap_col)
	if i < 0:
		return
	Ui.label(_swap_col, L10n.text("hud.bag_full"), 18, Ui.AMBER, true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var h := Ui.row(_swap_col, 26)
	var it: Dictionary = world.items[i]
	var mine := m.held_item()
	for d: Array in [[L10n.text("hud.leave"), mine, L10n.text("hud.slot", {"n": m.sel + 1}), Color("f0a0a0")], [L10n.text("hud.take"), [it.kind, it.type, world.uses_of(m.peer, it)], "", Ui.GREEN]]:
		var c := Ui.col(h, 2)
		c.custom_minimum_size.x = 190
		Ui.label(c, d[0] + ("   " + d[2] if d[2] != "" else ""), 17, d[3], true)
		var t := Thumb.new(Vector2(110, 62))
		c.add_child(t)
		t.put(str(Backpack.data(d[1]).id), d[1][0] == "trap")
		Ui.label(c, Backpack.title(d[1]), 20, Ui.PAPER, true)
		var left := Backpack.left(d[1])
		Ui.label(c, left if left != "" else L10n.text("hud.single"), 17, Ui.MUTED)
	var r := Ui.row(_swap_col, 8)
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	Ui.chip(r, Ui.key("use"), 19)
	Ui.label(r, L10n.text("hud.exchange"), 20, Ui.PAPER, true)
	Ui.chip(r, Ui.key("next_trap"), 17)
	Ui.label(r, L10n.text("hud.other_slot"), 18, Ui.MUTED)
	Ui.ghost(_swap_col)
	_swap.size = Vector2.ZERO


## A treatment, given or received, or a colleague getting back up.
func _caring(m: Player) -> void:
	var t := ""
	var part := 0.0
	var q := m.peer if world.medic.busy(m.peer) else world.medic.by(m.peer)
	if q != 0:
		var j: Dictionary = world.medic.on[q]
		t = L10n.text("care.self") if q == m.peer or not world.players.has(q) else L10n.text("care.by", {"name": world.players[q].called()})
		part = Medic.part(j.t)
	elif m.reviving():
		t = L10n.text("care.revive", {"name": world.downed_near(m).called()})
		part = world.downed_near(m).revive
	_care.visible = t != ""
	_care_text.text = t
	_care_bar.value = part * 100.0
	if _care.visible:
		_care.offset_bottom = -92.0


## Whatever was open closes: the pause or the controls take its place.
func fold() -> void:
	status.visible = false
	wheel.fold()


func _toggle(k: int) -> void:
	if k == KEY_F6:
		marker.grid = not marker.grid
		return
	if _diag.has(k):
		_diag[k].queue_free()
		_diag.erase(k)
		return
	var l := Ui.label(_play, "", 16, Ui.PAPER)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	_place(l, Control.PRESET_CENTER_RIGHT if k == KEY_F4 else Control.PRESET_CENTER_LEFT, 24)
	l.offset_top += 70
	_diag[k] = l


## Developer mode: F4 network, F5 simulation. Never an address.
func _diagnose() -> void:
	if multiplayer.multiplayer_peer is Tube:
		var want: String = "\n".join(Online.figures(_wire, world)) if Save.option("figures", false) else "%d ms" % roundi(_wire.rtt) if Save.option("latency", false) else ""
		if want != "" and _delay == null:
			_delay = Ui.label(_play, "", 16, Ui.PAPER)
			_delay.add_theme_color_override("font_outline_color", Color.BLACK)
			_delay.add_theme_constant_override("outline_size", 6)
			_place(_delay, Control.PRESET_CENTER_RIGHT, 24)
		if _delay:
			_delay.text = want
	if _diag.has(KEY_F4):
		var out := ["%s, %d peers" % ["host" if world.server else "guest", multiplayer.get_peers().size()]]
		if multiplayer.multiplayer_peer is ENetMultiplayerPeer:
			for id: int in multiplayer.get_peers():
				var e: ENetPacketPeer = multiplayer.multiplayer_peer.get_peer(id)
				if e:
					out.append("peer %d  %d ms  loss %.1f%%" % [id % 1000, e.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME), e.get_statistic(ENetPacketPeer.PEER_PACKET_LOSS) / 655.36])
		if multiplayer.multiplayer_peer is Tube and not world.server:
			out = Online.figures(_wire, world)
		_diag[KEY_F4].text = "\n".join(out)
	if _diag.has(KEY_F5):
		_diag[KEY_F5].text = "phase %d  %.1f s\nalive %d  killed %d\nfurniture %d  traps %d  items %d\ncabinet %s %.1f\ntick %.2f ms" % [world.phase, world.phase_t, world.alive_z, world.kills,
			world.room.furn.size(), world.traps.size(), world.items.size(), Dispenser.S.keys()[world.dispenser.state], world.dispenser.left, world.sim_ms]


## What can be done here and now, with the right keys.
func _hints(m: Player) -> void:
	var h := _can(m).filter(func(d: Array) -> bool: return d[0] == "" or Ui.key(d[0]) != "")      # an action without a key has nothing to suggest
	var key := str(h) + str(Ui.pad) + str(Controls.opts.glyphs)
	if key == _hint_of:
		return
	_hint_of = key
	Ui.empty(_hint)
	for d: Array in h:
		if d[0] != "":
			Ui.chip(_hint, Ui.key(d[0]), 19)
		var l := Ui.label(_hint, d[1], 21)
		if d != h[-1]:
			l.text += "   "
	_hint_box.visible = not h.is_empty()
	_hint_box.size = Vector2.ZERO
	Ui.ghost(_hint)


## One thing first, then at most two more. Downed colleagues come before anything else, then what is being aimed, the furniture in hand, what lies here, the barricade, the fight.
func _can(m: Player) -> Array:
	if m.down:
		return [["", L10n.text("hint.down_team" if world.players.size() > 1 else "hint.down")]]
	if world.wheel:
		return []
	if m.treating():
		return [["cancel", L10n.text("common.cancel")]] if world.medic.on[m.peer].to != m.peer else [["cancel", L10n.text("common.cancel")], ["move", L10n.text("hint.walk")]]
	if world.downed_near(m):
		return [["use", L10n.text("hint.revive", {"name": world.downed_near(m).called()})]]
	if m._aim_trap:
		return _aiming(m)
	var tips: bool = Controls.opts.hints
	if m.grab >= 0:
		var g: Dictionary = world.room.furn.get(m.grab, {})
		if not tips or g.is_empty():
			return [["use", L10n.text("hint.release")]]
		return [["move", L10n.text("hint.push")], ["rotate", L10n.text("hint.rotate")], ["use", L10n.text("hint.release")]] if not m._can_topple(m.grab) else [["use", L10n.text("hint.release")], ["rotate", L10n.text("hint.rotate")], ["kick", L10n.text("hint.topple")]]
	if _swap.visible:                                     # the panel says it better
		return []
	var i := world.item_near(m.pos)
	if i >= 0:
		var it: Dictionary = world.items[i]
		if it.kind == "ammo" and m.left_in(m.main) >= Arsenal.most(m.main):
			return [["", L10n.text("hint.full")]]
		if it.kind == "weapon" and Arsenal.is_main(it.type):
			return [["use", L10n.text("hint.take", {"weapon": DB.called(it.type)})]] if it.type != m.main else []
	if not world.room.depot.is_empty() and m.pos.distance_to(world.room.depot.out) < 1.3 and world.dispenser.state != Dispenser.S.READY:
		return [["", L10n.text("hint.cabinet", {"state": world.dispenser.text()})]]
	if not tips:
		return []
	var k := marker.kickable
	if m.hover >= 0 and world.room.furn.has(m.hover) and (k.is_empty() or k.has("furn")):
		return [["use", L10n.text("hint.grab")]] + ([["kick", L10n.text("hint.topple")]] if k.has("furn") else []) + _prep_keys(m, 2)
	if not k.is_empty():
		return [["", L10n.text("hint.heavy")]] if k.get("kick", "") == "heavy" else [["kick", L10n.text("hint.topple" if k.has("furn") else "action.kick")]]
	return _prep_keys(m, 3)


func _prep_keys(m: Player, most: int) -> Array:
	if world.phase != World.P.PREP or world.drill:
		return []
	return [["ready", L10n.text("lobby.unready" if world.ready_set.has(m.peer) else "common.ready")], ["help", L10n.text("bind.help")]].slice(0, most - 1)


## The item being aimed: what letting go does, and how to call it off.
func _aiming(m: Player) -> Array:
	var e := m.held_item()
	if e.is_empty():
		return []
	var off := ["cancel", L10n.text("common.cancel")]
	match str(e[0]):
		"bomb": return [["trap", L10n.text("aim.throw")], off]
		"trap": return [["trap", L10n.text("aim.place")], off] if world.trap_ok(e[1], m.trap_cell(e[1]), m.trap_rot()) else [["", L10n.text("aim.cannot")], off]
		"med":
			var to := m.aided
			if not world.players.has(to):
				return [off]
			var whom := {} if to == m.peer else {"name": world.players[to].called()}
			if Medic.well(world, to):
				return [["", L10n.text("aim.well_self" if to == m.peer else "aim.well_mate", whom)], off]
			var far := world.medic.beyond(m, Vector2(sin(m.aim_yaw), cos(m.aim_yaw))) if to == m.peer else null
			return [["trap", L10n.text("aim.self" if to == m.peer else "aim.mate", whom)], off] + ([["", L10n.text("aim.closer", {"name": far.called()})]] if far else [])
	if m.hand_slot() == m.sel:
		return [["trap", L10n.text("aim.away")], off]
	return [["trap", L10n.text("aim.spray" if DB.WEAPONS[e[1]].mag > 60 else "aim.swing")], off]


## The words for a career step: the new title, what it opens, and for the last one the coffee on the desk.
static func promotion(rank: int) -> Array[String]:
	var out: Array[String] = [L10n.text("hud.promoted", {"rank": Balance.title(rank)})]
	var fresh := Arsenal.mains().filter(func(i: int) -> bool: return DB.WEAPONS[i].rank == rank).map(func(i: int) -> String: return DB.called(i))
	if not fresh.is_empty():
		out.append(L10n.text("hud.new_arms", {"weapons": ", ".join(fresh)}))
	if rank == Balance.RANKS.size() - 1:
		out.append(L10n.text("hud.last_rank"))
	return out


## Controls and house rules, opens and closes with the same key.
func _build_help() -> void:
	help.theme = Ui.theme()
	add_child(help)
	help.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	help.offset_bottom = -46                # a little higher than the middle: the health stays in view
	var v := Ui.panel(help, L10n.text("bind.help"), true)
	_halt = Ui.label(v, "", 19, Color("4b6472"), true)
	_help_col = Ui.col(v, 8)
	help.visible = false


## Only one's own health stays on screen next to it.
func show_help(on: bool) -> void:
	if help.visible == on:
		return
	help.visible = on
	if on:                                                # written now: the keys may have changed
		fold()
		Ui.empty(_help_col)
		var h := Ui.row(_help_col, 34)
		Handbook.keys(h, 390.0)
		var v := Ui.col(h, 7)
		v.custom_minimum_size.x = 440
		Ui.label(v, L10n.text("handbook.rules"), 18, Color("4b6472"), true)
		for i in Handbook.RULES:
			Ui.words(v, L10n.text("handbook.rule%d" % (i + 1)), 16, Ui.INK)
		Ui.ghost(help)
	_halt.text = L10n.text("pause.alone" if world.alone() else "pause.online")
	reading.emit(on)
	for c: Control in _play.get_children():
		if c != _team.get_parent():
			c.modulate.a = 0.0 if on else 1.0


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("help") and _play.visible and not hushed or help.visible and (e.is_action_pressed("pause") or e.is_action_pressed("ui_cancel")):
		show_help(not help.visible)
		get_viewport().set_input_as_handled()
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_F3: fps.visible = not fps.visible
			KEY_F4, KEY_F5, KEY_F6:                       # only for whoever builds the game
				if "dev" in OS.get_cmdline_user_args():
					_toggle(e.physical_keycode)
