class_name FinalForm
## The part a weapon gains with its fourth gadget: small, but recognisable from above. Weapons point along -Z, the barrel is at y = Player.BORE.

static func build(id: String) -> Node3D:
	var n := Node3D.new()
	var m: float = DB.WEAPONS[DB.weapon(id)].muzzle
	var y: float = Player.BORE.get(id, 0.057)
	match id:
		"pistol":                                     # three more barrels around the first one
			for a: float in [0.6, 2.1, 3.6]:
				_tube(n, 0.008, 0.10, Vector3(cos(a) * 0.022, y + sin(a) * 0.022, -m + 0.04), Color(1.0, 0.8, 0.3), 0.6)
		"smg":                                        # a paper tray
			_box(n, Vector3(0.10, 0.012, 0.14), Vector3(0, y + 0.045, -m * 0.45), Color(0.95, 0.93, 0.85), 0.25)
			_box(n, Vector3(0.012, 0.05, 0.14), Vector3(0.055, y + 0.055, -m * 0.45), Color(0.3, 0.6, 1.0), 0.8)
		"shotgun":                                    # party trumpet
			var t := _tube(n, 0.03, 0.10, Vector3(0, y, -m), Color(1.0, 0.25, 0.5), 0.8)
			t.mesh.top_radius = 0.055
			_tube(n, 0.034, 0.02, Vector3(0, y, -m + 0.07), Color(1.0, 0.85, 0.2), 0.8)
		"crossbow":                                   # reel of red tape
			_tube(n, 0.045, 0.03, Vector3(0, y + 0.06, -m * 0.35), Color(0.95, 0.06, 0.08), 0.9, true)
		"nailgun":                                    # drum of long nails
			_tube(n, 0.05, 0.035, Vector3(0, y - 0.05, -m * 0.55), Color(1.0, 0.55, 0.1), 0.7, true)
			for k in 4:
				_box(n, Vector3(0.005, 0.03, 0.005), Vector3(-0.015 + k * 0.01, y + 0.035, -m * 0.55), Color(0.8, 0.82, 0.86), 0.2)
		"dbarrel":                                    # four golden barrels
			for k in 2:
				_tube(n, 0.013, m * 0.6, Vector3(-0.016 + k * 0.032, y + 0.03, -m * 0.68), Color(1.0, 0.75, 0.2), 0.5)
		"rifle":                                      # the chart, going up
			for k in 4:
				_box(n, Vector3(0.012, 0.015 + k * 0.012, 0.014), Vector3(0.0, y + 0.045 + k * 0.006, -m * 0.3 - k * 0.022), Color(0.3, 1.0, 0.45), 1.6)
		"sniper":                                     # laser tube below the barrel
			_tube(n, 0.012, m * 0.5, Vector3(0, y - 0.03, -m * 0.6), Color(1.0, 0.1, 0.12), 3.0)
		"tesla":                                      # two coils
			for k in 2:
				_tube(n, 0.04, 0.012, Vector3(0, y, -m * (0.5 + k * 0.25)), Color(0.4, 0.7, 1.0), 3.0)
		"lmg":                                        # the clock
			_tube(n, 0.05, 0.02, Vector3(0, y + 0.065, -m * 0.25), Color(0.95, 0.95, 0.9), 0.5, true)
			_box(n, Vector3(0.006, 0.024, 0.036), Vector3(0, y + 0.068, -m * 0.25 - 0.014), Color(0.9, 0.1, 0.1), 0.8)
		"flamer":                                     # canister of modified coffee
			_tube(n, 0.038, 0.13, Vector3(0, y + 0.07, -m * 0.35), Color(0.2, 1.0, 0.35), 1.8)
		"launcher":                                   # the conference phone
			_tube(n, 0.055, 0.022, Vector3(0, y + 0.07, -m * 0.4), Color(0.12, 0.12, 0.15), 0.0, true)
			for k in 3:
				_box(n, Vector3(0.02, 0.012, 0.02), Vector3(cos(k * 2.09) * 0.036, y + 0.084, -m * 0.4 + sin(k * 2.09) * 0.036), Color(0.65, 0.45, 1.0), 2.5)
	return n


static func _mat(c: Color, glow: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.45
	m.emission_enabled = glow > 0.0
	m.emission = c
	m.emission_energy_multiplier = glow
	return m


static func _box(n: Node3D, size: Vector3, at: Vector3, c: Color, glow: float) -> void:
	var b := BoxMesh.new()
	b.size = size
	_add(n, b, at, c, glow)


## Along the barrel, or lying flat (or upright on its side) when it is a reel or a dial.
static func _tube(n: Node3D, r: float, length: float, at: Vector3, c: Color, glow: float, dial := false) -> MeshInstance3D:
	var t := CylinderMesh.new()
	t.top_radius = r
	t.bottom_radius = r
	t.height = length
	t.radial_segments = 16
	t.rings = 1
	var i := _add(n, t, at, c, glow)
	if not dial:
		i.rotation.x = -PI / 2
	return i


static func _add(n: Node3D, mesh: Mesh, at: Vector3, c: Color, glow: float) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	mesh.surface_set_material(0, _mat(c, glow))
	i.mesh = mesh
	i.position = at
	n.add_child(i)
	return i
