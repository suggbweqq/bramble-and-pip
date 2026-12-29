class_name NPCMeshes
extends Node
## Bespoke stylized 3D character models for every talkable NPC:
## Dugger (badger mentor), Clara (kind twin sorceress), Thornwick (owl-mask forest mystic), Pip Tip (sparrow guide).


static func _mat(col: Color, rough: float = 0.72, emit_e: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	if emit_e > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = emit_e
	return m


static func _part(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	mi.scale = scl
	parent.add_child(mi)
	return mi


static func _sph(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r; s.height = r * 2.0; s.radial_segments = 12; s.rings = 8
	return s


static func _cyl(rt: float, rb: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = rt; c.bottom_radius = rb; c.height = h; c.radial_segments = 12
	return c


static func _box(sz: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = sz
	return b


static func build(npc_id: String, npc_role: String, fallback_col: Color) -> Node3D:
	var root := Node3D.new()
	if npc_id.begins_with("dugger_rooftop"):
		_build_pip_tip(root)
	elif npc_id.begins_with("dugger") or npc_role == "dialogue":
		_build_dugger(root)
	elif npc_id.begins_with("clara") or npc_role == "clara_secret":
		_build_clara(root)
	elif npc_id.begins_with("thornwick") or npc_role.begins_with("thornwick"):
		_build_thornwick(root)
	else:
		_build_dugger(root, fallback_col)
	return root


static func _build_dugger(root: Node3D, vest_col: Color = Color(0.56, 0.38, 0.20)) -> void:
	# Friendly badger mentor with striped face, spectacles, scarf & walking stick!
	var m_fur := _mat(Color(0.32, 0.30, 0.30))
	var m_white := _mat(Color(0.96, 0.94, 0.88))
	var m_vest := _mat(vest_col)
	var m_scarf := _mat(Color(0.86, 0.28, 0.24))
	var m_gold := _mat(Color(0.96, 0.80, 0.26), 0.35)
	var m_wood := _mat(Color(0.52, 0.32, 0.14), 0.85)
	var m_dark := _mat(Color(0.12, 0.12, 0.14))

	# Feet & stout body
	for sgn in [-1.0, 1.0]:
		_part(root, _box(Vector3(0.28, 0.16, 0.38)), m_dark, Vector3(sgn * 0.22, 0.08, 0.08))
	_part(root, _sph(0.48), m_vest, Vector3(0, 0.68, 0), Vector3.ZERO, Vector3(1.05, 1.15, 0.96))
	_part(root, _sph(0.32), m_white, Vector3(0, 0.68, 0.28), Vector3.ZERO, Vector3(0.95, 1.0, 0.6))
	# Red explorer scarf
	var sc := TorusMesh.new(); sc.inner_radius = 0.28; sc.outer_radius = 0.42
	_part(root, sc, m_scarf, Vector3(0, 1.16, 0))
	_part(root, _box(Vector3(0.16, 0.40, 0.08)), m_scarf, Vector3(0.20, 0.98, 0.36), Vector3(0, 0, -18))

	# Head with classic badger stripes
	var head := Node3D.new(); head.position = Vector3(0, 1.48, 0.04); root.add_child(head)
	_part(head, _sph(0.38), m_white, Vector3.ZERO, Vector3.ZERO, Vector3(1.06, 0.94, 1.04))
	for sgn in [-1.0, 1.0]:
		_part(head, _box(Vector3(0.16, 0.48, 0.46)), m_fur, Vector3(sgn * 0.18, 0.08, 0.04))
		_part(head, _sph(0.12), m_fur, Vector3(sgn * 0.28, 0.32, -0.02))
		# Round gold spectacles!
		var rim := TorusMesh.new(); rim.inner_radius = 0.075; rim.outer_radius = 0.105
		_part(head, rim, m_gold, Vector3(sgn * 0.14, 0.04, 0.36), Vector3(90, 0, 0))
		_part(head, _sph(0.05), m_dark, Vector3(sgn * 0.14, 0.04, 0.35))
	# Snout & nose
	_part(head, _sph(0.18), m_white, Vector3(0, -0.10, 0.28), Vector3.ZERO, Vector3(1.0, 0.72, 1.0))
	_part(head, _sph(0.065), m_dark, Vector3(0, -0.08, 0.44))

	# Arms & wooden walking stick
	_part(root, _cyl(0.10, 0.11, 0.44), m_fur, Vector3(-0.52, 0.86, 0.06), Vector3(16, 0, 22))
	_part(root, _cyl(0.10, 0.11, 0.44), m_fur, Vector3(0.52, 0.88, 0.12), Vector3(-28, 0, -18))
	_part(root, _cyl(0.05, 0.055, 1.55), m_wood, Vector3(0.68, 0.78, 0.26))
	_part(root, _sph(0.09), m_gold, Vector3(0.68, 1.58, 0.26))


static func _build_clara(root: Node3D) -> void:
	# Kind twin sorceress in emerald-teal star cloak with golden flower hat & glowing pendant!
	var m_cloak := _mat(Color(0.16, 0.66, 0.54))
	var m_trim := _mat(Color(0.98, 0.86, 0.36), 0.32)
	var m_skin := _mat(Color(0.98, 0.84, 0.72))
	var m_cheek := _mat(Color(1.0, 0.56, 0.64))
	var m_hair := _mat(Color(0.98, 0.90, 0.68))
	var m_dark := _mat(Color(0.14, 0.16, 0.22))
	var m_gem := _mat(Color(0.45, 0.98, 0.92), 0.2, 1.6)

	# Flowing teal gown + golden hem
	_part(root, _cyl(0.32, 0.62, 1.28), m_cloak, Vector3(0, 0.64, 0))
	var hem := TorusMesh.new(); hem.inner_radius = 0.56; hem.outer_radius = 0.64
	_part(root, hem, m_trim, Vector3(0, 0.08, 0))
	_part(root, _sph(0.12), m_gem, Vector3(0, 1.06, 0.34))

	# Friendly head + warm curls + rosy cheeks
	var head := Node3D.new(); head.position = Vector3(0, 1.52, 0.02); root.add_child(head)
	_part(head, _sph(0.34), m_skin, Vector3.ZERO)
	_part(head, _sph(0.36), m_hair, Vector3(0, 0.06, -0.08))
	for sgn in [-1.0, 1.0]:
		_part(head, _sph(0.055), m_dark, Vector3(sgn * 0.12, 0.03, 0.31))
		_part(head, _sph(0.06), m_cheek, Vector3(sgn * 0.20, -0.06, 0.26))
	# Elegant pointed teal hat with golden flower band
	_part(head, _cyl(0.72, 0.72, 0.08), m_cloak, Vector3(0, 0.28, 0))
	_part(head, _cyl(0.05, 0.38, 0.88), m_cloak, Vector3(0, 0.72, -0.04), Vector3(-10, 0, 0))
	_part(head, _sph(0.12), m_trim, Vector3(0.28, 0.36, 0.24))

	# Gentle arms
	for sgn in [-1.0, 1.0]:
		_part(root, _cyl(0.08, 0.10, 0.48), m_cloak, Vector3(sgn * 0.42, 0.94, 0.08), Vector3(14, 0, -sgn * 24))


static func _build_thornwick(root: Node3D) -> void:
	# Whimsical forest shaman wearing feathered leaf collar, glowing owl mask & rune staff!
	var m_robe := _mat(Color(0.38, 0.18, 0.58))
	var m_leaf := _mat(Color(0.28, 0.74, 0.36))
	var m_mask := _mat(Color(0.96, 0.90, 0.74))
	var m_gold := _mat(Color(1.0, 0.82, 0.24), 0.3)
	var m_eye := _mat(Color(0.42, 1.0, 0.62), 0.2, 2.0)
	var m_staff := _mat(Color(0.46, 0.28, 0.14), 0.85)
	var m_orb := _mat(Color(0.74, 0.44, 1.0), 0.15, 2.2)

	# Robe & leafy shoulder mantle
	_part(root, _cyl(0.36, 0.66, 1.32), m_robe, Vector3(0, 0.66, 0))
	for i in range(6):
		var a := float(i) * TAU / 6.0
		_part(root, _box(Vector3(0.26, 0.12, 0.52)), m_leaf, Vector3(cos(a) * 0.40, 1.24, sin(a) * 0.40), Vector3(22, -rad_to_deg(a) + 90, 0))

	# Carved owl mask head + feathered crest
	var head := Node3D.new(); head.position = Vector3(0, 1.62, 0.04); root.add_child(head)
	_part(head, _sph(0.38), m_robe, Vector3(0, 0, -0.04))
	_part(head, _box(Vector3(0.62, 0.58, 0.22)), m_mask, Vector3(0, 0.0, 0.28))
	_part(head, _cyl(0.02, 0.10, 0.22), m_gold, Vector3(0, -0.04, 0.46), Vector3(90, 0, 0))
	for sgn in [-1.0, 1.0]:
		_part(head, _sph(0.09), m_eye, Vector3(sgn * 0.16, 0.08, 0.39))
		_part(head, _box(Vector3(0.14, 0.58, 0.10)), m_gold, Vector3(sgn * 0.32, 0.46, 0.02), Vector3(0, 0, -sgn * 28))
	_part(head, _box(Vector3(0.14, 0.66, 0.10)), m_leaf, Vector3(0, 0.52, -0.04))

	# Mystic rune staff with floating purple crystal orb!
	_part(root, _cyl(0.055, 0.065, 2.0), m_staff, Vector3(0.64, 1.0, 0.24))
	_part(root, _sph(0.20), m_orb, Vector3(0.64, 2.18, 0.24))


static func _build_pip_tip(root: Node3D) -> void:
	# Bright hovering golden-blue sparrow guide perched above a glowing halo ring!
	var m_blue := _mat(Color(0.18, 0.66, 0.98), 0.45)
	var m_gold := _mat(Color(1.0, 0.86, 0.24), 0.35, 0.5)
	var m_beak := _mat(Color(1.0, 0.54, 0.12), 0.45)
	var m_dark := _mat(Color(0.12, 0.12, 0.16))

	var halo := TorusMesh.new(); halo.inner_radius = 0.42; halo.outer_radius = 0.54
	_part(root, halo, m_gold, Vector3(0, 0.25, 0))
	_part(root, _sph(0.36), m_blue, Vector3(0, 1.15, 0), Vector3.ZERO, Vector3(0.95, 1.0, 1.2))
	_part(root, _sph(0.24), m_gold, Vector3(0, 1.04, 0.18))
	_part(root, _cyl(0.02, 0.10, 0.28), m_beak, Vector3(0, 1.20, 0.44), Vector3(90, 0, 0))
	for sgn in [-1.0, 1.0]:
		_part(root, _sph(0.06), m_dark, Vector3(sgn * 0.14, 1.28, 0.28))
		_part(root, _box(Vector3(0.56, 0.08, 0.30)), m_gold, Vector3(sgn * 0.52, 1.20, -0.02), Vector3(0, 0, sgn * 18))
