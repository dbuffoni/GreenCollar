class_name Save
## Progressi del giocatore su questo computer (user://salvataggio.cfg). Solo primati e titolo: nessun vantaggio in partita.
const PATH := "user://salvataggio.cfg"
const RANKS := [[0, "Stagista"], [3, "Impiegato"], [10, "Quadro"], [25, "Responsabile"], [50, "Dirigente"], [100, "Amministratore delegato"]]

static var off := false      # i test e i bot non scrivono
static var _c: ConfigFile


static func file() -> ConfigFile:
	if _c == null:
		_c = ConfigFile.new()
		if not off:
			_c.load(PATH)
	return _c


static func num(k: String) -> int:
	return file().get_value("primati", k, 0)


static func add(k: String, n: int) -> void:
	file().set_value("primati", k, num(k) + n)


static func best(k: String, n: int) -> void:
	file().set_value("primati", k, maxi(num(k), n))


static func option(k: String, d: Variant) -> Variant:
	return file().get_value("opzioni", k, d)


static func set_option(k: String, v: Variant) -> void:
	file().set_value("opzioni", k, v)
	write()


static func write() -> void:
	if not off:
		file().save(PATH)


static func rank() -> String:
	var r := ""
	for x in RANKS:
		if num("piani") >= x[0]:
			r = x[1]
	return r


static func summary() -> String:
	if num("partite") == 0:
		return "Primo giorno di lavoro: %s" % rank()
	return "%s   |   piano migliore %d   |   zombie %d   |   notti %d   |   fughe %d" % [rank(), num("migliore"), num("zombie"), num("partite"), num("vittorie")]
