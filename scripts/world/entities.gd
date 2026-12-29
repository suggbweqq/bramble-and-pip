class_name WorldEntities
extends Node
## Reusable world entity factories: PatrolEnemy, BreakableCrate, SlamSwitch, FlightPad, NPCActor, WorldPortal, WaterVolume, GlimpBeacon.


class PatrolEnemy extends CharacterBody3D:
	var origin: Vector3 = Vector3.ZERO
	var patrol_radius: float = 4.0
	var speed: float = 3.6
	var hp: int = 2
	var _t: float = 0.0
	var _body_mat: StandardMaterial3D
	var _flash_t: float = 0.0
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

		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.65
		sm.height = 1.25
		mi.mesh = sm
		_body_mat = StandardMaterial3D.new()
		_body_mat.albedo_color = Color(0.54, 0.20, 0.72)
		_body_mat.roughness = 0.45
		mi.material_override = _body_mat
		mi.position = Vector3(0, 0.65, 0)
		add_child(mi)

		# Glowing angry eyes + spikes
		for sgn in [-1.0, 1.0]:
			var eye := MeshInstance3D.new()
			var es := SphereMesh.new()
			es.radius = 0.12
			es.height = 0.24
			eye.mesh = es
			var em := StandardMaterial3D.new()
			em.albedo_color = Color(1.0, 0.88, 0.20)
			em.emission_enabled = true
			em.emission = Color(1.0, 0.78, 0.12)
			eye.material_override = em
			eye.position = Vector3(sgn * 0.24, 0.84, 0.56)
			add_child(eye)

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
		if _flash_t > 0.0:
			_flash_t -= delta
			_body_mat.emission_enabled = true
			_body_mat.emission = Color(1.0, 0.3, 0.3)
		else:
			_body_mat.emission_enabled = false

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
			p.bounce(11.5)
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
		_flash_t = 0.22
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
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.68, 0.44, 0.20)
		mat.roughness = 0.85
		mi.material_override = mat
		mi.position = Vector3(0, 0.7, 0)
		add_child(mi)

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
	var _cap_mat: StandardMaterial3D

	func _ready() -> void:
		collision_layer = 8
		collision_mask = 2 | 16
		if GameState.is_collected("shard", zone_id, shard_id):
			activated = true

		var col := CollisionShape3D.new()
		var cs := CylinderShape3D.new()
		cs.radius = 1.25
		cs.height = 0.65
		col.shape = cs
		col.position = Vector3(0, 0.3, 0)
		add_child(col)

		var base := MeshInstance3D.new()
		var bm := CylinderMesh.new()
		bm.top_radius = 1.25
		bm.bottom_radius = 1.35
		bm.height = 0.25
		base.mesh = bm
		var bmat := StandardMaterial3D.new()
		bmat.albedo_color = Color(0.32, 0.36, 0.42)
		base.material_override = bmat
		base.position = Vector3(0, 0.12, 0)
		add_child(base)

		var cap := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.92
		cm.bottom_radius = 0.96
		cm.height = 0.32
		cap.mesh = cm
		_cap_mat = StandardMaterial3D.new()
		_cap_mat.albedo_color = Color(0.24, 0.92, 0.42) if activated else Color(1.0, 0.34, 0.28)
		_cap_mat.emission_enabled = true
		_cap_mat.emission = _cap_mat.albedo_color
		_cap_mat.emission_energy_multiplier = 0.7
		cap.material_override = _cap_mat
		cap.position = Vector3(0, 0.28, 0)
		add_child(cap)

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

	func on_seed_hit() -> void:
		if not activated:
			_trigger()

	func _trigger() -> void:
		activated = true
		_cap_mat.albedo_color = Color(0.24, 0.92, 0.42)
		_cap_mat.emission = _cap_mat.albedo_color
		AudioManager.play_sfx("portal")
		GameState.emit_signal("toast_requested", "Switch pressed! A Star Shard appeared!", Color(1.0, 0.88, 0.28))
		CollectibleItem.spawn(get_parent() as Node3D, "shard", zone_id, shard_id, target_shard_pos, shard_label)


class FlightPad extends Area3D:
	var _ring: MeshInstance3D

	func _ready() -> void:
		collision_layer = 8
		collision_mask = 2
		var col := CollisionShape3D.new()
		var cs := CylinderShape3D.new()
		cs.radius = 1.6
		cs.height = 0.6
		col.shape = cs
		col.position = Vector3(0, 0.3, 0)
		add_child(col)

		var pad := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 1.55
		cm.bottom_radius = 1.65
		cm.height = 0.22
		pad.mesh = cm
		var pm := StandardMaterial3D.new()
		pm.albedo_color = Color(0.28, 0.78, 1.0)
		pm.emission_enabled = true
		pm.emission = Color(0.24, 0.76, 1.0)
		pm.emission_energy_multiplier = 1.15
		pad.material_override = pm
		pad.position = Vector3(0, 0.12, 0)
		add_child(pad)

		_ring = MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 1.2
		tm.outer_radius = 1.45
		_ring.mesh = tm
		var rm := StandardMaterial3D.new()
		rm.albedo_color = Color(1.0, 0.92, 0.42)
		rm.emission_enabled = true
		rm.emission = Color(1.0, 0.84, 0.22)
		rm.emission_energy_multiplier = 1.4
		_ring.material_override = rm
		_ring.position = Vector3(0, 0.45, 0)
		add_child(_ring)

		body_entered.connect(_on_enter)

	func _process(delta: float) -> void:
		_ring.rotation.y += delta * 2.2
		_ring.position.y = 0.45 + sin(Time.get_ticks_msec() * 0.005) * 0.16

	func _on_enter(body: Node3D) -> void:
		if body is BrambleController:
			(body as BrambleController).launch_flight(14.0)


class NPCActor extends Area3D:
	signal talked_to(npc_id: String, npc_role: String)
	var npc_id: String = ""
	var npc_name: String = "Dugger"
	var npc_color: Color = Color(0.72, 0.56, 0.36)
	var npc_role: String = "dialogue" # dialogue, clara_secret, thornwick_beetle, thornwick_cloud
	var secret_id: String = ""
	var player_near: bool = false
	var _marker: MeshInstance3D

	func _ready() -> void:
		collision_layer = 8
		collision_mask = 2
		var col := CollisionShape3D.new()
		var sph := SphereShape3D.new()
		sph.radius = 2.6
		col.shape = sph
		col.position = Vector3(0, 1.0, 0)
		add_child(col)

		var body := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		cap.radius = 0.44
		cap.height = 1.25
		body.mesh = cap
		var mat := StandardMaterial3D.new()
		mat.albedo_color = npc_color
		body.material_override = mat
		body.position = Vector3(0, 0.72, 0)
		add_child(body)

		var hat := MeshInstance3D.new()
		var hm := CylinderMesh.new()
		hm.top_radius = 0.08
		hm.bottom_radius = 0.52
		hm.height = 0.46
		hat.mesh = hm
		var hmat := StandardMaterial3D.new()
		hmat.albedo_color = npc_color.darkened(0.28)
		hat.material_override = hmat
		hat.position = Vector3(0, 1.56, 0)
		add_child(hat)

		_marker = MeshInstance3D.new()
		var ms := SphereMesh.new()
		ms.radius = 0.22
		ms.height = 0.44
		_marker.mesh = ms
		var mm := StandardMaterial3D.new()
		mm.albedo_color = Color(1.0, 0.90, 0.25)
		mm.emission_enabled = true
		mm.emission = Color(1.0, 0.84, 0.20)
		mm.emission_energy_multiplier = 1.4
		_marker.material_override = mm
		_marker.position = Vector3(0, 2.35, 0)
		add_child(_marker)

		body_entered.connect(func(b):
			if b is BrambleController:
				player_near = true
		)
		body_exited.connect(func(b):
			if b is BrambleController:
				player_near = false
		)

	func _process(_delta: float) -> void:
		_marker.position.y = 2.35 + sin(Time.get_ticks_msec() * 0.005) * 0.14
		_marker.visible = true

	func interact() -> void:
		emit_signal("talked_to", npc_id, npc_role)


class WorldPortal extends Area3D:
	signal portal_activated(target_zone: String, spawn_name: String)
	var target_zone: String = "whispering_spire"
	var spawn_name: String = "start"
	var label_text: String = ""
	var ring_color: Color = Color(0.32, 0.88, 1.0)
	var _ring: MeshInstance3D
	var _locked_mesh: MeshInstance3D
	var _label3d: Label3D

	func _ready() -> void:
		collision_layer = 8
		collision_mask = 2
		var col := CollisionShape3D.new()
		var cs := CylinderShape3D.new()
		cs.radius = 1.9
		cs.height = 2.8
		col.shape = cs
		col.position = Vector3(0, 1.3, 0)
		add_child(col)

		var base := MeshInstance3D.new()
		var bm := CylinderMesh.new()
		bm.top_radius = 2.1
		bm.bottom_radius = 2.35
		bm.height = 0.36
		base.mesh = bm
		var bmat := StandardMaterial3D.new()
		bmat.albedo_color = Color(0.32, 0.34, 0.42)
		base.material_override = bmat
		base.position = Vector3(0, 0.18, 0)
		add_child(base)

		_ring = MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 1.45
		tm.outer_radius = 1.85
		_ring.mesh = tm
		_ring.rotation_degrees = Vector3(90, 0, 0)
		var rm := StandardMaterial3D.new()
		rm.albedo_color = ring_color
		rm.emission_enabled = true
		rm.emission = ring_color
		rm.emission_energy_multiplier = 1.4
		_ring.material_override = rm
		_ring.position = Vector3(0, 1.85, 0)
		add_child(_ring)

		_label3d = Label3D.new()
		_label3d.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_label3d.font_size = 38
		_label3d.modulate = Color(1.0, 0.96, 0.80)
		_label3d.outline_size = 8
		_label3d.position = Vector3(0, 4.15, 0)
		add_child(_label3d)

		_refresh_label()
		body_entered.connect(_on_enter)

	func _refresh_label() -> void:
		var chk := GameState.can_enter_world(target_zone)
		var info: Dictionary = GameState.WORLD_INFO.get(target_zone, {})
		var title := label_text if label_text != "" else String(info.get("title", target_zone))
		if bool(chk["ok"]):
			_label3d.text = title
			_label3d.modulate = Color(0.75, 1.0, 0.85)
		else:
			_label3d.text = title + "\n" + String(chk["reason"])
			_label3d.modulate = Color(1.0, 0.68, 0.56)

	func _process(delta: float) -> void:
		_ring.rotation.y += delta * 1.15
		_refresh_label()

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

	func _ready() -> void:
		collision_layer = 8
		collision_mask = 2
		body_entered.connect(_on_enter)
		body_exited.connect(_on_exit)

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
		cm.top_radius = 1.0
		cm.bottom_radius = 1.4
		cm.height = 1.4
		ped.mesh = cm
		var pm := StandardMaterial3D.new()
		pm.albedo_color = Color(0.92, 0.84, 0.56)
		ped.material_override = pm
		ped.position = Vector3(0, 0.7, 0)
		add_child(ped)

		var orb := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.75
		sm.height = 1.5
		orb.mesh = sm
		_orb_mat = StandardMaterial3D.new()
		_orb_mat.albedo_color = Color(0.45, 0.45, 0.55)
		orb.material_override = _orb_mat
		orb.position = Vector3(0, 2.2, 0)
		add_child(orb)

	func activate_final_phase() -> void:
		active = true
		_orb_mat.albedo_color = Color(1.0, 0.90, 0.25)
		_orb_mat.emission_enabled = true
		_orb_mat.emission = Color(1.0, 0.82, 0.16)
		_orb_mat.emission_energy_multiplier = 2.0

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
