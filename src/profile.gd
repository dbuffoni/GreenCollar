class_name Profile
extends Control
## Personnel file: name, points, rank, record of service and permanent benefits. Opens from the main menu only, so nothing changes during a run.
signal closed
signal register(rename: bool)      # to the staff register: another name, or another person

var levels: Array = []         # one array of three buttons for each branch
var back: Button
var reset: Button
var _spare: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.025, 0.03, 0.045)
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var c := CenterContainer.new()
	add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 1240
	v.add_theme_constant_override("separation", 12)
	c.add_child(v)
	label(v, "PERSONNEL FILE", 26, Color(1.0, 0.36, 0.28))
	label(v, Save.name_of() if Save.name_of() != "" else "No name", 44, Color.WHITE)
	var hero: Dictionary = DB.HEROES[DB.hero_of(str(Save.option("character", "")))]
	label(v, "On duty as %s, %s  -  Advantage: %s" % [hero.name, hero.desc.to_lower(), hero.perk.to_lower()], 17, Color(0.6, 0.66, 0.75))
	var total := Save.points()
	var r := Balance.rank(total)
	label(v, Balance.RANKS[r][1].to_upper(), 34, Color(1.0, 0.92, 0.7))
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size.y = 14
	bar.modulate = Color(0.5, 1.0, 0.65)
	v.add_child(bar)
	if r + 1 < Balance.RANKS.size():
		var from: int = Balance.RANKS[r][0]
		var to: int = Balance.RANKS[r + 1][0]
		bar.value = 100.0 * (total - from) / (to - from)
		label(v, "%s points   -   %s more to become %s" % [Balance.num(total), Balance.num(to - total), Balance.RANKS[r + 1][1]], 19, Color.WHITE)
	else:
		bar.value = 100.0
		label(v, "%s points   -   There is nobody above you" % Balance.num(total), 19, Color.WHITE)
	_service(v)
	_spare = label(v, "", 20, Color(1.0, 0.8, 0.35))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	v.add_child(row)
	for i in Balance.BENEFITS.size():
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 8)
		row.add_child(col)
		label(col, Balance.BENEFITS[i].name.to_upper(), 22, Perks.CATS[i].color)
		var line := []
		for l in 3:
			line.append(button(col, "", _take.bind(i, l), 74))
		levels.append(line)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 18)
	v.add_child(foot)
	reset = button(foot, "Redistribute benefits", func() -> void:
		Save.set_benefits([0, 0, 0, 0])
		_show(), 50)
	button(foot, "Change name", register.emit.bind(true), 50)
	button(foot, "Change person", register.emit.bind(false), 50)
	back = button(foot, "Back to menu", closed.emit, 50)
	_show()
	back.grab_focus()


## What they have done so far, in two rows of figures.
func _service(v: Control) -> void:
	var since := Save._int(Save.read("who", "since", 0))
	var hero := Save.favourite(DB.HEROES.map(func(h: Dictionary) -> String: return h.id))
	var arm := Save.favourite(DB.WEAPONS.map(func(w: Dictionary) -> String: return w.id))
	var facts := [["Hired on", Time.get_date_string_from_unix_time(since) if since > 0 else "Nobody knows"], ["Time on duty", Save.hours(Save.num("seconds"))],
		["Runs", Balance.num(Save.num("runs"))], ["Floors cleared", Balance.num(Save.num("floors"))], ["Best floor", str(Save.num("best_floor"))],
		["Zombies, with the team", Balance.num(Save.num("zombies"))], ["Best streak", Balance.num(Save.num("best_streak"))], ["Roof reached", Balance.num(Save.num("escapes"))],
		["Usual character", DB.HEROES[DB.hero_of(hero)].name if hero != "" else "None yet"], ["Usual weapon", DB.WEAPONS[DB.weapon(arm)].name if arm != "" else "None yet"]]
	var g := GridContainer.new()
	g.columns = 5
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", 6)
	v.add_child(g)
	for f: Array in facts:
		var c := VBoxContainer.new()
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.add_theme_constant_override("separation", -2)
		g.add_child(c)
		label(c, f[1], 21, Color.WHITE)
		label(c, f[0], 14, Color(0.55, 0.6, 0.7))


static func label(to: Control, text: String, size_px: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", col)
	to.add_child(l)
	return l


static func button(to: Control, text: String, f: Callable, tall: float) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size.y = tall
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_size_override("font_size", 18)
	b.pressed.connect(func() -> void: Sfx.ui("click"))
	b.pressed.connect(f)
	to.add_child(b)
	return b


## A level can be taken if it is the next one of its branch and a promotion is still unspent.
func _take(branch: int, level: int) -> void:
	var b := Save.benefits()
	if level == b[branch] and spare() > 0:
		b[branch] += 1
		Save.set_benefits(b)
		_show()


static func spare() -> int:
	return Balance.rank(Save.points()) - Save.benefits().reduce(func(a: int, x: int) -> int: return a + x, 0)


func _show() -> void:
	var b := Save.benefits()
	var left := spare()
	_spare.text = "Benefits to choose: %d" % left if left > 0 else ("Every promotion gives one benefit" if Balance.rank(Save.points()) == 0 else "No benefits left to choose")
	for i in levels.size():
		for l in 3:
			var o: Button = levels[i][l]
			var owned: bool = l < b[i]
			var next: bool = l == b[i] and left > 0
			o.text = "Level %d\n%s" % [l + 1, Balance.BENEFITS[i].levels[l][0]]
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(Perks.CATS[i].color, 0.38) if owned else Color(0.09, 0.11, 0.15)
			sb.border_color = Perks.CATS[i].color if owned or next else Color(1, 1, 1, 0.1)
			sb.set_border_width_all(2)
			sb.set_corner_radius_all(6)
			var hot: StyleBoxFlat = sb.duplicate()
			hot.border_color = Color.WHITE
			for st: String in ["normal", "disabled", "pressed"]:
				o.add_theme_stylebox_override(st, sb)
			for st: String in ["hover", "focus"]:
				o.add_theme_stylebox_override(st, hot)
			hot.draw_center = false
			o.add_theme_stylebox_override("hover", sb if not next else hot)
			o.modulate.a = 1.0 if owned or next else 0.45
	reset.disabled = b.all(func(x: int) -> bool: return x == 0)
