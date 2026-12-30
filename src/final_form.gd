class_name FinalForm
## The part a weapon gains with its fourth gadget: recognisable from above. Modelled in the weapon's own coordinates (tools/blender/make_gear.py, form_*).

static func build(id: String) -> Node3D:
	var path := "res://assets/props/form_%s.glb" % id
	return load(path).instantiate() if ResourceLoader.exists(path) else Node3D.new()
