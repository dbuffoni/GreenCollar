class_name Portal
extends Control
## The main menu: the employee portal, with the branch at night behind it.
signal go(where: String)
signal speak(locale: String)        # answer to the one-time offer

var buttons := {}                  # where -> Button
var badge: Button                  # who is on duty
var record: Label
var note: Label
var spoken := ""                   # the language these words are in
var offer: VBoxContainer           # for people of before the game spoke other languages: which one?


func _ready() -> void:
	spoken = L10n.current()
	var body := Ui.page(self, L10n.text("office.portal"), "GREEN COLLAR", L10n.text("portal.sub"), 0.2, "")
	var v := Ui.col(body, 10)
	v.custom_minimum_size.x = 520
	v.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	badge = Ui.button(v, "", go.emit.bind("register"))
	record = Ui.label(v, "", 17, Ui.MUTED)
	for d: Array in [["team", L10n.text("portal.start"), "Primary"], ["picker", "", ""], ["locker", "", ""], ["profile", "", ""], ["directory", L10n.text("portal.directory"), ""], ["training", L10n.text("common.training"), ""], ["handbook", L10n.text("common.handbook"), ""], ["settings", L10n.text("common.settings"), ""], ["dev", "Developer mode", ""], ["quit", L10n.text("portal.quit"), ""]]:
		buttons[d[0]] = Ui.button(v, d[1], go.emit.bind(d[0]), d[2])
	buttons.dev.visible = "dev" in OS.get_cmdline_user_args()
	note = Ui.words(v, "", 19, Ui.AMBER)
	offer = Ui.panel(self, L10n.text("language.offer"))
	var box: Control = offer.get_parent()
	box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 72)
	box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	Ui.tongues(offer, spoken, speak.emit)
	box.visible = false


## What may have changed since the last time.
func refresh(hero: int, weapon: int) -> void:
	badge.text = L10n.text("portal.badge", {"name": Save.name_of()}) if Save.name_of() != "" else L10n.text("portal.badge_nobody")
	record.text = Save.summary()
	buttons.picker.text = L10n.text("portal.picker", {"name": L10n.of("hero", DB.HEROES[hero].code)})
	buttons.locker.text = L10n.text("portal.locker", {"weapon": DB.called(weapon)})
	var n := Profile.spare()
	buttons.profile.text = L10n.text("portal.to_choose", {"n": n}) if n > 0 else L10n.text("office.file")
