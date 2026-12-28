extends RefCounted
## Accessori in Godot: caricamento di un glb a runtime e aggancio ai socket del personaggio.
## I personaggi della pipeline hanno nodi "socket_<nome>" (hand_r, hand_l, head, face, back, hip_r, hip_l) sotto
## BoneAttachment3D: l'accessorio si aggancia con trasformazione identità. Per le mani aggiunge la posa di presa.
##   var P = preload("props.gd")   # (nel progetto: res://tools/props.gd; nei pacchetti: accanto alla .tscn)
##   var grip = P.equip(personaggio, P.load_glb("pistola.glb"), "hand_r", {"trigger_finger": true})

const Grip := preload("prop_grip.gd")     # percorso relativo: funziona anche copiato nei pacchetti


static func load_glb(path: String) -> Node3D:
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	if doc.append_from_file(path, st) != OK:
		push_error("glb non leggibile: " + path)
		return null
	return doc.generate_scene(st)


static func find_socket(character: Node, socket: String) -> Node3D:
	var s := character.find_child("socket_" + socket, true, false)
	if s == null:
		push_error("socket non trovato: socket_" + socket)
	return s


## Aggancia prop al socket; restituisce il modificatore della presa (o null se il socket non è una mano).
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
	for c in sk.get_children():          # una sola presa per mano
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
