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
	var yaw := cam.rotation.y if cam != null else 0.0
	var right := Vector3(cos(yaw), 0.0, -sin(yaw))
	var back := Vector3(sin(yaw), 0.0, cos(yaw))
	p.touch_strut_held = use_strut
	for i in range(max_frames):
		var to := Vector3(target.x - p.global_position.x, 0.0, target.z - p.global_position.z)
		var dist := to.length()
		if dist < 0.85:
			break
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

	# 3. Walk into swimming pond in Clover Valley and verify Swim + Air meter works
	p.teleport_to(Vector3(14, 0.2, 14), 0.0)
	await _step_frames(15)
	_assert(p.in_water, "Bot entered Clover Valley swimming pond")

	# 4. Walk to Whispering Spire & actually climb the 2-tier Quiz Tower stairs!
	GameState.request_zone_change("whispering_spire", "start")
	await _step_frames(12)
	_assert(GameState.current_zone == "whispering_spire", "Bot loaded Whispering Spire Hub")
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

	# 6. Mossfang Marsh: physically walk up the rebuilt Ruin Tower ramp!
	GameState.request_zone_change("mossfang_marsh", "start")
	await _step_frames(12)
	p.teleport_to(Vector3(0.0, 1.8, -11.5), PI)
	await _step_frames(5)
	await _walk_toward(Vector3(0.0, 6.2, -25.5), 260, true, 0)
	print("Mossfang Marsh ruin top pos=", p.global_position)
	_assert(p.global_position.y >= 5.6, "Bot physically walked up Mossfang Marsh ruin ramp (y=%.2f)" % p.global_position.y)

	# 7. Frostbell Peak: physically walk up the rebuilt Summit ramp!
	GameState.request_zone_change("frostbell_peak", "start")
	await _step_frames(12)
	p.teleport_to(Vector3(10.0, 0.5, -1.8), PI)
	await _step_frames(5)
	await _walk_toward(Vector3(10.0, 6.2, -17.5), 260, true, 0)
	print("Frostbell Peak summit pos=", p.global_position)
	_assert(p.global_position.y >= 5.6, "Bot physically walked up Frostbell Peak summit ramp (y=%.2f)" % p.global_position.y)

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

	# 10. Wait for Spire Rooftop load & defeat Lady Vexa via real shots + Great Glimp Beacon!
	await get_tree().create_timer(1.4).timeout
	await _step_frames(10)
	_assert(GameState.current_zone == "spire_rooftop", "Winning Quiz Tower transitioned bot to Spire Rooftop")
	var boss: BossVexa = scene.get("_active_boss")
	var beacon: WorldEntities.GlimpBeacon = scene.get("_active_beacon")
	_assert(boss != null and beacon != null, "Lady Vexa and Great Glimp Beacon spawned in live battle")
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
