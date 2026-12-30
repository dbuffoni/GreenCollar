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
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.025, 0.03, 0.045)
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var c := CenterContainer.new()
	add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_box = VBoxContainer.new()
	_box.custom_minimum_size.x = 820
	_box.add_theme_constant_override("separation", 14)
	c.add_child(_box)
	if Save.people().is_empty():
		ask()
	elif Save.name_of() == "":
		ask(Save.active())
	else:
		list()


func _clear() -> void:
	for n in _box.get_children():
		_box.remove_child(n)
		n.queue_free()
	field = null
	rows = {}
	fires = {}


## The name: of somebody new, or of who = somebody already in the register.
func ask(who := 0) -> void:
	_clear()
	_naming = who
	Profile.label(_box, "NEW HIRE" if who == 0 else "NAME BADGE", 44, Color(1.0, 0.36, 0.28))
	Profile.label(_box, "Head office only keeps numbers. Your colleagues may prefer a name.", 20, Color(0.8, 0.85, 0.95))
	field = LineEdit.new()
	field.text = Save.name_of(who) if who > 0 else ""
	field.placeholder_text = "Your name"
	field.max_length = Save.LONGEST
	field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	field.custom_minimum_size.y = 64
	field.add_theme_font_size_override("font_size", 30)
	field.text_submitted.connect(func(_t: String) -> void: _sign())
	_box.add_child(field)
	sign_button = Profile.button(_box, "", _sign, 54)
	var show := func(t: String) -> void: sign_button.text = "Sign the contract" if Save.clean(t) != "" else "Sign without reading, or a name"
	field.text_changed.connect(show)
	show.call(field.text)
	if not Save.people().is_empty() and Save.name_of() != "":
		Profile.button(_box, "Back", list, 46)
	Profile.label(_box, "It stays on this computer. Only the people you play online with can see it.", 16, Color(0.55, 0.6, 0.7))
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
	_clear()
	_sure = 0
	Profile.label(_box, "WHO IS CLOCKING IN?", 44, Color(1.0, 0.36, 0.28))
	for who in Save.people():
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		_box.add_child(h)
		var fresh: bool = Save.points(who) == 0 and Save.num("runs", who) == 0 and Save.num("floors", who) == 0
		var b := Profile.button(h, "%s\n%s" % [Save.name_of(who) if Save.name_of(who) != "" else "No name", "%s  -  first day at work" % Save.rank(who) if fresh else
			"%s  -  %s points  -  best floor %d  -  %s on duty" % [Save.rank(who), Balance.num(Save.points(who)), Save.num("best_floor", who), Save.hours(Save.num("seconds", who))]], _enter.bind(who), 76)
		rows[who] = b
		var x := Profile.button(h, "Dismiss", _dismiss.bind(who), 76)
		x.size_flags_horizontal = Control.SIZE_SHRINK_END
		x.custom_minimum_size.x = 170
		fires[who] = x
	if Save.people().size() < Save.MOST:
		sign_button = Profile.button(_box, "Hire somebody new", ask, 54)
	else:
		Profile.label(_box, "No desks left: at most %d people on this computer." % Save.MOST, 17, Color(0.6, 0.66, 0.75))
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
