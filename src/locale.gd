class_name L10n
## The languages of the game: every word a player reads comes from localization/strings.csv through text(), by key. English is the original and the fallback.
## The language belongs to the person (Save.language), never to the lobby: each computer writes what happens in its own words.
## A key with ".mild" after it is the same text for the non-violent mode. Names of people are never translated, and never go through here as keys.
const LOCALES: Array[String] = ["en", "it", "fr"]
const NATIVE := {"en": "English", "it": "Italiano", "fr": "Fran\u00e7ais"}      # written the same way in every language, without flags

static var forced := ""                # pictures: this language whoever is on duty, and nothing is saved
static var pseudo := false             # tests: longer words with accents, to find what does not fit
static var faults: Array[String] = []  # keys without a text, placeholders left empty: each one is logged once


static func supported(value: Variant) -> bool:
	return value is String and str(value).to_lower().replace("-", "_").get_slice("_", 0) in LOCALES


## "it_IT", "fr-CA" -> "it", "fr"; whatever is not spoken here is English.
static func normalize(value: Variant) -> String:
	return str(value).to_lower().replace("-", "_").get_slice("_", 0) if supported(value) else LOCALES[0]


static func current() -> String:
	return normalize(TranslationServer.get_locale()) if Engine.has_meta("locale") else LOCALES[0]


## From here on. What is already on screen must be written again by whoever drew it.
static func apply(locale: String) -> void:
	Engine.set_meta("locale", true)
	TranslationServer.set_locale(normalize(forced if forced != "" else locale))


## What the computer speaks, for somebody who has not chosen yet.
static func suggested() -> String:
	return normalize(OS.get_locale_language())


static func has(key: String) -> bool:
	return _raw(key) != ""


static func _raw(key: String) -> String:
	if not Engine.has_meta("locale"):          # nobody has decided yet: English, and not what the computer speaks
		apply(LOCALES[0])
	var t := str(TranslationServer.translate(key))
	return "" if t == key else t


static func text(key: String, args := {}) -> String:
	var t := _raw(key + ".mild") if Fx.gentle else ""
	if t == "":
		t = _raw(key)
	if t == "":
		_fault("no text for " + key)
		return key
	if pseudo:
		t = _stretch(t)
	return _fill(key, t, args)


## One pass only: a colleague called "{name}" stays called like that.
static func _fill(key: String, t: String, args: Dictionary) -> String:
	var out := ""
	var at := 0
	while true:
		var a := t.find("{", at)
		var b := t.find("}", a)
		if a < 0 or b < 0:
			return out + t.substr(at)
		var id := t.substr(a + 1, b - a - 1)
		if not args.has(id):
			_fault("nothing for {%s} in %s" % [id, key])
		out += t.substr(at, a - at) + str(args.get(id, "{%s}" % id))
		at = b + 1
	return out


static func _fault(what: String) -> void:
	if not what in faults:
		faults.append(what)
		push_warning("localization: " + what)


## key.one or key.other, with {n} already there. In French nothing is singular too.
static func plural(key: String, count: int, args := {}) -> String:
	var one := count in [0, 1] if current() == "fr" else count == 1
	return text(key + (".one" if one else ".other"), {"n": num(count)}.merged(args, true))


## What something of the data tables is called: of("weapon", "pistol"), of("zombie", "ceo", "line").
static func of(table: String, id: String, what := "name") -> String:
	return text("%s.%s.%s" % [table, id, what])


## How an action is given right now, in the words of this language and with the keys in use.
static func key_name(action: String) -> String:
	return Controls.glyph(action)


# ---------- numbers ----------
## 12345.5 -> "12,345.5", "12.345,5", "12 345,5". places: digits after the point, always shown.
static func num(n: float, places := 0) -> String:
	var lang := current()
	var whole := ("%.*f" % [places, absf(n)]).split(".")
	var t := whole[0]
	var out := ""
	while t.length() > 3:
		out = {"en": ",", "it": ".", "fr": "\u202f"}[lang] + t.right(3) + out
		t = t.left(-3)
	return ("-" if n < 0.0 else "") + t + out + (("." if lang == "en" else ",") + whole[1] if places > 0 else "")


## 7 -> "7", 7.5 -> "7.5"
static func compact(n: float) -> String:
	return num(n, 0 if is_equal_approx(n, roundf(n)) else 1)


## part: 0.15 -> "15%"
static func percent(part: float) -> String:
	return text("unit.percent", {"n": num(ceilf(part * 100.0 - 0.0001))})


static func seconds(n: float, places := 0) -> String:
	return text("unit.seconds", {"n": num(n, places)})


## 7380 -> "2 h 3 min"
static func hours(secs: int) -> String:
	return text("unit.min", {"n": secs / 60}) if secs < 3600 else text("unit.hours", {"h": num(secs / 3600), "m": secs / 60 % 60})


## Day, month, year: the same order in all three languages.
static func date(unix: int) -> String:
	var d := Time.get_date_dict_from_unix_time(unix)
	return "%02d/%02d/%d" % [d.day, d.month, d.year]


static func _stretch(t: String) -> String:
	var out := ""
	var inside := false
	for c in t:
		inside = c == "{" or inside and c != "}"
		out += c if inside else {"a": "\u00e0", "e": "\u00e9", "i": "\u00ee", "o": "\u00f4", "u": "\u00f9", "c": "\u00e7"}.get(c, c)
	return out + "~".repeat(ceili(t.length() * 0.35) / 2) + " " + "~".repeat(ceili(t.length() * 0.35) / 2)
