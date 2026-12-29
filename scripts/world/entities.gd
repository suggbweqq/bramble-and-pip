class_name WorldEntities
extends Node
## Upgraded v2.0 world entities: PatrolEnemy, BreakableCrate, SlamSwitch, FlightPad, NPCActor,
## WorldPortal, WaterVolume, IceZone, GlimpBeacon, MovingPlatform, BounceMushroom, Waterfall, AmbientFX, CloudCluster.


class PatrolEnemy extends CharacterBody3D:
	var origin: Vector3 = Vector3.ZERO
	var patrol_radius: float = 4.0
	var speed: float = 3.6
	var hp: int = 2
	var _t: float = 0.0
	var _body_mat: StandardMaterial3D
	var _body_mesh: MeshInstance3D
	var _flash_t: float = 0.0
	var _stun_t: float = 0.0
	var _alive: bool = true

	func _ready() -> void:
		collision_layer = 4
		collision_mask = 1 | 2
		origin = global_position
		var col := CollisionShape3D.new()
		var sph := SphereShape3D.new()
		sph.radius = 0.68
		col.shape = sph
		col.position = Vector3(0, 0.68, 0)
		add_child(col)

		_body_mesh = MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.66
		sm.height = 1.24
		_body_mesh.mesh = sm
		_body_mat = StandardMaterial3D.new()
		_body_mat.albedo_color = Color(0.56, 0.18, 0.74)
		_body_mat.roughness = 0.42
		_body_mesh.material_override = _body_mat
		_body_mesh.position = Vector3(0, 0.65, 0)
		add_child(_body_mesh)

		# Little mischievous horns & glowing eyes
		for sgn in [-1.0, 1.0]:
			var horn := MeshInstance3D.new()
			var hm := CylinderMesh.new()
			hm.top_radius = 0.03; hm.bottom_radius = 0.14; hm.height = 0.42
			horn.mesh = hm
			var hmat := StandardMaterial3D.new()
			hmat.albedo_color = Color(0.95, 0.86, 0.62)
			horn.material_override = hmat
			horn.position = Vector3(sgn * 0.34, 0.56, 0.05)
			horn.rotation_degrees = Vector3(0, 0, -sgn * 26)
			_body_mesh.add_child(horn)

			var eye := MeshInstance3D.new()
			var es := SphereMesh.new()
			es.radius = 0.12; es.height = 0.24
			eye.mesh = es
			var em := StandardMaterial3D.new()
			em.albedo_color = Color(1.0, 0.88, 0.20)
			em.emission_enabled = true
			em.emission = Color(1.0, 0.76, 0.10)
			em.emission_energy_multiplier = 1.4
			eye.material_override = em
			eye.position = Vector3(sgn * 0.24, 0.18, 0.56)
			_body_mesh.add_child(eye)

		# Contact shadow disc
		var sh := MeshInstance3D.new()
		var scm := CylinderMesh.new()
		scm.top_radius = 0.72; scm.bottom_radius = 0.72; scm.height = 0.04
		sh.mesh = scm
		var smat := StandardMaterial3D.new()
		smat.albedo_color = Color(0, 0, 0, 0.35)
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sh.material_override = smat
		sh.position = Vector3(0, 0.03, 0)
		add_child(sh)

		var hit_area := Area3D.new()
		hit_area.collision_layer = 4
		hit_area.collision_mask = 2
		var hcol := CollisionShape3D.new()
		var hsph := SphereShape3D.new()
		hsph.radius = 0.90
		hcol.shape = hsph
		hcol.position = Vector3(0, 0.68, 0)
		hit_area.add_child(hcol)
		hit_area.body_entered.connect(_on_player_touch)
		add_child(hit_area)

	func _physics_process(delta: float) -> void:
		if not _alive:
			return
		_t += delta * speed * 0.45
		var hop := absf(sin(_t * 4.5))
		_body_mesh.position.y = 0.65 + hop * 0.24
		_body_mesh.scale = Vector3(1.0 + (1.0 - hop) * 0.12, 0.92 + hop * 0.14, 1.0 + (1.0 - hop) * 0.12)

		if _flash_t > 0.0:
			_flash_t -= delta
			_body_mat.emission_enabled = true
			_body_mat.emission = Color(1.0, 0.3, 0.3)
		else:
			_body_mat.emission_enabled = false

		if _stun_t > 0.0:
			_stun_t -= delta
			velocity.x = lerpf(velocity.x, 0.0, delta * 12.0)
			velocity.z = lerpf(velocity.z, 0.0, delta * 12.0)
			velocity.y = -12.0 if not is_on_floor() else 0.0
			move_and_slide()
			return

		var target := origin + Vector3(cos(_t) * patrol_radius, 0, sin(_t) * patrol_radius)
		var dir := target - global_position
		dir.y = 0
		if dir.length_squared() > 0.05:
			var n := dir.normalized()
			velocity.x = n.x * speed
			velocity.z = n.z * speed
			rotation.y = atan2(n.x, n.z)
		velocity.y = -12.0 if not is_on_floor() else 0.0
		move_and_slide()

	func _on_player_touch(body: Node3D) -> void:
		if not _alive or not (body is BrambleController):
			return
		var p := body as BrambleController
		if p.is_attacking_roll() or p.is_slamming or p.velocity.y < -2.0 and p.global_position.y > global_position.y + 0.55:
			p.bounce(12.2)
			take_hit(2)
		else:
			p.apply_damage(1, global_position)

	func on_seed_hit() -> void:
		take_hit(1)

	func on_slam_hit() -> void:
		take_hit(2)

	func take_hit(dmg: int) -> void:
		if not _alive:
			return
		hp -= dmg
		_flash_t = 0.26
		_stun_t = 0.32
		AudioManager.play_sfx("bonk")
		if hp <= 0:
			_alive = false
			CollectibleItem.spawn(get_parent() as Node3D, "berry", "", "", global_position + Vector3(0, 0.7, 0))
			queue_free()


class BreakableCrate extends StaticBody3D:
	var reward_kind: String = "seeds"
	var zone_id: String = ""
	var item_id: String = ""

	func _ready() -> void:
		collision_layer = 4
		collision_mask = 2 | 16
		var col := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(1.4, 1.4, 1.4)
		col.shape = bs
		col.position = Vector3(0, 0.7, 0)
		add_child(col)

		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.38, 1.38, 1.38)
		mi.mesh = bm
		mi.material_override = TextureFactory.get_material("wood", Color(0.95, 0.86, 0.72), Vector3(1.2, 1.2, 1.2), 0.78)
		mi.position = Vector3(0, 0.7, 0)
		add_child(mi)

		# Gold corner trim band
		var band := MeshInstance3D.new()
		var bb := BoxMesh.new()
		bb.size = Vector3(1.44, 0.22, 1.44)
		band.mesh = bb
		var bmat := StandardMaterial3D.new()
		bmat.albedo_color = Color(0.94, 0.76, 0.24)
		bmat.metallic = 0.55
		bmat.roughness = 0.35
		band.material_override = bmat
		band.position = Vector3(0, 0.7, 0)
		add_child(band)

	func on_seed_hit() -> void:
		_smash()

	func on_slam_hit() -> void:
		_smash()

	func _smash() -> void:
		AudioManager.play_sfx("bonk", 0.85)
		CollectibleItem.spawn(get_parent() as Node3D, reward_kind, zone_id, item_id, global_position + Vector3(0, 0.85, 0))
		queue_free()


class SlamSwitch extends Area3D:
	var activated: bool = false
	var target_shard_pos: Vector3 = Vector3.ZERO
	var zone_id: String = ""
	var shard_id: String = ""
	var shard_label: String = "Switch Star Shard!"
	var hint_text: String = "★ Star Shard spawned nearby!"
	var _cap_mat: StandardMaterial3D
	var _hint_lbl: Label3D

	func _ready() -> void:
		collision_layer = 8
		collision_mask = 2 | 16
		if GameState.is_collected("shard", zone_id, shard_id):
			activated = true

		var col := CollisionShape3D.new()
		var cs := CylinderShape3D.new()
		cs.radius = 1.3
		cs.height = 0.65
		col.shape = cs
		col.position = Vector3(0, 0.3, 0)
		add_child(col)

		var base := MeshInstance3D.new()
		var bm := CylinderMesh.new()
		bm.top_radius = 1.3; bm.bottom_radius = 1.45; bm.height = 0.28
		base.mesh = bm
		base.material_override = TextureFactory.get_material("stone", Color(0.85, 0.88, 0.94), Vector3(1, 1, 1), 0.7)
		base.position = Vector3(0, 0.14, 0)
		add_child(base)

		var cap := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.94; cm.bottom_radius = 0.98; cm.height = 0.34
		cap.mesh = cm
		_cap_mat = StandardMaterial3D.new()
		_cap_mat.albedo_color = Color(0.24, 0.92, 0.42) if activated else Color(1.0, 0.32, 0.26)
		_cap_mat.emission_enabled = true
		_cap_mat.emission = _cap_mat.albedo_color
		_cap_mat.emission_energy_multiplier = 0.9
		cap.material_override = _cap_mat
		cap.position = Vector3(0, 0.30, 0)
		add_child(cap)

		_hint_lbl = Label3D.new()
		_hint_lbl.text = "▼ SLAM!"
		_hint_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_hint_lbl.font_size = 34
		_hint_lbl.outline_size = 8
		_hint_lbl.modulate = Color(1.0, 0.88, 0.30)
		_hint_lbl.position = Vector3(0, 1.45, 0)
		_hint_lbl.visible = not activated
		add_child(_hint_lbl)

		body_entered.connect(_on_body_entered)

	func _on_body_entered(body: Node3D) -> void:
		if activated or not (body is BrambleController):
			return
		var p := body as BrambleController
		if p.is_slamming or p.is_rolling or p.is_shielded:
			_trigger()

	func on_slam_hit() -> void:
		if not activated:
			_trigger()

	func _trigger() -> void:
		activated = true
		_cap_mat.albedo_color = Color(0.24, 0.92, 0.42)
		_cap_mat.emission = _cap_mat.albedo_color
		if _hint_lbl != null:
			_hint_lbl.visible = false
		AudioManager.play_sfx("portal")
		GameState.emit_signal("toast_requested", "Switch pressed! " + hint_text, Color(1.0, 0.88, 0.28))
		CollectibleItem.spawn(get_parent() as Node3D, "shard", zone_id, shard_id, target_shard_pos, shard_label)


class MovingPlatform extends AnimatableBody3D:
	var start_pos: Vector3 = Vector3.ZERO
	var end_pos: Vector3 = Vector3(0, 4, 0)
	var speed: float = 0.85
	var size: Vector3 = Vector3(4.8, 0.75, 4.8)
	var color_tint: Color = Color(0.95, 0.86, 0.62)
	var tex_kind: String = "wood"
	var _t: float = 0.0

	func _ready() -> void:
		collision_layer = 1
		collision_mask = 0
		sync_to_physics = true
		position = start_pos

		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		add_child(cs)

		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = size
		mi.mesh = bm
		mi.material_override = TextureFactory.get_material(tex_kind, color_tint, Vector3(0.45 * size.x, 1, 0.45 * size.z), 0.72)
		add_child(mi)

		# Glowing cyan trim strip so players spot moving platforms instantly
		var trim := MeshInstance3D.new()
		var tm := BoxMesh.new()
		tm.size = Vector3(size.x + 0.14, 0.14, size.z + 0.14)
		trim.mesh = tm
		var tmat := StandardMaterial3D.new()
		tmat.albedo_color = Color(0.35, 0.90, 1.0)
		tmat.emission_enabled = true
		tmat.emission = Color(0.28, 0.84, 1.0)
		tmat.emission_energy_multiplier = 0.85
		trim.material_override = tmat
		trim.position = Vector3(0, -size.y * 0.25, 0)
		add_child(trim)

	func _physics_process(delta: float) -> void:
		_t += delta * speed
		var alpha := sin(_t - PI * 0.5) * 0.5 + 0.5
		alpha = alpha * alpha * (3.0 - 2.0 * alpha)
		var next_pos := start_pos.lerp(end_pos, alpha)
		global_transform.origin = next_pos


class BounceMushroom extends Area3D:
	var launch_velocity: float = 19.5
	var cap_color: Color = Color(0.96, 0.26, 0.42)
	var _cap: MeshInstance3D
	var _bounce_anim: float = 0.0

	func _ready() -> void:
		collision_layer = 8
		collision_mask = 2
		var col := CollisionShape3D.new()
		var cs := CylinderShape3D.new()
		cs.radius = 1.6
		cs.height = 0.9
		col.shape = cs
		col.position = Vector3(0, 1.15, 0)
		add_child(col)

		var stem := MeshInstance3D.new()
		var sm := CylinderMesh.new()
		sm.top_radius = 0.48; sm.bottom_radius = 0.65; sm.height = 1.1
		stem.mesh = sm
		var st_m := StandardMaterial3D.new()
		st_m.albedo_color = Color(0.96, 0.90, 0.78)
		stem.material_override = st_m
		stem.position = Vector3(0, 0.55, 0)
		add_child(stem)

		_cap = MeshInstance3D.new()
		var cm := SphereMesh.new()
		cm.radius = 1.65; cm.height = 1.15
		_cap.mesh = cm
		var cmat := StandardMaterial3D.new()
		cmat.albedo_color = cap_color
		cmat.emission_enabled = true
		cmat.emission = cap_color
		cmat.emission_energy_multiplier = 0.35
		cmat.roughness = 0.42
		_cap.material_override = cmat
		_cap.position = Vector3(0, 1.18, 0)
		add_child(_cap)

		# Cute white mushroom spots
		for ang in [0.0, 1.4, 2.8, 4.2, 5.4]:
			var dot := MeshInstance3D.new()
			var ds := SphereMesh.new()
			ds.radius = 0.24; ds.height = 0.18
			dot.mesh = ds
			var dm := StandardMaterial3D.new()
			dm.albedo_color = Color(1, 0.98, 0.94)
			dot.material_override = dm
			dot.position = Vector3(cos(ang) * 0.9, 0.32, sin(ang) * 0.9)
			_cap.add_child(dot)

		body_entered.connect(_on_enter)

	func _process(delta: float) -> void:
		if _bounce_anim > 0.0:
			_bounce_anim = maxf(0.0, _bounce_anim - delta * 4.0)
			var sq := sin(_bounce_anim * PI) * 0.35
			_cap.scale = Vector3(1.0 + sq, 1.0 - sq * 0.8, 1.0 + sq)
		else:
			_cap.scale = Vector3.ONE

	func _on_enter(body: Node3D) -> void:
		if body is BrambleController:
			(body as BrambleController).bounce(launch_velocity)
			_bounce_anim = 1.0
			AudioManager.play_sfx("flutter", 1.25)


class Waterfall extends Node3D:
	var width: float = 4.6
	var height: float = 9.0
	var tint: Color = Color(0.32, 0.82, 1.0)
	var _mat: StandardMaterial3D

	func _ready() -> void:
		var panel := MeshInstance3D.new()
		var qm := BoxMesh.new()
		qm.size = Vector3(width, height, 0.28)
		panel.mesh = qm
		_mat = TextureFactory.get_material("water", tint, Vector3(1.5, 2.5, 1.0), 0.12, 0.76, 0.25).duplicate() as StandardMaterial3D
		panel.material_override = _mat
		panel.position = Vector3(0, height * 0.5, 0)
		add_child(panel)

		# Splash mist particles at bottom
		var mist := CPUParticles3D.new()
		var pm := SphereMesh.new()
		pm.radius = 0.24; pm.height = 0.48
		mist.mesh = pm
		mist.amount = 14
		mist.lifetime = 0.9
		mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		mist.emission_box_extents = Vector3(width * 0.45, 0.2, 0.4)
		mist.direction = Vector3(0, 1, 0.35)
		mist.spread = 45.0
		mist.initial_velocity_min = 1.5
		mist.initial_velocity_max = 3.2
		mist.gravity = Vector3(0, -5.0, 0)
		mist.color = Color(0.92, 0.98, 1.0, 0.65)
		var mm := StandardMaterial3D.new()
		mm.albedo_color = Color(0.95, 0.99, 1.0, 0.55)
		mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mist.material_override = mm
		mist.position = Vector3(0, 0.2, 0.3)
		add_child(mist)

	func _process(delta: float) -> void:
		if _mat != null:
			_mat.uv1_offset.y -= delta * 1.45


class AmbientFX extends CPUParticles3D:
	static func create(parent: Node3D, style: String, extent: float = 28.0) -> AmbientFX:
		var fx := AmbientFX.new()
		var sm := SphereMesh.new()
		sm.radius = 0.14 if style != "leaves" else 0.22
		sm.height = sm.radius * (2.0 if style != "leaves" else 0.45)
		fx.mesh = sm
		fx.amount = 28
		fx.lifetime = 5.5
		fx.position = Vector3(0, 12.0 if style in ["snow", "leaves"] else 4.5, 0)
		fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		fx.emission_box_extents = Vector3(extent, 2.5 if style in ["snow", "leaves"] else 4.0, extent)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		match style:
			"snow":
				mat.albedo_color = Color(0.98, 0.99, 1.0, 0.85)
				fx.gravity = Vector3(0.4, -1.6, 0.2)
				fx.initial_velocity_max = 0.8
			"leaves":
				mat.albedo_color = Color(1.0, 0.62, 0.18, 0.90)
				fx.gravity = Vector3(0.8, -1.2, 0.4)
				fx.initial_velocity_max = 1.1
			"fireflies":
				mat.albedo_color = Color(0.75, 1.0, 0.35, 0.92)
				fx.gravity = Vector3(0, 0.2, 0)
				fx.initial_velocity_max = 0.9
				fx.spread = 180.0
			_:
				mat.albedo_color = Color(1.0, 0.96, 0.62, 0.75)
				fx.gravity = Vector3(0, 0.15, 0)
				fx.initial_velocity_max = 0.55
				fx.spread = 180.0
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fx.material_override = mat
		parent.add_child(fx)
		return fx


class CloudCluster extends Node3D:
	var drift_speed: float = 0.6
	var _base_x: float = 0.0

	func _ready() -> void:
		_base_x = position.x
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.98, 0.98, 1.0, 0.86)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.roughness = 0.95
		for info in [[Vector3(0, 0, 0), 2.6], [Vector3(-2.3, -0.35, 0.2), 1.9], [Vector3(2.3, -0.3, -0.15), 2.0], [Vector3(0.8, 0.7, 0.2), 1.8]]:
			var s := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = info[1]; sm.height = info[1] * 1.45
			s.mesh = sm
			s.material_override = mat
			s.position = info[0]
			add_child(s)

	func _process(delta: float) -> void:
		position.x += delta * drift_speed
		if position.x > _base_x + 28.0:
			position.x = _base_x - 28.0


class FlightPad extends Area3D:
	var _ring: MeshInstance3D

	func _ready() -> void:
		collision_layer = 8
		collision_mask = 2
		var col := CollisionShape3D.new()
		var cs := CylinderShape3D.new()
		cs.radius = 1.65; cs.height = 0.65
		col.shape = cs
		col.position = Vector3(0, 0.3, 0)
		add_child(col)

		var pad := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 1.6; cm.bottom_radius = 1.75; cm.height = 0.24
		pad.mesh = cm
		var pm := StandardMaterial3D.new()
		pm.albedo_color = Color(0.26, 0.80, 1.0)
		pm.emission_enabled = true
		pm.emission = Color(0.22, 0.78, 1.0)
		pm.emission_energy_multiplier = 1.25
		pad.material_override = pm
		pad.position = Vector3(0, 0.12, 0)
		add_child(pad)

		_ring = MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 1.22; tm.outer_radius = 1.48
		_ring.mesh = tm
		var rm := StandardMaterial3D.new()
		rm.albedo_color = Color(1.0, 0.92, 0.42)
		rm.emission_enabled = true
		rm.emission = Color(1.0, 0.84, 0.22)
		rm.emission_energy_multiplier = 1.5
		_ring.material_override = rm
		_ring.position = Vector3(0, 0.48, 0)
		add_child(_ring)
		body_entered.connect(_on_enter)

	func _process(delta: float) -> void:
		_ring.rotation.y += delta * 2.4
		_ring.position.y = 0.48 + sin(Time.get_ticks_msec() * 0.005) * 0.18

	func _on_enter(body: Node3D) -> void:
		if body is BrambleController:
			(body as BrambleController).launch_flight(14.5)


class NPCActor extends Area3D:
	signal talked_to(npc_id: String, npc_role: String)
	var npc_id: String = ""
	var npc_name: String = "Dugger"
	var npc_color: Color = Color(0.72, 0.56, 0.36)
	var npc_role: String = "dialogue"
	var secret_id: String = ""
	var player_near: bool = false
	var _marker: MeshInstance3D
	var _rig: Node3D
	var _target_player: Node3D = null
	var _name_lbl: Label3D

	func _ready() -> void:
		collision_layer = 8
		collision_mask = 2
		var col := CollisionShape3D.new()
		var sph := SphereShape3D.new()
		sph.radius = 2.8
		col.shape = sph
		col.position = Vector3(0, 1.0, 0)
		add_child(col)

		# Bespoke stylized 3D NPC model!
		_rig = NPCMeshes.build(npc_id, npc_role, npc_color)
		add_child(_rig)

		# Ground contact shadow
		var sh := MeshInstance3D.new()
		var scm := CylinderMesh.new()
		scm.top_radius = 0.78; scm.bottom_radius = 0.78; scm.height = 0.03
		sh.mesh = scm
		var smat := StandardMaterial3D.new()
		smat.albedo_color = Color(0.02, 0.04, 0.08, 0.38)
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sh.material_override = smat
		sh.position = Vector3(0, 0.03, 0)
		add_child(sh)

		_marker = MeshInstance3D.new()
		var ms := SphereMesh.new()
		ms.radius = 0.19; ms.height = 0.38
		_marker.mesh = ms
		var mm := StandardMaterial3D.new()
		mm.albedo_color = Color(1.0, 0.90, 0.25)
		mm.emission_enabled = true
		mm.emission = Color(1.0, 0.84, 0.20)
		mm.emission_energy_multiplier = 1.5
		_marker.material_override = mm
		_marker.position = Vector3(0, 2.72, 0)
		add_child(_marker)

		_name_lbl = Label3D.new()
		_name_lbl.text = npc_name
		_name_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_name_lbl.font_size = 34
		_name_lbl.outline_size = 8
		_name_lbl.modulate = Color(1.0, 0.96, 0.82)
		_name_lbl.position = Vector3(0, 3.16, 0)
		add_child(_name_lbl)

		body_entered.connect(func(b):
			if b is BrambleController:
				player_near = true
				_target_player = b
		)
		body_exited.connect(func(b):
			if b is BrambleController:
				player_near = false
				_target_player = null
		)

	func _process(delta: float) -> void:
		var t := Time.get_ticks_msec() * 0.004
		_marker.position.y = 2.72 + sin(t * 1.4) * 0.14
		if _rig != null:
			_rig.position.y = absf(sin(t * 0.7)) * 0.05
			if _target_player != null:
				var d := _target_player.global_position - global_position
				if d.length_squared() > 0.1:
					var desired_yaw := atan2(d.x, d.z)
					rotation.y = lerp_angle(rotation.y, desired_yaw, clampf(delta * 5.0, 0.0, 1.0))

	func interact() -> void:
		if not GameState.active_dialogue:
			emit_signal("talked_to", npc_id, npc_role)


class WorldPortal extends Area3D:
	signal portal_activated(target_zone: String, spawn_name: String)
	var target_zone: String = "whispering_spire"
	var spawn_name: String = "start"
	var label_text: String = ""
	var ring_color: Color = Color(0.32, 0.88, 1.0)
	var _ring: MeshInstance3D
	var _swirl: MeshInstance3D
	var _label3d: Label3D

	func _ready() -> void:
		collision_layer = 8
		collision_mask = 2
		var col := CollisionShape3D.new()
		var cs := CylinderShape3D.new()
		cs.radius = 1.95; cs.height = 2.8
		col.shape = cs
		col.position = Vector3(0, 1.3, 0)
		add_child(col)

		var base := MeshInstance3D.new()
		var bm := CylinderMesh.new()
		bm.top_radius = 2.2; bm.bottom_radius = 2.5; bm.height = 0.42
		base.mesh = bm
		base.material_override = TextureFactory.get_material("stone", Color(0.88, 0.90, 0.96), Vector3(1.8, 1.0, 1.8), 0.72)
		base.position = Vector3(0, 0.21, 0)
		add_child(base)

		# Sculpted stone archway pillars & top lintel beam framing the portal
		for sgn in [-1.0, 1.0]:
			var pil := MeshInstance3D.new()
			var pm := BoxMesh.new()
			pm.size = Vector3(0.65, 3.6, 0.65)
			pil.mesh = pm
			pil.material_override = TextureFactory.get_material("stone", Color(0.82, 0.84, 0.92), Vector3(1, 2, 1), 0.78)
			pil.position = Vector3(sgn * 2.05, 1.9, 0)
			add_child(pil)
		var lintel := MeshInstance3D.new()
		var lm := BoxMesh.new()
		lm.size = Vector3(5.0, 0.62, 0.82)
		lintel.mesh = lm
		lintel.material_override = TextureFactory.get_material("stone", Color(0.86, 0.88, 0.96), Vector3(2.5, 0.6, 0.8), 0.74)
		lintel.position = Vector3(0, 3.92, 0)
		add_child(lintel)

		_ring = MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 1.45; tm.outer_radius = 1.88
		_ring.mesh = tm
		_ring.rotation_degrees = Vector3(90, 0, 0)
		var rm := StandardMaterial3D.new()
		rm.albedo_color = ring_color
		rm.emission_enabled = true
		rm.emission = ring_color
		rm.emission_energy_multiplier = 1.5
		_ring.material_override = rm
		_ring.position = Vector3(0, 1.95, 0)
		add_child(_ring)

		_swirl = MeshInstance3D.new()
		var sm := CylinderMesh.new()
		sm.top_radius = 1.42; sm.bottom_radius = 1.42; sm.height = 0.08
		_swirl.mesh = sm
		_swirl.rotation_degrees = Vector3(90, 0, 0)
		var swm := StandardMaterial3D.new()
		swm.albedo_color = Color(ring_color.r, ring_color.g, ring_color.b, 0.36)
		swm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		swm.emission_enabled = true
		swm.emission = ring_color
		swm.emission_energy_multiplier = 1.1
		swm.cull_mode = BaseMaterial3D.CULL_DISABLED
		_swirl.material_override = swm
		_swirl.position = Vector3(0, 1.95, 0)
		add_child(_swirl)

		_label3d = Label3D.new()
		_label3d.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_label3d.font_size = 52
		_label3d.modulate = Color(1.0, 0.96, 0.80)
		_label3d.outline_size = 12
		_label3d.position = Vector3(0, 4.82, 0)
		add_child(_label3d)

		_refresh_label()
		GameState.stats_changed.connect(_refresh_label)
		body_entered.connect(_on_enter)

	var _last_label_text: String = ""

	func _refresh_label() -> void:
		var chk := GameState.can_enter_world(target_zone)
		var info: Dictionary = GameState.WORLD_INFO.get(target_zone, {})
		var title := label_text if label_text != "" else String(info.get("title", target_zone))
		var new_txt := title if bool(chk["ok"]) else (title + "\n" + String(chk["reason"]))
		if new_txt != _last_label_text:
			_last_label_text = new_txt
			_label3d.text = new_txt
			_label3d.modulate = Color(0.75, 1.0, 0.85) if bool(chk["ok"]) else Color(1.0, 0.68, 0.56)

	func _process(delta: float) -> void:
		# Rotate strictly around each mesh's local hole axis so portal never flips sideways!
		_ring.rotate_object_local(Vector3.UP, delta * 1.2)
		_swirl.rotate_object_local(Vector3.UP, -delta * 1.8)

	func _on_enter(body: Node3D) -> void:
		if not (body is BrambleController):
			return
		var chk := GameState.can_enter_world(target_zone)
		if bool(chk["ok"]):
			GameState.unlock_world(target_zone)
			AudioManager.play_sfx("portal")
			emit_signal("portal_activated", target_zone, spawn_name)
		else:
			AudioManager.play_sfx("quiz_bad")
			GameState.emit_signal("toast_requested", String(chk["reason"]), Color(1.0, 0.56, 0.42))


class WaterVolume extends Area3D:
	var surface_y: float = 0.0
	var toxic: bool = false
	var _surf_mat: StandardMaterial3D

	func _ready() -> void:
		collision_layer = 8
		collision_mask = 2
		body_entered.connect(_on_enter)
		body_exited.connect(_on_exit)

	func set_surface_material(m: StandardMaterial3D) -> void:
		_surf_mat = m

	func _process(delta: float) -> void:
		if _surf_mat != null:
			_surf_mat.uv1_offset.x += delta * 0.14
			_surf_mat.uv1_offset.y += delta * 0.08

	func _on_enter(body: Node3D) -> void:
		if body is BrambleController:
			(body as BrambleController).set_water_state(true, surface_y, toxic)

	func _on_exit(body: Node3D) -> void:
		if body is BrambleController:
			(body as BrambleController).set_water_state(false)


class IceZone extends Area3D:
	func _ready() -> void:
		collision_layer = 8
		collision_mask = 2
		body_entered.connect(func(b):
			if b is BrambleController: (b as BrambleController).on_ice = true
		)
		body_exited.connect(func(b):
			if b is BrambleController: (b as BrambleController).on_ice = false
		)


class GlimpBeacon extends Area3D:
	signal beacon_fired
	var active: bool = false
	var charges: int = 0
	var max_charges: int = 3
	var _orb_mat: StandardMaterial3D

	func _ready() -> void:
		collision_layer = 8
		collision_mask = 2 | 16
		var col := CollisionShape3D.new()
		var sph := SphereShape3D.new()
		sph.radius = 2.0
		col.shape = sph
		col.position = Vector3(0, 1.5, 0)
		add_child(col)

		var ped := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 1.0; cm.bottom_radius = 1.45; cm.height = 1.45
		ped.mesh = cm
		ped.material_override = TextureFactory.get_material("stone", Color(0.95, 0.88, 0.62), Vector3(1.5, 1.2, 1.5), 0.65)
		ped.position = Vector3(0, 0.72, 0)
		add_child(ped)

		var orb := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.78; sm.height = 1.56
		orb.mesh = sm
		_orb_mat = StandardMaterial3D.new()
		_orb_mat.albedo_color = Color(0.45, 0.45, 0.55)
		orb.material_override = _orb_mat
		orb.position = Vector3(0, 2.25, 0)
		add_child(orb)

	func activate_final_phase() -> void:
		active = true
		_orb_mat.albedo_color = Color(1.0, 0.90, 0.25)
		_orb_mat.emission_enabled = true
		_orb_mat.emission = Color(1.0, 0.82, 0.16)
		_orb_mat.emission_energy_multiplier = 2.2

	func on_seed_hit() -> void:
		_charge()

	func on_slam_hit() -> void:
		_charge()

	func _charge() -> void:
		if not active:
			return
		charges += 1
		AudioManager.play_sfx("glimp", 1.0 + float(charges) * 0.15)
		GameState.emit_signal("toast_requested", "Glimp Beacon charged! (%d/%d)" % [charges, max_charges], Color(1.0, 0.92, 0.34))
		if charges >= max_charges:
			active = false
			emit_signal("beacon_fired")
