class_name Register
extends Control
## The staff register: who is playing on this computer. The first time it asks for a language and a name, then it lets people clock in, sign on and leave.
signal done                       # somebody is on duty
signal hired                      # the same, but they have just signed on

var field: LineEdit               # the name being written
var sign_button: Button
var tongues: Dictionary = {}      # locale -> button, while somebody signs on
var rows: Dictionary = {}         # person -> clock-in button
var fires: Dictionary = {}        # person -> dismiss button
var _box: VBoxContainer
var _sure := 0                    # person about to be dismissed
var _naming := 0                  # person who is getting a name (0: a new one)


func _ready() -> void:
	_box = Ui.col(self)
	if Save.people().is_empty():
		ask()
	elif Save.name_of() == "":
		ask(Save.active())
	else:
		list()


## A clean page, with its title.
func _clear(title: String, sub: String) -> void:
	for n in get_children():
		remove_child(n)
		n.queue_free()
	field = null
	rows = {}
	fires = {}
	tongues = {}
	_box = Ui.col(Ui.page(self, L10n.text("office.hr"), title, sub, 0.48, "" if Save.people().is_empty() or Save.name_of() == "" else "-"), 14)
	_box.custom_minimum_size.x = 900
	_box.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN


## The name: of somebody new, or of who = somebody already in the register.
func ask(who := 0) -> void:
	_clear(L10n.text("register.title" if who == 0 else "register.badge"), L10n.text("register.intro"))
	_naming = who
	var v := Ui.panel(_box, L10n.text("register.contract"), true)
	Ui.words(v, L10n.text("register.terms"), 20, Ui.INK)
	if who == 0 or Save.name_of(who) == "":                # another name does not change the language
		var h := Ui.row(v, 18)
		Ui.label(h, L10n.text("register.language"), 21, Ui.INK, true).size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var all := Ui.col(h, 0)
		all.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tongues = Ui.tongues(all, L10n.current(), _speak)
	field = LineEdit.new()
	field.text = Save.name_of(who) if who > 0 else ""
	field.placeholder_text = L10n.text("register.name")
	field.max_length = Save.LONGEST
	field.custom_minimum_size.y = 60
	field.add_theme_font_size_override("font_size", 28)
	field.text_submitted.connect(func(_t: String) -> void: _sign())
	v.add_child(field)
	sign_button = Ui.button(v, "", _sign, "Primary", 56)
	var show := func(t: String) -> void: sign_button.text = L10n.text("register.sign" if Save.clean(t) != "" else "register.sign_blank")
	field.text_changed.connect(show)
	show.call(field.text)
	if not Save.people().is_empty() and Save.name_of() != "":
		Ui.button(_box, L10n.text("common.back"), _never_mind)
	Ui.words(_box, L10n.text("register.privacy"), 18, Ui.MUTED)
	field.grab_focus()
	field.caret_column = field.text.length()


## The whole contract in another language, at once. Nothing is written until it is signed; what was being typed stays.
func _speak(locale: String) -> void:
	var typed := field.text
	var at := field.caret_column
	L10n.apply(locale)
	ask(_naming)
	field.text = typed
	field.text_changed.emit(typed)
	field.caret_column = at
	tongues[locale].grab_focus()


## No new hire: back to the language of whoever is on duty.
func _never_mind() -> void:
	L10n.apply(Save.language())
	list()


## Whoever leaves it empty (or has no keyboard) gets a number, like everyone else at head office.
func _sign() -> void:
	var t := Save.clean(field.text)
	if t == "":
		t = L10n.text("register.number", {"n": randi_range(100, 999)})
	if _naming > 0:
		Save.rename(t, "" if tongues.is_empty() else L10n.current())
		done.emit()
	elif Save.hire(t, L10n.current()) > 0:
		hired.emit()


func list() -> void:
	_clear(L10n.text("register.clock_in"), L10n.text("register.clock_sub"))
	_sure = 0
	for who in Save.people():
		var h := Ui.row(_box, 12)
		var fresh: bool = Save.points(who) == 0 and Save.num("runs", who) == 0 and Save.num("floors", who) == 0
		var b := Ui.button(h, "", _enter.bind(who), "Primary" if who == Save.active() else "", 88)
		var ink := Ui.INK if who == Save.active() else Ui.PAPER
		var v := Ui.col(b, 0)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		v.offset_left = 18
		v.offset_right = -18
		var top := Ui.row(v, 12)
		top.mouse_filter = Control.MOUSE_FILTER_IGNORE
		Ui.label(top, Save.name_of(who) if Save.name_of(who) != "" else L10n.text("common.no_name"), 26, ink, true).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		Ui.label(top, L10n.NATIVE[Save.language(who)], 18, ink).size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var facts := [Save.rank(who), L10n.text("register.first_day")] if fresh else [Save.rank(who), L10n.plural("unit.points", Save.points(who)),
			L10n.text("register.best_floor", {"n": Save.num("best_floor", who)}), L10n.text("register.on_duty", {"time": L10n.hours(Save.num("seconds", who))})]
		Ui.label(v, "  \u2022  ".join(facts), 18, ink).text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rows[who] = b
		var x := Ui.button(h, L10n.text("register.dismiss"), _dismiss.bind(who), "", 88)
		x.custom_minimum_size.x = 200
		fires[who] = x
	if Save.people().size() < Save.MOST:
		sign_button = Ui.button(_box, L10n.text("register.hire"), ask)
	else:
		Ui.words(_box, L10n.text("register.full", {"n": Save.MOST}), 19, Ui.MUTED)
	rows[Save.active()].grab_focus()


func _enter(who: int) -> void:
	Save.choose(who)
	L10n.apply(Save.language())
	if Save.name_of() == "":
		ask(who)
	else:
		done.emit()


## Asks twice: a career cannot be brought back.
func _dismiss(who: int) -> void:
	if _sure != who:
		for o: int in fires:
			fires[o].text = L10n.text("register.dismiss_sure" if o == who else "register.dismiss")
			fires[o].theme_type_variation = "Danger" if o == who else ""
		_sure = who
		return
	Save.dismiss(who)
	if Save.people().is_empty():
		ask()
	else:
		L10n.apply(Save.language())
		list()


## Esc: back to where it makes sense. False if somebody has to sign first.
func leave() -> bool:
	if Save.people().is_empty() or Save.name_of() == "":
		return false
	if field:
		_never_mind()
	else:
		done.emit()
	return true
