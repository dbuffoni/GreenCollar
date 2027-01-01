class_name Lobby
extends Control
## The team before and between shifts on a dedicated server: who is there, what they wear, who is ready. The supervisor starts the shift and may let people go.
signal closed

var line: Line
var moving := false                # the page goes because the shift begins
var _cards: HBoxContainer
var _code: Label
var _copy: Button
var _new: Button
var _ready_b: Button
var _start: Button
var _note: Label
var _ready_now := false
var _hero := 0
var _weapon := 1
var _sure := 0                     # who is about to be let go


func _ready() -> void:
	var body := Ui.page(self, L10n.text("office.night"), L10n.text("lobby.title"), L10n.text("lobby.sub"), 0.0, "%s   %s" % [L10n.text("key.esc"), L10n.text("common.leave_team")])
	var h := Ui.row(Ui.panel(body), 16)
	var v := Ui.col(h, 0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Ui.label(v, L10n.text("lobby.invitation"), 17, Ui.BLUE, true)
	_code = Ui.label(v, "", 34, Ui.PAPER, true)
	_copy = Ui.button(h, L10n.text("lobby.copy"), _clip)
	_new = Ui.button(h, L10n.text("lobby.new"), func() -> void: line.say(Wire.ROTATE))
	for b in [_copy, _new]:
		b.custom_minimum_size.x = 190
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_cards = Ui.row(body, 16)
	_cards.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_note = Ui.words(body, "", 22, Ui.AMBER)
	var foot := Ui.row(body)
	Ui.button(foot, L10n.text("common.leave_team"), closed.emit).custom_minimum_size.x = 260
	Ui.gap(foot).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ready_b = Ui.button(foot, "", _flip)
	_start = Ui.button(foot, L10n.text("lobby.start"), func() -> void: line.say(Wire.START), "Primary")
	for b in [_ready_b, _start]:
		b.custom_minimum_size.x = 260
	var mine := line.mate(line.me)
	_hero = int(mine.get("hero", 0))
	_weapon = int(mine.get("weapon", 1))
	line.roster.connect(_show)
	line.seated.connect(_show)
	line.invited.connect(func(_c: String) -> void:
		_note.text = ""
		_show())
	line.notice.connect(func(t: String) -> void: _note.text = t)
	line.lost.connect(func() -> void: _note.text = L10n.text("common.reconnecting"))
	_show()
	_ready_b.grab_focus()


func _clip() -> void:
	DisplayServer.clipboard_set(line.code)
	_note.text = L10n.text("lobby.copied")


func _flip() -> void:
	line.say(Wire.READY, [int(not _ready_now)])


## Something else to wear: the same choices as in the portal, without leaving the lobby.
func _wear(hero: int, arm: int) -> void:
	_hero = posmod(_hero + hero, DB.HEROES.size())
	for i in DB.WEAPONS.size():
		if arm == 0:
			break
		_weapon = posmod(_weapon + arm, DB.WEAPONS.size())
		if Arsenal.allowed(_weapon, Save.points()):
			break
	line.say(Wire.DRESS, [_hero, _weapon, Save.points(), PackedByteArray(Save.benefits())])


func _show() -> void:
	if not is_inside_tree():
		return
	var boss := line.is_boss()
	var mine := line.mate(line.me)
	_ready_now = mine.get("ready", false)
	_code.text = line.code if line.code != "" else "..."
	_new.visible = boss
	if line.state == Line.L.IN and _note.text == L10n.text("common.reconnecting"):
		_note.text = ""
	_ready_b.visible = not boss
	_ready_b.text = L10n.text("lobby.unready" if _ready_now else "common.ready")
	_ready_b.theme_type_variation = "" if _ready_now else "Primary"
	_start.visible = boss
	var all: bool = line.team.seats.all(func(s: Dictionary) -> bool: return s.on and (s.ready or int(s.id) == int(line.team.boss)))
	_start.disabled = not all
	var focus := get_viewport().gui_get_focus_owner()
	var had := str(focus.get_meta("is")) if focus and focus.has_meta("is") else ""
	Ui.empty(_cards)
	for i in int(line.team.most):
		_card(line.team.seats[i] if i < line.team.seats.size() else {})
	var to: Control = _start if boss and not _start.disabled else _ready_b if not boss else _copy
	for b in _cards.find_children("*", "Button", true, false):
		if had != "" and b.get_meta("is", "") == had:
			to = b
	if had != "" or focus == null or not focus.is_visible_in_tree() or (focus is Button and (focus as Button).disabled):
		to.grab_focus()


func _card(s: Dictionary) -> void:
	var v := Ui.panel(_cards)
	var box := v.get_parent() as Control
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.custom_minimum_size.x = 200
	if s.is_empty():
		Ui.gap(v)
		var l := Ui.words(v, L10n.text("lobby.free"), 22, Ui.MUTED)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		Ui.gap(v)
		return
	var id := int(s.id)
	var me := id == line.me
	var hero: Dictionary = DB.HEROES[clampi(int(s.hero), 0, DB.HEROES.size() - 1)]
	var arm: Dictionary = DB.WEAPONS[clampi(int(s.weapon), 0, DB.WEAPONS.size() - 1)]
	Ui.label(v, L10n.text(("lobby.boss_you" if me else "lobby.boss") if id == int(line.team.boss) else "lobby.you" if me else "lobby.colleague"), 17, Ui.BLUE, true)
	var n: String = Save.clean(s.name)
	Ui.label(v, n if n != "" else L10n.text("common.no_name"), 27, Ui.PAPER, true).text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	Ui.label(v, Balance.title(Balance.rank(int(s.points))), 18, Ui.MUTED).text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	Ui.gap(v)
	_choice(v, L10n.of("hero", hero.code), me, "hero", func(d: int) -> void: _wear(d, 0))
	_choice(v, L10n.of("weapon", arm.id), me, "arm", func(d: int) -> void: _wear(0, d))
	Ui.gap(v)
	var fit: bool = s.ready or id == int(line.team.boss)
	Ui.words(v, L10n.text("lobby.away" if not s.on else "lobby.ready" if fit else "lobby.changing"), 21, Ui.AMBER if not s.on else Ui.GREEN if fit else Ui.MUTED)
	if line.is_boss() and not me:
		var b := Ui.button(v, L10n.text("common.sure" if _sure == id else "lobby.kick"), func() -> void:
			if _sure == id:
				_sure = 0
				line.say(Wire.KICK, [id])
			else:
				_sure = id
				_show(), "Danger" if _sure == id else "")
		b.set_meta("is", "out%d" % id)


func _choice(to: Control, text: String, mine: bool, what: String, f: Callable) -> void:
	var h := Ui.row(to, 6)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	var ends := []
	for d in ([-1, 1] if mine else []):
		var b := Ui.button(h, "<" if d < 0 else ">", f.bind(d))
		b.custom_minimum_size.x = 44
		b.set_meta("is", "%s%d" % [what, d])
		ends.append(b)
	var l := Ui.label(h, text, 21, Ui.PAPER)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if mine:
		h.move_child(l, 1)
