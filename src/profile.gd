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
	var body := Ui.page(self, "Personnel file", Save.name_of() if Save.name_of() != "" else "No name", "Everything head office knows about you. It is more than you told them.")
	var h := Ui.row(body, 20)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_badge(h)
	var v := Ui.col(h, 14)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_service(Ui.panel(v, "Record of service"))
	var p := Ui.panel(v)
	(p.get_parent() as Control).size_flags_vertical = Control.SIZE_EXPAND_FILL
	var top := Ui.row(p)
	Ui.label(top, "Permanent benefits", 26, Ui.PAPER, true).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_spare = Ui.label(top, "", 20, Ui.AMBER, true)
	var row := Ui.row(p, 14)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for i in Balance.BENEFITS.size():
		var c := Ui.col(row, 8)
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		Ui.label(c, Balance.BENEFITS[i].name, 20, Perks.CATS[i].color, true)
		var line := []
		for l in 3:
			var o := Ui.button(c, "", _take.bind(i, l), "", 64)
			o.size_flags_vertical = Control.SIZE_EXPAND_FILL
			o.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			o.add_theme_font_size_override("font_size", 18)
			line.append(o)
		levels.append(line)
	var foot := Ui.row(v, 12)
	back = Ui.button(foot, "Back", closed.emit)
	Ui.button(foot, "Change name", register.emit.bind(true))
	Ui.button(foot, "Change person", register.emit.bind(false))
	reset = Ui.button(foot, "Redistribute benefits", func() -> void:
		Save.set_benefits([0, 0, 0, 0])
		_show())
	for o: Button in foot.get_children():
		o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_show()
	back.grab_focus()


## The company badge: a photo, the rank and how far the next one is.
func _badge(to: Control) -> void:
	var v := Ui.panel(to, "", true)
	var p: Control = v.get_parent()
	p.custom_minimum_size.x = 370
	p.size_flags_horizontal = Control.SIZE_FILL
	var i := DB.hero_of(str(Save.option("character", "")))
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", Ui.box(Ui.PANEL, Color.TRANSPARENT, 0, 0))
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(frame)
	var photo := Showcase.new()
	photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(photo)
	photo.hero(i)
	var total := Save.points()
	var r := Balance.rank(total)
	var soft := Color("4b6472")
	Ui.words(v, Balance.RANKS[r][1], 30, Ui.INK).add_theme_font_override("font", Ui.bold())
	Ui.words(v, "%s, %s. %s" % [DB.HEROES[i].name, DB.HEROES[i].desc.left(1).to_lower() + DB.HEROES[i].desc.substr(1), DB.HEROES[i].perk], 18, soft)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size.y = 12
	bar.add_theme_stylebox_override("background", Ui.box(Color("c9c3aa"), Color.TRANSPARENT, 0, 0))
	bar.add_theme_stylebox_override("fill", Ui.box(Color("2f8a5b"), Color.TRANSPARENT, 0, 0))
	v.add_child(bar)
	Ui.label(v, "%s points" % Balance.num(total), 22, Ui.INK, true)
	if r + 1 < Balance.RANKS.size():
		var from: int = Balance.RANKS[r][0]
		var to_next: int = Balance.RANKS[r + 1][0]
		bar.value = 100.0 * (total - from) / (to_next - from)
		Ui.words(v, "%s more to become %s" % [Balance.num(to_next - total), Balance.RANKS[r + 1][1]], 18, soft)
	else:
		bar.value = 100.0
		Ui.words(v, "There is nobody above you", 18, soft)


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
	g.add_theme_constant_override("v_separation", 10)
	v.add_child(g)
	for f: Array in facts:
		var c := Ui.col(g, 0)
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		Ui.label(c, f[1], 21, Ui.PAPER, true)
		Ui.label(c, f[0], 16, Ui.MUTED)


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
	_spare.text = "%d to choose" % left if left > 0 else ("Every promotion gives one" if Balance.rank(Save.points()) == 0 else "All chosen")
	for i in levels.size():
		for l in 3:
			var o: Button = levels[i][l]
			var owned: bool = l < b[i]
			var next: bool = l == b[i] and left > 0
			o.text = Balance.BENEFITS[i].levels[l][0]
			var col: Color = Perks.CATS[i].color
			var sb := Ui.box(col if owned else Ui.RAISED if next else Ui.BG, col if owned or next else Ui.LINE, 2 if next else 1, 10)
			for st: String in ["normal", "disabled", "pressed", "hover"]:
				o.add_theme_stylebox_override(st, sb)
			for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
				o.add_theme_color_override(c, Ui.INK if owned else Ui.PAPER if next else Color(Ui.MUTED, 0.6))
	reset.disabled = b.all(func(x: int) -> bool: return x == 0)
