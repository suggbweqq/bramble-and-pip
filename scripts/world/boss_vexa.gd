class_name BossVexa
extends CharacterBody3D
## Lady Vexa multi-phase rooftop boss battle:
## Phase 1: Sweeping broom flight + slow violet bolts.
## Phase 2: Faster flight + twin bolts + brief vulnerable perch.
## Phase 3: Invulnerable aura — player charges the Great Glimp Beacon to finish her!

signal boss_hp_changed(hp: int, max_hp: int, phase: int)
signal boss_phase_announce(text: String)
signal beacon_phase_started
signal boss_defeated

const MAX_HP := 9

var hp: int = MAX_HP
var phase: int = 1
var player: Node3D
var project_parent: Node3D
var orbit_t: float = -PI * 0.5
var attack_timer: float = 2.0
var defeated: bool = false
var _shield_mesh: MeshInstance3D
var _body_mat: StandardMaterial3D
var _flash_t: float = 0.0


func _ready() -> void:
	collision_layer = 4
	collision_mask = 2 | 16

	var col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 1.85
	col.shape = sph
	col.position = Vector3(0, 1.55, 0)
	add_child(col)

	# Stylized Lady Vexa witch on broomstick
	var cloak := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.38
	cm.bottom_radius = 1.05
	cm.height = 1.9
	cloak.mesh = cm
	_body_mat = StandardMaterial3D.new()
	_body_mat.albedo_color = Color(0.46, 0.14, 0.62)
	_body_mat.roughness = 0.45
	cloak.material_override = _body_mat
	cloak.position = Vector3(0, 1.1, 0)
	add_child(cloak)

	var head := MeshInstance3D.new()
	var hs := SphereMesh.new()
	hs.radius = 0.48
	hs.height = 0.96
	head.mesh = hs
	var hmat := StandardMaterial3D.new()
	hmat.albedo_color = Color(0.56, 0.88, 0.48)
	head.material_override = hmat
	head.position = Vector3(0, 2.22, 0)
	add_child(head)

	var hat_brim := MeshInstance3D.new()
	var hb := CylinderMesh.new()
	hb.top_radius = 1.0
	hb.bottom_radius = 1.0
	hb.height = 0.12
	hat_brim.mesh = hb
	var hm := StandardMaterial3D.new()
	hm.albedo_color = Color(0.24, 0.08, 0.36)
	hat_brim.material_override = hm
	hat_brim.position = Vector3(0, 2.65, 0)
	add_child(hat_brim)

	var hat_cone := MeshInstance3D.new()
	var hc := CylinderMesh.new()
	hc.top_radius = 0.05
	hc.bottom_radius = 0.56
	hc.height = 1.25
	hat_cone.mesh = hc
	hat_cone.material_override = hm
	hat_cone.position = Vector3(0, 3.25, 0)
	add_child(hat_cone)

	# Crystal broomstick
	var broom := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.10
	bm.bottom_radius = 0.10
	bm.height = 3.8
	broom.mesh = bm
	broom.rotation_degrees = Vector3(90, 0, 0)
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.52, 0.34, 0.16)
	broom.material_override = bmat
	broom.position = Vector3(0, 0.55, 0)
	add_child(broom)

	_shield_mesh = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 2.0
	sm.height = 4.0
	_shield_mesh.mesh = sm
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.84, 0.32, 1.0, 0.34)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.emission_enabled = true
	smat.emission = Color(0.88, 0.24, 1.0)
	smat.emission_energy_multiplier = 1.4
	_shield_mesh.material_override = smat
	_shield_mesh.position = Vector3(0, 1.65, 0)
	_shield_mesh.visible = false
	add_child(_shield_mesh)


func start_battle() -> void:
	emit_signal("boss_hp_changed", hp, MAX_HP, phase)
	emit_signal("boss_phase_announce", String(DialogueData.VEXA_PHASE_LINES[1]))


func _physics_process(delta: float) -> void:
	if defeated or player == null:
		return
	orbit_t += delta * (0.52 if phase == 1 else 0.78 if phase == 2 else 0.50)
	var rad := 10.5 if phase < 3 else 12.0
	var hover_y := 2.7 + sin(orbit_t * 2.2) * 0.85
	if phase == 2 and fmod(orbit_t, 5.2) > 3.6:
		hover_y = 1.1 # swoops low!
	var desired := Vector3(cos(orbit_t) * rad, hover_y, sin(orbit_t) * rad)
	global_position = global_position.lerp(desired, delta * 3.5)
	var look_target := Vector3(player.global_position.x, global_position.y, player.global_position.z)
	if global_position.distance_squared_to(look_target) > 0.04:
		look_at(look_target, Vector3.UP)

	if _flash_t > 0.0:
		_flash_t -= delta
		_body_mat.emission_enabled = true
		_body_mat.emission = Color(1.0, 0.9, 0.25)
	else:
		_body_mat.emission_enabled = false

	_shield_mesh.visible = (phase == 3)
	if _shield_mesh.visible:
		_shield_mesh.rotation.y += delta * 2.5

	attack_timer -= delta
	if attack_timer <= 0.0:
		attack_timer = 2.4 if phase == 1 else 1.75 if phase == 2 else 2.1
		_fire_bolts()


func _fire_bolts() -> void:
	if project_parent == null or player == null:
		return
	var aim := (player.global_position + Vector3(0, 1.0, 0)) - (global_position + Vector3(0, 1.8, 0))
	var bolt := GameProjectile.create(global_position + Vector3(0, 1.8, 0), aim, false, 14.5 + phase * 1.5)
	project_parent.add_child(bolt)
	if phase >= 2:
		var side_dir := aim.rotated(Vector3.UP, 0.24)
		var b2 := GameProjectile.create(global_position + Vector3(0, 1.8, 0), side_dir, false, 13.5 + phase * 1.5)
		project_parent.add_child(b2)
	AudioManager.play_sfx("shoot", 0.65)


func on_seed_hit() -> void:
	take_damage(1)


func on_slam_hit() -> void:
	take_damage(2)


func take_damage(dmg: int) -> void:
	if defeated or phase == 3:
		if phase == 3:
			GameState.emit_signal("toast_requested", "Hit the glowing Great Glimp Beacon!", Color(1.0, 0.90, 0.30))
		return
	hp = maxi(1, hp - dmg)
	_flash_t = 0.24
	AudioManager.play_sfx("boss_hit")
	if phase == 1 and hp <= 6:
		phase = 2
		emit_signal("boss_phase_announce", String(DialogueData.VEXA_PHASE_LINES[2]))
	elif phase == 2 and hp <= 2:
		phase = 3
		emit_signal("boss_phase_announce", String(DialogueData.VEXA_PHASE_LINES[3]))
		emit_signal("beacon_phase_started")
	emit_signal("boss_hp_changed", hp, MAX_HP, phase)


func defeat_by_beacon() -> void:
	if defeated:
		return
	defeated = true
	hp = 0
	emit_signal("boss_hp_changed", 0, MAX_HP, 3)
	AudioManager.play_sfx("victory")
	visible = false
	emit_signal("boss_defeated")
