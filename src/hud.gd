class_name Hud
extends CanvasLayer
var world: World
var top := Label.new()
var sub := Label.new()
var left := RichTextLabel.new()
var right := RichTextLabel.new()
var hint := Label.new()
var big := Label.new()
var note := Label.new()             # longer words under the big title
var hurt := ColorRect.new()
var fps := Label.new()
var _hp := 100.0
var toast := Label.new()
var help := PanelContainer.new()
var cards := HBoxContainer.new()
var boss := ProgressBar.new()
var _shown: Array = []
var task := Label.new()             # memo and objective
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
	_label(note, 24, Control.PRESET_HCENTER_WIDE, 30)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.offset_left += 330
	note.offset_right -= 330
	note.add_theme_color_override("font_color", Color(1.0, 0.92, 0.75))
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
	var shop := Shop.new()
	shop.w = world
	add_child(shop)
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
	note.text = ""
	sub.modulate = Color.WHITE
	match world.phase:
		World.P.PREP:
			top.text = "FLOOR %d  -  BARRICADE  %d" % [world.level, ceili(maxf(0.0, Balance.BARRICADE - t))]
			sub.text = "Find ammo and traps, block doors and gaps: they come in through the red entrances\n" + _ready_text(m)
		World.P.SIEGE:
			_siege(t)
		World.P.CLEAR:
			top.text = "FLOOR %d CLEARED" % world.level
			sub.text = _payslip()
			note.text = _chief().strip_edges()
			if m.offer.is_empty() and m.revealed < 0 and not m.swap:
				big.text = "Waiting for your colleagues..." if world.players.size() > 1 else ""
			elif not m.offer.is_empty():
				sub.text += "\nA promotion from the parent company: choose one"
			elif m.swap:
				sub.text += "\nYou can carry only one ability"
		World.P.WIN:
			top.text = "FLOOR %d CLEARED" % world.level
			big.text = "ROOF REACHED"
			sub.text = _payslip()
			note.text = "The helicopter takes you away. The next evening there is another branch to clean up: the coffee was shipped to all of them." + _chief()
		World.P.OVER:
			big.text = "TERMINATED"
			top.text = "FLOOR %d  -  %d:%02d of siege  -  %d killed" % [world.level, int(t) / 60, int(t) % 60, world.kills]
			sub.text = "%s points of this floor are lost, the ones from cleared floors are safe" % Balance.num(world.points)
			note.text = "Head office states that it has never heard of you. The next night, it sends you back in."
	_task(dt)
	var s := ""
	for p: Player in world.players.values():
		var c := "ff5544" if p.hp < 35 else "aaffaa"
		var n := clampi(ceili(20.0 * p.hp / (100.0 + p.stat("hp"))), 0, 20)
		s += "[color=#%s]%s%s[/color] [color=#%s]%s[/color][color=#444444]%s[/color] %s\n" % [Player.RINGS[p.slot].to_html(false), DB.HEROES[p.hero].name, " (you)" if p.local else "", c, "|".repeat(n), "|".repeat(20 - n),
			("DOWN %d%%" % int(p.revive * 100)) if p.down else str(int(p.hp)) + ("  [color=#ff5544]GRABBED[/color]" if p.held != 0 else "") + ("  [color=#ff5544]FIRED %d s[/color]" % ceili(p.sacked) if p.sacked > 0.0 else "")]
	left.text = s
	var w: Dictionary = DB.WEAPONS[m.weapon]
	var a: Array = m.ammo[m.weapon]
	_show_cards(m)
	boss.visible = world.boss > 0.0 and world.phase == World.P.SIEGE
	boss.value = world.boss * 100.0
	var count := "%s[/b] / %s" % ["..." if m.reloading > 0.0 else str(a[0]), "inf" if a[1] < 0 else str(a[1])]
	if DB.WEAPONS[m.weapon].has("melee"):
		count = "%d[/b]" % a[0]
	if m.weapon == m.main and Arsenal.low(m.main, m.left_in(m.main)):
		count = "[color=#ff5544]%s[/color]" % count.replace("[/b]", "[/color][/b][color=#ff5544]")
	right.text = _active(m) + _gadgets(m) + "[right][b]%s  %s\n1 %s   2 Revolver\n%s[/right]" % [w.name, count,
		DB.WEAPONS[m.main].name if m.left_in(m.main) > 0 else "[color=#ff5544]%s: no ammo[/color]" % DB.WEAPONS[m.main].name, _bag(m)]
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
	top.text = "%s%s   %s points" % [g.name, "" if left_s == INF else "  %d:%02d" % [ceili(left_s) / 60, ceili(left_s) % 60], Balance.num(world.points)]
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


## The last promotion of all.
func _chief() -> String:
	return "\n\nYou are now Chief Dead Officer. Nobody has ever met the previous one. On the desk there is a cup of coffee, still warm." if world.promoted == Balance.RANKS.size() - 1 else ""


func _payslip() -> String:
	var goal_part := " +20%" if world.goal_done() else ""
	var s := "%d killed  -  best streak %d  -  %s points%s" % [world.kills, world.combo_best, Balance.num(world.points), goal_part]
	var n := world.players.size()
	s += "\nYour share: %s points" % Balance.num(world.share) + (" (split between %d)" % n if n > 1 else "")
	if world.promoted > 0:
		s += "\nPROMOTED: %s. Choose a benefit from your profile in the main menu" % Balance.RANKS[world.promoted][1]
		var fresh := Arsenal.mains().filter(func(i: int) -> bool: return DB.WEAPONS[i].rank == world.promoted).map(func(i: int) -> String: return DB.WEAPONS[i].name)
		s += "\nNew weapons from the next run: " + ", ".join(fresh)
	return s


func _ready_text(m: Player) -> String:
	var n := world.ready_set.size()
	if world.players.size() == 1:
		return "ENTER when you are ready"
	return ("READY, waiting for the others  %d/%d" if world.ready_set.has(m.peer) else "ENTER when you are ready  %d/%d") % [n, world.players.size()]


## Memo and objective at the top left; the streak at the right, pulsing with every kill and fading when it is about to end.
func _task(dt: float) -> void:
	task.visible = world.phase <= World.P.CLEAR
	var g := world.goal
	var n := world.goal_n
	var memo := "" if world.memo.id == "" else "MEMO: %s\n%s\n\n" % [world.memo.name.to_upper(), world.memo.desc]
	if world.phase == World.P.PREP:
		memo += _staff()
	task.text = "%sOBJECTIVE (+20%% points)\n%s%s" % [memo, Shift.goal_text(g), "   DONE" if world.goal_done() else ("   failed" if n < 0 else ("" if g.n == 1 else "   %d/%d" % [n, g.n]))]
	task.modulate = Color(0.6, 1.0, 0.65) if world.goal_done() else (Color(0.6, 0.6, 0.6) if n < 0 else Color(1.0, 0.92, 0.7))
	if world.phase == World.P.PREP and world.memo.id != "" and world.phase_t < 7.0 and world.phase_t > 0.3:
		big.text = "INTERNAL MEMO\n%s" % world.memo.name.to_upper()
		note.text = "\n\u201c%s\u201d" % world.memo.text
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


## Who is on duty tonight. Newcomers are introduced with their line and, if there is one, a practical tip.
func _staff() -> String:
	var known: Array[String] = []
	var fresh := ""
	for i in world.roster:
		var z: Dictionary = DB.ZOMBIES[i]
		if z.id == "crawler":
			continue
		if z.lvl == world.level:
			fresh += _intro(z)
		else:
			known.append(z.name)
	if world.level == DB.LAST_FLOOR:
		fresh += "THE CEO\n\u201cHe fell on floor 5. He's back: he'd had a double dose of coffee.\u201d\n%s\n\n" % DB.ZOMBIES[DB.BOSS].tip
	elif world.level % DB.BOSS_EVERY == 0:
		fresh += _intro(DB.ZOMBIES[DB.BOSS])
	return fresh + ("ALSO ON DUTY: %s\n\n" % ", ".join(known) if not known.is_empty() else "")


func _intro(z: Dictionary) -> String:
	return "NEW COLLEAGUE: %s\n\u201c%s\u201d\n%s\n" % [z.name.to_upper(), z.line, z.tip + "\n" if z.tip != "" else ""]


## Controls panel, opens and closes with H.
func _help() -> void:
	var t := RichTextLabel.new()
	t.bbcode_enabled = true
	t.fit_content = true
	t.custom_minimum_size = Vector2(1060, 0)
	t.add_theme_font_size_override("normal_font_size", 19)
	t.add_theme_font_size_override("bold_font_size", 19)
	var rows := [["Move  /  run", "WASD  /  Shift", "left stick / press it"], ["Aim  /  shoot", "mouse  /  left button", "right stick / RT"],
		["Grab furniture, revive, swap item", "E", "A"], ["Reload (or rotate the furniture you hold)", "R", "X"], ["Topple cabinets and bookshelves", "F", "Y"],
		["Backpack item: hold, release to use it  /  change item", "G or right button  /  T", "LT / D-pad down"], ["Main weapon  /  revolver", "1  /  2  (Tab swaps)", "B"],
		["Active ability (from reward cards)", "Space", "D-pad up"], ["Done barricading", "Enter", "D-pad left"], ["Turn the view  /  zoom", "Q and C  /  wheel", "LB and RB"], ["This help  /  menu", "H  /  Esc", "Back / Start"]]
	var s := "[center][font_size=30]CONTROLS[/font_size][/center]\n\n[table=3]"
	for r in rows:
		s += "[cell]%s     [/cell][cell][b][color=#ffcc55]%s[/color][/b]     [/cell][cell][color=#99aabb]%s[/color][/cell]" % r
	s += "[/table]\n\nYour main weapon lasts the whole run: out of ammo, you use the revolver until you find a [b]box[/b]. Bats, axes and extinguishers break.\n"
	s += "The backpack has %d places for bombs, traps and melee weapons: walk over them to pick them up. Bombs hurt your team, and you.\n" % Backpack.PLACES
	s += "Leave only while the square in front of the exit is lit: everyone standing in it for 3 seconds.\n"
	s += "Copiers and servers explode when shot; an extinguisher takes one shot, and a pile of them hurts more.\n"
	s += "Zombies walk around furniture, and break through when every way is blocked."
	t.text = s
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.03, 0.04, 0.06, 0.93)
	st.border_color = Color(1, 0.8, 0.35, 0.6)
	st.set_border_width_all(2)
	st.set_content_margin_all(20)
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


## Three cards: click, or 1, 2, 3. Then the one taken is shown; if it is a second ability, 1 swaps and 2 keeps.
func _show_cards(m: Player) -> void:
	var now: Array = []
	if world.phase == World.P.CLEAR and not world.gadgets.shown:
		now = [m.offer, m.revealed, m.swap, m.active] if m.revealed < 0 or m.swap else [m.offer, m.revealed, m.swap]
	if now == _shown:
		return
	_shown = now.duplicate(true)
	for c in cards.get_children():
		cards.remove_child(c)
		c.queue_free()
	if now.is_empty():
		return
	if not m.offer.is_empty():
		Sfx.ui("card")
		for i in m.offer.size():
			_card(m.offer[i], str(i + 1), _pick.bind(i))
	elif m.swap:
		_card(m.revealed, "1  SWAP: take the new one", _pick.bind(0))
		_card(m.active, "2  KEEP the one you have", _pick.bind(1))
	elif m.revealed >= 0:
		_card(m.revealed, "YOUR PROMOTION", func() -> void: pass)


func _card(id: int, top_line: String, f: Callable) -> void:
	var down := id < 0
	var d: Dictionary = {} if down else Perks.LIST[id]
	var cat: Dictionary = Perks.CATS[-1 - id if down else d.cat]
	var col: Color = cat.color if down else Perks.RARITY[d.rar]
	var b := Button.new()
	b.custom_minimum_size = Vector2(310, 330)
	b.focus_mode = Control.FOCUS_NONE
	for st in ["normal", "hover", "pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.05, 0.06, 0.09, 0.95) if st == "normal" else Color(0.12, 0.14, 0.2, 0.97)
		sb.border_color = col
		sb.set_border_width_all(3)
		sb.set_corner_radius_all(10)
		b.add_theme_stylebox_override(st, sb)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 10)
	b.add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 18)
	var line := func(t: String, size: int, c: Color, stretch := false) -> void:
		var l := Label.new()
		l.text = t
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", size)
		l.add_theme_color_override("font_color", c)
		if stretch:
			l.size_flags_vertical = Control.SIZE_EXPAND_FILL
		v.add_child(l)
	line.call(top_line, 17, Color(1, 1, 1, 0.65))
	if down:
		line.call("?", 90, col, true)
		line.call(cat.name.to_upper(), 26, col)
		line.call(cat.desc, 18, Color(1, 1, 1, 0.8))
	else:
		line.call(d.name.to_upper(), 23, col.lerp(Color.WHITE, 0.35))
		line.call("%s  -  %s" % [cat.name, Perks.RARITY_NAME[d.rar]], 15, Color(cat.color, 0.9))
		line.call(("SPACE: " if d.get("active", false) else "") + d.desc, 19, Color.WHITE, true)
		line.call("\u201c%s\u201d" % d.note, 15, Color(1.0, 0.92, 0.7, 0.8))
	b.pressed.connect(f)
	cards.add_child(b)


func _pick(i: int) -> void:
	var m := world.me()
	if world.phase != World.P.CLEAR or m == null:
		return
	if m.swap and i < 2:
		world.rpc_id(1, "sv_swap", i == 0)
	elif not m.swap and i < m.offer.size():
		world.rpc_id(1, "sv_pick", i)
	else:
		return
	Sfx.ui("click")


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and not _shown.is_empty():
		var k: int = e.physical_keycode - KEY_1
		if k >= 0 and k < 3:
			_pick(k)
	if e.is_action_pressed("help"):
		help.visible = not help.visible


## The three places of the backpack; the selected one is in colour.
func _bag(m: Player) -> String:
	var s := PackedStringArray()
	for i in Backpack.PLACES:
		if i >= m.bag.size():
			s.append("[color=#777777]- empty -[/color]")
			continue
		var e: Array = m.bag[i]
		var t: String = Backpack.data(e).name + (" (%d)" % e[2] if e[0] == "weapon" else "")
		s.append("[color=#66ddff]> G  %s[/color]" % t if i == m.sel else t)
	return "\n".join(s)


## Gadgets mounted, with their level, and vouchers put aside.
func _gadgets(m: Player) -> String:
	var g := world.gadgets
	var s := ""
	for i in Gadgets.of(m.main).size():
		var l := g.level(m.peer, Gadgets.of(m.main)[i].id)
		if l == 0:
			continue
		var r := Gadgets.icon(m.main, i)
		s += "[img width=34 height=34 region=%d,%d,96,96 color=%s]res://assets/gadgets.png[/img][color=#aabbcc]%s[/color]  " % [r.position.x, r.position.y, "#ffcc4c" if i == 3 else "#66ccff", "" if i == 3 else "I".repeat(l)]
	var n: int = g.vouchers.get(m.peer, 0)
	if n > 0:
		s += "[color=#ffdd77]%d %s[/color]" % [n, "voucher" if n == 1 else "vouchers"]
	return "" if s == "" else "[right]%s[/right]\n" % s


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
		if it.kind == "ammo" and m.left_in(m.main) >= Arsenal.most(m.main):
			return "You cannot carry more ammo"
		if it.kind == "weapon" and Arsenal.is_main(it.type):
			return "E take %s" % DB.WEAPONS[it.type].name if it.type != m.main else ""
		if it.kind != "ammo" and m.bag.size() >= Backpack.PLACES:
			return "E take %s (leave %s)" % [Backpack.data([it.kind, it.type]).name, Backpack.data(m.held_item()).name]
	if m.hover >= 0 and world.room.furn.has(m.hover):
		return "E grab" + ("    F topple" if DB.FURN[world.room.furn[m.hover].type].topple and not world.room.furn[m.hover].toppled else "")
	return "H controls"
