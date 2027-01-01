class_name Profile
extends Control
## Personnel file: name, points, rank, record of service and permanent benefits. Opens from the main menu only, so nothing changes during a run.
signal closed
signal register(rename: bool)      # to the staff register: another name, or another person

var levels: Array = []         # one array of three buttons for each branch
var back: Button
var reset: Button
var tongues: Dictionary = {}   # locale -> button
var _spare: Label


func _ready() -> void:
	_write()
	back.grab_focus()


## Everything again in another language, saved at once.
func _speak(locale: String) -> void:
	Save.set_language(locale)
	L10n.apply(locale)
	levels = []
	Ui.empty(self)
	_write()
	tongues[locale].grab_focus()


func _write() -> void:
	var body := Ui.page(self, L10n.text("office.file"), Save.name_of() if Save.name_of() != "" else L10n.text("common.no_name"), L10n.text("profile.sub"))
	var h := Ui.row(body, 20)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_badge(h)
	var v := Ui.col(h, 14)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_service(Ui.panel(v, L10n.text("profile.service")))
	var p := Ui.panel(v)
	(p.get_parent() as Control).size_flags_vertical = Control.SIZE_EXPAND_FILL
	var top := Ui.row(p)
	Ui.label(top, L10n.text("profile.benefits"), 26, Ui.PAPER, true).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_spare = Ui.label(top, "", 20, Ui.AMBER, true)
	var row := Ui.row(p, 14)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for i in Balance.BENEFITS.size():
		var c := Ui.col(row, 8)
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		Ui.label(c, L10n.of("cat", str(i)), 20, Perks.CATS[i].color, true)
		var line := []
		for l in 3:
			var o := Ui.button(c, "", _take.bind(i, l), "", 64)
			o.size_flags_vertical = Control.SIZE_EXPAND_FILL
			o.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			o.add_theme_font_size_override("font_size", 18)
			line.append(o)
		levels.append(line)
	var foot := Ui.row(v, 12)
	back = Ui.button(foot, L10n.text("common.back"), closed.emit)
	Ui.button(foot, L10n.text("profile.rename"), register.emit.bind(true))
	Ui.button(foot, L10n.text("profile.person"), register.emit.bind(false))
	reset = Ui.button(foot, L10n.text("profile.reset"), func() -> void:
		Save.set_benefits([0, 0, 0, 0])
		_show())
	for o: Button in foot.get_children():
		o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_show()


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
	Ui.words(v, Balance.title(r), 30, Ui.INK, true)
	Ui.words(v, ". ".join(["name", "desc", "perk"].map(func(k: String) -> String: return L10n.of("hero", DB.HEROES[i].code, k))), 18, soft)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size.y = 12
	bar.add_theme_stylebox_override("background", Ui.box(Color("c9c3aa"), Color.TRANSPARENT, 0, 0))
	bar.add_theme_stylebox_override("fill", Ui.box(Color("2f8a5b"), Color.TRANSPARENT, 0, 0))
	v.add_child(bar)
	Ui.label(v, L10n.plural("unit.points", total), 22, Ui.INK, true)
	if r + 1 < Balance.RANKS.size():
		var from: int = Balance.RANKS[r]
		var to_next: int = Balance.RANKS[r + 1]
		bar.value = 100.0 * (total - from) / (to_next - from)
		Ui.words(v, L10n.text("profile.next", {"points": L10n.plural("unit.points", to_next - total), "rank": Balance.title(r + 1)}), 18, soft)
	else:
		bar.value = 100.0
		Ui.words(v, L10n.text("profile.top"), 18, soft)
	Ui.label(v, L10n.text("register.language"), 17, soft, true)
	tongues = Ui.tongues(v, L10n.current(), _speak, 40)
	for b: Button in tongues.values():
		b.add_theme_font_size_override("font_size", 17)
		for st: String in ["normal", "hover", "pressed"]:                # narrow: three in a badge
			var sb: StyleBox = b.get_theme_stylebox(st, b.theme_type_variation if b.theme_type_variation != "" else &"Button").duplicate()
			sb.content_margin_left = 6
			sb.content_margin_right = 6
			b.add_theme_stylebox_override(st, sb)


## What they have done so far, in two rows of figures.
func _service(v: Control) -> void:
	var since := Save._int(Save.read("who", "since", 0))
	var hero := Save.favourite(DB.HEROES.map(func(h: Dictionary) -> String: return h.id))
	var arm := Save.favourite(DB.WEAPONS.map(func(w: Dictionary) -> String: return w.id))
	var facts := [[L10n.text("profile.since"), L10n.date(since) if since > 0 else L10n.text("profile.nobody_knows")], [L10n.text("profile.time"), L10n.hours(Save.num("seconds"))],
		[L10n.text("profile.runs"), L10n.num(Save.num("runs"))], [L10n.text("profile.floors"), L10n.num(Save.num("floors"))], [L10n.text("profile.best_floor"), str(Save.num("best_floor"))],
		[L10n.text("profile.zombies"), L10n.num(Save.num("zombies"))], [L10n.text("profile.streak"), L10n.num(Save.num("best_streak"))], [L10n.text("profile.roof"), L10n.num(Save.num("escapes"))],
		[L10n.text("profile.hero"), L10n.of("hero", DB.HEROES[DB.hero_of(hero)].code) if hero != "" else L10n.text("common.none_yet")], [L10n.text("profile.arm"), DB.called(DB.weapon(arm)) if arm != "" else L10n.text("common.none_yet")]]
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
	_spare.text = L10n.text("profile.to_choose", {"n": left}) if left > 0 else L10n.text("profile.each" if Balance.rank(Save.points()) == 0 else "profile.all")
	for i in levels.size():
		for l in 3:
			var o: Button = levels[i][l]
			var owned: bool = l < b[i]
			var next: bool = l == b[i] and left > 0
			o.text = L10n.text("benefit.%s.%d" % [Balance.BENEFITS[i].id, l + 1])
			var col: Color = Perks.CATS[i].color
			var sb := Ui.box(col if owned else Ui.RAISED if next else Ui.BG, col if owned or next else Ui.LINE, 2 if next else 1, 10)
			for st: String in ["normal", "disabled", "pressed", "hover"]:
				o.add_theme_stylebox_override(st, sb)
			for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
				o.add_theme_color_override(c, Ui.INK if owned else Ui.PAPER if next else Color(Ui.MUTED, 0.6))
	reset.disabled = b.all(func(x: int) -> bool: return x == 0)
