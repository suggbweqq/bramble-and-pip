extends Node3D
## Headless Godot 4.3 automated gameplay & physics verification suite for Bramble & Pip.

var failures: Array[String] = []


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)
		push_error("FAIL: " + msg)
	else:
		print("PASS: " + msg)


func _ready() -> void:
	await get_tree().process_frame
	print("=== BRAMBLE & PIP HEADLESS GAMEPLAY TEST SUITE ===")
	_test_game_state_and_save()
	await _test_all_zones_build()
	await _test_player_controller()
	_test_boss_and_beacon()
	_test_quiz_data()
	await _test_v2_visuals_and_gimmicks()
	_test_v21_settings_camera_and_physics()
	_test_v22_npcs_and_optimizations()
	_test_v23_brightness_and_ui()
	await _test_v24_geometry_and_bugfixes()
	_test_v25_polish_and_fixes()
	_test_v251_strict_audit_fixes()
	_test_v252_live_browser_fixes()

	if failures.is_empty():
		print("ALL_BRAMBLE_TESTS_PASSED")
		get_tree().quit(0)
	else:
		print("TESTS_FAILED_COUNT=%d" % failures.size())
		get_tree().quit(1)


func _test_game_state_and_save() -> void:
	GameState.reset_new_game()
	_assert(GameState.health == 5 and GameState.max_health == 5, "Initial health is 5/5")
	_assert(GameState.get_total_shards() == 0, "Initial shards is 0")

	# Test 5 Glimps bonus Star Shard
	for i in range(5):
		GameState.collect_glimp("sunlit_cove", "tg%d" % i, "Azure")
	_assert(GameState.get_zone_glimp_count("sunlit_cove") == 5, "5 Glimps recorded in sunlit_cove")
	_assert(GameState.get_total_shards() == 1, "Rescuing 5 Glimps grants 1 bonus Star Shard")

	# Hollow berry max HP upgrade
	for i in range(3):
		GameState.collect_hollow_berry("clover_valley", "th%d" % i)
	_assert(GameState.max_health == 6, "3 Hollow Berries upgrade max HP to 6")

	# Portal unlock check
	var chk_cove := GameState.can_enter_world("sunlit_cove")
	_assert(bool(chk_cove["ok"]), "Sunlit Cove unlocks with 1 Star Shard")
	var chk_quiz := GameState.can_enter_world("quiz_tower")
	_assert(not bool(chk_quiz["ok"]), "Quiz Tower locked before 16 shards / 100 chimes")

	# Save/load round-trip
	GameState.learn_clara_secret("turnip")
	GameState.save_game()
	GameState.collected_shards.clear()
	GameState.clara_secrets_learned.clear()
	var loaded := GameState.load_game()
	_assert(loaded and GameState.get_total_shards() == 1 and GameState.clara_secrets_learned.has("turnip"), "Save/Load preserves shards and Clara secrets")


func _test_all_zones_build() -> void:
	GameState.reset_new_game()
	var shard_count := 0
	var chime_count := 0
	for zid in GameState.WORLD_ORDER:
		var holder := Node3D.new()
		add_child(holder)
		var built := WorldBuilder.build_zone(holder, zid)
		_assert(built["spawns"].has("start"), "Zone '%s' has start spawn" % zid)
		for child in holder.get_children():
			if child is CollectibleItem:
				var c := child as CollectibleItem
				if c.kind == "shard": shard_count += 1
				elif c.kind == "chime": chime_count += 1
			elif child is WorldEntities.SlamSwitch:
				shard_count += 1
		if zid in ["sunlit_cove", "mossfang_marsh", "frostbell_peak", "skyroot_canopy"]:
			shard_count += 1 # 5 Glimps bonus shard per themed world
		holder.free()
	await get_tree().physics_frame
	print("Total reachable before quiz: shards=%d chimes=%d" % [shard_count, chime_count])
	_assert(shard_count >= 16, "Enough Star Shards reachable (%d >= 16)" % shard_count)
	_assert(chime_count >= 100, "Enough Sun Chimes reachable (%d >= 100)" % chime_count)


func _test_player_controller() -> void:
	GameState.reset_new_game()
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 1
	var fc := CollisionShape3D.new()
	var fb := BoxShape3D.new()
	fb.size = Vector3(40, 1, 40)
	fc.shape = fb
	floor_body.add_child(fc)
	floor_body.position = Vector3(0, -0.5, 0)
	add_child(floor_body)

	var p := BrambleController.new()
	add_child(p)
	p.teleport_to(Vector3(0, 1.0, 0), 0.0)
	await get_tree().physics_frame

	# Simulate Jump
	p.coyote_timer = 0.14
	p.trigger_jump_press()
	p._physics_process(1.0 / 60.0)
	_assert(p.velocity.y > 8.0, "Jump produces upward velocity (%.2f)" % p.velocity.y)
	p.trigger_jump_release()

	# Simulate Double-Jump Flutter
	p._physics_process(1.0 / 60.0)
	p.can_flutter = true
	p.trigger_jump_press()
	p._physics_process(1.0 / 60.0)
	_assert(p.is_fluttering, "Mid-air jump triggers Pip wing flutter")
	p.trigger_jump_release()

	# Simulate Shield Burst
	var before_aegis := GameState.aegis_feathers
	p.trigger_shield()
	p._physics_process(1.0 / 60.0)
	_assert(p.is_shielded and GameState.aegis_feathers == before_aegis - 1, "Aegis Shield activates and spends 1 feather")

	# Simulate Seed Shot
	var shot_fired := [false]
	p.shoot_requested.connect(func(_o, _d): shot_fired[0] = true)
	p.trigger_shoot()
	p._physics_process(1.0 / 60.0)
	_assert(shot_fired[0], "Seed Shot emits projectile signal")

	# Simulate Flight Launch
	p.launch_flight(14.0)
	_assert(p.is_flying and p.velocity.y >= 13.0, "Flight Pad launches Bramble & Pip into flight")

	# Simulate Form Shift steep slope angle
	GameState.set_form("beetle")
	_assert(rad_to_deg(p.floor_max_angle) >= 60.0, "Moss Beetle boosts steep slope angle")

	# Simulate Swim state
	p.set_water_state(true, 5.0, false)
	_assert(p.in_water, "Swim state activates cleanly")
	p.set_water_state(false)
	p.free()
	floor_body.free()


func _test_boss_and_beacon() -> void:
	var holder := Node3D.new()
	add_child(holder)
	var defeated := [false]
	var built := WorldBuilder.build_zone(holder, "spire_rooftop", func(): defeated[0] = true)
	var boss: BossVexa = built["boss"]
	var beacon: WorldEntities.GlimpBeacon = built["beacon"]
	_assert(boss != null and beacon != null, "Spire Rooftop spawns Lady Vexa and Great Glimp Beacon")
	beacon.beacon_fired.connect(func(): boss.defeat_by_beacon())
	boss.beacon_phase_started.connect(func(): beacon.activate_final_phase())
	boss.start_battle()
	for i in range(9):
		boss.on_seed_hit()
	_assert(boss.phase == 3 and beacon.active, "Lady Vexa enters Phase 3 and wakes the Great Glimp Beacon")
	for i in range(3):
		beacon.on_seed_hit()
	_assert(defeated[0] and boss.defeated, "Charging Great Glimp Beacon defeats Lady Vexa")
	holder.free()


func _test_quiz_data() -> void:
	_assert(DialogueData.QUIZ_QUESTIONS.size() >= 7, "Quiz Tower has 7 trivia questions")
	for q in DialogueData.QUIZ_QUESTIONS:
		var opts: Array = q["options"]
		var ans: int = int(q["answer"])
		_assert(opts.size() == 4 and ans >= 0 and ans < 4, "Quiz question valid answer index")


func _test_v2_visuals_and_gimmicks() -> void:
	var tex_kinds := ["grass", "stone", "sand", "wood", "snow", "ice", "moss", "bark", "autumn", "water", "toxic", "cliff", "spire_floor"]
	for k in tex_kinds:
		var t := TextureFactory.get_texture(k)
		_assert(t != null and t.get_width() == 96, "TextureFactory generates '%s' texture" % k)
	var holder := Node3D.new()
	add_child(holder)
	var mp := WorldEntities.MovingPlatform.new()
	mp.start_pos = Vector3(0, 1, 0)
	mp.end_pos = Vector3(0, 5, 0)
	mp.speed = 1.6
	holder.add_child(mp)
	for i in range(30):
		await get_tree().physics_frame
	_assert(mp.position.y > 1.2, "MovingPlatform smoothly moves toward target (y=%.3f)" % mp.position.y)
	var bm := WorldEntities.BounceMushroom.new()
	holder.add_child(bm)
	var wf := WorldEntities.Waterfall.new()
	holder.add_child(wf)
	wf._process(0.25)
	_assert(bm.launch_velocity >= 18.0, "BounceMushroom configured with high impulse")
	holder.free()


func _test_v21_settings_camera_and_physics() -> void:
	GameState.set_graphics_quality("low")
	GameState.button_size = "xl"
	GameState.camera_sensitivity = 1.4
	GameState.invert_y = true
	GameState.save_game()
	GameState.graphics_quality = "high"
	GameState.button_size = "normal"
	GameState.camera_sensitivity = 0.8
	GameState.invert_y = false
	var loaded := GameState.load_game()
	_assert(loaded and GameState.graphics_quality == "low" and GameState.button_size == "xl" and absf(GameState.camera_sensitivity - 1.4) < 0.01 and GameState.invert_y, "Settings persist cleanly across save/load")
	_assert(GameState.button_scale_factor() > 1.3, "XL button scale factor enlarges controls")
	GameState.set_graphics_quality("high")
	GameState.button_size = "large"
	GameState.camera_sensitivity = 1.0
	GameState.invert_y = false

	# Verify OrbitCamera smooth exponential damping
	var dummy := Node3D.new()
	add_child(dummy)
	var cam := OrbitCamera.new()
	add_child(cam)
	cam.attach_to(dummy)
	cam.rotate_by(0.8, 0.1)
	cam._physics_process(1.0 / 60.0)
	_assert(absf(cam.yaw) > 0.01 and absf(cam.yaw) < absf(cam.target_yaw) + 0.05, "OrbitCamera smoothly damps toward target yaw (yaw=%.3f)" % cam.yaw)
	cam.free()
	dummy.free()

	# Verify Roll-Jump momentum trick in BrambleController
	var p := BrambleController.new()
	add_child(p)
	p.teleport_to(Vector3(0, 6.0, 0), 0.0)
	p.is_rolling = true
	p.roll_timer = 0.35
	p.roll_dir = Vector3(0, 0, -1)
	p.coyote_timer = 0.16
	p.trigger_jump_press()
	p._physics_process(1.0 / 60.0)
	_assert(p.velocity.y > 12.5 and absf(p.velocity.z) > 14.0, "Roll-Jump grants boosted height (%.2f) and forward speed (%.2f)" % [p.velocity.y, absf(p.velocity.z)])
	p.free()


func _test_v22_npcs_and_optimizations() -> void:
	for pair in [["dugger_meadow", "dialogue"], ["clara_cove", "clara_secret"], ["thornwick_marsh", "thornwick_beetle"], ["dugger_rooftop", "dialogue"]]:
		var rig := NPCMeshes.build(pair[0], pair[1], Color.WHITE)
		_assert(rig != null and rig.get_child_count() >= 4, "NPC '%s' has bespoke multi-part 3D model (%d parts)" % [pair[0], rig.get_child_count()])
		rig.free()
	var bolt := GameProjectile.create(Vector3.ZERO, Vector3.FORWARD, false, 10.0)
	add_child(bolt)
	_assert(bolt.is_in_group("enemy_bolts"), "Enemy bolts tagged for cleanup on boss defeat")
	bolt.free()


func _test_v23_brightness_and_ui() -> void:
	_assert(GameState.brightness <= 0.95 and GameState.brightness >= 0.70, "Balanced default brightness avoids mobile glare (%.2f)" % GameState.brightness)
	GameState.brightness = 0.80
	GameState.save_game()
	GameState.brightness = 1.15
	var loaded := GameState.load_game()
	_assert(loaded and absf(GameState.brightness - 0.80) < 0.01, "Brightness setting persists across save/load")
	GameState.brightness = 0.90
	_assert(GameState.button_scale_factor() >= 1.30, "LARGE default button scale is extra big (%.2f)" % GameState.button_scale_factor())
	var gp := UIStyle.glass_panel()
	_assert(gp != null and gp.corner_radius_top_left >= 20, "UIStyle glass panel builds modern rounded style")


func _test_v24_geometry_and_bugfixes() -> void:
	# 1. Verify Sunlit Cove s_dock Star Shard is OUTSIDE the solid lighthouse tower (r=3.3 at (18,-14))
	var holder := Node3D.new()
	add_child(holder)
	WorldBuilder.build_zone(holder, "sunlit_cove")
	var found_dock := false
	for child in holder.get_children():
		if child is CollectibleItem and (child as CollectibleItem).item_id == "s_dock":
			found_dock = true
			var dist := Vector2(child.position.x - 18.0, child.position.z + 14.0).length()
			_assert(dist > 4.0, "Sunlit Cove s_dock shard outside lighthouse tower (dist=%.2f)" % dist)
	_assert(found_dock, "Sunlit Cove s_dock shard exists")
	holder.free()

	# 2. Verify Frostbell Peak s_east shard is separated from Flight Pad
	var fh := Node3D.new()
	add_child(fh)
	WorldBuilder.build_zone(fh, "frostbell_peak")
	var shard_pos := Vector3.ZERO
	var pad_pos := Vector3.ZERO
	var has_s := false
	var has_p := false
	for child in fh.get_children():
		if child is CollectibleItem and (child as CollectibleItem).item_id == "s_east":
			shard_pos = child.position; has_s = true
		elif child is WorldEntities.FlightPad:
			pad_pos = child.position; has_p = true
	_assert(has_s and has_p and Vector2(shard_pos.x - pad_pos.x, shard_pos.z - pad_pos.z).length() >= 3.5, "Frostbell s_east shard separated from Flight Pad")
	fh.free()

	# 3. Verify Clover Valley s_switch shard lands over solid stone bridge (x in -4.5..4.5)
	var ch := Node3D.new()
	add_child(ch)
	WorldBuilder.build_zone(ch, "clover_valley")
	for child in ch.get_children():
		if child is WorldEntities.SlamSwitch:
			var sw := child as WorldEntities.SlamSwitch
			_assert(absf(sw.target_shard_pos.x) <= 4.0, "Clover Valley switch shard lands over bridge (x=%.2f)" % sw.target_shard_pos.x)
	ch.free()

	# 4. Verify TouchControls blocks overlap-free layout & hides on overlay
	var tc := TouchControls.new()
	add_child(tc)
	var p := BrambleController.new()
	add_child(p)
	tc.player = p
	GameState.active_overlay = true
	tc._process(0.016)
	_assert(not tc._root.visible, "TouchControls hides when overlay/menu is active")
	GameState.active_overlay = false
	tc._process(0.016)
	_assert(tc._root.visible, "TouchControls shows again during gameplay")
	# Check pairwise button bounding-circle non-overlap at XL size!
	GameState.button_size = "xl"
	tc._rebuild_controls()
	await get_tree().process_frame
	var btns: Array[Button] = []
	for child in tc._root.get_children():
		if child is Button:
			btns.append(child as Button)
	var overlaps := 0
	for i in range(btns.size()):
		for j in range(i + 1, btns.size()):
			var a := btns[i]
			var b := btns[j]
			var ca := Vector2(a.offset_left + a.offset_right, a.offset_top + a.offset_bottom) * 0.5
			var cb := Vector2(b.offset_left + b.offset_right, b.offset_top + b.offset_bottom) * 0.5
			var rsum := ((a.offset_right - a.offset_left) + (b.offset_right - b.offset_left)) * 0.5
			if ca.distance_to(cb) < rsum - 2.0:
				overlaps += 1
				push_error("Button overlap: %s vs %s (dist=%.1f < %.1f)" % [a.text, b.text, ca.distance_to(cb), rsum])
	_assert(overlaps == 0, "Zero TouchControls button overlaps at XL size (%d buttons)" % btns.size())
	GameState.button_size = "large"
	tc.free()
	p.free()

	# 5. Verify Whispering Spire Quiz Tower stairs ramp reaches 8.4m terrace cleanly
	var sh := Node3D.new()
	add_child(sh)
	WorldBuilder.build_zone(sh, "whispering_spire")
	var max_ramp_top := 0.0
	for child in sh.get_children():
		if child is StaticBody3D and absf(child.rotation_degrees.x) > 15.0:
			var cs := child.get_child(0) as CollisionShape3D
			var bs := cs.shape as BoxShape3D
			var top_y: float = child.position.y + bs.size.z * 0.5 * sin(deg_to_rad(absf(child.rotation_degrees.x)))
			max_ramp_top = maxf(max_ramp_top, top_y)
	_assert(max_ramp_top >= 8.0, "Whispering Spire upper ramp reaches Quiz Tower terrace (top=%.2fm >= 8.0m)" % max_ramp_top)
	sh.free()

	# 6. Verify Mossfang Marsh & Frostbell Peak summit ramps reach 6.2m tops cleanly
	for zpair in [["mossfang_marsh", 6.0], ["frostbell_peak", 6.0]]:
		var zh := Node3D.new()
		add_child(zh)
		WorldBuilder.build_zone(zh, zpair[0])
		var best_top := 0.0
		for child in zh.get_children():
			if child is StaticBody3D and absf(child.rotation_degrees.x) > 15.0:
				var cs := child.get_child(0) as CollisionShape3D
				var bs := cs.shape as BoxShape3D
				best_top = maxf(best_top, child.position.y + bs.size.z * 0.5 * sin(deg_to_rad(absf(child.rotation_degrees.x))))
		_assert(best_top >= float(zpair[1]), "Zone '%s' ramp reaches summit (top=%.2fm >= %.2fm)" % [zpair[0], best_top, float(zpair[1])])
		zh.free()


func _test_v25_polish_and_fixes() -> void:
	# 1. collect_chime() and collect_coin() auto-save to disk without manual save_game()
	GameState.reset_new_game()
	GameState.collect_chime("clover_valley", "autosave_chime_1")
	GameState.collect_coin("sunlit_cove", "autosave_coin_1")
	GameState.collected_chimes.clear()
	GameState.collected_coins.clear()
	GameState.mystic_coins = 0
	var loaded := GameState.load_game()
	_assert(loaded and GameState.get_total_chimes() == 1 and GameState.mystic_coins == 1, "collect_chime() and collect_coin() auto-persist across load_game()")

	# 2. Multi-part 3D feathers (wind & aegis) have >= 4 parts (quill + 3 vanes)
	for kind in ["wind", "aegis"]:
		var fh := Node3D.new()
		add_child(fh)
		var item := CollectibleItem.spawn(fh, kind, "", "", Vector3.ZERO)
		var rig: Node = null
		for c in item.get_children():
			if c is Node3D and not (c is CollisionShape3D):
				rig = c
				break
		_assert(rig != null and rig.get_child_count() >= 4, "Collectible '%s' uses multi-part 3D feather mesh (%d parts)" % [kind, rig.get_child_count() if rig != null else 0])
		fh.free()

	# 3. SlamSwitch hint label exists and shows before slam
	var swh := Node3D.new()
	add_child(swh)
	var sw := WorldEntities.SlamSwitch.new()
	sw.hint_text = "Shard appeared on the stone bridge!"
	swh.add_child(sw)
	_assert(sw._hint_lbl != null and sw._hint_lbl.visible and sw._hint_lbl.text.contains("SLAM"), "SlamSwitch displays visible floating SLAM! hint before activation")
	swh.free()

	# 4. Clover Valley cliff ring uses rounded tapered cylinders (zero skinny box pillars)
	var cv := Node3D.new()
	add_child(cv)
	WorldBuilder.build_zone(cv, "clover_valley")
	var cliff_cyls := 0
	var skinny_boxes := 0
	for c in cv.get_children():
		if c is StaticBody3D and c.get_child_count() >= 2:
			var cs := c.get_child(0) as CollisionShape3D
			var mi := c.get_child(1) as MeshInstance3D
			if mi != null and mi.mesh is CylinderMesh and cs != null and (cs.shape is CylinderShape3D or cs.shape is ConvexPolygonShape3D):
				var cm := mi.mesh as CylinderMesh
				if cm.height >= 4.0 and maxf(cm.top_radius, cm.bottom_radius) >= 3.0:
					cliff_cyls += 1
			elif cs != null and cs.shape is BoxShape3D:
				var bs := cs.shape as BoxShape3D
				if bs.size.y >= 7.0 and bs.size.z <= 3.7 and absf(c.position.x) > 20.0:
					skinny_boxes += 1
	_assert(cliff_cyls >= 9 and skinny_boxes == 0, "Clover Valley rim uses %d sculpted hill cylinders and %d skinny boxes" % [cliff_cyls, skinny_boxes])
	cv.free()

	# 5. Skyroot Canopy elevator reaches crown (>= 26.0m, canopy top is 26.6m)
	var sk := Node3D.new()
	add_child(sk)
	WorldBuilder.build_zone(sk, "skyroot_canopy")
	var max_mp_y := 0.0
	for c in sk.get_children():
		if c is WorldEntities.MovingPlatform:
			var mp := c as WorldEntities.MovingPlatform
			max_mp_y = maxf(max_mp_y, maxf(mp.start_pos.y, mp.end_pos.y))
	_assert(max_mp_y >= 26.0, "Skyroot Canopy elevator reaches crown (max_y=%.2fm >= 26.0m)" % max_mp_y)
	sk.free()

	# 6. Frostbell Peak Giant Snowman has 3 solid SphereShape3D colliders
	var fp := Node3D.new()
	add_child(fp)
	WorldBuilder.build_zone(fp, "frostbell_peak")
	var sphere_colliders := 0
	for c in fp.get_children():
		if c is StaticBody3D and c.get_child_count() > 0:
			var cs := c.get_child(0) as CollisionShape3D
			if cs != null and cs.shape is SphereShape3D:
				sphere_colliders += 1
	_assert(sphere_colliders == 3, "Frostbell Peak Giant Snowman has 3 solid SphereShape3D colliders (got %d)" % sphere_colliders)
	fp.free()

	# 7. SettingsOverlay close_settings() emits closed & hides overlay
	var so := SettingsOverlay.new()
	add_child(so)
	var closed_fired := [false]
	so.closed.connect(func(): closed_fired[0] = true)
	so.open_settings()
	so.close_settings()
	_assert(closed_fired[0] and not so.visible, "SettingsOverlay.close_settings() hides UI and emits closed signal")
	so.free()


func _test_v251_strict_audit_fixes() -> void:
	# 1. Tapered cylinder uses ConvexPolygonShape3D (no invisible 4m rim overhang!)
	var ch := Node3D.new()
	add_child(ch)
	var tapered := WorldBuilder._add_cyl(ch, Vector3.ZERO, 2.0, 6.0, 5.0, "cliff")
	var tcs := tapered.get_child(0) as CollisionShape3D
	_assert(tcs != null and tcs.shape is ConvexPolygonShape3D, "Tapered _add_cyl() uses exact ConvexPolygonShape3D frustum")
	ch.free()

	# 2. Sunlit Cove: s_deep outside beach collider & east/lagoon chimes clear of lighthouse collider
	var sc := Node3D.new()
	add_child(sc)
	WorldBuilder.build_zone(sc, "sunlit_cove")
	var s_deep_ok := false
	var bad_cove_chimes := 0
	for c in sc.get_children():
		if c is CollectibleItem:
			var it := c as CollectibleItem
			if it.item_id == "s_deep":
				var d_beach := Vector2(it.position.x, it.position.z - 12.0).length()
				s_deep_ok = (d_beach >= 23.0)
			elif it.kind == "chime":
				var d_lh := Vector2(it.position.x - 18.0, it.position.z + 14.0).length()
				if d_lh < 11.4 and it.position.y < 3.1:
					bad_cove_chimes += 1
	_assert(s_deep_ok and bad_cove_chimes == 0, "Sunlit Cove s_deep in open lagoon & 0 chimes buried in lighthouse (bad=%d)" % bad_cove_chimes)
	sc.free()

	# 3. Clover Valley: all yard chimes outside ridge box (-7.5..7.5, -10..2) & enemy clear of walls
	var cv := Node3D.new()
	add_child(cv)
	WorldBuilder.build_zone(cv, "clover_valley")
	var bad_yard := 0
	var bad_enemy := 0
	for c in cv.get_children():
		if c is CollectibleItem and (c as CollectibleItem).item_id.begins_with("yard_"):
			if absf(c.position.x) <= 7.5 and c.position.z >= -10.0 and c.position.z <= 2.0 and c.position.y < 4.8:
				bad_yard += 1
		elif c is WorldEntities.PatrolEnemy and c.position.x < 0.0:
			var pe := c as WorldEntities.PatrolEnemy
			if pe.position.x + pe.patrol_radius > -7.5 and pe.position.z - pe.patrol_radius < 2.0:
				bad_enemy += 1
	_assert(bad_yard == 0 and bad_enemy == 0, "Clover Valley 0 yard chimes buried & west enemy clear of walls (chimes=%d enemy=%d)" % [bad_yard, bad_enemy])
	cv.free()

	# 4. Skyroot Canopy: s_mid within 2.5m above step 5 (zero 11m mid-air gap!)
	var sk := Node3D.new()
	add_child(sk)
	WorldBuilder.build_zone(sk, "skyroot_canopy")
	var s_mid_ok := false
	var step5 := Vector3(cos(5.0 * 0.62) * 11.4, 2.2 + 5.0 * 2.35 + 0.425, sin(5.0 * 0.62) * 11.4)
	for c in sk.get_children():
		if c is CollectibleItem and (c as CollectibleItem).item_id == "s_mid":
			var it := c as CollectibleItem
			var horiz := Vector2(it.position.x - step5.x, it.position.z - step5.z).length()
			var vert: float = it.position.y - step5.y
			s_mid_ok = (horiz <= 1.2 and vert >= 0.8 and vert <= 2.5)
	_assert(s_mid_ok, "Skyroot Canopy s_mid perched directly above spiral step 5")
	sk.free()

	# 5. SlamSwitch ignores bullets (strictly matches floating '▼ SLAM!' hint)
	var sw := WorldEntities.SlamSwitch.new()
	_assert(not sw.has_method("on_seed_hit"), "SlamSwitch does not trigger from remote Seed Shots")
	sw.free()

	# 6. Hold-to-dive works via touch_slam_held in both water and flight
	var p := BrambleController.new()
	add_child(p)
	p.teleport_to(Vector3(0, 2.0, 0), PI * 0.5)
	p.set_water_state(true, 4.0, false)
	p.touch_slam_held = true
	p._physics_process(1.0 / 60.0)
	_assert(p.velocity.y < -5.0, "Holding touch SLAM button dives continuously underwater (vy=%.2f)" % p.velocity.y)
	p.set_water_state(false)
	p.is_flying = true
	p._physics_process(1.0 / 60.0)
	_assert(p.velocity.y < -5.0, "Holding touch SLAM button dives continuously in Flight Mode (vy=%.2f)" % p.velocity.y)
	p.touch_slam_held = false
	p.is_flying = false

	# 7. Seed Shot fires forward even when joystick pulled down (no accidental 180-deg reverse shot!)
	var shot_dir := [Vector3.ZERO]
	p.shoot_requested.connect(func(_o, d): shot_dir[0] = d)
	p.facing_angle = 0.0 # facing +Z toward camera
	p.touch_move = Vector2(0.0, 1.0)
	p.shoot_cooldown = 0.0
	p.trigger_shoot()
	p._physics_process(1.0 / 60.0)
	_assert(shot_dir[0].z > 0.9, "Seed Shot fires forward in facing_angle even with down joystick (dir.z=%.2f)" % shot_dir[0].z)

	# 8. Vertical/toxic knockback pushes opposite facing_angle (not hardcoded world -Z!)
	p.facing_angle = PI * 0.5 # facing +X, so pushback should be -X!
	p.invuln_timer = 0.0
	p.apply_damage(1, p.global_position + Vector3(0, -1, 0))
	_assert(p.velocity.x < -5.0, "Toxic knockback pushes opposite facing_angle (vx=%.2f)" % p.velocity.x)
	p.free()

	# 9. QuizOverlay cancel_quiz() hides & invalidates pending quiz session
	var qo := QuizOverlay.new()
	add_child(qo)
	qo.start_quiz()
	var prev_s := qo._quiz_session
	qo.cancel_quiz()
	_assert(not qo.visible and qo._quiz_session > prev_s, "QuizOverlay.cancel_quiz() clears active session safely")
	qo.free()


func _test_v252_live_browser_fixes() -> void:
	# 1. PatrolEnemy horns seated on head (y <= 0.65, NOT floating at 1.24!)
	var eh := Node3D.new()
	add_child(eh)
	var pe := WorldEntities.PatrolEnemy.new()
	eh.add_child(pe)
	var max_horn_y := 0.0
	var horn_count := 0
	for child in pe._body_mesh.get_children():
		if child is MeshInstance3D and (child as MeshInstance3D).mesh is CylinderMesh:
			horn_count += 1
			max_horn_y = maxf(max_horn_y, (child as MeshInstance3D).position.y)
	_assert(horn_count == 2 and max_horn_y <= 0.65, "PatrolEnemy horns attached cleanly on head (count=%d max_y=%.2f)" % [horn_count, max_horn_y])
	eh.free()

	# 2. WorldPortal includes top stone arch lintel & rotates ring in-plane without flipping
	var ph := Node3D.new()
	add_child(ph)
	var wp := WorldEntities.WorldPortal.new()
	wp.target_zone = "whispering_spire"
	ph.add_child(wp)
	var start_normal := wp._ring.global_transform.basis.y
	wp._process(0.5)
	var after_normal := wp._ring.global_transform.basis.y
	_assert(start_normal.distance_to(after_normal) < 0.01, "WorldPortal ring spins strictly in-plane (drift=%.4f)" % start_normal.distance_to(after_normal))
	var has_lintel := false
	for child in wp.get_children():
		if child is MeshInstance3D and (child as MeshInstance3D).mesh is BoxMesh and child.position.y > 3.5:
			has_lintel = true
	_assert(has_lintel, "WorldPortal has sculpted stone arch lintel beam")
	ph.free()

	# 3. Clover Valley Dugger stands clear of stone ramp edge (x <= -4.8)
	var cv := Node3D.new()
	add_child(cv)
	WorldBuilder.build_zone(cv, "clover_valley")
	var dugger_ok := false
	for child in cv.get_children():
		if child is WorldEntities.NPCActor and (child as WorldEntities.NPCActor).npc_id == "dugger_meadow":
			dugger_ok = (child.position.x <= -4.8)
	_assert(dugger_ok, "Clover Valley Dugger stands cleanly clear of the stone ramp edge")
	cv.free()
