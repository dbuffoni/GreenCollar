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
	fps.text = "%d fps  %d zombie  sim %.1f ms" % [Engine.get_frames_per_second(), world.alive_z, world.sim_ms]
	big.text = ""
	match world.phase:
		World.P.PREP:
			top.text = "PIANO %d  -  PREPARATI  %d" % [world.level, ceili(maxf(0.0, DB.PREP_TIME - t))]
			sub.text = "Cerca armi, barrica porte e varchi: entreranno dagli ingressi rossi"
		World.P.SIEGE:
			var k := DB.tier_for(t)
			top.text = "ASSEDIO  %d:%02d   uccisi %d" % [int(t) / 60, int(t) % 60, world.kills]
			var nxt := "" if k + 1 >= DB.TIERS.size() else "%s tra %d s" % [DB.TIERS[k + 1].name, ceili(DB.TIERS[k + 1].time - t)]
			sub.text = "Prova impatti: E per cambiare arma, Esc per uscire" if world.trial != "" else ("L'uscita si apre tra %d s" % ceili(DB.TIERS[0].time - t)) if k < 0 else ("Elimina l'AMMINISTRATORE per aprire l'uscita" if not world.exit_open else "USCITA APERTA (luce verde)   bottino: %s   %s" % [DB.TIERS[k].name, nxt])
			sub.modulate = Color.WHITE if k < 0 else DB.TIERS[k].color
		World.P.CLEAR:
			top.text = "PIANO %d SUPERATO" % world.level
			sub.text = "Bottino %s  -  %d uccisi  -  serie migliore %d%s" % [DB.TIERS[maxi(0, DB.tier_for(t))].name, world.kills, world.combo_best, "  -  obiettivo raggiunto: +1 carta" if world.goal_done() else ""]
			if m.offer.is_empty():
				big.text = "In attesa dei colleghi..." if world.players.size() > 1 else ""
		World.P.WIN:
			big.text = "TETTO RAGGIUNTO\nL'elicottero vi porta via. Per stanotte basta straordinari."
		World.P.OVER:
			big.text = "LICENZIATI\nPiano %d  -  %d:%02d  -  %d uccisi\n%s" % [world.level, int(t) / 60, int(t) % 60, world.kills, Save.rank()]
	_task(dt)
	var s := ""
	for p: Player in world.players.values():
		var c := "ff5544" if p.hp < 35 else "aaffaa"
		var n := clampi(int(p.hp / 5.0), 0, 20)
		s += "[color=#%s]%s%s[/color] [color=#%s]%s[/color][color=#444444]%s[/color] %s\n" % [Player.RINGS[p.slot].to_html(false), DB.HEROES[p.hero].name, " (tu)" if p.local else "", c, "|".repeat(n), "|".repeat(20 - n),
			("A TERRA %d%%" % int(p.revive * 100)) if p.down else str(int(p.hp)) + ("  [color=#ff5544]AFFERRATO[/color]" if p.held != 0 else "") + ("  [color=#ff5544]LICENZIATO %d s[/color]" % ceili(p.sacked) if p.sacked > 0.0 else "")]
	left.text = s
	var w: Dictionary = DB.WEAPONS[m.weapon]
	var a: Array = m.ammo[m.weapon]
	_show_cards(m)
	boss.visible = world.boss > 0.0 and world.phase == World.P.SIEGE
	boss.value = world.boss * 100.0
	right.text = _active(m) + "[right][b]%s  %s[/b] / %s\n%s\n%s[/right]" % [w.name, "..." if m.reloading > 0.0 else str(a[0]), "inf" if a[1] < 0 else str(a[1]),
		"1 Revolver   2 " + (DB.WEAPONS[m.special].name if m.special > 0 else "[color=#888888]vuoto[/color]"), _traps(m)]
	toast.text = m.msg if m.msg_t > 0.0 else ""
	toast.modulate.a = clampf(m.msg_t, 0.0, 1.0)
	hint.text = _hint(m)
	if m.hp < _hp:
		hurt.color.a = 0.35
	_hp = m.hp
	hurt.color.a = move_toward(hurt.color.a, 0.18 if m.down else 0.0, dt * 0.8)


## In alto a sinistra circolare e obiettivo; a destra la serie, che pulsa a ogni uccisione e sbiadisce quando sta per finire.
func _task(dt: float) -> void:
	task.visible = world.phase <= World.P.CLEAR
	var g := world.goal
	var n := world.goal_n
	var memo := "" if world.memo.id == "" else "CIRCOLARE: %s\n%s\n\n" % [world.memo.name.to_upper(), world.memo.desc]
	if world.phase == World.P.PREP:
		memo += _staff()
	task.text = "%sOBIETTIVO (+1 carta)\n%s%s" % [memo, g.desc % g.n, "   FATTO" if world.goal_done() else ("   fallito" if n < 0 else "   %d/%d" % [n, g.n])]
	task.modulate = Color(0.6, 1.0, 0.65) if world.goal_done() else (Color(0.6, 0.6, 0.6) if n < 0 else Color(1.0, 0.92, 0.7))
	if world.phase == World.P.PREP and world.memo.id != "" and world.phase_t < 4.5 and world.phase_t > 0.3:
		big.text = "CIRCOLARE INTERNA\n%s" % world.memo.name.to_upper()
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
			fresh = "NUOVO: %s, %s\n" % [z.name, z.tip]
		else:
			known.append(z.name)
	if world.level % DB.BOSS_EVERY == 0:
		fresh += "Stanotte passa l'%s\n" % DB.ZOMBIES[DB.BOSS].name
	return "IN SERVIZIO: %s\n%s\n" % [", ".join(known), fresh]


## Riquadro dei comandi, si apre e chiude con H.
func _help() -> void:
	var t := RichTextLabel.new()
	t.bbcode_enabled = true
	t.fit_content = true
	t.custom_minimum_size = Vector2(760, 0)
	t.add_theme_font_size_override("normal_font_size", 21)
	t.add_theme_font_size_override("bold_font_size", 21)
	var rows := [["Muovi  /  corri", "WASD  /  Shift", "levetta sin. / premila"], ["Mira  /  spara", "mouse  /  tasto sin.", "levetta des. / RT"],
		["Afferra un mobile, rianima, scambia arma", "E", "A"], ["Ricarica (o ruota il mobile afferrato)", "R", "X"], ["Ribalta schedari e librerie", "F", "Y"],
		["Trappola: tieni premuto, rilascia per piazzarla  /  cambia tipo", "G o tasto des.  /  T", "LT / croce giù"], ["Revolver  /  arma raccolta", "1  /  2  (Tab alterna)", "B"],
		["Abilità attiva (dalle carte premio)", "Spazio", "croce su"], ["Ruota la vista  /  zoom", "Q e C  /  rotella", "LB e RB"], ["Questo aiuto  /  menu", "H  /  Esc", "Back"]]
	var s := "[center][font_size=30]COMANDI[/font_size][/center]\n\n[table=3]"
	for r in rows:
		s += "[cell]%s     [/cell][cell][b][color=#ffcc55]%s[/color][/b]     [/cell][cell][color=#99aabb]%s[/color][/cell]" % r
	s += "[/table]\n\nIl revolver ha munizioni infinite. Porti [b]una sola[/b] arma raccolta: quando è scarica la butti.\n"
	s += "Trappole: massimo %d in tutto. Armi e trappole si raccolgono passandoci sopra.\n" % DB.MAX_TRAPS
	s += "Fotocopiatrici e server esplodono sotto i colpi; un estintore con un colpo solo, e ammucchiati fanno più danno.\n"
	s += "Gli zombie aggirano gli ostacoli, scavalcano i mobili bassi e sfondano se è tutto chiuso."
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
	return "[right][color=#ffcc55]SPAZIO %s %s[/color][/right]\n" % [Perks.LIST[m.active].name, "pronta" if m.active_cd <= 0.0 else "%d s" % ceili(m.active_cd)]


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
	var s := "Trappole %d/%d" % [m.trap_count(), DB.MAX_TRAPS]
	for i in DB.TRAPS.size():
		if m.stock[i] <= 0:
			continue
		s += "\n" + ("[color=#66ddff]> %s x%d[/color]" if i == m.trap_sel else "%s x%d") % [DB.TRAPS[i].name, m.stock[i]]
	return s


func _hint(m: Player) -> String:
	if m.down:
		return "Sei a terra: un collega può rianimarti" if world.players.size() > 1 else "A terra..."
	if world.downed_near(m):
		return "Tieni premuto E per rianimare"
	if m.grab >= 0:
		var g: Dictionary = world.room.furn.get(m.grab, {})
		return "WASD spingi / tira    R ruota    %sE lascia" % ("F ribalta    " if not g.is_empty() and DB.FURN[g.type].topple and not g.toppled else "")
	var i := world.item_near(m.pos)
	if i >= 0:
		var it: Dictionary = world.items[i]
		if it.kind == "trap" and m.trap_count() >= DB.MAX_TRAPS:
			return "Hai già %d trappole" % DB.MAX_TRAPS
		if it.kind == "weapon" and m.special > 0 and it.type != m.special:
			return "E prendi %s (lasci %s)" % [DB.WEAPONS[it.type].name, DB.WEAPONS[m.special].name]
	if m.hover >= 0 and world.room.furn.has(m.hover):
		return "E afferra" + ("    F ribalta" if DB.FURN[world.room.furn[m.hover].type].topple and not world.room.furn[m.hover].toppled else "")
	return "H comandi"
