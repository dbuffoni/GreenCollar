extends RefCounted
## Accessories in Godot: loading a glb at runtime and attaching it to the character's sockets.
## Pipeline characters have "socket_<name>" nodes (hand_r, hand_l, head, face, back, hip_r, hip_l) under
## BoneAttachment3D: the accessory attaches with an identity transform. For hands it adds the holding pose.
##   var P = preload("props.gd")   # (in the project: res://tools/props.gd; in packages: next to the .tscn)
##   var grip = P.equip(character, P.load_glb("pistol.glb"), "hand_r", {"trigger_finger": true})

const Grip := preload("prop_grip.gd")     # relative path: also works when copied into packages


static func load_glb(path: String) -> Node3D:
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	if doc.append_from_file(path, st) != OK:
		push_error("unreadable glb: " + path)
		return null
	return doc.generate_scene(st)


static func find_socket(character: Node, socket: String) -> Node3D:
	var s := character.find_child("socket_" + socket, true, false)
	if s == null:
		push_error("socket not found: socket_" + socket)
	return s


## Attaches prop to the socket; returns the grip modifier (or null if the socket is not a hand).
static func equip(character: Node, prop: Node3D, socket: String, grip := {}) -> Node:
	var s := find_socket(character, socket)
	if s == null:
		return null
	if prop.get_parent():
		prop.get_parent().remove_child(prop)
	s.add_child(prop)
	prop.transform = Transform3D.IDENTITY
	if not socket.begins_with("hand_"):
		return null
	var sk: Skeleton3D = character.find_children("*", "Skeleton3D", true, false)[0]
	var side := "Right" if socket == "hand_r" else "Left"
	for c in sk.get_children():          # one grip per hand
		if c.get_script() == Grip and c.side == side:
			c.queue_free()
	var g := Grip.new()
	g.name = "Grip" + side
	g.side = side
	g.trigger_finger = grip.get("trigger_finger", false)
	g.curl = grip.get("curl", 1.0)
	sk.add_child(g)
	return g


static func unequip(character: Node, socket: String) -> void:
	var s := find_socket(character, socket)
	if s:
		for c in s.get_children():
			c.queue_free()
	if socket.begins_with("hand_"):
		var side := "Right" if socket == "hand_r" else "Left"
		var sk: Skeleton3D = character.find_children("*", "Skeleton3D", true, false)[0]
		for c in sk.get_children():
			if c.get_script() == Grip and c.side == side:
				c.queue_free()
