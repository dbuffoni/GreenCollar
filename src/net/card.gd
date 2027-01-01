class_name Card
## The card of a dedicated server: one line with its address, its port and its certificate, ADDRESS:PORT#CERTIFICATE. Whoever runs the server prints it with `greencollar-card`; the players
## paste it once in Settings > Network, or find it already in a file called server.txt beside the game. The server makes its own certificate, and the game trusts that one and no other:
## whatever the address is, nobody else can pass for the server. Nothing in the line is secret: the private key stays on the server.
const FILE := "server.txt"
const NAME := "greencollar-server"     # the name inside every certificate (deploy/alpine/install.sh): the address may change, it does not matter
const LONGEST := 4096


## [address, port, certificate], or nothing if the line is damaged.
static func read(text: String) -> Array:
	var cut := text.strip_edges().split("#")
	if cut.size() != 2:
		return []
	var colon := cut[0].rfind(":")
	var door := cut[0].substr(colon + 1)
	if colon < 1 or not door.is_valid_int() or int(door) < 1 or int(door) > 65535 or certificate(cut[1]) == null:
		return []
	return [cut[0].left(colon), int(door), cut[1]]


static func certificate(key: String) -> X509Certificate:
	if key.length() < 100 or key.length() > LONGEST or RegEx.create_from_string("^[A-Za-z0-9+/]+={0,2}$").search(key) == null:
		return null
	var pem := "-----BEGIN CERTIFICATE-----\n"
	for i in range(0, key.length(), 64):
		pem += key.substr(i, 64) + "\n"
	var c := X509Certificate.new()
	return c if c.load_from_string(pem + "-----END CERTIFICATE-----\n") == OK else null


## For people to compare aloud: the same as `greencollar-card` shows.
static func print_of(key: String) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(Marshalls.base64_to_raw(key))
	var x := h.finish().hex_encode().to_upper()
	return "%s-%s-%s" % [x.substr(0, 4), x.substr(4, 4), x.substr(8, 4)]


static func keep(c: Array) -> void:
	Save.set_option("server", c[0])
	Save.set_option("server_port", c[1])
	Save.set_option("server_key", c[2])


## The card that came with the game, once: what is written later in the settings wins, until another card arrives.
static func look(folders: Array = [OS.get_executable_path().get_base_dir(), "res://"]) -> void:
	for f: String in folders:
		var path := f.path_join(FILE)
		if FileAccess.file_exists(path):
			var text := FileAccess.get_file_as_string(path).strip_edges()
			var c := read(text)
			if not c.is_empty() and Save.option("server_file", "") != text:
				Save.set_option("server_file", text)
				keep(c)
			return
