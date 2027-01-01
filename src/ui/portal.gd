class_name Portal
extends Control
## The main menu: the employee portal, with the branch at night behind it.
signal go(where: String)

var buttons := {}                  # where -> Button
var badge: Button                  # who is on duty
var record: Label
var note: Label


func _ready() -> void:
	var body := Ui.page(self, "Employee portal", "GREEN COLLAR", "Clean up the branch before the union finds out.", 0.2, "")
	var v := Ui.col(body, 10)
	v.custom_minimum_size.x = 520
	v.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	badge = Ui.button(v, "", go.emit.bind("register"))
	record = Ui.label(v, "", 17, Ui.MUTED)
	for d: Array in [["team", "Start night shift", "Primary"], ["picker", "", ""], ["locker", "", ""], ["profile", "", ""], ["directory", "Employee directory", ""], ["training", "Employee training", ""], ["handbook", "Company handbook", ""], ["settings", "Settings", ""], ["dev", "Developer mode", ""], ["quit", "Quit", ""]]:
		buttons[d[0]] = Ui.button(v, d[1], go.emit.bind(d[0]), d[2])
	buttons.dev.visible = "dev" in OS.get_cmdline_user_args()
	note = Ui.words(v, "", 19, Ui.AMBER)


## What may have changed since the last time.
func refresh(hero: int, weapon: int) -> void:
	badge.text = "On duty: %s" % (Save.name_of() if Save.name_of() != "" else "nobody in particular")
	record.text = Save.summary()
	buttons.picker.text = "Recruitment office:  %s" % DB.HEROES[hero].name
	buttons.locker.text = "Stationery cupboard:  %s" % DB.WEAPONS[weapon].name
	var n := Profile.spare()
	buttons.profile.text = "Personnel file" + ("  (%d to choose)" % n if n > 0 else "")
