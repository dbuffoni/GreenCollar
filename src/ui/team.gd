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
	var body := Ui.page(self, L10n.text("office.night"), L10n.text("team.title"), L10n.text("team.sub"))
	var h := Ui.row(body)
	var a := Ui.panel(h, L10n.text("team.alone"))
	Ui.words(a, L10n.text("team.alone_what"), 20, Ui.MUTED)
	Ui.gap(a)
	alone = Ui.button(a, L10n.text("team.play_alone"), solo.emit, "Primary")
	var b := Ui.panel(h, L10n.text("team.lan"))
	var here := addresses()
	Ui.words(b, L10n.text("team.lan_what") + "\n" + (here if here != "" else L10n.text("team.no_lan")), 20, Ui.MUTED)
	Ui.gap(b)
	_others.append(Ui.button(b, L10n.text("team.host"), host.emit))
	var r := Ui.row(b, 10)
	ip = LineEdit.new()
	ip.text = Save.option("address", "127.0.0.1")
	ip.placeholder_text = "192.168.1.20"
	ip.custom_minimum_size.y = 50
	ip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(ip)
	ip.text_submitted.connect(func(_t: String) -> void: _enter())
	enter = Ui.button(r, L10n.text("team.join"), _enter)
	enter.custom_minimum_size.x = 120
	var c := Ui.panel(h, L10n.text("team.online"))
	Ui.words(c, L10n.text("team.online_what"), 20, Ui.MUTED)
	Ui.gap(c)
	_others.append(Ui.button(c, L10n.text("team.create"), online.emit.bind(true)))
	_others.append(Ui.button(c, L10n.text("team.join_online"), online.emit.bind(false)))
	for x: Control in [a, b, c]:
		x.get_parent().custom_minimum_size.y = 330
	var who := Ui.row(Ui.panel(body), 60)
	for d: Array in [[L10n.text("team.clocking"), Save.name_of() if Save.name_of() != "" else L10n.text("common.nobody"), Save.rank()], [L10n.text("team.character"), L10n.of("hero", DB.HEROES[hero].code), L10n.of("hero", DB.HEROES[hero].code, "perk")],
			[L10n.text("team.weapon"), DB.called(weapon), L10n.text("team.revolver")]]:
		var v := Ui.col(who, 2)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		Ui.label(v, d[0], 17, Ui.BLUE, true)
		Ui.label(v, d[1], 26, Ui.PAPER, true)
		Ui.words(v, d[2], 19, Ui.MUTED)
	note = Ui.words(body, "", 22, Ui.AMBER)
	Ui.gap(body)
	var back := Ui.button(body, L10n.text("common.back"), closed.emit)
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
	enter.text = L10n.text("common.cancel") if on else L10n.text("team.join")
	alone.disabled = on
	ip.editable = not on
	for b in _others:
		b.disabled = on
	enter.grab_focus()
