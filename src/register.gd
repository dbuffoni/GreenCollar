class_name Register
extends Control
## The staff register: who is playing on this computer. The first time it asks for a name, then it lets people clock in, sign on and leave.
signal done                       # somebody is on duty
signal hired                      # the same, but they have just signed on

var field: LineEdit               # the name being written
var sign_button: Button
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
	_box = Ui.col(Ui.page(self, "Human resources", title, sub, 0.48, "" if Save.people().is_empty() or Save.name_of() == "" else "Esc / B   Back"), 14)
	_box.custom_minimum_size.x = 900
	_box.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN


## The name: of somebody new, or of who = somebody already in the register.
func ask(who := 0) -> void:
	_clear("New hire" if who == 0 else "Name badge", "Head office only keeps numbers. Your colleagues may prefer a name.")
	_naming = who
	var v := Ui.panel(_box, "Employment contract", true)
	Ui.words(v, "The undersigned accepts night shifts, stairs and whatever is on them. The remaining forty pages are available on request.", 20, Ui.INK)
	field = LineEdit.new()
	field.text = Save.name_of(who) if who > 0 else ""
	field.placeholder_text = "Your name"
	field.max_length = Save.LONGEST
	field.custom_minimum_size.y = 60
	field.add_theme_font_size_override("font_size", 28)
	field.text_submitted.connect(func(_t: String) -> void: _sign())
	v.add_child(field)
	sign_button = Ui.button(v, "", _sign, "Primary", 56)
	var show := func(t: String) -> void: sign_button.text = "Sign the contract" if Save.clean(t) != "" else "Sign without reading, or a name"
	field.text_changed.connect(show)
	show.call(field.text)
	if not Save.people().is_empty() and Save.name_of() != "":
		Ui.button(_box, "Back", list)
	Ui.words(_box, "It stays on this computer. Only the people you play online with can see it.", 18, Ui.MUTED)
	field.grab_focus()
	field.caret_column = field.text.length()


## Whoever leaves it empty (or has no keyboard) gets a number, like everyone else at head office.
func _sign() -> void:
	var t := Save.clean(field.text)
	if t == "":
		t = "Intern %d" % randi_range(100, 999)
	if _naming > 0:
		Save.rename(t)
		done.emit()
	elif Save.hire(t) > 0:
		hired.emit()


func list() -> void:
	_clear("Who is clocking in?", "Everyone has their own career, character and record of service.")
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
		Ui.label(v, Save.name_of(who) if Save.name_of(who) != "" else "No name", 26, ink, true)
		Ui.label(v, "%s  \u2022  first day at work" % Save.rank(who) if fresh else
			"%s  \u2022  %s points  \u2022  best floor %d  \u2022  %s on duty" % [Save.rank(who), Balance.num(Save.points(who)), Save.num("best_floor", who), Save.hours(Save.num("seconds", who))], 18, ink)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rows[who] = b
		var x := Ui.button(h, "Dismiss", _dismiss.bind(who), "", 88)
		x.custom_minimum_size.x = 200
		fires[who] = x
	if Save.people().size() < Save.MOST:
		sign_button = Ui.button(_box, "Hire somebody new", ask)
	else:
		Ui.words(_box, "No desks left: at most %d people on this computer." % Save.MOST, 19, Ui.MUTED)
	rows[Save.active()].grab_focus()


func _enter(who: int) -> void:
	Save.choose(who)
	if Save.name_of() == "":
		ask(who)
	else:
		done.emit()


## Asks twice: a career cannot be brought back.
func _dismiss(who: int) -> void:
	if _sure != who:
		for o: int in fires:
			fires[o].text = "Sure? All is lost" if o == who else "Dismiss"
			fires[o].theme_type_variation = "Danger" if o == who else ""
		_sure = who
		return
	Save.dismiss(who)
	if Save.people().is_empty():
		ask()
	else:
		list()


## Esc: back to where it makes sense. False if somebody has to sign first.
func leave() -> bool:
	if Save.people().is_empty() or Save.name_of() == "":
		return false
	if field:
		list()
	else:
		done.emit()
	return true
