class_name Handbook
extends Control
## The company handbook: controls, house rules, the story and, if this copy has it, the orientation film.
signal closed
signal film
signal training
## What to do, and the actions that do it; in this order.
const KEYS := [["Move  /  run", ["move", "sprint"]], ["Aim  /  shoot", ["aim", "fire"]], ["Grab or release furniture, exchange an item  /  revive (hold)", ["use"]],
	["Reload, or rotate the furniture you hold", ["reload"]], ["Kick: push back, topple", ["kick"]], ["Backpack item: hold to aim, release to use  /  cancel", ["trap", "cancel"]],
	["Next item  /  slots 1, 2 and 3", ["next_trap", "slot1", "slot2", "slot3"]], ["Active ability, from the reward cards", ["ability"]], ["Done barricading", ["ready"]],
	["Turn the view", ["cam_left", "cam_right"]], ["Zoom", ["zoom_in", "zoom_out"]], ["Team status  /  signals (hold to choose)", ["team", "ping"]], ["This page  /  pause", ["help", "pause"]]]
const RULES := ["Your main weapon lasts the whole run. When it is empty the revolver comes out by itself, and it goes back as soon as there is ammunition.",
	"Ammunition comes from one cabinet on every floor, one box at a time. The next box needs 40 seconds of siege alone, 15 with four of you: share it.",
	"The backpack has 3 places for bombs, traps, melee weapons and first aid kits: walk over them to pick them up. When it is full, choose a place and exchange.",
	"A kick does no damage: it sends clerks and junior developers back two metres, and topples cabinets, bookshelves, fridges and servers.",
	"A first aid kit gives back 30 health, to you or to a colleague next to you. Any blow interrupts it, and the kit is not lost.",
	"Shots, blasts and fire hurt colleagues too, and your own bombs hurt you.",
	"The first exit opens after 90 seconds. Staying longer makes every zombie worth more points.",
	"Leave only while the square in front of the exit is lit: the whole team, on their feet, inside it for 3 seconds. On floors 5 and 10 it stays dark until the CEO falls.",
	"Copiers and servers explode when shot enough; an extinguisher takes one shot, and a pile of them hurts more.",
	"Zombies walk around furniture, and break through when every way is blocked. Walls never give way."]
const STORY := """The parent company, Overmore Inc., ships a modified coffee to one of its branches. It is meant to make employees want to stay in the office and work 24 hours a day. The project is called Project Evergreen, and it works too well: the employees work themselves to death, and then carry on as zombies.

Head office knows what happened. At night it sends in up to four HR interns, hired and shipped out without even time to change clothes. It is a suicide mission: climb the building and clean it up before the union finds out. If they are discovered, the company will deny ever sending them."""

var in_game := false               # from the pause: no film in the middle of a shift
var tabs: Array[Button] = []
var _sheet: VBoxContainer


func _ready() -> void:
	var body := Ui.page(self, "Reference", "Company handbook", "Nobody has read it to the end. Nobody has reached the end.")
	var h := Ui.row(body)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var left := Ui.col(h, 10)
	left.custom_minimum_size.x = 300
	for d: Array in [["Controls", _keys], ["House rules", _rules], ["Project Evergreen", _story]]:
		var f: Callable = d[1]
		tabs.append(Ui.button(left, d[0], func() -> void: pass))
		tabs[-1].focus_entered.connect(_turn.bind(tabs.size() - 1, f))
		tabs[-1].mouse_entered.connect(tabs[-1].grab_focus)
	if Film.there() and not in_game:
		Ui.button(left, "Orientation film", film.emit)
	if not in_game:
		Ui.button(left, "Employee training", training.emit)
	Ui.gap(left)
	Ui.button(left, "Back", closed.emit)
	_sheet = Ui.panel(h, "", true)
	tabs[0].grab_focus()


func _turn(i: int, f: Callable) -> void:
	for k in tabs.size():
		tabs[k].theme_type_variation = "Primary" if k == i else ""
	for c in _sheet.get_children():
		_sheet.remove_child(c)
		c.queue_free()
	Ui.label(_sheet, tabs[i].text, 30, Ui.INK, true)
	f.call()


func _keys() -> void:
	keys(_sheet)


static func keys(to: Node) -> void:
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 24)
	g.add_theme_constant_override("v_separation", 9)
	to.add_child(g)
	for t: String in ["", "Keyboard and mouse", "Gamepad"]:
		Ui.label(g, t, 17, Color("4b6472"), true)
	for r: Array in KEYS:
		Ui.label(g, r[0], 20, Ui.INK)
		for dev: String in [Controls.KEYS, Controls.PAD]:
			var all: Array = r[1].map(func(a: String) -> String: return Controls.all_of(a, dev) if r[1].size() == 1 else Controls.glyph(a, dev)).filter(func(t: String) -> bool: return t != "")
			Ui.label(g, "  /  ".join(all) if not all.is_empty() else "\u2013", 20 if dev == Controls.KEYS else 19, Ui.INK if dev == Controls.KEYS else Color("4b6472"), dev == Controls.KEYS)


func _rules() -> void:
	for r: String in RULES:
		Ui.words(_sheet, r, 23, Ui.INK)


func _story() -> void:
	Ui.words(_sheet, STORY, 23, Ui.INK)
