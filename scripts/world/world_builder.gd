class_name WorldBuilder
extends Node
## Builds all 8 original stylized 3D zones procedurally with terrain, props, lighting, water, NPCs, collectibles, and portals.

const GLIMP_COLORS := ["Azure", "Emerald", "Ruby", "Amber", "Violet"]


static func build_zone(root: Node3D, zone_id: String, boss_cb: Callable = Callable(), portal_cb: Callable = Callable(), npc_cb: Callable = Callable()) -> Dictionary:
	var result := {
		"spawns": {"start": Vector3(0, 2.2, 0)},
		"boss": null,
		"beacon": null,
		"npcs": [],
		"portals": []
	}

	match zone_id:
		"clover_valley":
			_setup_env(root, Color(0.42, 0.76, 1.0), Color(0.76, 0.90, 1.0), Color(1.0, 0.97, 0.88), 1.25, 0.004)
			_build_clover_valley(root, result, portal_cb, npc_cb)
		"whispering_spire":
			_setup_env(root, Color(0.32, 0.44, 0.68), Color(0.46, 0.56, 0.78), Color(1.0, 0.92, 0.76), 1.15, 0.006)
			_build_whispering_spire(root, result, portal_cb, npc_cb)
		"sunlit_cove":
			_setup_env(root, Color(0.30, 0.74, 1.0), Color(0.68, 0.92, 1.0), Color(1.0, 0.96, 0.82), 1.35, 0.003)
			_build_sunlit_cove(root, result, portal_cb, npc_cb)
		"mossfang_marsh":
			_setup_env(root, Color(0.24, 0.42, 0.34), Color(0.34, 0.52, 0.38), Color(0.84, 1.0, 0.80), 0.95, 0.011)
			_build_mossfang_marsh(root, result, portal_cb, npc_cb)
		"frostbell_peak":
			_setup_env(root, Color(0.54, 0.78, 0.98), Color(0.84, 0.92, 1.0), Color(0.95, 0.98, 1.0), 1.20, 0.006)
			_build_frostbell_peak(root, result, portal_cb, npc_cb)
		"skyroot_canopy":
			_setup_env(root, Color(0.95, 0.66, 0.38), Color(0.98, 0.80, 0.54), Color(1.0, 0.88, 0.66), 1.28, 0.004)
			_build_skyroot_canopy(root, result, portal_cb, npc_cb)
		"quiz_tower":
			_setup_env(root, Color(0.22, 0.14, 0.34), Color(0.34, 0.20, 0.48), Color(1.0, 0.86, 0.68), 1.05, 0.008)
			_build_quiz_tower(root, result, portal_cb, npc_cb)
		"spire_rooftop":
			_setup_env(root, Color(0.14, 0.10, 0.28), Color(0.34, 0.20, 0.50), Color(0.92, 0.82, 1.0), 1.15, 0.007)
			_build_spire_rooftop(root, result, boss_cb, npc_cb)
		_:
			_setup_env(root, Color(0.42, 0.76, 1.0), Color(0.76, 0.90, 1.0), Color(1.0, 0.97, 0.88), 1.25, 0.004)
			_build_clover_valley(root, result, portal_cb, npc_cb)
	return result


static func _setup_env(root: Node3D, sky_top: Color, sky_hor: Color, sun_col: Color, sun_e: float, fog_dens: float) -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var smat := ProceduralSkyMaterial.new()
	smat.sky_top_color = sky_top
	smat.sky_horizon_color = sky_hor
	smat.ground_horizon_color = sky_hor.darkened(0.18)
	smat.ground_bottom_color = sky_top.darkened(0.45)
	sky.sky_material = smat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = sky_hor
	env.ambient_light_energy = 0.52
	env.fog_enabled = true
	env.fog_light_color = sky_hor
	env.fog_density = fog_dens
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	root.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.light_color = sun_col
	sun.light_energy = sun_e
	sun.rotation_degrees = Vector3(-46, 38, 0)
	sun.shadow_enabled = true
	root.add_child(sun)


static func _mat(col: Color, rough: float = 0.82, alpha: float = 1.0, emit_e: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.roughness = rough
	if alpha < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emit_e > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = emit_e
	return m


static func _add_box(root: Node3D, pos: Vector3, size: Vector3, col: Color, rot_deg: Vector3 = Vector3.ZERO, rough: float = 0.85) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	sb.position = pos
	sb.rotation_degrees = rot_deg
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	sb.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _mat(col, rough)
	sb.add_child(mi)
	root.add_child(sb)
	return sb


static func _add_cyl(root: Node3D, pos: Vector3, r_top: float, r_bot: float, h: float, col: Color, rough: float = 0.85) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	sb.position = pos
	var cs := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = maxf(r_top, r_bot)
	cy.height = h
	cs.shape = cy
	sb.add_child(cs)
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	cm.radial_segments = 16
	mi.mesh = cm
	mi.material_override = _mat(col, rough)
	sb.add_child(mi)
	root.add_child(sb)
	return sb


static func _add_tree(root: Node3D, pos: Vector3, trunk_col: Color, leaf_col: Color, h: float = 4.2, style: String = "round") -> void:
	var t := Node3D.new()
	t.position = pos
	var trunk := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.25
	tm.bottom_radius = 0.42
	tm.height = h
	trunk.mesh = tm
	trunk.material_override = _mat(trunk_col, 0.9)
	trunk.position = Vector3(0, h * 0.5, 0)
	t.add_child(trunk)

	if style == "pine":
		for i in range(3):
			var cone := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.1
			cm.bottom_radius = 2.0 - i * 0.48
			cm.height = 2.2
			cone.mesh = cm
			cone.material_override = _mat(leaf_col.lightened(i * 0.08), 0.85)
			cone.position = Vector3(0, h * 0.65 + i * 1.4, 0)
			t.add_child(cone)
	else:
		var crown := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 2.0 if style == "round" else 2.6
		sm.height = 3.2 if style == "round" else 1.4
		crown.mesh = sm
		crown.material_override = _mat(leaf_col, 0.8)
		crown.position = Vector3(0, h + 0.5, 0)
		t.add_child(crown)
	root.add_child(t)


static func _add_water(root: Node3D, pos: Vector3, size: Vector3, col: Color, toxic: bool = false) -> void:
	var wv := WorldEntities.WaterVolume.new()
	wv.position = pos
	wv.surface_y = pos.y + size.y * 0.5
	wv.toxic = toxic
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	wv.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(size.x, 0.12, size.z)
	mi.mesh = bm
	mi.material_override = _mat(col, 0.18, 0.68, 0.25 if toxic else 0.05)
	mi.position = Vector3(0, size.y * 0.5 - 0.06, 0)
	wv.add_child(mi)
	root.add_child(wv)


static func _add_ice(root: Node3D, pos: Vector3, size: Vector3, rot_deg: Vector3 = Vector3.ZERO) -> void:
	_add_box(root, pos, size, Color(0.68, 0.88, 0.99), rot_deg, 0.12)
	var iz := WorldEntities.IceZone.new()
	iz.position = pos + Vector3(0, size.y * 0.5 + 0.6, 0)
	iz.rotation_degrees = rot_deg
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(size.x, 1.4, size.z)
	cs.shape = bs
	iz.add_child(cs)
	root.add_child(iz)


static func _add_npc(root: Node3D, result: Dictionary, id: String, name_s: String, pos: Vector3, col: Color, role: String, secret_id: String, cb: Callable) -> void:
	var npc := WorldEntities.NPCActor.new()
	npc.npc_id = id
	npc.npc_name = name_s
	npc.npc_color = col
	npc.npc_role = role
	npc.secret_id = secret_id
	npc.position = pos
	if cb.is_valid():
		npc.talked_to.connect(cb)
	root.add_child(npc)
	result["npcs"].append(npc)


static func _add_portal(root: Node3D, result: Dictionary, pos: Vector3, target: String, spawn: String, col: Color, cb: Callable, label: String = "") -> void:
	var p := WorldEntities.WorldPortal.new()
	p.position = pos
	p.target_zone = target
	p.spawn_name = spawn
	p.ring_color = col
	p.label_text = label
	if cb.is_valid():
		p.portal_activated.connect(cb)
	root.add_child(p)
	result["portals"].append(p)


static func _add_chime_line(root: Node3D, zone_id: String, start_pos: Vector3, step: Vector3, count: int, prefix: String) -> void:
	for i in range(count):
		CollectibleItem.spawn(root, "chime", zone_id, "%s_%d" % [prefix, i], start_pos + step * float(i))


static func _add_enemy(root: Node3D, pos: Vector3, rad: float = 4.0, spd: float = 3.6) -> void:
	var e := WorldEntities.PatrolEnemy.new()
	e.position = pos
	e.patrol_radius = rad
	e.speed = spd
	root.add_child(e)


static func _add_crate(root: Node3D, pos: Vector3, reward: String, zone_id: String, item_id: String) -> void:
	var c := WorldEntities.BreakableCrate.new()
	c.position = pos
	c.reward_kind = reward
	c.zone_id = zone_id
	c.item_id = item_id
	root.add_child(c)


static func _add_switch(root: Node3D, pos: Vector3, zone_id: String, shard_id: String, shard_pos: Vector3, label: String) -> void:
	var s := WorldEntities.SlamSwitch.new()
	s.position = pos
	s.zone_id = zone_id
	s.shard_id = shard_id
	s.target_shard_pos = shard_pos
	s.shard_label = label
	root.add_child(s)


static func _add_flight_pad(root: Node3D, pos: Vector3) -> void:
	var fp := WorldEntities.FlightPad.new()
	fp.position = pos
	root.add_child(fp)


# -------------------------------------------------------------------------
# 1. CLOVER VALLEY (Starter Meadow)
# -------------------------------------------------------------------------
static func _build_clover_valley(root: Node3D, result: Dictionary, portal_cb: Callable, npc_cb: Callable) -> void:
	result["spawns"]["start"] = Vector3(0, 1.5, 16)
	# Rolling central meadow
	_add_cyl(root, Vector3(0, -1, 0), 32, 35, 2.0, Color(0.28, 0.72, 0.30))
	# Bramble's cozy cottage
	_add_box(root, Vector3(-11, 2.4, 14), Vector3(6.2, 4.8, 5.6), Color(0.84, 0.62, 0.38))
	_add_cyl(root, Vector3(-11, 6.2, 14), 0.4, 5.0, 3.0, Color(0.76, 0.28, 0.22))
	# Stepping meadow plateau (steep slope teaches Strut Mode!)
	_add_box(root, Vector3(0, 2.4, -4), Vector3(14, 4.8, 12), Color(0.32, 0.68, 0.32))
	_add_box(root, Vector3(0, 1.2, 6), Vector3(6.0, 1.0, 11.0), Color(0.64, 0.56, 0.38), Vector3(24, 0, 0))
	# Floating training platforms
	_add_box(root, Vector3(13, 2.0, 6), Vector3(5.0, 0.8, 5.0), Color(0.56, 0.76, 0.32))
	_add_box(root, Vector3(17, 4.0, -2), Vector3(5.0, 0.8, 5.0), Color(0.56, 0.76, 0.32))
	_add_box(root, Vector3(11, 6.2, -9), Vector3(5.0, 0.8, 5.0), Color(0.88, 0.76, 0.42))
	# Spiral ramp bridge leading to Spire gate
	_add_box(root, Vector3(0, 5.6, -15), Vector3(8.5, 1.2, 12.0), Color(0.62, 0.60, 0.58))
	_add_box(root, Vector3(-14, 1.5, -6), Vector3(7.0, 3.0, 7.0), Color(0.42, 0.68, 0.34))
	# Pond to practice swimming
	_add_box(root, Vector3(14, -2.1, 14), Vector3(11, 1.0, 9), Color(0.56, 0.46, 0.30))
	_add_water(root, Vector3(14, -0.8, 14), Vector3(11, 2.0, 9), Color(0.20, 0.68, 0.96))

	# Trees
	for tp in [Vector3(-19,0,4), Vector3(-20,0,-12), Vector3(22,0,4), Vector3(20,0,-15), Vector3(-12,0,22), Vector3(9,0,22)]:
		_add_tree(root, tp, Color(0.44, 0.28, 0.16), Color(0.22, 0.62, 0.26), randf_range(3.8, 5.2))

	# NPCs
	_add_npc(root, result, "dugger_meadow", "Dugger", Vector3(-3.5, 0.0, 12.5), Color(0.68, 0.54, 0.36), "dialogue", "", npc_cb)

	# Collectibles (3 Star Shards, 15 Sun Chimes, 1 Hollow Berry, 1 Coin)
	CollectibleItem.spawn(root, "shard", "clover_valley", "s_ridge", Vector3(0, 6.2, -4), "Meadow Ridge Shard!")
	CollectibleItem.spawn(root, "shard", "clover_valley", "s_hops", Vector3(11, 7.8, -9), "Hopping Hill Shard!")
	_add_switch(root, Vector3(-14, 3.0, -6), "clover_valley", "s_switch", Vector3(-8, 6.5, -14), "Ground Slam Shard!")
	_add_chime_line(root, "clover_valley", Vector3(0, 1.6, 11), Vector3(0, 1.0, -2.4), 5, "ramp")
	_add_chime_line(root, "clover_valley", Vector3(13, 3.6, 6), Vector3(2.0, 1.1, -3.5), 4, "hops")
	_add_chime_line(root, "clover_valley", Vector3(-11, 1.4, 8), Vector3(2.2, 0.0, -2.5), 6, "yard")
	CollectibleItem.spawn(root, "hollow", "clover_valley", "h1", Vector3(14, 0.9, 14))
	CollectibleItem.spawn(root, "seeds", "clover_valley", "sd1", Vector3(-5, 1.1, 4))
	CollectibleItem.spawn(root, "wind", "clover_valley", "w1", Vector3(6, 1.1, 8))
	CollectibleItem.spawn(root, "aegis", "clover_valley", "a1", Vector3(-6, 5.8, -4))

	# Enemies & Crates
	_add_enemy(root, Vector3(6, 0.2, 1), 3.6, 3.0)
	_add_enemy(root, Vector3(-9, 0.2, -2), 3.2, 3.2)
	_add_crate(root, Vector3(8, 0.0, 11), "seeds", "", "")
	_add_crate(root, Vector3(-7, 0.0, 14), "aegis", "", "")

	# Portal to Whispering Spire Hub
	_add_portal(root, result, Vector3(0, 6.2, -19), "whispering_spire", "start", Color(0.76, 0.42, 1.0), portal_cb, "Whispering Spire")


# -------------------------------------------------------------------------
# 2. WHISPERING SPIRE (Central Hub World)
# -------------------------------------------------------------------------
static func _build_whispering_spire(root: Node3D, result: Dictionary, portal_cb: Callable, npc_cb: Callable) -> void:
	result["spawns"]["start"] = Vector3(0, 1.5, 19)
	# Courtyard floor
	_add_cyl(root, Vector3(0, -1, 0), 34, 37, 2.0, Color(0.46, 0.48, 0.56))
	# Decorative mossy ring & tower pillar center
	_add_cyl(root, Vector3(0, 0.05, 0), 10, 11, 0.4, Color(0.32, 0.62, 0.36))
	# Central Whispering Spire monument
	_add_cyl(root, Vector3(0, 7.0, 0), 3.0, 4.6, 14.0, Color(0.36, 0.34, 0.46))
	_add_cyl(root, Vector3(0, 15.5, 0), 0.3, 3.8, 4.2, Color(0.54, 0.24, 0.72))
	# Grand upper terrace for Quiz Tower
	_add_box(root, Vector3(0, 6.0, -24), Vector3(16, 12.0, 14), Color(0.38, 0.36, 0.48))
	_add_box(root, Vector3(0, 3.2, -12), Vector3(6.5, 1.0, 14.0), Color(0.54, 0.50, 0.62), Vector3(26, 0, 0))
	# High side ledge (Strut / double jump bonus shard!)
	_add_box(root, Vector3(18, 4.2, 6), Vector3(7.0, 0.9, 7.0), Color(0.56, 0.54, 0.64))
	_add_box(root, Vector3(13, 2.0, 12), Vector3(5.0, 0.9, 5.0), Color(0.56, 0.54, 0.64))

	# NPCs
	_add_npc(root, result, "dugger_hub", "Dugger", Vector3(-4.5, 0.0, 15.0), Color(0.68, 0.54, 0.36), "dialogue", "", npc_cb)

	# 4 Themed World Portals + Return + Quiz Tower!
	_add_portal(root, result, Vector3(-16, 0.0, 10), "sunlit_cove", "start", Color(0.24, 0.84, 1.0), portal_cb)
	_add_portal(root, result, Vector3(-16, 0.0, -10), "mossfang_marsh", "start", Color(0.32, 0.94, 0.46), portal_cb)
	_add_portal(root, result, Vector3(16, 0.0, -10), "frostbell_peak", "start", Color(0.76, 0.92, 1.0), portal_cb)
	_add_portal(root, result, Vector3(16, 0.0, 10), "skyroot_canopy", "start", Color(1.0, 0.64, 0.24), portal_cb)
	_add_portal(root, result, Vector3(0, 12.0, -26), "quiz_tower", "start", Color(0.96, 0.32, 0.88), portal_cb, "Vexa's Quiz Tower")
	_add_portal(root, result, Vector3(0, 0.0, 25), "clover_valley", "start", Color(0.46, 0.92, 0.44), portal_cb, "Clover Valley")

	# Hub collectibles (2 Star Shards + 15 Sun Chimes + Hollow Berry + Supplies)
	CollectibleItem.spawn(root, "shard", "whispering_spire", "s_high", Vector3(18, 6.2, 6), "Spire Balcony Shard!")
	_add_switch(root, Vector3(-8, 0.0, -16), "whispering_spire", "s_switch", Vector3(0, 1.9, 10), "Spire Switch Shard!")
	_add_chime_line(root, "whispering_spire", Vector3(-10, 1.4, 8), Vector3(0, 0, -4.0), 5, "w")
	_add_chime_line(root, "whispering_spire", Vector3(10, 1.4, 8), Vector3(0, 0, -4.0), 5, "e")
	_add_chime_line(root, "whispering_spire", Vector3(0, 1.5, -5), Vector3(0, 2.2, -3.5), 5, "stairs")
	CollectibleItem.spawn(root, "hollow", "whispering_spire", "h1", Vector3(-20, 1.2, 0))
	CollectibleItem.spawn(root, "seeds", "whispering_spire", "sd1", Vector3(6, 1.2, 16))
	CollectibleItem.spawn(root, "wind", "whispering_spire", "w1", Vector3(-6, 1.2, 16))
	CollectibleItem.spawn(root, "aegis", "whispering_spire", "a1", Vector3(0, 13.4, -20))


# -------------------------------------------------------------------------
# 3. SUNLIT COVE (Beach, Lighthouse, Ocean Swimming & Flight Pad)
# -------------------------------------------------------------------------
static func _build_sunlit_cove(root: Node3D, result: Dictionary, portal_cb: Callable, npc_cb: Callable) -> void:
	result["spawns"]["start"] = Vector3(0, 1.6, 18)
	# Ocean bed & turquoise water
	_add_box(root, Vector3(0, -4.5, 0), Vector3(95, 1.0, 95), Color(0.76, 0.66, 0.42))
	_add_water(root, Vector3(0, -1.8, 0), Vector3(95, 3.0, 95), Color(0.12, 0.72, 0.96))
	# Main sandy island
	_add_cyl(root, Vector3(0, -0.8, 12), 18, 22, 2.4, Color(0.95, 0.84, 0.56))
	# Lighthouse rock island
	_add_cyl(root, Vector3(18, 0.6, -14), 11, 14, 5.2, Color(0.56, 0.54, 0.50))
	_add_cyl(root, Vector3(18, 8.6, -14), 2.2, 3.2, 12.0, Color(0.96, 0.95, 0.92))
	_add_cyl(root, Vector3(18, 15.2, -14), 2.6, 2.6, 1.6, Color(0.88, 0.24, 0.22))
	# Floating cloud platform for flight ring shard
	_add_box(root, Vector3(0, 13.0, -4), Vector3(9, 1.2, 9), Color(0.96, 0.98, 1.0))
	# Wooden pier + pirate cove isle
	_add_box(root, Vector3(-16, 0.5, -10), Vector3(12, 1.0, 12), Color(0.90, 0.78, 0.50))
	_add_box(root, Vector3(-8, 0.6, 0), Vector3(4.5, 0.4, 15.0), Color(0.56, 0.36, 0.18), Vector3(0, 32, 0))
	_add_box(root, Vector3(10, 0.8, -1), Vector3(4.5, 0.4, 16.0), Color(0.56, 0.36, 0.18), Vector3(0, -28, 0))
	# High arch platform
	_add_box(root, Vector3(0, 5.5, -24), Vector3(12, 1.4, 10), Color(0.88, 0.76, 0.48))

	for tp in [Vector3(-12, 0.4, 12), Vector3(10, 0.4, 16), Vector3(-18, 1.0, -13), Vector3(22, 3.2, -10)]:
		_add_tree(root, tp, Color(0.54, 0.36, 0.18), Color(0.26, 0.76, 0.32), 5.2, "palm")

	_add_flight_pad(root, Vector3(14, 3.2, -10))
	_add_npc(root, result, "dugger_cove", "Dugger", Vector3(-4, 0.4, 16), Color(0.68, 0.54, 0.36), "dialogue", "", npc_cb)
	_add_npc(root, result, "clara_cove", "Clara", Vector3(-17, 1.0, -9), Color(0.46, 0.86, 0.68), "clara_secret", "turnip", npc_cb)
	_add_portal(root, result, Vector3(0, 0.4, 24), "whispering_spire", "start", Color(0.76, 0.42, 1.0), portal_cb, "Back to Spire")

	# 5 Star Shards + 5 Glimps (=6th!) + 30 Sun Chimes
	CollectibleItem.spawn(root, "shard", "sunlit_cove", "s_dock", Vector3(18, 4.6, -14), "Lighthouse Base Shard!")
	CollectibleItem.spawn(root, "shard", "sunlit_cove", "s_sky", Vector3(0, 15.0, -4), "Sky Cloud Shard!")
	CollectibleItem.spawn(root, "shard", "sunlit_cove", "s_cove", Vector3(-16, 2.6, -12), "Pirate Isle Shard!")
	CollectibleItem.spawn(root, "shard", "sunlit_cove", "s_deep", Vector3(0, -3.0, -10), "Sunken Treasure Shard!")
	_add_switch(root, Vector3(0, 6.2, -24), "sunlit_cove", "s_switch", Vector3(0, 8.2, -24), "Cliff Switch Shard!")
	var g_pos := [Vector3(9, 1.8, 12), Vector3(-14, 2.2, -6), Vector3(18, 4.6, -20), Vector3(0, 14.8, -1), Vector3(-4, 7.6, -24)]
	for i in range(5):
		CollectibleItem.spawn(root, "glimp", "sunlit_cove", "g%d" % i, g_pos[i], GLIMP_COLORS[i])
	_add_chime_line(root, "sunlit_cove", Vector3(-9, 1.8, 10), Vector3(3.0, 0.0, 0.0), 6, "beach")
	_add_chime_line(root, "sunlit_cove", Vector3(-11, 2.0, 4), Vector3(-1.2, 0.0, -2.5), 6, "pier")
	_add_chime_line(root, "sunlit_cove", Vector3(4, 1.8, 4), Vector3(2.2, 0.2, -2.2), 6, "east")
	_add_chime_line(root, "sunlit_cove", Vector3(-4, 1.0, -10), Vector3(2.0, 0.0, 0.0), 6, "lagoon")
	_add_chime_line(root, "sunlit_cove", Vector3(-5, 7.5, -24), Vector3(2.0, 0.0, 0.0), 6, "arch")
	CollectibleItem.spawn(root, "hollow", "sunlit_cove", "h1", Vector3(18, 17.2, -14))
	CollectibleItem.spawn(root, "coin", "sunlit_cove", "c1", Vector3(-18, 2.2, -15))
	CollectibleItem.spawn(root, "wind", "sunlit_cove", "w1", Vector3(12, 4.4, -10))
	CollectibleItem.spawn(root, "wind", "sunlit_cove", "w2", Vector3(16, 4.4, -8))
	_add_enemy(root, Vector3(0, 0.5, 8), 4.0, 3.8)
	_add_enemy(root, Vector3(-16, 1.1, -10), 3.6, 3.6)


# -------------------------------------------------------------------------
# 4. MOSSFANG MARSH (Swamp, Giant Lily Pads, Toxic Pools & Beetle Form)
# -------------------------------------------------------------------------
static func _build_mossfang_marsh(root: Node3D, result: Dictionary, portal_cb: Callable, npc_cb: Callable) -> void:
	result["spawns"]["start"] = Vector3(0, 1.6, 18)
	# Toxic swamp floor & glowing emerald mire
	_add_box(root, Vector3(0, -2.4, 0), Vector3(88, 1.0, 88), Color(0.14, 0.24, 0.16))
	_add_water(root, Vector3(0, -1.0, 0), Vector3(88, 1.6, 88), Color(0.28, 0.78, 0.24), true)
	# Safe mossy islands & giant lily pads
	_add_cyl(root, Vector3(0, -0.4, 16), 11, 13, 1.6, Color(0.28, 0.52, 0.28))
	_add_cyl(root, Vector3(-16, -0.2, 4), 7, 8, 1.4, Color(0.30, 0.56, 0.26))
	_add_cyl(root, Vector3(16, -0.2, 2), 7, 8, 1.4, Color(0.30, 0.56, 0.26))
	_add_cyl(root, Vector3(0, 0.2, -16), 11, 12, 2.2, Color(0.34, 0.44, 0.34))
	# Giant lily pad stepping stones
	for lp in [Vector3(0, -0.1, 4), Vector3(-8, 0.0, 8), Vector3(8, 0.0, 8), Vector3(-8, 0.1, -6), Vector3(8, 0.1, -6), Vector3(0, 0.2, -4)]:
		_add_cyl(root, lp, 3.2, 3.0, 0.45, Color(0.20, 0.72, 0.32))
	# Elevated ancient ruin tower
	_add_box(root, Vector3(0, 4.2, -26), Vector3(10, 8.4, 8), Color(0.36, 0.42, 0.38))
	_add_box(root, Vector3(0, 2.0, -19), Vector3(5.0, 0.8, 10.0), Color(0.42, 0.48, 0.42), Vector3(26, 0, 0))

	for tp in [Vector3(-19, 0.4, 6), Vector3(19, 0.4, 5), Vector3(-9, 0.4, -18), Vector3(9, 0.4, -18)]:
		_add_tree(root, tp, Color(0.28, 0.22, 0.18), Color(0.32, 0.58, 0.28), 4.6, "round")

	_add_npc(root, result, "thornwick_marsh", "Thornwick", Vector3(-4, 0.4, 14), Color(0.56, 0.28, 0.88), "thornwick_beetle", "", npc_cb)
	_add_npc(root, result, "clara_marsh", "Clara", Vector3(16, 0.5, 2), Color(0.46, 0.86, 0.68), "clara_secret", "pancakes", npc_cb)
	_add_portal(root, result, Vector3(0, 0.4, 23), "whispering_spire", "start", Color(0.76, 0.42, 1.0), portal_cb, "Back to Spire")

	# 5 Star Shards + 5 Glimps + 30 Sun Chimes + 2 Mystic Coins (enough for Thornwick!)
	CollectibleItem.spawn(root, "shard", "mossfang_marsh", "s_west", Vector3(-16, 2.2, 4), "West Bog Shard!")
	CollectibleItem.spawn(root, "shard", "mossfang_marsh", "s_east", Vector3(16, 2.2, 6), "East Lily Shard!")
	CollectibleItem.spawn(root, "shard", "mossfang_marsh", "s_center", Vector3(0, 2.2, -4), "Sunken Lily Shard!")
	CollectibleItem.spawn(root, "shard", "mossfang_marsh", "s_ruin", Vector3(0, 10.2, -26), "Ruin Crown Shard!")
	_add_switch(root, Vector3(0, 1.3, -16), "mossfang_marsh", "s_switch", Vector3(-6, 3.2, -16), "Swamp Switch Shard!")
	var g_pos := [Vector3(-8, 1.8, 8), Vector3(8, 1.8, 8), Vector3(-8, 1.9, -6), Vector3(8, 1.9, -6), Vector3(4, 9.8, -26)]
	for i in range(5):
		CollectibleItem.spawn(root, "glimp", "mossfang_marsh", "g%d" % i, g_pos[i], GLIMP_COLORS[i])
	_add_chime_line(root, "mossfang_marsh", Vector3(-6, 1.6, 16), Vector3(2.4, 0.0, 0.0), 6, "s")
	_add_chime_line(root, "mossfang_marsh", Vector3(0, 1.6, 12), Vector3(0, 0, -2.5), 6, "m")
	_add_chime_line(root, "mossfang_marsh", Vector3(-15, 1.8, 0), Vector3(2.4, 0, 0), 6, "w")
	_add_chime_line(root, "mossfang_marsh", Vector3(6, 1.8, 2), Vector3(2.0, 0, 0), 6, "e")
	_add_chime_line(root, "mossfang_marsh", Vector3(-5, 2.6, -15), Vector3(2.0, 0, 0), 6, "n")
	CollectibleItem.spawn(root, "coin", "mossfang_marsh", "c1", Vector3(5, 1.6, 16))
	CollectibleItem.spawn(root, "coin", "mossfang_marsh", "c2", Vector3(-16, 1.8, 8))
	CollectibleItem.spawn(root, "hollow", "mossfang_marsh", "h1", Vector3(16, 1.8, -2))
	_add_enemy(root, Vector3(0, 1.4, -14), 4.2, 4.0)
	_add_enemy(root, Vector3(-16, 0.6, 4), 3.4, 3.6)


# -------------------------------------------------------------------------
# 5. FROSTBELL PEAK (Alpine Snow, Slippery Ice, Giant Snowman & Flight Pad)
# -------------------------------------------------------------------------
static func _build_frostbell_peak(root: Node3D, result: Dictionary, portal_cb: Callable, npc_cb: Callable) -> void:
	result["spawns"]["start"] = Vector3(0, 1.6, 20)
	# Snowy valley base
	_add_cyl(root, Vector3(0, -1, 4), 30, 34, 2.0, Color(0.92, 0.96, 1.0))
	# Giant cheerful snowman landmark!
	var sm_pos := Vector3(0, 0.0, -4)
	for info in [[0.0, 4.6], [5.8, 3.2], [9.8, 2.1]]:
		var sp := MeshInstance3D.new()
		var smesh := SphereMesh.new()
		smesh.radius = info[1]
		smesh.height = info[1] * 2.0
		sp.mesh = smesh
		sp.material_override = _mat(Color(0.96, 0.98, 1.0), 0.78)
		sp.position = sm_pos + Vector3(0, info[0] + info[1] * 0.75, 0)
		root.add_child(sp)
	# Snowman carrot nose & top hat
	var nose := MeshInstance3D.new()
	var nm := CylinderMesh.new()
	nm.top_radius = 0.08; nm.bottom_radius = 0.42; nm.height = 1.6
	nose.mesh = nm; nose.rotation_degrees = Vector3(90, 0, 0)
	nose.material_override = _mat(Color(1.0, 0.48, 0.12))
	nose.position = sm_pos + Vector3(0, 11.4, 2.2)
	root.add_child(nose)
	_add_cyl(root, sm_pos + Vector3(0, 13.6, 0), 1.6, 1.6, 2.4, Color(0.18, 0.22, 0.30))

	# Slippery icy ramps & frozen lake
	_add_ice(root, Vector3(-16, 0.1, 4), Vector3(14, 0.6, 18))
	_add_ice(root, Vector3(16, 0.1, 4), Vector3(14, 0.6, 18))
	_add_box(root, Vector3(0, 4.2, -22), Vector3(18, 8.4, 12), Color(0.84, 0.92, 0.98))
	_add_ice(root, Vector3(-10, 2.2, -12), Vector3(5.5, 0.7, 14.0), Vector3(24, 0, 0))
	_add_box(root, Vector3(10, 2.2, -12), Vector3(5.5, 0.7, 14.0), Color(0.80, 0.88, 0.96), Vector3(24, 0, 0))
	_add_box(root, Vector3(16, 5.2, -4), Vector3(7, 0.9, 7), Color(0.82, 0.94, 1.0))

	for tp in [Vector3(-22, 0, 14), Vector3(22, 0, 14), Vector3(-20, 0, -10), Vector3(20, 0, -14)]:
		_add_tree(root, tp, Color(0.42, 0.28, 0.18), Color(0.18, 0.52, 0.44), 4.6, "pine")

	_add_flight_pad(root, Vector3(16, 5.8, -4))
	_add_npc(root, result, "clara_snow", "Clara", Vector3(-16, 0.5, 10), Color(0.46, 0.86, 0.68), "clara_secret", "ducks", npc_cb)
	_add_portal(root, result, Vector3(0, 0.0, 26), "whispering_spire", "start", Color(0.76, 0.42, 1.0), portal_cb, "Back to Spire")

	# 5 Star Shards + 5 Glimps + 30 Sun Chimes
	CollectibleItem.spawn(root, "shard", "frostbell_peak", "s_west", Vector3(-16, 2.2, 2), "Frozen Rink Shard!")
	CollectibleItem.spawn(root, "shard", "frostbell_peak", "s_east", Vector3(16, 7.6, -4), "Sky Pad Ledge Shard!")
	CollectibleItem.spawn(root, "shard", "frostbell_peak", "s_ridge", Vector3(0, 10.2, -22), "Summit Bell Shard!")
	CollectibleItem.spawn(root, "shard", "frostbell_peak", "s_hat", Vector3(0, 16.5, -4), "Snowman Hat Shard!")
	_add_switch(root, Vector3(6, 8.4, -22), "frostbell_peak", "s_switch", Vector3(-6, 10.2, -22), "Alpine Switch Shard!")
	var g_pos := [Vector3(-12, 1.8, 12), Vector3(12, 1.8, 12), Vector3(-16, 1.8, -4), Vector3(16, 1.8, 8), Vector3(0, 10.4, -26)]
	for i in range(5):
		CollectibleItem.spawn(root, "glimp", "frostbell_peak", "g%d" % i, g_pos[i], GLIMP_COLORS[i])
	_add_chime_line(root, "frostbell_peak", Vector3(-8, 1.5, 16), Vector3(3.2, 0, 0), 6, "base")
	_add_chime_line(root, "frostbell_peak", Vector3(-16, 1.8, 10), Vector3(0, 0, -2.5), 6, "icew")
	_add_chime_line(root, "frostbell_peak", Vector3(16, 1.8, 10), Vector3(0, 0, -2.5), 6, "icee")
	_add_chime_line(root, "frostbell_peak", Vector3(-10, 2.8, -7), Vector3(0, 1.2, -2.2), 6, "ramp")
	_add_chime_line(root, "frostbell_peak", Vector3(-5, 9.8, -20), Vector3(2.0, 0, 0), 6, "top")
	CollectibleItem.spawn(root, "hollow", "frostbell_peak", "h1", Vector3(0, 1.6, 11))
	CollectibleItem.spawn(root, "coin", "frostbell_peak", "c1", Vector3(18, 1.6, 10))
	CollectibleItem.spawn(root, "wind", "frostbell_peak", "w1", Vector3(13, 6.8, -4))
	_add_enemy(root, Vector3(0, 0.2, 12), 4.6, 4.2)
	_add_enemy(root, Vector3(0, 8.6, -22), 5.0, 4.2)


# -------------------------------------------------------------------------
# 6. SKYROOT CANOPY (Giant Autumn Tree, Spiral Bridges & Flight Rings)
# -------------------------------------------------------------------------
static func _build_skyroot_canopy(root: Node3D, result: Dictionary, portal_cb: Callable, npc_cb: Callable) -> void:
	result["spawns"]["start"] = Vector3(0, 1.6, 18)
	# Forest floor & colossal Skyroot trunk
	_add_cyl(root, Vector3(0, -1, 0), 28, 32, 2.0, Color(0.56, 0.36, 0.18))
	_add_cyl(root, Vector3(0, 12, 0), 6.2, 8.0, 26.0, Color(0.46, 0.26, 0.14))
	_add_cyl(root, Vector3(0, 26.5, 0), 16.0, 12.0, 5.0, Color(0.88, 0.44, 0.16))
	# Spiraling wooden branches climbing the giant tree!
	var step_count := 10
	for i in range(step_count):
		var ang := float(i) * 0.62
		var h := 2.2 + float(i) * 2.35
		var pos := Vector3(cos(ang) * 11.2, h, sin(ang) * 11.2)
		_add_box(root, pos, Vector3(6.2, 0.85, 5.2), Color(0.68, 0.44, 0.22), Vector3(0, -rad_to_deg(ang), 0))
		if i % 2 == 0:
			CollectibleItem.spawn(root, "chime", "skyroot_canopy", "sp_%d" % i, pos + Vector3(0, 1.6, 0))
	# Canopy floating platforms
	_add_box(root, Vector3(-16, 10, -10), Vector3(7, 1.0, 7), Color(0.92, 0.56, 0.22))
	_add_box(root, Vector3(16, 14, -10), Vector3(7, 1.0, 7), Color(0.92, 0.56, 0.22))

	_add_flight_pad(root, Vector3(0, 0.0, 13))
	_add_npc(root, result, "thornwick_canopy", "Thornwick", Vector3(-6, 0.0, 15), Color(0.56, 0.28, 0.88), "thornwick_cloud", "", npc_cb)
	_add_portal(root, result, Vector3(0, 0.0, 23), "whispering_spire", "start", Color(0.76, 0.42, 1.0), portal_cb, "Back to Spire")

	# 5 Star Shards + 5 Glimps + 30 Sun Chimes
	CollectibleItem.spawn(root, "shard", "skyroot_canopy", "s_west", Vector3(-16, 12.2, -10), "Amber Branch Shard!")
	CollectibleItem.spawn(root, "shard", "skyroot_canopy", "s_east", Vector3(16, 16.2, -10), "Sunleaf Shard!")
	CollectibleItem.spawn(root, "shard", "skyroot_canopy", "s_crown", Vector3(0, 30.8, 0), "Skyroot Crown Shard!")
	CollectibleItem.spawn(root, "shard", "skyroot_canopy", "s_mid", Vector3(11.2, 13.8, 0), "Spiral Perch Shard!")
	_add_switch(root, Vector3(10, 0.0, 12), "skyroot_canopy", "s_switch", Vector3(-10, 2.4, 12), "Root Switch Shard!")
	var g_pos := [Vector3(-12, 1.8, 8), Vector3(12, 1.8, 8), Vector3(-16, 12.0, -10), Vector3(16, 16.0, -10), Vector3(6, 30.6, 0)]
	for i in range(5):
		CollectibleItem.spawn(root, "glimp", "skyroot_canopy", "g%d" % i, g_pos[i], GLIMP_COLORS[i])
	_add_chime_line(root, "skyroot_canopy", Vector3(-10, 1.5, 16), Vector3(4.0, 0, 0), 5, "base")
	_add_chime_line(root, "skyroot_canopy", Vector3(-16, 11.8, -12), Vector3(0, 0, 2.0), 5, "wb")
	_add_chime_line(root, "skyroot_canopy", Vector3(16, 15.8, -12), Vector3(0, 0, 2.0), 5, "eb")
	_add_chime_line(root, "skyroot_canopy", Vector3(-6, 30.4, 0), Vector3(3.0, 0, 0), 5, "cr")
	_add_chime_line(root, "skyroot_canopy", Vector3(-6, 1.5, -14), Vector3(3.0, 0, 0), 5, "bk")
	CollectibleItem.spawn(root, "coin", "skyroot_canopy", "c1", Vector3(6, 1.5, 16))
	CollectibleItem.spawn(root, "coin", "skyroot_canopy", "c2", Vector3(-8, 1.5, 10))
	CollectibleItem.spawn(root, "hollow", "skyroot_canopy", "h1", Vector3(0, 30.8, 8))
	CollectibleItem.spawn(root, "wind", "skyroot_canopy", "w1", Vector3(3, 1.4, 13))
	_add_enemy(root, Vector3(0, 0.2, -16), 5.0, 4.0)


# -------------------------------------------------------------------------
# 7. VEXA'S QUIZ TOWER (Board-Game Trivia Floor)
# -------------------------------------------------------------------------
static func _build_quiz_tower(root: Node3D, result: Dictionary, portal_cb: Callable, _npc_cb: Callable) -> void:
	result["spawns"]["start"] = Vector3(0, 1.6, 10)
	_add_cyl(root, Vector3(0, -1, 0), 18, 20, 2.0, Color(0.28, 0.16, 0.42))
	# Glowing checkerboard quiz tiles
	for gx in range(-2, 3):
		for gz in range(-2, 3):
			var c := Color(0.92, 0.72, 0.18) if (gx + gz) % 2 == 0 else Color(0.46, 0.22, 0.68)
			_add_box(root, Vector3(gx * 3.8, 0.05, gz * 3.8), Vector3(3.4, 0.18, 3.4), c, Vector3.ZERO, 0.35)
	_add_portal(root, result, Vector3(0, 0.0, 13), "whispering_spire", "start", Color(0.76, 0.42, 1.0), portal_cb, "Back to Spire")
	CollectibleItem.spawn(root, "berry", "", "", Vector3(-6, 1.4, 8))
	CollectibleItem.spawn(root, "seeds", "", "", Vector3(6, 1.4, 8))


# -------------------------------------------------------------------------
# 8. SPIRE ROOFTOP (Final Boss Arena against Lady Vexa)
# -------------------------------------------------------------------------
static func _build_spire_rooftop(root: Node3D, result: Dictionary, boss_cb: Callable, npc_cb: Callable) -> void:
	result["spawns"]["start"] = Vector3(0, 1.6, 14)
	_add_cyl(root, Vector3(0, -1, 0), 22, 24, 2.0, Color(0.28, 0.26, 0.38))
	# Battlements around roof edge
	for i in range(12):
		var a := float(i) * TAU / 12.0
		_add_box(root, Vector3(cos(a) * 20.5, 1.2, sin(a) * 20.5), Vector3(3.0, 2.6, 1.8), Color(0.36, 0.32, 0.46), Vector3(0, -rad_to_deg(a) + 90, 0))
	# Refill pickups around arena
	for i in range(4):
		var a := float(i) * TAU / 4.0 + 0.4
		var p := Vector3(cos(a) * 14.0, 1.3, sin(a) * 14.0)
		CollectibleItem.spawn(root, "seeds" if i % 2 == 0 else "aegis", "", "", p)
		CollectibleItem.spawn(root, "berry", "", "", Vector3(cos(a + 0.35) * 14.0, 1.3, sin(a + 0.35) * 14.0))

	# Great Glimp Beacon in the center
	var beacon := WorldEntities.GlimpBeacon.new()
	beacon.position = Vector3(0, 0, 0)
	root.add_child(beacon)
	result["beacon"] = beacon

	# Lady Vexa Boss
	var boss := BossVexa.new()
	boss.position = Vector3(0, 4.5, -10)
	if boss_cb.is_valid():
		boss.boss_defeated.connect(boss_cb)
	root.add_child(boss)
	result["boss"] = boss

	_add_npc(root, result, "dugger_rooftop", "Pip Tip", Vector3(-4, 0, 13), Color(1.0, 0.82, 0.24), "dialogue", "", npc_cb)
