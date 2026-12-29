class_name WorldBuilder
extends Node
## v2.0 WorldBuilder: rich procedural PBR textures (TextureFactory), sculpted cliffs & terraced hills,
## animated waterfalls, moving platforms, bounce mushrooms, clouds, lanterns, flowers, boulders,
## zone-themed AmbientFX particles, and secret alcoves across all 8 playable 3D zones!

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
			_setup_env(root, Color(0.18, 0.48, 0.80), Color(0.50, 0.70, 0.86), Color(1.0, 0.94, 0.82), 0.92, 0.0028)
			_add_clouds(root, 18.0, 5)
			WorldEntities.AmbientFX.create(root, "pollen", 26.0)
			_build_clover_valley(root, result, portal_cb, npc_cb)
		"whispering_spire":
			_setup_env(root, Color(0.16, 0.24, 0.46), Color(0.32, 0.40, 0.60), Color(1.0, 0.88, 0.70), 0.88, 0.0042)
			_add_clouds(root, 24.0, 4)
			WorldEntities.AmbientFX.create(root, "pollen", 28.0)
			_build_whispering_spire(root, result, portal_cb, npc_cb)
		"sunlit_cove":
			_setup_env(root, Color(0.14, 0.48, 0.82), Color(0.46, 0.72, 0.88), Color(1.0, 0.93, 0.78), 0.94, 0.0024)
			_add_clouds(root, 20.0, 6)
			_build_sunlit_cove(root, result, portal_cb, npc_cb)
		"mossfang_marsh":
			_setup_env(root, Color(0.12, 0.26, 0.20), Color(0.22, 0.36, 0.26), Color(0.76, 0.94, 0.72), 0.78, 0.0075)
			WorldEntities.AmbientFX.create(root, "fireflies", 30.0)
			_build_mossfang_marsh(root, result, portal_cb, npc_cb)
		"frostbell_peak":
			_setup_env(root, Color(0.22, 0.44, 0.74), Color(0.56, 0.68, 0.84), Color(0.90, 0.94, 1.0), 0.82, 0.0038)
			_add_clouds(root, 22.0, 5)
			WorldEntities.AmbientFX.create(root, "snow", 30.0)
			_build_frostbell_peak(root, result, portal_cb, npc_cb)
		"skyroot_canopy":
			_setup_env(root, Color(0.68, 0.38, 0.20), Color(0.76, 0.56, 0.34), Color(1.0, 0.84, 0.58), 0.90, 0.0030)
			_add_clouds(root, 24.0, 5)
			WorldEntities.AmbientFX.create(root, "leaves", 28.0)
			_build_skyroot_canopy(root, result, portal_cb, npc_cb)
		"quiz_tower":
			_setup_env(root, Color(0.14, 0.08, 0.26), Color(0.26, 0.14, 0.38), Color(0.96, 0.84, 0.66), 0.82, 0.0050)
			WorldEntities.AmbientFX.create(root, "fireflies", 18.0)
			_build_quiz_tower(root, result, portal_cb, npc_cb)
		"spire_rooftop":
			_setup_env(root, Color(0.08, 0.05, 0.20), Color(0.24, 0.12, 0.38), Color(0.88, 0.78, 1.0), 0.90, 0.0045)
			WorldEntities.AmbientFX.create(root, "pollen", 22.0)
			_build_spire_rooftop(root, result, boss_cb, npc_cb)
		_:
			_setup_env(root, Color(0.18, 0.48, 0.80), Color(0.50, 0.70, 0.86), Color(1.0, 0.94, 0.82), 0.92, 0.0028)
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
	env.ambient_light_color = sky_hor.darkened(0.22)
	env.ambient_light_energy = 0.32
	env.fog_enabled = true
	env.fog_light_color = sky_hor.darkened(0.12)
	env.fog_density = fog_dens
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = GameState.brightness
	env.glow_enabled = false
	env.glow_intensity = 0.16
	env.glow_bloom = 0.0
	we.environment = env
	root.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.light_color = sun_col
	sun.light_energy = sun_e
	sun.rotation_degrees = Vector3(-46, 38, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 75.0
	root.add_child(sun)


static func _add_clouds(root: Node3D, height: float, count: int) -> void:
	for i in range(count):
		var c := WorldEntities.CloudCluster.new()
		var ang := float(i) * TAU / float(count)
		c.position = Vector3(cos(ang) * 26.0, height + sin(ang * 2.0) * 2.5, sin(ang) * 24.0)
		c.drift_speed = 0.45 + float(i % 3) * 0.22
		root.add_child(c)


static func _add_box(root: Node3D, pos: Vector3, size: Vector3, tex: String, tint: Color = Color.WHITE, rot_deg: Vector3 = Vector3.ZERO, rough: float = 0.84) -> StaticBody3D:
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
	mi.material_override = TextureFactory.get_material(tex, tint, Vector3(0.18 * maxf(1.0, size.x), 0.18 * maxf(1.0, size.y), 0.18 * maxf(1.0, size.z)), rough)
	sb.add_child(mi)
	root.add_child(sb)
	return sb


static func _add_cyl(root: Node3D, pos: Vector3, r_top: float, r_bot: float, h: float, tex: String, tint: Color = Color.WHITE, rough: float = 0.84) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	sb.position = pos
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	cm.radial_segments = 20
	mi.mesh = cm
	mi.material_override = TextureFactory.get_material(tex, tint, Vector3(0.16 * maxf(1.0, r_bot * 2.0), 0.18 * h, 0.16 * maxf(1.0, r_bot * 2.0)), rough)
	var cs := CollisionShape3D.new()
	if absf(r_top - r_bot) > 0.35:
		var pts := PackedVector3Array()
		var segs := 16
		var hy := h * 0.5
		for i in range(segs):
			var a := float(i) * TAU / float(segs)
			pts.append(Vector3(cos(a) * r_top, hy, sin(a) * r_top))
			pts.append(Vector3(cos(a) * r_bot, -hy, sin(a) * r_bot))
		var cvx := ConvexPolygonShape3D.new()
		cvx.points = pts
		cs.shape = cvx
	else:
		var cy := CylinderShape3D.new()
		cy.radius = maxf(r_top, r_bot)
		cy.height = h
		cs.shape = cy
	sb.add_child(cs)
	sb.add_child(mi)
	root.add_child(sb)
	return sb


static func _add_cliff_ring(root: Node3D, center: Vector3, radius: float, height: float, count: int, tex: String = "cliff", tint: Color = Color.WHITE) -> void:
	for i in range(count):
		var ang := float(i) * TAU / float(count)
		var r_bot := 6.6 + sin(float(i) * 2.1) * 1.4
		var r_top := 2.6 + cos(float(i) * 1.9) * 0.8
		var h := maxf(4.6, height * 0.72 + cos(float(i) * 1.7) * 1.6)
		var pos := center + Vector3(cos(ang) * radius, h * 0.36, sin(ang) * radius)
		_add_cyl(root, pos, r_top, r_bot, h, tex, tint, 0.92)
		# Soft rounded shoulder mound beside each cliff hill for natural low-poly silhouette
		var sh_ang := ang + 0.24
		var sh_h := h * 0.56
		_add_cyl(root, center + Vector3(cos(sh_ang) * (radius - 1.4), sh_h * 0.32, sin(sh_ang) * (radius - 1.4)), r_top * 0.9, r_bot * 0.78, sh_h, tex, tint.darkened(0.08), 0.94)


static func _add_boulder(root: Node3D, pos: Vector3, rad: float, tex: String = "cliff", tint: Color = Color.WHITE) -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = rad; sm.height = rad * 1.35; sm.radial_segments = 9; sm.rings = 6
	mi.mesh = sm
	mi.material_override = TextureFactory.get_material(tex, tint, Vector3(1.5, 1.5, 1.5), 0.92)
	mi.position = pos + Vector3(0, rad * 0.4, 0)
	mi.scale = Vector3(1.2, 0.85, 1.0)
	root.add_child(mi)


static func _add_flowers(root: Node3D, center: Vector3, count: int, spread: float) -> void:
	var cols := [Color(1.0, 0.42, 0.56), Color(1.0, 0.88, 0.24), Color(0.76, 0.52, 1.0), Color(0.45, 0.88, 1.0)]
	var stem_m := StandardMaterial3D.new()
	stem_m.albedo_color = Color(0.24, 0.66, 0.28)
	var center_m := StandardMaterial3D.new()
	center_m.albedo_color = Color(1.0, 0.88, 0.24)
	center_m.emission_enabled = true
	center_m.emission = center_m.albedo_color
	center_m.emission_energy_multiplier = 0.2
	for i in range(count):
		var a := float(i) * 2.399
		var r := sqrt(float(i + 1) / float(count)) * spread
		var fl := Node3D.new()
		fl.position = center + Vector3(cos(a) * r, 0.0, sin(a) * r)
		var stem := MeshInstance3D.new()
		var stm := CylinderMesh.new()
		stm.top_radius = 0.03; stm.bottom_radius = 0.04; stm.height = 0.30
		stem.mesh = stm; stem.material_override = stem_m; stem.position = Vector3(0, 0.15, 0)
		fl.add_child(stem)
		var fm := StandardMaterial3D.new()
		fm.albedo_color = cols[i % cols.size()]
		fm.emission_enabled = true
		fm.emission = fm.albedo_color
		fm.emission_energy_multiplier = 0.22
		var pm := SphereMesh.new()
		pm.radius = 0.11; pm.height = 0.12
		for pi in range(4):
			var pa := float(pi) * PI * 0.5
			var pet := MeshInstance3D.new()
			pet.mesh = pm; pet.material_override = fm
			pet.position = Vector3(cos(pa) * 0.11, 0.31, sin(pa) * 0.11)
			fl.add_child(pet)
		var dot := MeshInstance3D.new()
		var dm := SphereMesh.new(); dm.radius = 0.08; dm.height = 0.10
		dot.mesh = dm; dot.material_override = center_m; dot.position = Vector3(0, 0.33, 0)
		fl.add_child(dot)
		root.add_child(fl)


static func _add_lantern(root: Node3D, pos: Vector3, glow_col: Color = Color(1.0, 0.82, 0.34)) -> void:
	var post := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.10; pm.bottom_radius = 0.14; pm.height = 2.6
	post.mesh = pm
	post.material_override = TextureFactory.get_material("wood", Color(0.75, 0.68, 0.58), Vector3(1, 2, 1))
	post.position = pos + Vector3(0, 1.3, 0)
	root.add_child(post)
	var orb := MeshInstance3D.new()
	var om := SphereMesh.new()
	om.radius = 0.30; om.height = 0.60
	orb.mesh = om
	var gm := StandardMaterial3D.new()
	gm.albedo_color = glow_col
	gm.emission_enabled = true
	gm.emission = glow_col
	gm.emission_energy_multiplier = 1.8
	orb.material_override = gm
	orb.position = pos + Vector3(0, 2.75, 0)
	root.add_child(orb)


static func _add_tree(root: Node3D, pos: Vector3, trunk_tex: String, leaf_col: Color, h: float = 4.4, style: String = "round") -> void:
	var t := Node3D.new()
	t.position = pos
	var trunk := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.26; tm.bottom_radius = 0.46; tm.height = h
	trunk.mesh = tm
	trunk.material_override = TextureFactory.get_material(trunk_tex, Color.WHITE, Vector3(1, 2, 1), 0.9)
	trunk.position = Vector3(0, h * 0.5, 0)
	t.add_child(trunk)

	if style == "pine":
		for i in range(3):
			var cone := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.1; cm.bottom_radius = 2.1 - i * 0.48; cm.height = 2.3
			cone.mesh = cm
			cone.material_override = TextureFactory.get_material("moss", leaf_col.lightened(i * 0.12), Vector3(2, 2, 2), 0.85)
			cone.position = Vector3(0, h * 0.62 + i * 1.4, 0)
			t.add_child(cone)
	else:
		var crown := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 2.15 if style == "round" else 2.75
		sm.height = 3.4 if style == "round" else 1.5
		crown.mesh = sm
		crown.material_override = TextureFactory.get_material("grass" if style != "autumn" else "autumn", leaf_col, Vector3(2.5, 2.5, 2.5), 0.80)
		crown.position = Vector3(0, h + 0.55, 0)
		t.add_child(crown)
	root.add_child(t)


static func _add_water(root: Node3D, pos: Vector3, size: Vector3, tint: Color, toxic: bool = false) -> void:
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
	bm.size = Vector3(size.x, 0.14, size.z)
	mi.mesh = bm
	var mat := TextureFactory.get_material("toxic" if toxic else "water", tint, Vector3(size.x * 0.14, 1.0, size.z * 0.14), 0.14, 0.72, 0.30 if toxic else 0.08).duplicate() as StandardMaterial3D
	mi.material_override = mat
	mi.position = Vector3(0, size.y * 0.5 - 0.07, 0)
	wv.set_surface_material(mat)
	wv.add_child(mi)
	root.add_child(wv)


static func _add_waterfall(root: Node3D, pos: Vector3, w: float, h: float, rot_y: float = 0.0, tint: Color = Color(0.42, 0.86, 1.0)) -> void:
	var wf := WorldEntities.Waterfall.new()
	wf.position = pos
	wf.rotation_degrees = Vector3(0, rot_y, 0)
	wf.width = w
	wf.height = h
	wf.tint = tint
	root.add_child(wf)


static func _add_moving_platform(root: Node3D, a: Vector3, b: Vector3, spd: float = 0.9, size: Vector3 = Vector3(4.8, 0.75, 4.8), tex: String = "wood", tint: Color = Color.WHITE) -> void:
	var mp := WorldEntities.MovingPlatform.new()
	mp.start_pos = a
	mp.end_pos = b
	mp.speed = spd
	mp.size = size
	mp.tex_kind = tex
	mp.color_tint = tint
	root.add_child(mp)


static func _add_bounce_mushroom(root: Node3D, pos: Vector3, vel: float = 19.5, col: Color = Color(0.96, 0.26, 0.44)) -> void:
	var m := WorldEntities.BounceMushroom.new()
	m.position = pos
	m.launch_velocity = vel
	m.cap_color = col
	root.add_child(m)


static func _add_ice(root: Node3D, pos: Vector3, size: Vector3, rot_deg: Vector3 = Vector3.ZERO) -> void:
	_add_box(root, pos, size, "ice", Color(0.90, 0.96, 1.0), rot_deg, 0.12)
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


static func _add_switch(root: Node3D, pos: Vector3, zone_id: String, shard_id: String, shard_pos: Vector3, label: String, hint_text: String = "★ Star Shard spawned nearby!") -> void:
	var s := WorldEntities.SlamSwitch.new()
	s.position = pos
	s.zone_id = zone_id
	s.shard_id = shard_id
	s.target_shard_pos = shard_pos
	s.shard_label = label
	s.hint_text = hint_text
	root.add_child(s)


static func _add_flight_pad(root: Node3D, pos: Vector3) -> void:
	var fp := WorldEntities.FlightPad.new()
	fp.position = pos
	root.add_child(fp)


# -------------------------------------------------------------------------
# 1. CLOVER VALLEY (Sculpted Hills, Cottage, Waterfall & Training Course)
# -------------------------------------------------------------------------
static func _build_clover_valley(root: Node3D, result: Dictionary, portal_cb: Callable, npc_cb: Callable) -> void:
	result["spawns"]["start"] = Vector3(0, 1.5, 16)
	# 4 meadow slabs framing a REAL deep swimming pond opening at x: 8..20, z: 8..19
	_add_box(root, Vector3(-12, -1, 0), Vector3(40, 2.0, 64), "grass")
	_add_box(root, Vector3(20, -1, -12), Vector3(24, 2.0, 40), "grass")
	_add_box(root, Vector3(26, -1, 13.5), Vector3(12, 2.0, 11), "grass")
	_add_box(root, Vector3(20, -1, 25.5), Vector3(24, 2.0, 13), "grass")
	_add_cliff_ring(root, Vector3(0, -1.5, -6), 34, 10.5, 9, "cliff")
	# Bramble's cozy cottage + lantern path
	_add_box(root, Vector3(-11, 2.4, 14), Vector3(6.4, 4.8, 5.8), "wood", Color(1.0, 0.92, 0.80))
	_add_cyl(root, Vector3(-11, 6.2, 14), 0.4, 5.2, 3.2, "autumn", Color(0.95, 0.42, 0.32))
	_add_lantern(root, Vector3(-6.2, 0.0, 14))
	_add_lantern(root, Vector3(5.2, 0.0, 12))
	# Sculpted terraced meadow ridge (exact flush-bottom / flush-top 24.5-deg ramp to 4.8m ridge!)
	_add_box(root, Vector3(0, 2.4, -4), Vector3(15, 4.8, 12), "grass")
	_add_box(root, Vector3(0, 2.22, 6.8), Vector3(6.2, 1.0, 13.8), "stone", Color(0.96, 0.92, 0.82), Vector3(24.5, 0, 0))
	# Moving platform + training stepping islands
	_add_moving_platform(root, Vector3(12, 1.8, 6), Vector3(18, 4.2, -2), 0.95, Vector3(4.8, 0.8, 4.8), "wood")
	_add_box(root, Vector3(11, 6.2, -9), Vector3(5.4, 0.9, 5.4), "stone")
	# Bounce mushroom secret route!
	_add_bounce_mushroom(root, Vector3(-18, 0.0, 6), 19.0)
	_add_box(root, Vector3(-18, 7.6, -4), Vector3(6.0, 0.9, 6.0), "grass")
	# Stone bridge to Spire gate + smooth transition ramp from Meadow Ridge (4.8m -> 6.2m)
	_add_box(root, Vector3(0, 5.6, -15), Vector3(9.0, 1.2, 12.0), "stone")
	_add_box(root, Vector3(0, 5.38, -7.8), Vector3(5.6, 0.5, 3.6), "stone", Color(0.96, 0.94, 0.88), Vector3(24.0, 0, 0))
	_add_box(root, Vector3(-14, 1.5, -6), Vector3(7.2, 3.0, 7.2), "moss")
	# Real deep swimming & diving pond (surface y=-0.1, sand bed top y=-2.4, depth 2.3m!) + waterfall!
	_add_box(root, Vector3(14, -2.9, 13.5), Vector3(12.8, 1.0, 11.8), "sand")
	_add_water(root, Vector3(14, -1.3, 13.5), Vector3(12.0, 2.4, 11.0), Color(0.28, 0.80, 1.0))
	_add_box(root, Vector3(14, 4.2, 21.3), Vector3(7.4, 8.8, 4.0), "cliff")
	_add_waterfall(root, Vector3(14, -0.1, 19.2), 4.2, 8.6, 0.0)

	# Trees, flowers & boulders
	for tp in [Vector3(-19,0,4), Vector3(-21,0,-12), Vector3(23,0,4), Vector3(20,0,-15), Vector3(-12,0,22), Vector3(9,0,22)]:
		_add_tree(root, tp, "bark", Color(0.85, 1.0, 0.82), randf_range(4.0, 5.4))
	_add_flowers(root, Vector3(-3.5, 0.0, 14), 18, 8.5)
	_add_boulder(root, Vector3(-16, 0.0, 15), 1.4)
	_add_boulder(root, Vector3(21, 0.0, 12), 1.6)

	_add_npc(root, result, "dugger_meadow", "Dugger", Vector3(-5.2, 0.0, 12.5), Color(0.68, 0.54, 0.36), "dialogue", "", npc_cb)

	# Collectibles (3 Star Shards, 15 Sun Chimes, 1 Hollow Berry + secret cache!)
	CollectibleItem.spawn(root, "shard", "clover_valley", "s_ridge", Vector3(0, 6.2, -4), "Meadow Ridge Shard!")
	CollectibleItem.spawn(root, "shard", "clover_valley", "s_hops", Vector3(11, 7.8, -9), "Hopping Hill Shard!")
	_add_switch(root, Vector3(-14, 3.0, -6), "clover_valley", "s_switch", Vector3(-2.2, 7.6, -15.0), "Ground Slam Shard!", "Shard appeared on the stone bridge!")
	_add_chime_line(root, "clover_valley", Vector3(0, 1.6, 11), Vector3(0, 1.0, -2.4), 5, "ramp")
	_add_chime_line(root, "clover_valley", Vector3(13, 3.6, 6), Vector3(2.0, 1.1, -3.5), 4, "hops")
	_add_chime_line(root, "clover_valley", Vector3(-10.0, 1.4, 10.0), Vector3(0.0, 0.0, -2.0), 6, "yard")
	CollectibleItem.spawn(root, "hollow", "clover_valley", "h1", Vector3(14, -1.0, 13.5))
	CollectibleItem.spawn(root, "aegis", "clover_valley", "a_secret", Vector3(-18, 9.2, -4))
	CollectibleItem.spawn(root, "seeds", "clover_valley", "sd1", Vector3(-5, 1.1, 4))
	CollectibleItem.spawn(root, "wind", "clover_valley", "w1", Vector3(6, 1.1, 8))
	CollectibleItem.spawn(root, "aegis", "clover_valley", "a1", Vector3(-6, 5.8, -4))

	_add_enemy(root, Vector3(6, 0.2, 1), 3.6, 3.0)
	_add_enemy(root, Vector3(-12.5, 0.2, 4.0), 2.4, 3.0)
	_add_crate(root, Vector3(6.6, 0.0, 11.5), "seeds", "", "")
	_add_crate(root, Vector3(-7, 0.0, 14), "aegis", "", "")
	_add_portal(root, result, Vector3(0, 6.2, -19), "whispering_spire", "start", Color(0.76, 0.42, 1.0), portal_cb, "Whispering Spire")


# -------------------------------------------------------------------------
# 2. WHISPERING SPIRE (Central Hub Courtyard with Lanterns, Waterfall & Elevator)
# -------------------------------------------------------------------------
static func _build_whispering_spire(root: Node3D, result: Dictionary, portal_cb: Callable, npc_cb: Callable) -> void:
	result["spawns"]["start"] = Vector3(0, 1.5, 19)
	_add_cyl(root, Vector3(0, -1, 0), 35, 38, 2.0, "spire_floor")
	_add_cyl(root, Vector3(0, 0.05, 0), 10.5, 11.5, 0.4, "moss")
	_add_cyl(root, Vector3(0, 7.0, 0), 3.2, 4.8, 14.0, "stone")
	_add_cyl(root, Vector3(0, 15.8, 0), 0.3, 4.0, 4.6, "spire_floor", Color(0.84, 0.46, 1.0))
	_add_cliff_ring(root, Vector3(0, -1.0, 0), 36, 12.0, 10, "cliff", Color(0.78, 0.78, 0.90))
	# Grand 2-tier climb to Quiz Tower terrace (top = 8.4m — fully walkable, zero cliff wall!)
	_add_box(root, Vector3(0, 4.2, -24), Vector3(18, 8.4, 14), "stone")
	_add_box(root, Vector3(0, 3.8, -10.5), Vector3(18.0, 0.8, 5.2), "spire_floor")
	# Gentle dual lower ramps (x=±6.8, z=+1.5 y=0 -> z=-8.5 y=4.2, angle ~22.8 deg)
	_add_box(root, Vector3(-6.8, 2.0, -3.5), Vector3(4.2, 0.8, 11.4), "spire_floor", Color.WHITE, Vector3(22.8, 0, 0))
	_add_box(root, Vector3(6.8, 2.0, -3.5), Vector3(4.2, 0.8, 11.4), "spire_floor", Color.WHITE, Vector3(22.8, 0, 0))
	# Upper central grand ramp (z=-11.5 y=4.2 -> z=-17.5 y=8.4, angle ~31 deg)
	_add_box(root, Vector3(0, 6.1, -14.5), Vector3(6.6, 0.9, 8.2), "spire_floor", Color.WHITE, Vector3(31.0, 0, 0))
	_add_moving_platform(root, Vector3(13, 1.5, 12), Vector3(18, 4.2, 6), 0.85, Vector3(5.0, 0.8, 5.0), "stone", Color(0.95, 0.92, 1.0))
	_add_box(root, Vector3(18, 4.2, 6), Vector3(7.2, 0.9, 7.2), "spire_floor")
	# Dramatic waterfalls flanking the Quiz Tower stairs
	_add_waterfall(root, Vector3(-6.2, 0.0, -16.8), 3.2, 8.4, 0.0, Color(0.56, 0.72, 1.0))
	_add_waterfall(root, Vector3(6.2, 0.0, -16.8), 3.2, 8.4, 0.0, Color(0.56, 0.72, 1.0))
	for lp in [Vector3(-11,0,10), Vector3(-11,0,-10), Vector3(11,0,-10), Vector3(11,0,10), Vector3(-5,8.4,-20), Vector3(5,8.4,-20)]:
		_add_lantern(root, lp, Color(0.95, 0.72, 1.0))

	_add_npc(root, result, "dugger_hub", "Dugger", Vector3(-4.5, 0.0, 15.0), Color(0.68, 0.54, 0.36), "dialogue", "", npc_cb)

	_add_portal(root, result, Vector3(-16, 0.0, 10), "sunlit_cove", "start", Color(0.24, 0.84, 1.0), portal_cb)
	_add_portal(root, result, Vector3(-16, 0.0, -10), "mossfang_marsh", "start", Color(0.32, 0.94, 0.46), portal_cb)
	_add_portal(root, result, Vector3(16, 0.0, -10), "frostbell_peak", "start", Color(0.76, 0.92, 1.0), portal_cb)
	_add_portal(root, result, Vector3(16, 0.0, 10), "skyroot_canopy", "start", Color(1.0, 0.64, 0.24), portal_cb)
	_add_portal(root, result, Vector3(0, 8.4, -26), "quiz_tower", "start", Color(0.96, 0.32, 0.88), portal_cb, "Vexa's Quiz Tower")
	_add_portal(root, result, Vector3(0, 0.0, 25), "clover_valley", "start", Color(0.46, 0.92, 0.44), portal_cb, "Clover Valley")

	CollectibleItem.spawn(root, "shard", "whispering_spire", "s_high", Vector3(18, 6.2, 6), "Spire Balcony Shard!")
	_add_switch(root, Vector3(-8, 0.0, -16), "whispering_spire", "s_switch", Vector3(0, 1.9, 10), "Spire Switch Shard!", "Shard appeared in the center courtyard!")
	_add_chime_line(root, "whispering_spire", Vector3(-10, 1.4, 8), Vector3(0, 0, -4.0), 5, "w")
	_add_chime_line(root, "whispering_spire", Vector3(10, 1.4, 8), Vector3(0, 0, -4.0), 5, "e")
	_add_chime_line(root, "whispering_spire", Vector3(0, 5.4, -10.5), Vector3(0, 1.2, -1.6), 5, "stairs")
	CollectibleItem.spawn(root, "hollow", "whispering_spire", "h1", Vector3(-20, 1.2, 0))
	CollectibleItem.spawn(root, "seeds", "whispering_spire", "sd1", Vector3(6, 1.2, 16))
	CollectibleItem.spawn(root, "wind", "whispering_spire", "w1", Vector3(-6, 1.2, 16))
	CollectibleItem.spawn(root, "aegis", "whispering_spire", "a1", Vector3(0, 9.8, -20))


# -------------------------------------------------------------------------
# 3. SUNLIT COVE (Beach, Lighthouse, Waterfall Cliff, Moving Raft & Ocean)
# -------------------------------------------------------------------------
static func _build_sunlit_cove(root: Node3D, result: Dictionary, portal_cb: Callable, npc_cb: Callable) -> void:
	result["spawns"]["start"] = Vector3(0, 1.6, 18)
	_add_box(root, Vector3(0, -4.5, 0), Vector3(98, 1.0, 98), "sand")
	_add_water(root, Vector3(0, -1.8, 0), Vector3(98, 3.0, 98), Color(0.22, 0.80, 1.0))
	_add_cyl(root, Vector3(0, -0.8, 12), 18.5, 22.5, 2.4, "sand", Color(0.88, 0.82, 0.72))
	_add_cyl(root, Vector3(18, 0.6, -14), 11.5, 14.5, 5.2, "cliff")
	_add_cyl(root, Vector3(18, 8.6, -14), 2.3, 3.3, 12.0, "stone", Color(1.0, 0.98, 0.94))
	_add_cyl(root, Vector3(18, 15.2, -14), 2.7, 2.7, 1.6, "autumn", Color(1.0, 0.28, 0.24))
	_add_waterfall(root, Vector3(13.5, -1.0, -7.2), 3.6, 5.0, -35.0)
	_add_box(root, Vector3(0, 13.0, -4), Vector3(9.5, 1.2, 9.5), "snow")
	_add_box(root, Vector3(-16, 0.5, -10), Vector3(12.5, 1.0, 12.5), "sand")
	_add_box(root, Vector3(-8, 0.6, 0), Vector3(4.5, 0.45, 15.0), "wood", Color.WHITE, Vector3(0, 32, 0))
	_add_moving_platform(root, Vector3(5.0, 0.8, -6.5), Vector3(10.5, 3.3, -9.5), 0.78, Vector3(4.8, 0.6, 4.8), "wood")
	_add_box(root, Vector3(0, 5.5, -24), Vector3(12.5, 1.4, 10.5), "cliff")
	_add_bounce_mushroom(root, Vector3(0, -0.1, -18), 18.5, Color(0.24, 0.78, 0.96))

	for tp in [Vector3(-12, 0.4, 12), Vector3(10, 0.4, 16), Vector3(-18, 1.0, -13), Vector3(22, 3.2, -10)]:
		_add_tree(root, tp, "bark", Color(0.45, 0.95, 0.48), 5.4, "palm")
	_add_boulder(root, Vector3(11, 0.4, 10), 1.5, "cliff")
	_add_flowers(root, Vector3(-6, 0.4, 14), 10, 6.0)

	_add_flight_pad(root, Vector3(22.5, 3.2, -6.5))
	_add_npc(root, result, "dugger_cove", "Dugger", Vector3(-4, 0.4, 16), Color(0.68, 0.54, 0.36), "dialogue", "", npc_cb)
	_add_npc(root, result, "clara_cove", "Clara", Vector3(-17, 1.0, -9), Color(0.46, 0.86, 0.68), "clara_secret", "turnip", npc_cb)
	_add_portal(root, result, Vector3(0, 0.4, 24), "whispering_spire", "start", Color(0.76, 0.42, 1.0), portal_cb, "Back to Spire")

	CollectibleItem.spawn(root, "shard", "sunlit_cove", "s_dock", Vector3(11.8, 4.4, -14.0), "Lighthouse Deck Shard!")
	CollectibleItem.spawn(root, "shard", "sunlit_cove", "s_sky", Vector3(0, 15.0, -4), "Sky Cloud Shard!")
	CollectibleItem.spawn(root, "shard", "sunlit_cove", "s_cove", Vector3(-16, 2.6, -12), "Pirate Isle Shard!")
	CollectibleItem.spawn(root, "shard", "sunlit_cove", "s_deep", Vector3(0.0, -3.0, -13.5), "Sunken Treasure Shard!")
	_add_switch(root, Vector3(0, 6.2, -24), "sunlit_cove", "s_switch", Vector3(0, 8.2, -24), "Cliff Switch Shard!", "Shard appeared right on this cliff!")
	var g_pos := [Vector3(9, 1.8, 12), Vector3(-14, 2.2, -6), Vector3(18, 4.6, -20), Vector3(0, 14.8, -1), Vector3(-4, 7.6, -24)]
	for i in range(5):
		CollectibleItem.spawn(root, "glimp", "sunlit_cove", "g%d" % i, g_pos[i], GLIMP_COLORS[i])
	_add_chime_line(root, "sunlit_cove", Vector3(-9, 1.8, 10), Vector3(3.0, 0.0, 0.0), 6, "beach")
	_add_chime_line(root, "sunlit_cove", Vector3(-11, 2.0, 4), Vector3(-1.2, 0.0, -2.5), 6, "pier")
	_add_chime_line(root, "sunlit_cove", Vector3(4.0, 2.2, 2.0), Vector3(1.6, 0.48, -1.8), 6, "east")
	_add_chime_line(root, "sunlit_cove", Vector3(-8.0, -0.25, -14.0), Vector3(2.0, 0.0, 0.0), 6, "lagoon")
	_add_chime_line(root, "sunlit_cove", Vector3(-5, 7.5, -24), Vector3(2.0, 0.0, 0.0), 6, "arch")
	CollectibleItem.spawn(root, "hollow", "sunlit_cove", "h1", Vector3(18, 17.2, -14))
	CollectibleItem.spawn(root, "coin", "sunlit_cove", "c1", Vector3(-18, 2.2, -15))
	CollectibleItem.spawn(root, "wind", "sunlit_cove", "w1", Vector3(20.5, 4.4, -6.5))
	CollectibleItem.spawn(root, "wind", "sunlit_cove", "w2", Vector3(24.5, 4.4, -6.5))
	_add_enemy(root, Vector3(0, 0.5, 8), 4.0, 3.8)
	_add_enemy(root, Vector3(-16, 1.1, -10), 3.6, 3.6)


# -------------------------------------------------------------------------
# 4. MOSSFANG MARSH (Misty Swamp, Lily Pads, Bounce Mushrooms & Firefly Glow)
# -------------------------------------------------------------------------
static func _build_mossfang_marsh(root: Node3D, result: Dictionary, portal_cb: Callable, npc_cb: Callable) -> void:
	result["spawns"]["start"] = Vector3(0, 1.6, 18)
	_add_box(root, Vector3(0, -2.4, 0), Vector3(92, 1.0, 92), "moss", Color(0.45, 0.52, 0.42))
	_add_water(root, Vector3(0, -1.0, 0), Vector3(92, 1.6, 92), Color(0.38, 0.94, 0.30), true)
	_add_cyl(root, Vector3(0, -0.4, 16), 11.5, 13.5, 1.6, "moss")
	_add_cyl(root, Vector3(-16, -0.2, 4), 7.5, 8.5, 1.4, "moss")
	_add_cyl(root, Vector3(16, -0.2, 2), 7.5, 8.5, 1.4, "moss")
	_add_cyl(root, Vector3(0, 0.2, -16), 11.5, 12.5, 2.2, "stone", Color(0.76, 0.88, 0.72))
	for lp in [Vector3(0, -0.1, 4), Vector3(-8, 0.0, 8), Vector3(8, 0.0, 8), Vector3(-8, 0.1, -6), Vector3(8, 0.1, -6), Vector3(0, 0.2, -4)]:
		_add_cyl(root, lp, 3.3, 3.1, 0.45, "grass", Color(0.48, 0.92, 0.44))
	# Ruin tower (top = 6.2m) with seamless 25-degree stone ramp from north island (y=1.3)!
	_add_box(root, Vector3(0, 3.1, -26), Vector3(10.5, 6.2, 8.5), "stone", Color(0.70, 0.82, 0.68))
	_add_box(root, Vector3(0, 3.7, -17.5), Vector3(5.6, 0.8, 12.2), "stone", Color(0.76, 0.86, 0.74), Vector3(24.5, 0, 0))
	_add_bounce_mushroom(root, Vector3(-16, 0.5, 0), 18.0, Color(0.66, 0.32, 0.96))
	_add_waterfall(root, Vector3(0, 0.2, -21.5), 3.6, 6.0, 0.0, Color(0.44, 0.92, 0.42))
	for lp in [Vector3(-5,0.4,13), Vector3(5,0.4,13), Vector3(-5,1.3,-16), Vector3(5,1.3,-16)]:
		_add_lantern(root, lp, Color(0.65, 1.0, 0.42))

	for tp in [Vector3(-19, 0.4, 6), Vector3(19, 0.4, 5), Vector3(-9, 0.4, -18), Vector3(9, 0.4, -18)]:
		_add_tree(root, tp, "bark", Color(0.55, 0.86, 0.48), 4.8, "round")

	_add_npc(root, result, "thornwick_marsh", "Thornwick", Vector3(-4, 0.4, 14), Color(0.56, 0.28, 0.88), "thornwick_beetle", "", npc_cb)
	_add_npc(root, result, "clara_marsh", "Clara", Vector3(16, 0.5, 2), Color(0.46, 0.86, 0.68), "clara_secret", "pancakes", npc_cb)
	_add_portal(root, result, Vector3(0, 0.4, 23), "whispering_spire", "start", Color(0.76, 0.42, 1.0), portal_cb, "Back to Spire")

	CollectibleItem.spawn(root, "shard", "mossfang_marsh", "s_west", Vector3(-16, 2.2, 4), "West Bog Shard!")
	CollectibleItem.spawn(root, "shard", "mossfang_marsh", "s_east", Vector3(16, 2.2, 6), "East Lily Shard!")
	CollectibleItem.spawn(root, "shard", "mossfang_marsh", "s_center", Vector3(0, 2.2, -4), "Sunken Lily Shard!")
	CollectibleItem.spawn(root, "shard", "mossfang_marsh", "s_ruin", Vector3(0, 7.8, -26), "Ruin Crown Shard!")
	_add_switch(root, Vector3(0, 1.3, -16), "mossfang_marsh", "s_switch", Vector3(-6, 3.2, -16), "Swamp Switch Shard!", "Shard appeared on the west stone bank!")
	var g_pos := [Vector3(-8, 1.8, 8), Vector3(8, 1.8, 8), Vector3(-8, 1.9, -6), Vector3(8, 1.9, -6), Vector3(4, 7.6, -26)]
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
# 5. FROSTBELL PEAK (Alpine Snow, Crystal Ice, Moving Sled Platform & Snowman)
# -------------------------------------------------------------------------
static func _build_frostbell_peak(root: Node3D, result: Dictionary, portal_cb: Callable, npc_cb: Callable) -> void:
	result["spawns"]["start"] = Vector3(0, 1.6, 20)
	_add_cyl(root, Vector3(0, -1, 4), 31, 35, 2.0, "snow", Color(0.78, 0.84, 0.92))
	_add_cliff_ring(root, Vector3(0, -1.0, -4), 33, 12.0, 9, "cliff", Color(0.84, 0.90, 0.98))
	# Giant cheerful snowman landmark (with solid SphereShape3D colliders!)
	var sm_pos := Vector3(0, 0.0, -4)
	for info in [[0.0, 4.6], [5.8, 3.2], [9.8, 2.1]]:
		var sb_s := StaticBody3D.new()
		sb_s.collision_layer = 1
		sb_s.collision_mask = 0
		sb_s.position = sm_pos + Vector3(0, float(info[0]) + float(info[1]) * 0.75, 0)
		var cs_s := CollisionShape3D.new()
		var sshape := SphereShape3D.new()
		sshape.radius = float(info[1])
		cs_s.shape = sshape
		sb_s.add_child(cs_s)
		var sp := MeshInstance3D.new()
		var smesh := SphereMesh.new()
		smesh.radius = float(info[1]); smesh.height = float(info[1]) * 2.0
		sp.mesh = smesh
		sp.material_override = TextureFactory.get_material("snow", Color.WHITE, Vector3(2.2, 2.2, 2.2), 0.72)
		sb_s.add_child(sp)
		root.add_child(sb_s)
	var nose := MeshInstance3D.new()
	var nm := CylinderMesh.new()
	nm.top_radius = 0.08; nm.bottom_radius = 0.42; nm.height = 1.6
	nose.mesh = nm; nose.rotation_degrees = Vector3(90, 0, 0)
	var nmat := StandardMaterial3D.new(); nmat.albedo_color = Color(1.0, 0.46, 0.12)
	nose.material_override = nmat
	nose.position = sm_pos + Vector3(0, 11.4, 2.2)
	root.add_child(nose)
	_add_cyl(root, sm_pos + Vector3(0, 13.6, 0), 1.65, 1.65, 2.4, "stone", Color(0.24, 0.28, 0.42))

	_add_ice(root, Vector3(-16, 0.1, 4), Vector3(14, 0.6, 18))
	_add_ice(root, Vector3(16, 0.1, 4), Vector3(14, 0.6, 18))
	# Upper alpine summit (top = 6.2m) with seamless 24.1-degree dual ramps!
	_add_box(root, Vector3(0, 3.1, -22), Vector3(18.5, 6.2, 12.5), "snow")
	_add_ice(root, Vector3(-10, 3.1, -9.5), Vector3(5.6, 0.8, 15.2), Vector3(24.1, 0, 0))
	_add_box(root, Vector3(10, 3.1, -9.5), Vector3(5.6, 0.8, 15.2), "stone", Color(0.88, 0.92, 1.0), Vector3(24.1, 0, 0))
	_add_moving_platform(root, Vector3(16, 1.6, -4), Vector3(16, 5.4, -4), 0.95, Vector3(6.2, 0.85, 6.2), "ice", Color.WHITE)
	_add_lantern(root, Vector3(-6, 6.2, -18), Color(0.58, 0.92, 1.0))
	_add_lantern(root, Vector3(6, 6.2, -18), Color(0.58, 0.92, 1.0))

	for tp in [Vector3(-22, 0, 14), Vector3(22, 0, 14), Vector3(-20, 0, -10), Vector3(20, 0, -14)]:
		_add_tree(root, tp, "bark", Color(0.32, 0.76, 0.68), 4.8, "pine")

	_add_flight_pad(root, Vector3(18.2, 6.0, -12.0))
	_add_box(root, Vector3(16, 5.6, -12), Vector3(8.2, 0.8, 6.8), "snow")
	_add_npc(root, result, "clara_snow", "Clara", Vector3(-16, 0.5, 10), Color(0.46, 0.86, 0.68), "clara_secret", "ducks", npc_cb)
	_add_portal(root, result, Vector3(0, 0.0, 26), "whispering_spire", "start", Color(0.76, 0.42, 1.0), portal_cb, "Back to Spire")

	CollectibleItem.spawn(root, "shard", "frostbell_peak", "s_west", Vector3(-16, 2.2, 2), "Frozen Rink Shard!")
	CollectibleItem.spawn(root, "shard", "frostbell_peak", "s_east", Vector3(13.6, 7.6, -12.0), "Sky Pad Ledge Shard!")
	CollectibleItem.spawn(root, "shard", "frostbell_peak", "s_ridge", Vector3(0, 8.0, -22), "Summit Bell Shard!")
	CollectibleItem.spawn(root, "shard", "frostbell_peak", "s_hat", Vector3(0, 16.5, -4), "Snowman Hat Shard!")
	_add_switch(root, Vector3(6, 6.2, -22), "frostbell_peak", "s_switch", Vector3(-6, 8.0, -22), "Alpine Switch Shard!", "Shard appeared across the summit!")
	var g_pos := [Vector3(-12, 1.8, 12), Vector3(12, 1.8, 12), Vector3(-16, 1.8, -4), Vector3(16, 1.8, 8), Vector3(0, 8.0, -26)]
	for i in range(5):
		CollectibleItem.spawn(root, "glimp", "frostbell_peak", "g%d" % i, g_pos[i], GLIMP_COLORS[i])
	_add_chime_line(root, "frostbell_peak", Vector3(-8, 1.5, 16), Vector3(3.2, 0, 0), 6, "base")
	_add_chime_line(root, "frostbell_peak", Vector3(-16, 1.8, 10), Vector3(0, 0, -2.5), 6, "icew")
	_add_chime_line(root, "frostbell_peak", Vector3(16, 1.8, 10), Vector3(0, 0, -2.5), 6, "icee")
	_add_chime_line(root, "frostbell_peak", Vector3(-10, 2.8, -6), Vector3(0, 0.9, -1.9), 6, "ramp")
	_add_chime_line(root, "frostbell_peak", Vector3(-5, 7.6, -20), Vector3(2.0, 0, 0), 6, "top")
	CollectibleItem.spawn(root, "hollow", "frostbell_peak", "h1", Vector3(0, 1.6, 11))
	CollectibleItem.spawn(root, "coin", "frostbell_peak", "c1", Vector3(18, 1.6, 10))
	CollectibleItem.spawn(root, "wind", "frostbell_peak", "w1", Vector3(15.6, 6.8, -14.0))
	_add_enemy(root, Vector3(0, 0.2, 12), 4.6, 4.2)
	_add_enemy(root, Vector3(0, 6.4, -22), 5.0, 4.2)


# -------------------------------------------------------------------------
# 6. SKYROOT CANOPY (Colossal Autumn Tree, Spiral Bridges, Waterfall & Mushrooms)
# -------------------------------------------------------------------------
static func _build_skyroot_canopy(root: Node3D, result: Dictionary, portal_cb: Callable, npc_cb: Callable) -> void:
	result["spawns"]["start"] = Vector3(0, 1.6, 18)
	_add_cyl(root, Vector3(0, -1, 0), 29, 33, 2.0, "grass", Color(0.86, 0.72, 0.42))
	_add_cyl(root, Vector3(0, 11.0, 0), 6.2, 8.2, 22.0, "bark")
	_add_cyl(root, Vector3(0, 24.6, 0), 16.5, 12.2, 4.0, "autumn")
	_add_waterfall(root, Vector3(0, 0.0, 7.6), 3.2, 14.0, 0.0, Color(1.0, 0.82, 0.42))
	var step_count := 10
	for i in range(step_count):
		var ang := float(i) * 0.62
		var h := 2.2 + float(i) * 2.35
		var pos := Vector3(cos(ang) * 11.4, h, sin(ang) * 11.4)
		_add_box(root, pos, Vector3(6.4, 0.85, 5.4), "wood", Color(1.0, 0.86, 0.62), Vector3(0, -rad_to_deg(ang), 0))
		if i % 2 == 0:
			CollectibleItem.spawn(root, "chime", "skyroot_canopy", "sp_%d" % i, pos + Vector3(0, 1.6, 0))
	_add_box(root, Vector3(-16, 10, -10), Vector3(7.2, 1.0, 7.2), "autumn")
	_add_box(root, Vector3(16, 14, -10), Vector3(7.2, 1.0, 7.2), "autumn")
	_add_bounce_mushroom(root, Vector3(-12, 0.0, -4), 21.0, Color(1.0, 0.56, 0.16))
	# Upper moving elevator rises all the way to canopy crown (y=26.8m >= 26.6m top!) without Wind Feathers
	_add_moving_platform(root, Vector3(16.0, 14.0, -4.0), Vector3(17.6, 26.8, -6.0), 0.68, Vector3(5.2, 0.85, 5.2), "autumn")

	_add_flight_pad(root, Vector3(0, 0.0, 13))
	_add_npc(root, result, "thornwick_canopy", "Thornwick", Vector3(-6, 0.0, 15), Color(0.56, 0.28, 0.88), "thornwick_cloud", "", npc_cb)
	_add_portal(root, result, Vector3(0, 0.0, 23), "whispering_spire", "start", Color(0.76, 0.42, 1.0), portal_cb, "Back to Spire")

	CollectibleItem.spawn(root, "shard", "skyroot_canopy", "s_west", Vector3(-16, 12.2, -10), "Amber Branch Shard!")
	CollectibleItem.spawn(root, "shard", "skyroot_canopy", "s_east", Vector3(16, 16.2, -10), "Sunleaf Shard!")
	CollectibleItem.spawn(root, "shard", "skyroot_canopy", "s_crown", Vector3(0, 28.4, 0), "Skyroot Crown Shard!")
	CollectibleItem.spawn(root, "shard", "skyroot_canopy", "s_mid", Vector3(-11.39, 15.9, 0.47), "Spiral Perch Shard!")
	_add_switch(root, Vector3(10, 0.0, 12), "skyroot_canopy", "s_switch", Vector3(-10, 2.4, 12), "Root Switch Shard!", "Shard appeared near the west roots!")
	var g_pos := [Vector3(-12, 1.8, 8), Vector3(12, 1.8, 8), Vector3(-16, 12.0, -10), Vector3(16, 16.0, -10), Vector3(6, 28.2, 0)]
	for i in range(5):
		CollectibleItem.spawn(root, "glimp", "skyroot_canopy", "g%d" % i, g_pos[i], GLIMP_COLORS[i])
	_add_chime_line(root, "skyroot_canopy", Vector3(-10, 1.5, 16), Vector3(4.0, 0, 0), 5, "base")
	_add_chime_line(root, "skyroot_canopy", Vector3(-16, 11.8, -12), Vector3(0, 0, 2.0), 5, "wb")
	_add_chime_line(root, "skyroot_canopy", Vector3(16, 15.8, -12), Vector3(0, 0, 2.0), 5, "eb")
	_add_chime_line(root, "skyroot_canopy", Vector3(-6, 28.0, 0), Vector3(3.0, 0, 0), 5, "cr")
	_add_chime_line(root, "skyroot_canopy", Vector3(-6, 1.5, -14), Vector3(3.0, 0, 0), 5, "bk")
	CollectibleItem.spawn(root, "coin", "skyroot_canopy", "c1", Vector3(6, 1.5, 16))
	CollectibleItem.spawn(root, "coin", "skyroot_canopy", "c2", Vector3(-8, 1.5, 10))
	CollectibleItem.spawn(root, "hollow", "skyroot_canopy", "h1", Vector3(0, 28.4, 8))
	CollectibleItem.spawn(root, "wind", "skyroot_canopy", "w1", Vector3(3, 1.4, 13))
	_add_enemy(root, Vector3(0, 0.2, -16), 5.0, 4.0)


# -------------------------------------------------------------------------
# 7. VEXA'S QUIZ TOWER (Glowing Board-Game Trivia Floor)
# -------------------------------------------------------------------------
static func _build_quiz_tower(root: Node3D, result: Dictionary, portal_cb: Callable, _npc_cb: Callable) -> void:
	result["spawns"]["start"] = Vector3(0, 1.6, 10)
	_add_cyl(root, Vector3(0, -1, 0), 19, 21, 2.0, "spire_floor")
	for gx in range(-2, 3):
		for gz in range(-2, 3):
			var c := Color(1.0, 0.80, 0.22) if (gx + gz) % 2 == 0 else Color(0.62, 0.28, 0.88)
			_add_box(root, Vector3(gx * 3.8, 0.05, gz * 3.8), Vector3(3.4, 0.22, 3.4), "stone", c, Vector3.ZERO, 0.35)
	for lp in [Vector3(-12,0,-12), Vector3(12,0,-12), Vector3(-12,0,12), Vector3(12,0,12)]:
		_add_lantern(root, lp, Color(1.0, 0.42, 0.94))
	_add_portal(root, result, Vector3(0, 0.0, 13), "whispering_spire", "start", Color(0.76, 0.42, 1.0), portal_cb, "Back to Spire")
	CollectibleItem.spawn(root, "berry", "", "", Vector3(-6, 1.4, 8))
	CollectibleItem.spawn(root, "seeds", "", "", Vector3(6, 1.4, 8))


# -------------------------------------------------------------------------
# 8. SPIRE ROOFTOP (Dramatic Final Boss Arena against Lady Vexa)
# -------------------------------------------------------------------------
static func _build_spire_rooftop(root: Node3D, result: Dictionary, boss_cb: Callable, npc_cb: Callable) -> void:
	result["spawns"]["start"] = Vector3(0, 1.6, 14)
	_add_cyl(root, Vector3(0, -1, 0), 23, 25, 2.0, "spire_floor")
	for i in range(12):
		var a := float(i) * TAU / 12.0
		_add_box(root, Vector3(cos(a) * 21.0, 1.2, sin(a) * 21.0), Vector3(3.2, 2.8, 1.9), "stone", Color(0.78, 0.72, 0.92), Vector3(0, -rad_to_deg(a) + 90, 0))
		if i % 3 == 0:
			_add_lantern(root, Vector3(cos(a) * 18.0, 0.0, sin(a) * 18.0), Color(0.95, 0.36, 1.0))
	for i in range(4):
		var a := float(i) * TAU / 4.0 + 0.4
		CollectibleItem.spawn(root, "seeds" if i % 2 == 0 else "aegis", "", "", Vector3(cos(a) * 14.0, 1.3, sin(a) * 14.0))
		CollectibleItem.spawn(root, "berry", "", "", Vector3(cos(a + 0.35) * 14.0, 1.3, sin(a + 0.35) * 14.0))

	var beacon := WorldEntities.GlimpBeacon.new()
	beacon.position = Vector3(0, 0, 0)
	root.add_child(beacon)
	result["beacon"] = beacon

	var boss := BossVexa.new()
	boss.position = Vector3(0, 2.7, -10.5)
	if boss_cb.is_valid():
		boss.boss_defeated.connect(boss_cb)
	root.add_child(boss)
	result["boss"] = boss

	_add_npc(root, result, "dugger_rooftop", "Pip Tip", Vector3(-4, 0, 13), Color(1.0, 0.82, 0.24), "dialogue", "", npc_cb)
