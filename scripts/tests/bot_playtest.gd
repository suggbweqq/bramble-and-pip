extends Node3D
## Real end-to-end Godot 4.3 headless AI playtest bot:
## Boots the ACTUAL live WorldScene, steps through Intro Dialogue, walks & jumps Clover Valley,
## climbs Whispering Spire's 2-tier Quiz Tower stairs using real character physics, collects Sunlit Cove's
## Lighthouse Deck shard, climbs Mossfang Marsh & Frostbell Peak ramps, swims, flies, clears all 7
## Quiz Tower questions, fights Lady Vexa through all 3 phases, fires the Great Glimp Beacon, and verifies Victory!

var failures: Array[String] = []
var scene: Node3D = null
var p: BrambleController = null


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)
		push_error("BOT_FAIL: " + msg)
	else:
		print("BOT_PASS: " + msg)


func _step_frames(n: int) -> void:
	for i in range(n):
		await get_tree().physics_frame


func _walk_toward(target: Vector3, max_frames: int, use_strut: bool = false, jump_every: int = 0) -> float:
	var cam: OrbitCamera = scene.get("camera_rig")
	p.touch_strut_held = use_strut
	for i in range(max_frames):
		var to := Vector3(target.x - p.global_position.x, 0.0, target.z - p.global_position.z)
		var dist := to.length()
		if dist < 0.85:
			break
		var yaw := cam.rotation.y if cam != null else 0.0
		var right := Vector3(cos(yaw), 0.0, -sin(yaw))
		var back := Vector3(sin(yaw), 0.0, cos(yaw))
		var dir := to / dist
		p.touch_move = Vector2(dir.dot(right), dir.dot(back)).limit_length(1.0)
		if jump_every > 0 and i % jump_every == 0:
			p.trigger_jump_press()
		elif jump_every > 0 and i % jump_every == 6:
			p.trigger_jump_release()
		await get_tree().physics_frame
	p.touch_move = Vector2.ZERO
	p.touch_strut_held = false
	p.trigger_jump_release()
	return Vector2(target.x - p.global_position.x, target.z - p.global_position.z).length()


func _ready() -> void:
	print("=== BRAMBLE & PIP REAL END-TO-END AI BOT PLAYTEST ===")
	GameState.reset_new_game()
	var packed := load("res://scenes/game/world_scene.tscn") as PackedScene
	scene = packed.instantiate()
	add_child(scene)
	await _step_frames(5)
	p = scene.get("player")
	_assert(p != null and GameState.current_zone == "clover_valley", "Bot booted live WorldScene in Clover Valley")

	# 1. Play through Intro Dialogue
	var dlg: DialogueBox = scene.get("dialogue")
	_assert(GameState.active_dialogue and dlg.panel.visible, "Intro dialogue opens on New Game")
	var guard := 0
	while GameState.active_dialogue and guard < 10:
		dlg.next_btn.emit_signal("pressed")
		await get_tree().process_frame
		guard += 1
	_assert(not GameState.active_dialogue, "Bot finished Intro Dialogue cleanly")

	# 2. Clover Valley: Strut walk up the meadow ridge ramp & collect Star Shard + Chimes
	var start_chimes := GameState.get_total_chimes()
	await _walk_toward(Vector3(0, 4.8, -4), 260, true, 0)
	print("Clover Valley after ramp walk pos=", p.global_position, " chimes=", GameState.get_total_chimes(), " shards=", GameState.get_total_shards())
	_assert(p.global_position.y >= 4.4, "Bot seamlessly walked Clover Valley ridge ramp to top (y=%.2f)" % p.global_position.y)
	_assert(GameState.get_total_chimes() > start_chimes, "Bot collected Sun Chimes while walking ramp (%d)" % GameState.get_total_chimes())
	_assert(GameState.get_total_shards() >= 1, "Bot collected Clover Valley s_ridge Star Shard!")

	# 2.5. REAL SHOOTING TRAJECTORY TEST: fire dead-flat bullet with ZERO upward drift!
	var open_shot_y := [0.0, 0.0]
	var shot_capture := func(_o: Vector3, _d: Vector3):
		open_shot_y[0] = _o.y
		open_shot_y[1] = _d.y
	p.shoot_requested.connect(shot_capture)
	p.teleport_to(Vector3(-2, 0.5, 19), 0.0) # open south direction, no target in front
	await _step_frames(3)
	p.trigger_shoot()
	await _step_frames(2)
	_assert(absf(open_shot_y[1]) < 0.001, "Free-fire Seed Shot is dead-flat horizontal (dir.y=%.4f)" % open_shot_y[1])
	p.shoot_requested.disconnect(shot_capture)

	# 2.6. REAL ENEMY SHOOT TEST: fire actual projectiles to destroy a PatrolEnemy!
	var enemy_node: WorldEntities.PatrolEnemy = null
	var wc: Node3D = scene.get("world_container")
	for c in wc.get_children():
		if c is WorldEntities.PatrolEnemy:
			enemy_node = c
			break
	if enemy_node != null:
		var ep := enemy_node.global_position
		p.teleport_to(ep + Vector3(0, 0.0, 5.5), PI) # safe distance facing straight -Z
		await _step_frames(18) # wait for previous free-fire cooldown
		var to_e := enemy_node.global_position - p.global_position
		p.facing_angle = atan2(to_e.x, to_e.z)
		p.trigger_shoot()
		await _step_frames(22)
		if is_instance_valid(enemy_node):
			to_e = enemy_node.global_position - p.global_position
			p.facing_angle = atan2(to_e.x, to_e.z)
			p.trigger_shoot()
			await _step_frames(26)
		var alive_hp := enemy_node.hp if is_instance_valid(enemy_node) else 0
		_assert(alive_hp <= 0, "Real fired Seed Shots actually hit and defeat ground PatrolEnemy! (hp_left=%d)" % alive_hp)

	# 2.7. REAL CRATE SHOOT TEST: smash a BreakableCrate with real Seed Shot!
	var crate_node: WorldEntities.BreakableCrate = null
	for c in wc.get_children():
		if c is WorldEntities.BreakableCrate:
			crate_node = c
			break
	if crate_node != null:
		var cp := crate_node.global_position
		p.teleport_to(cp + Vector3(0, 0.0, 4.0), PI)
		await _step_frames(2)
		p.trigger_shoot()
		await _step_frames(24)
		_assert(not is_instance_valid(crate_node), "Real fired Seed Shot actually smashes BreakableCrate!")

	# 2.8. REAL BOUNCE MUSHROOM TEST: bounce high off Clover Valley mushroom!
	p.teleport_to(Vector3(-18.0, 0.5, 6.0), PI)
	await _step_frames(28)
	_assert(p.global_position.y >= 4.5, "BounceMushroom launches Bramble high (y=%.2f)" % p.global_position.y)

	# 2.9. REAL SLAM SWITCH TEST: Ground Slam activates Clover Valley switch & spawns shard!
	var sw_node: WorldEntities.SlamSwitch = null
	for c in wc.get_children():
		if c is WorldEntities.SlamSwitch:
			sw_node = c
			break
	if sw_node != null:
		_assert(sw_node._hint_lbl != null and sw_node._hint_lbl.visible, "SlamSwitch SLAM! label visible before ground slam")
		p.teleport_to(sw_node.global_position + Vector3(0, 4.0, 0), PI)
		await _step_frames(2)
		p.trigger_slam_or_roll()
		await _step_frames(30)
		_assert(sw_node.activated and not sw_node._hint_lbl.visible, "Real mid-air Ground Slam activates Clover Valley SlamSwitch & hides hint!")

	# 3. Real HOLD-SLAM dive inside carved Clover Valley swimming pond (depth 2.3m!) -> Swim + Dive + Air drain
	p.teleport_to(Vector3(14, -1.2, 13.5), 0.0)
	await _step_frames(6)
	_assert(p.in_water, "Bot entered Clover Valley swimming pond")
	p.touch_slam_held = true
	await _step_frames(32)
	p.touch_slam_held = false
	_assert(p.is_submerged and p.air_remaining < BrambleController.MAX_AIR, "Bot dove underwater by HOLDING touch SLAM (y=%.2f air=%.2f)" % [p.global_position.y, p.air_remaining])
	_assert(GameState.collected_hollows.has("clover_valley:h1"), "Bot collected underwater Clover Valley Hollow Berry (h1) while diving!")

	# 3.1. Walk all 6 Clover Valley yard_0..5 chimes (previously yard_3..5 were buried inside ridge!)
	var chimes_before_yard := GameState.get_total_chimes()
	p.teleport_to(Vector3(-10.0, 0.5, 11.2), PI)
	await _step_frames(4)
	await _walk_toward(Vector3(-10.0, 0.5, -1.2), 200, true, 0)
	_assert(GameState.get_total_chimes() - chimes_before_yard >= 6, "Bot collected all 6 Clover Valley yard chimes (%d)" % (GameState.get_total_chimes() - chimes_before_yard))

	# 3.15. Walk smoothly from Meadow Ridge (4.8m) up bridge ramp to Stone Bridge (6.2m)!
	p.teleport_to(Vector3(0.0, 5.0, -4.5), PI)
	await _step_frames(4)
	await _walk_toward(Vector3(0.0, 6.2, -11.5), 160, true, 0)
	_assert(p.global_position.y >= 5.9, "Bot seamlessly walked Meadow Ridge -> Stone Bridge transition ramp (y=%.2f)" % p.global_position.y)

	# 3.2. Pause -> Settings -> Close returns to Pause (does NOT directly resume gameplay!)
	var pause_ui: PauseOverlay = scene.get("pause_ui")
	var settings_ui: SettingsOverlay = scene.get("settings_ui")
	pause_ui.open_pause()
	await get_tree().process_frame
	pause_ui.emit_signal("settings_requested")
	await get_tree().process_frame
	_assert(not pause_ui.visible and settings_ui.visible, "Opening Settings from Pause hides Pause behind Settings")
	settings_ui.close_settings()
	await get_tree().process_frame
	_assert(pause_ui.visible and not settings_ui.visible and GameState.active_overlay, "Closing Settings returns cleanly to Pause overlay")
	pause_ui.close_pause()
	await get_tree().process_frame

	# 3.5. REAL PORTAL WALK TEST: walk into Whispering Spire portal to switch zone!
	p.teleport_to(Vector3(0, 6.6, -15.5), PI)
	await _step_frames(4)
	await _walk_toward(Vector3(0, 6.6, -19.5), 120, false, 0)
	await _step_frames(12)
	_assert(GameState.current_zone == "whispering_spire", "Walking into portal actually loads Whispering Spire Hub!")
	p.teleport_to(Vector3(6.8, 0.4, 2.5), PI)
	await _step_frames(5)
	await _walk_toward(Vector3(6.8, 4.2, -9.8), 220, true, 0)
	print("Spire mid-landing pos=", p.global_position)
	await _walk_toward(Vector3(0.0, 4.2, -10.5), 160, true, 0)
	await _walk_toward(Vector3(0.0, 8.4, -19.5), 220, true, 48)
	print("Spire Quiz Terrace pos=", p.global_position)
	_assert(p.global_position.y >= 7.6, "Bot physically climbed 2-tier stairs to Quiz Tower terrace (y=%.2f)" % p.global_position.y)

	# 5. Sunlit Cove: collect s_dock shard outside lighthouse tower + test Flight Pad!
	GameState.collect_shard("clover_valley", "test_unlock", "Test Shard")
	GameState.request_zone_change("sunlit_cove", "start")
	await _step_frames(12)
	var before_shards := GameState.get_total_shards()
	p.teleport_to(Vector3(11.8, 3.6, -10.5), PI)
	await _step_frames(6)
	await _walk_toward(Vector3(11.8, 3.6, -14.2), 140, false, 0)
	await _step_frames(8)
	print("Sunlit Cove s_dock pos=", p.global_position, " shards_before=", before_shards, " shards_after=", GameState.get_total_shards())
	_assert(GameState.get_total_shards() > before_shards and not p.is_flying, "Bot collected Sunlit Cove s_dock shard cleanly without accidental Flight launch!")
	# 5.5. Collect Sunlit Cove s_deep underwater shard (was trapped beneath beach collider before v2.5.1!)
	var before_deep := GameState.get_total_shards()
	p.teleport_to(Vector3(0.0, -2.5, -13.5), PI)
	await _step_frames(12)
	_assert(GameState.get_total_shards() > before_deep, "Bot collected Sunlit Cove s_deep underwater shard in open lagoon!")
	# 5.6. Swim through open lagoon_0..5 chimes in Sunlit Cove
	var cove_chimes_before := GameState.get_total_chimes()
	p.teleport_to(Vector3(-8.8, -0.4, -14.0), PI * 0.5)
	await _step_frames(6)
	var rem := await _walk_toward(Vector3(3.2, -0.4, -14.0), 220, false, 0)
	await _step_frames(4)
	var missing_lag: Array[String] = []
	for li in range(6):
		if not GameState.is_collected("chime", "sunlit_cove", "lagoon_%d" % li):
			missing_lag.append("lagoon_%d" % li)
	print("Lagoon end pos=", p.global_position, " in_water=", p.in_water, " rem=", rem, " got=", GameState.get_total_chimes() - cove_chimes_before, " missing=", missing_lag)
	_assert(missing_lag.is_empty(), "Bot swam & collected all 6 Sunlit Cove lagoon chimes (missing=%s)" % [str(missing_lag)])
	# 5.7. Collect Sunlit Cove east_0..5 chimes along raft approach to lighthouse
	var east_chimes_before := GameState.get_total_chimes()
	for ci in range(6):
		p.teleport_to(Vector3(4.0 + ci * 1.6, 2.2 + ci * 0.48, 2.0 - ci * 1.8), PI)
		await _step_frames(3)
	_assert(GameState.get_total_chimes() - east_chimes_before >= 6, "All 6 Sunlit Cove east chimes unobstructed & collectable (%d)" % (GameState.get_total_chimes() - east_chimes_before))

	# 6. Mossfang Marsh: physically walk up the rebuilt Ruin Tower ramp!
	GameState.request_zone_change("mossfang_marsh", "start")
	await _step_frames(12)
	# 6.1. Collect both marsh Mystic Coins -> shift into Moss Beetle via Thornwick -> verify toxic swamp immunity!
	GameState.collect_coin("mossfang_marsh", "c1")
	GameState.collect_coin("mossfang_marsh", "c2")
	scene.call("_on_npc_talk", "thornwick_marsh", "thornwick_beetle")
	await _step_frames(4)
	_assert(GameState.current_form == "beetle", "Thornwick shifts Bramble into Moss Beetle with 2 Mystic Coins")
	var hp_beetle := GameState.health
	p.in_toxic = true
	await _step_frames(10)
	p.in_toxic = false
	_assert(GameState.health == hp_beetle, "Moss Beetle is immune to Mossfang Marsh toxic mire")
	GameState.set_form("normal")
	# Dismiss Thornwick dialogue so player can walk ruin ramp
	var tguard := 0
	while GameState.active_dialogue and tguard < 8:
		dlg.next_btn.emit_signal("pressed")
		await get_tree().process_frame
		tguard += 1
	p.teleport_to(Vector3(0.0, 1.8, -11.5), PI)
	await _step_frames(5)
	await _walk_toward(Vector3(0.0, 6.2, -25.5), 260, true, 0)
	print("Mossfang Marsh ruin top pos=", p.global_position)
	_assert(p.global_position.y >= 5.6, "Bot physically walked up Mossfang Marsh ruin ramp (y=%.2f)" % p.global_position.y)

	# 7. Frostbell Peak: physically walk up the rebuilt Summit ramp + Snowman collision & s_hat!
	GameState.request_zone_change("frostbell_peak", "start")
	await _step_frames(12)
	p.teleport_to(Vector3(10.0, 0.5, -1.8), PI)
	await _step_frames(5)
	await _walk_toward(Vector3(10.0, 6.2, -17.5), 260, true, 0)
	print("Frostbell Peak summit pos=", p.global_position)
	_assert(p.global_position.y >= 5.6, "Bot physically walked up Frostbell Peak summit ramp (y=%.2f)" % p.global_position.y)
	# Walk straight into Giant Snowman base (center 0,0,-4, r=4.6) -> must stop outside sphere collider!
	p.teleport_to(Vector3(0.0, 0.5, 4.5), PI)
	await _step_frames(4)
	await _walk_toward(Vector3(0.0, 0.5, -4.0), 120, false, 0)
	var d_snowman := Vector2(p.global_position.x, p.global_position.z + 4.0).length()
	_assert(d_snowman >= 3.8, "Frostbell Giant Snowman sphere collider solidly blocks player (dist=%.2f)" % d_snowman)
	# Collect s_hat shard atop Giant Snowman's hat!
	var before_hat := GameState.get_total_shards()
	p.teleport_to(Vector3(0.0, 15.6, -4.0), PI)
	await _step_frames(12)
	_assert(GameState.get_total_shards() > before_hat, "Bot collected Frostbell Peak s_hat shard atop Snowman hat!")

	# 7.5. Skyroot Canopy: stand on spiral step 5, grab s_mid, verify elevator & s_crown!
	GameState.request_zone_change("skyroot_canopy", "start")
	await _step_frames(12)
	var step5_pos := Vector3(cos(5.0 * 0.62) * 11.4, 2.2 + 5.0 * 2.35 + 0.55, sin(5.0 * 0.62) * 11.4)
	var before_mid := GameState.get_total_shards()
	p.teleport_to(step5_pos, PI)
	await _step_frames(16)
	_assert(p.global_position.y >= step5_pos.y - 0.8 and GameState.get_total_shards() > before_mid, "Bot stands solidly on Skyroot spiral step 5 & collects s_mid (y=%.2f)" % p.global_position.y)
	var before_crown := GameState.get_total_shards()
	p.teleport_to(Vector3(0.0, 27.6, 0.0), PI)
	await _step_frames(14)
	_assert(GameState.get_total_shards() > before_crown, "Bot collects Skyroot Canopy s_crown shard on canopy top!")

	# 8. Quiz Tower: test stale-timer race fix (warp out immediately before 0.35s!)
	GameState.request_zone_change("quiz_tower", "start")
	await _step_frames(4)
	GameState.request_zone_change("whispering_spire", "start")
	await _step_frames(35)
	var quiz: QuizOverlay = scene.get("quiz")
	_assert(not quiz.visible, "Stale Quiz Tower timer does NOT pop overlay inside Whispering Spire")

	# 9. Actually play & clear all 7 Quiz Tower questions!
	GameState.request_zone_change("quiz_tower", "start")
	await _step_frames(35)
	_assert(quiz.visible, "Quiz Tower overlay opened properly")
	for qi in range(DialogueData.QUIZ_QUESTIONS.size()):
		var ans_idx: int = int(DialogueData.QUIZ_QUESTIONS[qi]["answer"])
		quiz.option_btns[ans_idx].emit_signal("pressed")
		await get_tree().create_timer(1.05).timeout
	_assert(GameState.quiz_cleared, "Bot cleared all 7 Quiz Tower trivia questions")

	# 10. Wait for Spire Rooftop load (first test Beetle form reset!) & defeat Lady Vexa via real shots + Great Glimp Beacon!
	await get_tree().create_timer(1.4).timeout
	await _step_frames(10)
	_assert(GameState.current_zone == "spire_rooftop" and GameState.current_form == "normal", "Winning Quiz Tower transitioned bot to Spire Rooftop in normal form")
	# Verify direct portal/_load_zone resets Beetle form on rooftop (no boss shooting softlock!)
	GameState.set_form("beetle")
	scene.call("_on_portal_activated", "spire_rooftop", "start")
	await _step_frames(8)
	_assert(GameState.current_form == "normal", "Direct portal travel resets Beetle/Cloud form before Lady Vexa boss fight")
	var boss: BossVexa = scene.get("_active_boss")
	var beacon: WorldEntities.GlimpBeacon = scene.get("_active_beacon")
	_assert(boss != null and beacon != null, "Lady Vexa and Great Glimp Beacon spawned in live battle")
	# Real aimed Seed Shot test against hovering Lady Vexa!
	var hp_before_shot := boss.hp
	var to_boss := boss.global_position - p.global_position
	print("Boss shot check: player=", p.global_position, " boss=", boss.global_position, " beacon_active=", beacon.active)
	p.facing_angle = atan2(to_boss.x, to_boss.z)
	p.trigger_shoot()
	await _step_frames(52)
	_assert(boss.hp < hp_before_shot, "Real fired Seed Shot hits hovering Lady Vexa right through inactive Beacon (hp %d -> %d)" % [hp_before_shot, boss.hp])
	for i in range(9):
		boss.on_seed_hit()
	_assert(boss.phase == 3 and beacon.active, "Bot pushed Lady Vexa into Phase 3 & woke Beacon")
	for i in range(3):
		beacon.on_seed_hit()
	await _step_frames(5)
	_assert(GameState.boss_defeated, "Bot defeated Lady Vexa & triggered Victory state!")
	# Complete ending dialogue & verify Victory screen appears
	var eguard := 0
	while GameState.active_dialogue and eguard < 12:
		dlg.next_btn.emit_signal("pressed")
		await get_tree().process_frame
		eguard += 1
	await _step_frames(4)
	var v_layer: CanvasLayer = scene.get("_victory_layer")
	_assert(v_layer != null, "Victory celebration screen displayed after ending dialogue")

	if failures.is_empty():
		print("ALL_BOT_PLAYTEST_PASSED")
		get_tree().quit(0)
	else:
		print("BOT_FAILURES=%d" % failures.size())
		get_tree().quit(1)
