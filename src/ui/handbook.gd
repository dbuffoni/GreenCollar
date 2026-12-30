class_name Handbook
extends Control
## The company handbook: controls, house rules, the story and, if this copy has it, the orientation film.
signal closed
signal film
const KEYS := [["Move  /  run", "WASD  /  Shift", "left stick / press it"], ["Aim  /  shoot", "mouse  /  left button", "right stick / RT"],
	["Grab furniture, revive, swap item", "E", "A"], ["Reload (or rotate the furniture you hold)", "R", "X"], ["Topple cabinets and bookshelves", "F", "Y"],
	["Backpack item: hold, release to use it  /  change item", "G or right button  /  T", "LT / D-pad down"], ["Main weapon  /  revolver", "1  /  2  (Tab swaps)", "B"],
	["Active ability (from reward cards)", "Space", "D-pad up"], ["Done barricading", "Enter", "D-pad left"], ["Turn the view  /  zoom", "Q and C  /  wheel", "LB and RB"], ["Controls  /  menu", "H  /  Esc", "Back / Start"]]
const RULES := ["Your main weapon lasts the whole run: out of ammo, you use the revolver until you find a box. Bats, axes and extinguishers break.",
	"The backpack has 3 places for bombs, traps and melee weapons: walk over them to pick them up. Bombs hurt your team, and you.",
	"Leave only while the square in front of the exit is lit: everyone standing in it for 3 seconds.",
	"Copiers and servers explode when shot; an extinguisher takes one shot, and a pile of them hurts more.",
	"Zombies walk around furniture, and break through when every way is blocked."]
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
	g.add_theme_constant_override("h_separation", 36)
	g.add_theme_constant_override("v_separation", 12)
	to.add_child(g)
	for t: String in ["", "Keyboard and mouse", "Gamepad"]:
		Ui.label(g, t, 17, Color("4b6472"), true)
	for r: Array in KEYS:
		Ui.label(g, r[0], 20, Ui.INK)
		Ui.label(g, r[1], 20, Ui.INK, true)
		Ui.label(g, r[2], 20, Color("4b6472"))


func _rules() -> void:
	for r: String in RULES:
		Ui.words(_sheet, r, 23, Ui.INK)


func _story() -> void:
	Ui.words(_sheet, STORY, 23, Ui.INK)
