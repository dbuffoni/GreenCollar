class_name Team
extends Control
## Before a run: alone, on this network, or online through a server. Shows how the connection is going.
signal solo
signal host
signal join(address: String)
signal online(making: bool)            # a game on the dedicated server: a new one, or with an invitation
signal cancel
signal closed

var ip: LineEdit
var alone: Button
var enter: Button
var note: Label
var busy := false
var hero := 0                      # what one is bringing along
var weapon := 1
var _others: Array[Button] = []


func _ready() -> void:
	var body := Ui.page(self, "Night shift", "Team assembly", "Up to four interns. Nobody has asked for more.")
	var h := Ui.row(body)
	var a := Ui.panel(h, "On your own")
	Ui.words(a, "No colleagues to share the points with. Once per floor you get back up by yourself.", 20, Ui.MUTED)
	Ui.gap(a)
	alone = Ui.button(a, "Play alone", solo.emit, "Primary")
	var b := Ui.panel(h, "On this network")
	var here := addresses()
	Ui.words(b, "Your computer hosts. Colleagues join at any moment at:\n" + (here if here != "" else "no local network found"), 20, Ui.MUTED)
	Ui.gap(b)
	_others.append(Ui.button(b, "Host local game", host.emit))
	var r := Ui.row(b, 10)
	ip = LineEdit.new()
	ip.text = Save.option("address", "127.0.0.1")
	ip.placeholder_text = "192.168.1.20"
	ip.custom_minimum_size.y = 50
	ip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(ip)
	ip.text_submitted.connect(func(_t: String) -> void: _enter())
	enter = Ui.button(r, "Join", _enter)
	enter.custom_minimum_size.x = 120
	var c := Ui.panel(h, "Online")
	Ui.words(c, "Through a server, wherever your colleagues are. An invitation code is all they need.", 20, Ui.MUTED)
	Ui.gap(c)
	_others.append(Ui.button(c, "Create online game", online.emit.bind(true)))
	_others.append(Ui.button(c, "Join online game", online.emit.bind(false)))
	for x: Control in [a, b, c]:
		x.get_parent().custom_minimum_size.y = 330
	var who := Ui.row(Ui.panel(body), 60)
	for d: Array in [["Clocking in", Save.name_of() if Save.name_of() != "" else "Nobody in particular", Save.rank()], ["Character", DB.HEROES[hero].name, DB.HEROES[hero].perk],
			["Weapon", DB.WEAPONS[weapon].name, "and the revolver, always"]]:
		var v := Ui.col(who, 2)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		Ui.label(v, d[0], 17, Ui.BLUE, true)
		Ui.label(v, d[1], 26, Ui.PAPER, true)
		Ui.label(v, d[2], 19, Ui.MUTED)
	note = Ui.words(body, "", 22, Ui.AMBER)
	Ui.gap(body)
	var back := Ui.button(body, "Back", closed.emit)
	back.custom_minimum_size.x = 260
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	alone.grab_focus()


static func addresses() -> String:
	return ", ".join(Array(IP.get_local_addresses()).filter(func(a: String) -> bool: return a.begins_with("192.168.") or a.begins_with("10.")))


func _enter() -> void:
	if busy:
		cancel.emit()
	elif ip.text.strip_edges() != "":
		join.emit(ip.text.strip_edges())


## While it connects the only thing to do is to give up.
func connecting(on: bool, text: String) -> void:
	busy = on
	note.text = text
	enter.text = "Cancel" if on else "Join"
	alone.disabled = on
	ip.editable = not on
	for b in _others:
		b.disabled = on
	enter.grab_focus()
