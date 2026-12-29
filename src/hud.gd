class_name Hud
extends CanvasLayer
var world: World
var top := Label.new()
var sub := Label.new()
var left := RichTextLabel.new()
var right := RichTextLabel.new()
var hint := Label.new()
var big := Label.new()
var hurt := ColorRect.new()
var fps := Label.new()
var _hp := 100.0
var toast := Label.new()
var help := PanelContainer.new()
var cards := HBoxContainer.new()
var boss := ProgressBar.new()
var _shown: Array[int] = []
var task := Label.new()             # circolare e obiettivo
var combo := Label.new()
var _combo := 0
var _pop := 0.0


func _label(l: Label, size: int, preset: int, y: float) -> void:
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	l.set_anchors_and_offsets_preset(preset)
	l.offset_top += y
	l.offset_bottom += y


func _rich(r: RichTextLabel, preset: int) -> void:
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_theme_font_size_override("normal_font_size", 20)
	r.add_theme_font_size_override("bold_font_size", 26)
	r.add_theme_color_override("font_outline_color", Color.BLACK)
	r.add_theme_constant_override("outline_size", 6)
	add_child(r)
	r.custom_minimum_size = Vector2(480, 130)
	r.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE, 24)
	r.grow_vertical = Control.GROW_DIRECTION_BEGIN


func _ready() -> void:
	hurt.color = Color(0.6, 0, 0, 0)
	hurt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hurt)
	hurt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_label(top, 34, Control.PRESET_TOP_WIDE, 14)
	_label(sub, 20, Control.PRESET_TOP_WIDE, 58)
	_label(hint, 20, Control.PRESET_BOTTOM_WIDE, -60)
	_label(big, 58, Control.PRESET_HCENTER_WIDE, -140)
	_label(fps, 14, Control.PRESET_TOP_RIGHT, 8)
	fps.offset_left -= 330
	_label(toast, 26, Control.PRESET_BOTTOM_WIDE, -110)
	_label(task, 17, Control.PRESET_TOP_LEFT, 14)
	task.offset_left += 24
	task.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	task.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	task.custom_minimum_size.x = 330
	_label(combo, 40, Control.PRESET_CENTER_RIGHT, -120)
	combo.custom_minimum_size.x = 260
	combo.offset_left -= 290
	combo.offset_right -= 30
	_cards()
	_help()
	_rich(left, Control.PRESET_BOTTOM_LEFT)
	_rich(right, Control.PRESET_BOTTOM_RIGHT)
	right.autowrap_mode = TextServer.AUTOWRAP_OFF
	right.grow_horizontal = Control.GROW_DIRECTION_BEGIN


func _process(dt: float) -> void:
	var m := world.me()
	if m == null or world.room == null:
		return
	var t := world.phase_t
	fps.text = "%d fps  %d zombies  sim %.1f ms" % [Engine.get_frames_per_second(), world.alive_z, world.sim_ms]
	big.text = ""
	sub.modulate = Color.WHITE
	match world.phase:
		World.P.PREP:
			top.text = "FLOOR %d  -  BARRICADE  %d" % [world.level, ceili(maxf(0.0, Balance.BARRICADE - t))]
			sub.text = "Find weapons, block doors and gaps: they come in through the red entrances\n" + _ready_text(m)
		World.P.SIEGE:
			_siege(t)
		World.P.CLEAR:
			top.text = "FLOOR %d CLEARED" % world.level
			sub.text = "%d killed  -  best streak %d" % [world.kills, world.combo_best]
			if m.offer.is_empty():
				big.text = "Waiting for your colleagues..." if world.players.size() > 1 else ""
		World.P.WIN:
			big.text = "ROOF REACHED"
		World.P.OVER:
			big.text = "TERMINATED\nFloor %d  -  %d:%02d  -  %d killed" % [world.level, int(t) / 60, int(t) % 60, world.kills]
	_task(dt)
	var s := ""
	for p: Player in world.players.values():
		var c := "ff5544" if p.hp < 35 else "aaffaa"
		var n := clampi(int(p.hp / 5.0), 0, 20)
		s += "[color=#%s]%s%s[/color] [color=#%s]%s[/color][color=#444444]%s[/color] %s\n" % [Player.RINGS[p.slot].to_html(false), DB.HEROES[p.hero].name, " (you)" if p.local else "", c, "|".repeat(n), "|".repeat(20 - n),
			("DOWN %d%%" % int(p.revive * 100)) if p.down else str(int(p.hp)) + ("  [color=#ff5544]GRABBED[/color]" if p.held != 0 else "") + ("  [color=#ff5544]FIRED %d s[/color]" % ceili(p.sacked) if p.sacked > 0.0 else "")]
	left.text = s
	var w: Dictionary = DB.WEAPONS[m.weapon]
	var a: Array = m.ammo[m.weapon]
	_show_cards(m)
	boss.visible = world.boss > 0.0 and world.phase == World.P.SIEGE
	boss.value = world.boss * 100.0
	right.text = _active(m) + "[right][b]%s  %s[/b] / %s\n%s\n%s[/right]" % [w.name, "..." if m.reloading > 0.0 else str(a[0]), "inf" if a[1] < 0 else str(a[1]),
		"1 Revolver   2 " + (DB.WEAPONS[m.special].name if m.special > 0 else "[color=#888888]empty[/color]"), _traps(m)]
	toast.text = m.msg if m.msg_t > 0.0 else ""
	toast.modulate.a = clampf(m.msg_t, 0.0, 1.0)
	hint.text = _hint(m)
	if m.hp < _hp:
		hurt.color.a = 0.35
	_hp = m.hp
	hurt.color.a = move_toward(hurt.color.a, 0.18 if m.down else 0.0, dt * 0.8)


## What phase it is, how long it lasts and whether the team can leave.
func _siege(t: float) -> void:
	var g := Balance.STAGES[world.stage]
	var left_s := Balance.left_in(t)
	var ceo := world.boss > 0.0
	top.text = "%s%s   killed %d" % [g.name, "" if left_s == INF else "  %d:%02d" % [ceili(left_s) / 60, ceili(left_s) % 60], world.kills]
	if world.trial != "":
		top.text = "HIT TEST   killed %d" % world.kills
		sub.text = "E to swap weapon, Esc to leave"
	elif world.leaving >= 0.0:
		sub.text = "Nobody leave the square!"
		big.text = "LEAVING IN %d" % ceili(world.leaving)
	elif world.exit_open:
		sub.text = "EXIT OPEN: everyone into the lit square, or stay for better cards" if g.id != "open" else "EXIT OPEN: everyone into the lit square. The horde keeps growing"
		sub.modulate = Color(0.5, 1.0, 0.65)
	elif ceo and g.exit:
		sub.text = "Kill the CEO to open the exit"
		sub.modulate = Color(1.0, 0.6, 0.5)
	elif Balance.quiet(t):
		sub.text = "Nobody else is coming in: clean up and barricade again"
		sub.modulate = Color(0.7, 0.9, 1.0)
	else:
		sub.text = "The next exit needs the CEO dead" if ceo else "Next exit in %d s" % ceili(left_s)
	if world.leaving < 0.0 and world.stage > 0 and world.trial == "" and t - Balance.starts_at(world.stage) < 2.5:
		big.text = g.name


func _ready_text(m: Player) -> String:
	var n := world.ready_set.size()
	if world.players.size() == 1:
		return "ENTER when you are ready"
	return ("READY, waiting for the others  %d/%d" if world.ready_set.has(m.peer) else "ENTER when you are ready  %d/%d") % [n, world.players.size()]


## In alto a sinistra circolare e obiettivo; a destra la serie, che pulsa a ogni uccisione e sbiadisce quando sta per finire.
func _task(dt: float) -> void:
	task.visible = world.phase <= World.P.CLEAR
	var g := world.goal
	var n := world.goal_n
	var memo := "" if world.memo.id == "" else "MEMO: %s\n%s\n\n" % [world.memo.name.to_upper(), world.memo.desc]
	if world.phase == World.P.PREP:
		memo += _staff()
	task.text = "%sOBJECTIVE (+20%% points)\n%s%s" % [memo, g.desc % g.n, "   DONE" if world.goal_done() else ("   failed" if n < 0 else "   %d/%d" % [n, g.n])]
	task.modulate = Color(0.6, 1.0, 0.65) if world.goal_done() else (Color(0.6, 0.6, 0.6) if n < 0 else Color(1.0, 0.92, 0.7))
	if world.phase == World.P.PREP and world.memo.id != "" and world.phase_t < 4.5 and world.phase_t > 0.3:
		big.text = "INTERNAL MEMO\n%s" % world.memo.name.to_upper()
	if world.combo > _combo:
		_pop = 1.0
	_combo = world.combo
	_pop = move_toward(_pop, 0.0, dt * 5.0)
	combo.visible = _combo >= 3 and world.phase == World.P.SIEGE
	combo.text = "x%d" % _combo
	combo.pivot_offset = combo.size * 0.5
	combo.scale = Vector2.ONE * (1.0 + minf(_combo / 90.0, 0.6) + _pop * 0.35)
	combo.modulate = Color(1, 1, 1).lerp(Color(1.0, 0.3, 0.15), minf(_combo / 50.0, 1.0))
	combo.modulate.a = clampf(world.combo_t / 1.2, 0.15, 1.0)


## Chi è in servizio stanotte, col nuovo arrivato in evidenza.
func _staff() -> String:
	var known: Array[String] = []
	var fresh := ""
	for i in world.roster:
		var z: Dictionary = DB.ZOMBIES[i]
		if z.id == "crawler":
			continue
		if i > 0 and z.lvl == world.level:
			fresh = "NEW: %s, %s\n" % [z.name, z.tip]
		else:
			known.append(z.name)
	if world.level % DB.BOSS_EVERY == 0:
		fresh += "Tonight the %s drops by\n" % DB.ZOMBIES[DB.BOSS].name
	return "ON DUTY: %s\n%s\n" % [", ".join(known), fresh]


## Riquadro dei comandi, si apre e chiude con H.
func _help() -> void:
	var t := RichTextLabel.new()
	t.bbcode_enabled = true
	t.fit_content = true
	t.custom_minimum_size = Vector2(760, 0)
	t.add_theme_font_size_override("normal_font_size", 21)
	t.add_theme_font_size_override("bold_font_size", 21)
	var rows := [["Move  /  run", "WASD  /  Shift", "left stick / press it"], ["Aim  /  shoot", "mouse  /  left button", "right stick / RT"],
		["Grab furniture, revive, swap weapon", "E", "A"], ["Reload (or rotate the furniture you hold)", "R", "X"], ["Topple cabinets and bookshelves", "F", "Y"],
		["Trap: hold, release to place it  /  change type", "G or right button  /  T", "LT / D-pad down"], ["Revolver  /  picked-up weapon", "1  /  2  (Tab swaps)", "B"],
		["Active ability (from reward cards)", "Space", "D-pad up"], ["Done barricading", "Enter", "D-pad left"], ["Turn the view  /  zoom", "Q and C  /  wheel", "LB and RB"], ["This help  /  menu", "H  /  Esc", "Back / Start"]]
	var s := "[center][font_size=30]CONTROLS[/font_size][/center]\n\n[table=3]"
	for r in rows:
		s += "[cell]%s     [/cell][cell][b][color=#ffcc55]%s[/color][/b]     [/cell][cell][color=#99aabb]%s[/color][/cell]" % r
	s += "[/table]\n\nThe revolver never runs out. You carry [b]one[/b] other weapon: once it is empty, you throw it away.\n"
	s += "Traps: %d at most in total. Walk over weapons and traps to pick them up.\n" % DB.MAX_TRAPS
	s += "Leave only while the square in front of the exit is lit: everyone standing in it for 3 seconds.\n"
	s += "Copiers and servers explode when shot; an extinguisher takes one shot, and a pile of them hurts more.\n"
	s += "Zombies walk around obstacles, climb low furniture, and break through when everything is blocked."
	t.text = s
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.03, 0.04, 0.06, 0.93)
	st.border_color = Color(1, 0.8, 0.35, 0.6)
	st.set_border_width_all(2)
	st.set_content_margin_all(26)
	st.set_corner_radius_all(8)
	help.add_theme_stylebox_override("panel", st)
	help.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	help.add_child(t)
	var c := CenterContainer.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(help)
	c.z_index = 10
	add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	help.visible = false


func _active(m: Player) -> String:
	if m.active < 0:
		return ""
	return "[right][color=#ffcc55]SPACE %s %s[/color][/right]\n" % [Perks.LIST[m.active].name, "ready" if m.active_cd <= 0.0 else "%d s" % ceili(m.active_cd)]


func _cards() -> void:
	boss.show_percentage = false
	boss.custom_minimum_size = Vector2(620, 16)
	boss.modulate = Color(1, 0.3, 0.25)
	boss.visible = false
	add_child(boss)
	boss.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 92)
	cards.add_theme_constant_override("separation", 26)
	var c := CenterContainer.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(cards)
	add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## Tre carte: si scelgono con un clic o con 1, 2, 3.
func _show_cards(m: Player) -> void:
	var now: Array[int] = []
	if world.phase == World.P.CLEAR:
		now = m.offer
	if now == _shown:
		return
	_shown = now.duplicate()
	if not now.is_empty():
		Sfx.ui("card")
	for c in cards.get_children():
		c.queue_free()
	for i in now.size():
		var d: Dictionary = Perks.LIST[now[i]]
		var b := Button.new()
		b.custom_minimum_size = Vector2(300, 230)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.text = "%d\n\n%s\n\n%s" % [i + 1, d.name.to_upper(), d.desc]
		b.add_theme_font_size_override("font_size", 21)
		b.focus_mode = Control.FOCUS_NONE
		var col: Color = Perks.RARITY[d.rar]
		b.add_theme_color_override("font_color", col.lerp(Color.WHITE, 0.4))
		for st in ["normal", "hover", "pressed"]:
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(0.05, 0.06, 0.09, 0.95) if st == "normal" else Color(0.12, 0.14, 0.2, 0.97)
			sb.border_color = col
			sb.set_border_width_all(3)
			sb.set_corner_radius_all(10)
			sb.set_content_margin_all(18)
			b.add_theme_stylebox_override(st, sb)
		b.pressed.connect(_pick.bind(i))
		cards.add_child(b)


func _pick(i: int) -> void:
	if i < _shown.size():
		Sfx.ui("click")
		world.rpc_id(1, "sv_pick", _shown[i])


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and not _shown.is_empty():
		var k: int = e.physical_keycode - KEY_1
		if k >= 0 and k < 3:
			_pick(k)
	if e.is_action_pressed("help"):
		help.visible = not help.visible


func _traps(m: Player) -> String:
	var s := "Traps %d/%d" % [m.trap_count(), DB.MAX_TRAPS]
	for i in DB.TRAPS.size():
		if m.stock[i] <= 0:
			continue
		s += "\n" + ("[color=#66ddff]> %s x%d[/color]" if i == m.trap_sel else "%s x%d") % [DB.TRAPS[i].name, m.stock[i]]
	return s


func _hint(m: Player) -> String:
	if m.down:
		return "You are down: a colleague can revive you" if world.players.size() > 1 else "Down..."
	if world.downed_near(m):
		return "Hold E to revive"
	if m.grab >= 0:
		var g: Dictionary = world.room.furn.get(m.grab, {})
		return "WASD push / pull    R rotate    %sE let go" % ("F topple    " if not g.is_empty() and DB.FURN[g.type].topple and not g.toppled else "")
	var i := world.item_near(m.pos)
	if i >= 0:
		var it: Dictionary = world.items[i]
		if it.kind == "trap" and m.trap_count() >= DB.MAX_TRAPS:
			return "You already have %d traps" % DB.MAX_TRAPS
		if it.kind == "weapon" and m.special > 0 and it.type != m.special:
			return "E take %s (leave %s)" % [DB.WEAPONS[it.type].name, DB.WEAPONS[m.special].name]
	if m.hover >= 0 and world.room.furn.has(m.hover):
		return "E grab" + ("    F topple" if DB.FURN[world.room.furn[m.hover].type].topple and not world.room.furn[m.hover].toppled else "")
	return "H controls"
