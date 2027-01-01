extends Node
## Where the dedicated server starts. After "--": --config=FILE (default /etc/greencollar/server.json), --check-config, --health, --version,
## --self-test (prints a digest of forty floors: every computer of the same version must print the same one).
## docs/deployment/README.md explains how it is installed; for a test at home: tests/multiplayer/server.sh.


func _ready() -> void:
	var path := "/etc/greencollar/server.json"
	var what := ""
	var bots := false
	var first := 1
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		var a := args[i]
		if a.begins_with("--config="): path = a.substr(9)
		elif a == "--config" and i + 1 < args.size(): path = args[i + 1]
		elif i > 0 and args[i - 1] == "--config": pass
		elif a in ["--check-config", "--health", "--version", "--self-test"]: what = a
		elif a == "--test-bots" and OS.is_debug_build(): bots = true
		elif a.begins_with("--test-floor=") and OS.is_debug_build(): first = int(a.substr(13))
		elif a.begins_with("--test-speed=") and OS.is_debug_build(): Engine.time_scale = float(a.substr(13))
		else:
			printerr("Unknown option: ", a)
			get_tree().quit(2)
			return
	if what == "--version":
		print("Green Collar server %s, protocol %d" % [Wire.build(), Wire.VERSION])
		get_tree().quit()
		return
	if what == "--self-test":
		print("floors ", floors())
		get_tree().quit()
		return
	var c := Hall.read(path)
	var bad: Array = c[1]
	if what == "--health":
		get_tree().quit(_health(c[0]))
		return
	if bad.is_empty() and what == "--check-config":
		bad = Hall.secrets(c[0])[2]
	for b: String in bad:
		print(Hall.entry("error", "configuration", {"what": b}))
	if not bad.is_empty() or what == "--check-config":
		if bad.is_empty():
			print("Configuration OK")
		get_tree().quit(int(not bad.is_empty()))
		return
	Save.off = true
	get_tree().auto_accept_quit = false
	Engine.max_physics_steps_per_frame = 32 if Engine.time_scale > 1.0 else 8
	var h := Hall.new()
	h.name = "Hall"
	h.bots = bots
	h.first = first
	add_child(h)
	if not h.open(c[0]):
		get_tree().quit(1)


## Everyone builds the floor from a number: a system that counts differently would play another game.
static func floors() -> String:
	var all := []
	for i in 40:
		var r := Room.new()
		r.generate(1000 + i * 7919, 1 + i % 10)
		all.append([r.kind, r.start, r.items, r.entries, r.exit, r.furn.values()])
	return var_to_bytes(all).hex_encode().sha256_text().left(16)


## The server writes how it is every 5 s: old news is bad news.
func _health(c: Dictionary) -> int:
	var path: String = c.state_directory.path_join("status.json")
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if not d is Dictionary or Time.get_unix_time_from_system() - float(d.get("time", 0)) > 20.0:
		print("DOWN")
		return 1
	print("UP sessions=%d playing=%d connections=%d tick_ms=%s memory_mib=%s%s" % [d.sessions, d.playing, d.connections, d.tick_ms, d.memory_mib, " draining" if d.draining else ""])
	return 0
