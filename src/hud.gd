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
	_help()
	_rich(left, Control.PRESET_BOTTOM_LEFT)
	_rich(right, Control.PRESET_BOTTOM_RIGHT)
	right.autowrap_mode = TextServer.AUTOWRAP_OFF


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
			sub.text = ("L'uscita si apre tra %d s" % ceili(DB.TIERS[0].time - t)) if k < 0 else "USCITA APERTA (luce verde)   bottino: %s   %s" % [DB.TIERS[k].name, nxt]
			sub.modulate = Color.WHITE if k < 0 else DB.TIERS[k].color
		World.P.CLEAR:
			big.text = "PIANO %d SUPERATO\nBottino %s  -  %d uccisi" % [world.level, DB.TIERS[maxi(0, DB.tier_for(t))].name, world.kills]
		World.P.OVER:
			big.text = "LICENZIATI\nPiano %d  -  %d:%02d" % [world.level, int(t) / 60, int(t) % 60]
	var s := ""
	for p: Player in world.players.values():
		var c := "ff5544" if p.hp < 35 else "aaffaa"
		var n := int(p.hp / 5.0)
		s += "%s [color=#%s]%s[/color][color=#444444]%s[/color] %s\n" % ["TU" if p.local else "Collega", c, "|".repeat(n), "|".repeat(20 - n),
			("A TERRA %d%%" % int(p.revive * 100)) if p.down else str(int(p.hp))]
	left.text = s
	var w: Dictionary = DB.WEAPONS[m.weapon]
	var a: Array = m.ammo[m.weapon]
	right.text = "[right][b]%s  %s[/b] / %s\n%s\n%s[/right]" % [w.name, "..." if m.reloading > 0.0 else str(a[0]), "inf" if a[1] < 0 else str(a[1]),
		"1 Revolver   2 " + (DB.WEAPONS[m.special].name if m.special > 0 else "[color=#888888]vuoto[/color]"), _traps(m)]
	toast.text = m.msg if m.msg_t > 0.0 else ""
	toast.modulate.a = clampf(m.msg_t, 0.0, 1.0)
	hint.text = _hint(m)
	if m.hp < _hp:
		hurt.color.a = 0.35
	_hp = m.hp
	hurt.color.a = move_toward(hurt.color.a, 0.18 if m.down else 0.0, dt * 0.8)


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
		["Piazza trappola  /  cambia tipo", "G o tasto des.  /  T", "LT / croce giù"], ["Revolver  /  arma raccolta", "1  /  2  (Tab alterna)", "B"],
		["Ruota la vista  /  zoom", "Q e C  /  rotella", "LB e RB"], ["Questo aiuto  /  menu", "H  /  Esc", "Back"]]
	var s := "[center][font_size=30]COMANDI[/font_size][/center]\n\n[table=3]"
	for r in rows:
		s += "[cell]%s     [/cell][cell][b][color=#ffcc55]%s[/color][/b]     [/cell][cell][color=#99aabb]%s[/color][/cell]" % r
	s += "[/table]\n\nIl revolver ha munizioni infinite. Porti [b]una sola[/b] arma raccolta: quando è scarica la butti.\n"
	s += "Trappole: massimo %d in tutto. Armi e trappole si raccolgono passandoci sopra.\n" % DB.MAX_TRAPS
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


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("help"):
		help.visible = not help.visible


func _traps(m: Player) -> String:
	var s := "%d/%d  " % [m.trap_count(), DB.MAX_TRAPS]
	for i in DB.TRAPS.size():
		s += ("[color=#66ddff]> %s x%d[/color]  " if i == m.trap_sel else "%s x%d  ") % [DB.TRAPS[i].name, m.stock[i]]
	return s


func _hint(m: Player) -> String:
	if m.down:
		return "Sei a terra: un collega può rianimarti"
	if world.downed_near(m):
		return "Tieni premuto E per rianimare"
	if m.grab >= 0:
		return "WASD spingi / tira    R ruota    F ribalta    E lascia"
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
