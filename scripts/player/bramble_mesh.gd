class_name BrambleMesh
extends Node3D
## Upgraded v2.0 stylized character rig: Bramble (red panda) + Pip (sparrow) + Form Shifts,
## with contact blob shadow, squash-and-stretch spring, eyebrows, satchel strap, and dust particles!

var normal_rig: Node3D
var beetle_rig: Node3D
var cloud_rig: Node3D

var body_pivot: Node3D
var head: Node3D
var leg_l: Node3D
var leg_r: Node3D
var arm_l: Node3D
var arm_r: Node3D
var tail: Node3D
var pip_root: Node3D
var wing_l: Node3D
var wing_r: Node3D
var shield_dome: MeshInstance3D
var slam_ring: MeshInstance3D
var blob_shadow: MeshInstance3D
var shadow_ray: RayCast3D
var run_dust: CPUParticles3D

var _anim_t: float = 0.0
var _active_form: String = "normal"
var _squash: float = 0.0 # positive = squash wide, negative = stretch tall


func _ready() -> void:
	_build_normal_rig()
	_build_beetle_rig()
	_build_cloud_rig()
	_build_fx_meshes()
	set_form("normal")


func trigger_squash(amount: float) -> void:
	_squash = clampf(amount, -0.35, 0.42)


func _mat(col: Color, rough: float = 0.72, emit: Color = Color(0, 0, 0), emit_e: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	if emit_e > 0.0:
		m.emission_enabled = true
		m.emission = emit
		m.emission_energy_multiplier = emit_e
	return m


func _part(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	mi.scale = scl
	parent.add_child(mi)
	return mi


func _box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


func _sphere(rad: float, rings: int = 10, segs: int = 12) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = rad
	s.height = rad * 2.0
	s.radial_segments = segs
	s.rings = rings
	return s


func _cyl(r_top: float, r_bot: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r_top
	c.bottom_radius = r_bot
	c.height = h
	c.radial_segments = 10
	return c


func _build_normal_rig() -> void:
	normal_rig = Node3D.new()
	add_child(normal_rig)

	body_pivot = Node3D.new()
	normal_rig.add_child(body_pivot)

	var m_fur := _mat(Color(0.86, 0.34, 0.14))
	var m_dark := _mat(Color(0.24, 0.12, 0.09))
	var m_cream := _mat(Color(0.99, 0.92, 0.80))
	var m_bag := _mat(Color(0.18, 0.56, 0.78))
	var m_strap := _mat(Color(0.14, 0.40, 0.56))
	var m_gold := _mat(Color(0.98, 0.82, 0.24), 0.32)
	var m_pip_blue := _mat(Color(0.18, 0.66, 0.98), 0.50)
	var m_pip_gold := _mat(Color(1.0, 0.84, 0.24), 0.50)
	var m_beak := _mat(Color(1.0, 0.56, 0.12), 0.42)
	var m_white := _mat(Color(1, 1, 1), 0.25)

	# Torso & belly
	_part(body_pivot, _sphere(0.47), m_fur, Vector3(0, 0.88, 0), Vector3.ZERO, Vector3(1.02, 1.15, 0.94))
	_part(body_pivot, _sphere(0.36), m_cream, Vector3(0, 0.84, 0.21), Vector3.ZERO, Vector3(0.95, 1.0, 0.65))
	# Cross-chest satchel strap
	_part(body_pivot, _box(Vector3(0.12, 0.88, 0.90)), m_strap, Vector3(0, 0.98, 0.0), Vector3(0, 0, 32))

	# Satchel backpack + buckle
	_part(body_pivot, _box(Vector3(0.60, 0.54, 0.38)), m_bag, Vector3(0, 0.96, -0.40))
	_part(body_pivot, _box(Vector3(0.20, 0.14, 0.08)), m_gold, Vector3(0, 0.98, -0.60))

	# Head + expressive brows + ears + glint eyes
	head = Node3D.new()
	head.position = Vector3(0, 1.48, 0.04)
	body_pivot.add_child(head)
	_part(head, _sphere(0.39), m_fur, Vector3.ZERO, Vector3.ZERO, Vector3(1.08, 0.96, 1.02))
	_part(head, _sphere(0.20), m_cream, Vector3(0, -0.07, 0.27), Vector3.ZERO, Vector3(1.22, 0.82, 0.8))
	_part(head, _sphere(0.125), m_cream, Vector3(-0.18, 0.06, 0.27))
	_part(head, _sphere(0.125), m_cream, Vector3(0.18, 0.06, 0.27))
	_part(head, _sphere(0.065), m_dark, Vector3(-0.15, 0.06, 0.36))
	_part(head, _sphere(0.065), m_dark, Vector3(0.15, 0.06, 0.36))
	_part(head, _sphere(0.025), m_white, Vector3(-0.165, 0.085, 0.415))
	_part(head, _sphere(0.025), m_white, Vector3(0.135, 0.085, 0.415))
	_part(head, _box(Vector3(0.14, 0.045, 0.06)), m_dark, Vector3(-0.16, 0.17, 0.35), Vector3(0, 0, -10))
	_part(head, _box(Vector3(0.14, 0.045, 0.06)), m_dark, Vector3(0.16, 0.17, 0.35), Vector3(0, 0, 10))
	_part(head, _sphere(0.072), m_dark, Vector3(0, -0.04, 0.41))
	for sgn in [-1.0, 1.0]:
		_part(head, _sphere(0.14), m_fur, Vector3(sgn * 0.29, 0.30, -0.02))
		_part(head, _sphere(0.085), m_cream, Vector3(sgn * 0.29, 0.30, 0.05))

	# Legs
	leg_l = Node3D.new()
	leg_l.position = Vector3(-0.22, 0.46, 0)
	body_pivot.add_child(leg_l)
	_part(leg_l, _cyl(0.14, 0.16, 0.42), m_dark, Vector3(0, -0.20, 0))
	_part(leg_l, _box(Vector3(0.25, 0.13, 0.34)), m_dark, Vector3(0, -0.40, 0.07))

	leg_r = Node3D.new()
	leg_r.position = Vector3(0.22, 0.46, 0)
	body_pivot.add_child(leg_r)
	_part(leg_r, _cyl(0.14, 0.16, 0.42), m_dark, Vector3(0, -0.20, 0))
	_part(leg_r, _box(Vector3(0.25, 0.13, 0.34)), m_dark, Vector3(0, -0.40, 0.07))

	# Arms
	arm_l = Node3D.new()
	arm_l.position = Vector3(-0.46, 1.12, 0)
	body_pivot.add_child(arm_l)
	_part(arm_l, _cyl(0.11, 0.10, 0.44), m_fur, Vector3(-0.04, -0.18, 0.06), Vector3(12, 0, 18))

	arm_r = Node3D.new()
	arm_r.position = Vector3(0.46, 1.12, 0)
	body_pivot.add_child(arm_r)
	_part(arm_r, _cyl(0.11, 0.10, 0.44), m_fur, Vector3(0.04, -0.18, 0.06), Vector3(12, 0, -18))

	# Bushy striped tail
	tail = Node3D.new()
	tail.position = Vector3(0, 0.62, -0.42)
	body_pivot.add_child(tail)
	_part(tail, _sphere(0.19), m_fur, Vector3(0, 0.02, -0.22), Vector3.ZERO, Vector3(0.95, 0.9, 1.38))
	_part(tail, _sphere(0.17), m_dark, Vector3(0, 0.06, -0.48), Vector3.ZERO, Vector3(0.92, 0.85, 1.25))
	_part(tail, _sphere(0.16), m_cream, Vector3(0, 0.12, -0.72), Vector3.ZERO, Vector3(0.90, 0.85, 1.15))

	# Pip (sparrow perched out of satchel)
	pip_root = Node3D.new()
	pip_root.position = Vector3(0.12, 1.36, -0.42)
	body_pivot.add_child(pip_root)
	_part(pip_root, _sphere(0.21), m_pip_blue, Vector3.ZERO, Vector3.ZERO, Vector3(0.95, 1.0, 1.22))
	_part(pip_root, _sphere(0.15), m_pip_gold, Vector3(0, -0.05, 0.10))
	_part(pip_root, _cyl(0.01, 0.065, 0.18), m_beak, Vector3(0, 0.03, 0.26), Vector3(90, 0, 0))
	_part(pip_root, _sphere(0.038), m_dark, Vector3(-0.08, 0.09, 0.15))
	_part(pip_root, _sphere(0.038), m_dark, Vector3(0.08, 0.09, 0.15))
	_part(pip_root, _box(Vector3(0.06, 0.14, 0.16)), m_pip_blue, Vector3(0, 0.22, -0.02), Vector3(-28, 0, 0)) # feather crest!
	wing_l = Node3D.new()
	wing_l.position = Vector3(-0.18, 0.04, 0)
	pip_root.add_child(wing_l)
	_part(wing_l, _box(Vector3(0.38, 0.05, 0.22)), m_pip_gold, Vector3(-0.17, 0, -0.02))
	wing_r = Node3D.new()
	wing_r.position = Vector3(0.18, 0.04, 0)
	pip_root.add_child(wing_r)
	_part(wing_r, _box(Vector3(0.38, 0.05, 0.22)), m_pip_gold, Vector3(0.17, 0, -0.02))


func _build_beetle_rig() -> void:
	beetle_rig = Node3D.new()
	add_child(beetle_rig)
	var m_shell := _mat(Color(0.22, 0.72, 0.34), 0.30)
	var m_belly := _mat(Color(0.86, 0.90, 0.42), 0.55)
	var m_dark := _mat(Color(0.12, 0.18, 0.14))
	_part(beetle_rig, _sphere(0.56), m_shell, Vector3(0, 0.50, 0), Vector3.ZERO, Vector3(1.0, 0.72, 1.32))
	_part(beetle_rig, _sphere(0.30), m_belly, Vector3(0, 0.44, 0.58))
	_part(beetle_rig, _cyl(0.04, 0.10, 0.36), m_belly, Vector3(0, 0.64, 0.82), Vector3(52, 0, 0))
	for sgn in [-1.0, 1.0]:
		_part(beetle_rig, _sphere(0.06), m_dark, Vector3(sgn * 0.14, 0.52, 0.78))
		for zoff in [-0.36, 0.0, 0.36]:
			_part(beetle_rig, _box(Vector3(0.34, 0.10, 0.10)), m_dark, Vector3(sgn * 0.56, 0.18, zoff), Vector3(0, 0, -sgn * 25))


func _build_cloud_rig() -> void:
	cloud_rig = Node3D.new()
	add_child(cloud_rig)
	var m_puff := _mat(Color(0.95, 0.97, 1.0), 0.88, Color(0.55, 0.82, 1.0), 0.25)
	var m_eye := _mat(Color(0.18, 0.24, 0.45))
	var m_cheek := _mat(Color(1.0, 0.62, 0.72))
	_part(cloud_rig, _sphere(0.54), m_puff, Vector3(0, 0.74, 0))
	_part(cloud_rig, _sphere(0.38), m_puff, Vector3(-0.38, 0.66, -0.06))
	_part(cloud_rig, _sphere(0.38), m_puff, Vector3(0.38, 0.66, -0.06))
	_part(cloud_rig, _sphere(0.32), m_puff, Vector3(0, 0.92, -0.26))
	_part(cloud_rig, _sphere(0.07), m_eye, Vector3(-0.16, 0.78, 0.48))
	_part(cloud_rig, _sphere(0.07), m_eye, Vector3(0.16, 0.78, 0.48))
	_part(cloud_rig, _sphere(0.08), m_cheek, Vector3(-0.28, 0.68, 0.42))
	_part(cloud_rig, _sphere(0.08), m_cheek, Vector3(0.28, 0.68, 0.42))


func _build_fx_meshes() -> void:
	shield_dome = MeshInstance3D.new()
	shield_dome.mesh = _sphere(1.28, 12, 16)
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(1.0, 0.86, 0.22, 0.42)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.emission_enabled = true
	sm.emission = Color(1.0, 0.78, 0.14)
	sm.emission_energy_multiplier = 1.6
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	shield_dome.material_override = sm
	shield_dome.position = Vector3(0, 0.95, 0)
	shield_dome.visible = false
	add_child(shield_dome)

	slam_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.72; tm.outer_radius = 1.02
	slam_ring.mesh = tm
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Color(1.0, 0.90, 0.35, 0.85)
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm.emission_enabled = true
	rm.emission = Color(1.0, 0.72, 0.20)
	rm.emission_energy_multiplier = 2.0
	slam_ring.material_override = rm
	slam_ring.position = Vector3(0, 0.12, 0)
	slam_ring.visible = false
	add_child(slam_ring)

	# Grounded contact blob shadow (huge 3D platforming clarity!)
	shadow_ray = RayCast3D.new()
	shadow_ray.target_position = Vector3(0, -18.0, 0)
	shadow_ray.collision_mask = 1
	shadow_ray.position = Vector3(0, 0.8, 0)
	add_child(shadow_ray)

	blob_shadow = MeshInstance3D.new()
	blob_shadow.top_level = true
	var bc := CylinderMesh.new()
	bc.top_radius = 0.62; bc.bottom_radius = 0.62; bc.height = 0.03
	blob_shadow.mesh = bc
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color(0.02, 0.04, 0.08, 0.42)
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	blob_shadow.material_override = bm
	blob_shadow.visible = false
	add_child(blob_shadow)

	# Footstep dust puff particles
	run_dust = CPUParticles3D.new()
	var dm := SphereMesh.new()
	dm.radius = 0.16; dm.height = 0.32
	run_dust.mesh = dm
	run_dust.amount = 10
	run_dust.lifetime = 0.42
	run_dust.emitting = false
	run_dust.direction = Vector3(0, 1, -0.5)
	run_dust.spread = 38.0
	run_dust.initial_velocity_min = 0.8
	run_dust.initial_velocity_max = 1.9
	run_dust.gravity = Vector3(0, 1.0, 0)
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color(0.96, 0.94, 0.86, 0.65)
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	run_dust.material_override = dmat
	run_dust.position = Vector3(0, 0.15, -0.25)
	add_child(run_dust)


func set_form(form_id: String) -> void:
	_active_form = form_id
	normal_rig.visible = (form_id == "normal")
	beetle_rig.visible = (form_id == "beetle")
	cloud_rig.visible = (form_id == "cloud_puff")


func update_anim(delta: float, state: Dictionary) -> void:
	var hspeed: float = float(state.get("hspeed", 0.0))
	var grounded: bool = bool(state.get("grounded", true))
	var strut: bool = bool(state.get("strut", false))
	var rolling: bool = bool(state.get("rolling", false))
	var slamming: bool = bool(state.get("slamming", false))
	var flying: bool = bool(state.get("flying", false))
	var swimming: bool = bool(state.get("swimming", false))
	var fluttering: bool = bool(state.get("fluttering", false))
	var shielded: bool = bool(state.get("shielded", false))
	var ring_t: float = float(state.get("slam_ring_t", 0.0))

	_anim_t += delta * (4.5 + hspeed * (1.25 if not strut else 1.7))
	_squash = lerpf(_squash, 0.0, clampf(delta * 11.0, 0.0, 1.0))

	# Contact blob shadow raycast
	if shadow_ray.is_colliding():
		var hit_p := shadow_ray.get_collision_point()
		var dist := maxf(0.0, global_position.y - hit_p.y)
		var scl := clampf(1.0 - dist * 0.06, 0.32, 1.05)
		blob_shadow.visible = true
		blob_shadow.global_position = hit_p + Vector3(0, 0.04, 0)
		blob_shadow.scale = Vector3(scl, 1.0, scl)
	else:
		blob_shadow.visible = false

	run_dust.emitting = grounded and hspeed > 4.2 and not swimming

	shield_dome.visible = shielded
	if shielded:
		shield_dome.rotation.y += delta * 6.5
		shield_dome.scale = Vector3.ONE * (1.0 + sin(_anim_t * 3.0) * 0.07)

	slam_ring.visible = ring_t > 0.01
	if slam_ring.visible:
		var prog := 1.0 - ring_t
		var rad := lerpf(0.7, 4.2, prog)
		slam_ring.scale = Vector3(rad, 1.0, rad)
		var mat := slam_ring.material_override as StandardMaterial3D
		mat.albedo_color.a = clampf(ring_t * 1.4, 0.0, 0.9)

	if _active_form == "beetle":
		beetle_rig.rotation.x = -0.15 if not grounded else 0.0
		beetle_rig.position.y = absf(sin(_anim_t * 1.5)) * 0.09 if hspeed > 0.5 else 0.0
		beetle_rig.scale = Vector3(1.0 + _squash, 1.0 - _squash, 1.0 + _squash)
		return
	elif _active_form == "cloud_puff":
		cloud_rig.position.y = sin(_anim_t * 0.8) * 0.16
		cloud_rig.scale = Vector3.ONE * (1.0 + sin(_anim_t * 1.2) * 0.05)
		return

	if rolling:
		body_pivot.rotation.x += delta * 16.0
		body_pivot.position.y = 0.25
		body_pivot.scale = Vector3.ONE
		return
	body_pivot.rotation.x = lerpf(body_pivot.rotation.x, 0.0, delta * 12.0)

	if slamming:
		body_pivot.scale = Vector3(0.80, 1.32, 0.80)
		body_pivot.position.y = 0.1
		pip_root.position = Vector3(0, 1.58, 0.1)
		wing_l.rotation.z = -0.95
		wing_r.rotation.z = 0.95
		return
	var target_scl := Vector3(1.0 + _squash, 1.0 - _squash, 1.0 + _squash)
	body_pivot.scale = body_pivot.scale.lerp(target_scl, delta * 14.0)

	if flying:
		body_pivot.rotation.x = -0.65
		body_pivot.position.y = 0.35 + sin(_anim_t * 0.9) * 0.09
		pip_root.position = Vector3(0, 1.65, 0.28)
		var f_ang := sin(Time.get_ticks_msec() * 0.025) * 0.88
		wing_l.rotation.z = f_ang
		wing_r.rotation.z = -f_ang
		return

	if swimming:
		body_pivot.rotation.x = -0.95 if hspeed > 0.5 else -0.35
		body_pivot.position.y = sin(Time.get_ticks_msec() * 0.008) * 0.09
		leg_l.rotation.x = sin(_anim_t * 1.4) * 0.58
		leg_r.rotation.x = -sin(_anim_t * 1.4) * 0.58
		arm_l.rotation.x = -sin(_anim_t * 1.4) * 0.58
		arm_r.rotation.x = sin(_anim_t * 1.4) * 0.58
		return

	var moving := hspeed > 0.35
	var swing := sin(_anim_t) * (0.98 if strut else 0.74) if moving and grounded else 0.0
	leg_l.rotation.x = swing
	leg_r.rotation.x = -swing
	arm_l.rotation.x = -swing * 0.82
	arm_r.rotation.x = swing * 0.82
	tail.rotation.y = sin(_anim_t * 0.7) * 0.32
	head.rotation.z = sin(_anim_t * 0.5) * 0.06 if moving else 0.0
	body_pivot.position.y = absf(sin(_anim_t)) * (0.14 if strut else 0.08) if moving and grounded else 0.0

	if strut or fluttering or not grounded:
		pip_root.position = pip_root.position.lerp(Vector3(0, 1.94 if (fluttering or not grounded) else 1.64, 0.0), delta * 12.0)
		var flap := sin(Time.get_ticks_msec() * 0.034) * (0.98 if fluttering else 0.55)
		wing_l.rotation.z = flap
		wing_r.rotation.z = -flap
	else:
		pip_root.position = pip_root.position.lerp(Vector3(0.12, 1.36 + (0.05 * sin(_anim_t * 0.5)), -0.42), delta * 10.0)
		wing_l.rotation.z = lerpf(wing_l.rotation.z, 0.16, delta * 10.0)
		wing_r.rotation.z = lerpf(wing_r.rotation.z, -0.16, delta * 10.0)
