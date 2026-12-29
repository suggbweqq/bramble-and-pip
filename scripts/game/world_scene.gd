extends Node3D
## Main gameplay scene coordinator: loads zones, connects player/camera/HUD/dialogue/quiz/boss/victory.

var world_container: Node3D
var player: BrambleController
var camera_rig: OrbitCamera
var hud: GameHUD
var touch_ui: TouchControls
var dialogue: DialogueBox
var quiz: QuizOverlay
var pause_ui: PauseOverlay
var settings_ui: SettingsOverlay

var _zone_npcs: Array = []
var _active_npc: WorldEntities.NPCActor = null
var _active_boss: BossVexa = null
var _active_beacon: WorldEntities.GlimpBeacon = null
var _victory_layer: CanvasLayer = null
var _zone_load_token: int = 0
var _boss_refill_timer: float = 0.0
var _settings_from_pause: bool = false


func _ready() -> void:
	GameState.is_timer_running = true

	world_container = Node3D.new()
	add_child(world_container)

	player = BrambleController.new()
	add_child(player)
	player.shoot_requested.connect(_on_player_shoot)
	player.slam_impact.connect(_on_slam_impact)
	player.player_ko.connect(_on_player_ko)

	camera_rig = OrbitCamera.new()
	add_child(camera_rig)
	camera_rig.attach_to(player)
	player.camera_rig = camera_rig

	hud = GameHUD.new()
	add_child(hud)
	hud.pause_pressed.connect(func(): pause_ui.open_pause())
	hud.interact_pressed.connect(_on_interact_pressed)
	player.mode_changed.connect(hud.set_mode)
	player.air_changed.connect(hud.set_air)

	touch_ui = TouchControls.new()
	touch_ui.player = player
	touch_ui.camera_rig = camera_rig
	add_child(touch_ui)

	dialogue = DialogueBox.new()
	add_child(dialogue)

	quiz = QuizOverlay.new()
	add_child(quiz)
	quiz.quiz_won.connect(_on_quiz_won)
	quiz.quiz_failed.connect(_on_quiz_failed)

	pause_ui = PauseOverlay.new()
	add_child(pause_ui)
	settings_ui = SettingsOverlay.new()
	add_child(settings_ui)
	settings_ui.closed.connect(func():
		GameState.apply_graphics_to_root(self)
		if _settings_from_pause:
			_settings_from_pause = false
			pause_ui.open_pause()
		else:
			GameState.active_overlay = false
	)
	pause_ui.settings_requested.connect(func():
		_settings_from_pause = true
		pause_ui.visible = false
		settings_ui.open_settings()
	)
	pause_ui.warp_hub_requested.connect(func(): _load_zone("whispering_spire", "start"))
	pause_ui.quit_to_menu.connect(func():
		GameState.is_timer_running = false
		get_tree().change_scene_to_file("res://scenes/main/main_menu.tscn")
	)

	GameState.settings_changed.connect(func(): GameState.apply_graphics_to_root(self))
	GameState.zone_requested.connect(_load_zone)
	_load_zone(GameState.current_zone, GameState.current_spawn)

	if not GameState.intro_seen and GameState.current_zone == "clover_valley":
		GameState.intro_seen = true
		GameState.save_game()
		dialogue.show_lines(DialogueData.INTRO_LINES)


func _load_zone(zone_id: String, spawn_name: String) -> void:
	_zone_load_token += 1
	var my_token := _zone_load_token
	_boss_refill_timer = 0.0
	get_tree().call_group("enemy_bolts", "queue_free")
	for c in world_container.get_children():
		c.queue_free()
	_zone_npcs.clear()
	_active_npc = null
	_active_boss = null
	_active_beacon = null
	hud.set_boss(false)
	hud.set_prompt(false)
	player.on_ice = false
	player.set_water_state(false)

	GameState.current_zone = zone_id
	if zone_id != "mossfang_marsh" and zone_id != "skyroot_canopy":
		GameState.set_form("normal")
	if quiz != null:
		quiz.cancel_quiz()
	var info: Dictionary = GameState.WORLD_INFO.get(zone_id, {})
	AudioManager.play_music(String(info.get("music", "meadow")))

	var built := WorldBuilder.build_zone(world_container, zone_id, _on_boss_defeated, _on_portal_activated, _on_npc_talk)
	_zone_npcs = built["npcs"]
	_active_boss = built["boss"]
	_active_beacon = built["beacon"]

	var spawns: Dictionary = built["spawns"]
	var spawn_pos: Vector3 = spawns.get(spawn_name, spawns.get("start", Vector3(0, 2, 0)))
	player.teleport_to(spawn_pos, PI)
	if camera_rig != null:
		camera_rig.reset_behind_player()
		camera_rig.yaw = camera_rig.target_yaw
		camera_rig.pitch = camera_rig.target_pitch
	GameState.apply_graphics_to_root(self)
	hud.refresh()

	if zone_id == "quiz_tower":
		if GameState.quiz_cleared:
			_on_quiz_won()
		else:
			await get_tree().create_timer(0.35).timeout
			if my_token != _zone_load_token or GameState.current_zone != "quiz_tower":
				return
			quiz.start_quiz()
	elif zone_id == "spire_rooftop" and _active_boss != null:
		_active_boss.player = player
		_active_boss.project_parent = world_container
		_active_boss.boss_hp_changed.connect(func(hp, mhp, ph): hud.set_boss(true, hp, mhp, ph))
		_active_boss.boss_phase_announce.connect(func(txt): GameState.emit_signal("toast_requested", txt, Color(1.0, 0.72, 1.0)))
		_active_boss.beacon_phase_started.connect(func():
			if _active_beacon != null:
				_active_beacon.activate_final_phase()
		)
		if _active_beacon != null:
			_active_beacon.beacon_fired.connect(func():
				if _active_boss != null:
					_active_boss.defeat_by_beacon()
			)
		_active_boss.start_battle()


func _process(delta: float) -> void:
	# Boss arena anti-softlock: auto-spawn Seed Pod refill if ammo runs low
	if GameState.current_zone == "spire_rooftop" and _active_boss != null and not _active_boss.defeated:
		if GameState.seed_pods < 15:
			_boss_refill_timer += delta
			if _boss_refill_timer >= 6.5:
				_boss_refill_timer = 0.0
				CollectibleItem.spawn(world_container, "seeds", "", "", Vector3(randf_range(-8, 8), 1.3, randf_range(-8, 8)))
				GameState.emit_signal("toast_requested", "Fresh Seed Pods dropped!", Color(0.45, 0.88, 1.0))

	var near: WorldEntities.NPCActor = null
	for n in _zone_npcs:
		if is_instance_valid(n) and n.player_near:
			near = n
			break
	_active_npc = near
	if _active_npc != null and not GameState.active_dialogue and not GameState.active_overlay:
		hud.set_prompt(true, "TALK: " + _active_npc.npc_name)
		if Input.is_action_just_pressed("action_interact"):
			_on_interact_pressed()
	else:
		hud.set_prompt(false)


func _on_interact_pressed() -> void:
	if _active_npc != null:
		_active_npc.interact()


func _on_npc_talk(npc_id: String, npc_role: String) -> void:
	var npc_ref: WorldEntities.NPCActor = _active_npc
	if npc_ref == null or npc_ref.npc_id != npc_id:
		for n in _zone_npcs:
			if is_instance_valid(n) and (n as WorldEntities.NPCActor).npc_id == npc_id:
				npc_ref = n as WorldEntities.NPCActor
				break
	var lines: Array = DialogueData.NPC_DIALOGUES.get(npc_id, [])
	if lines.size() > 0:
		dialogue.show_lines(lines)
	if npc_role == "clara_secret" and npc_ref != null and npc_ref.secret_id != "":
		GameState.learn_clara_secret(npc_ref.secret_id)
		GameState.emit_signal("toast_requested", "Learned Clara's secret for Quiz Tower!", Color(0.55, 0.96, 0.78))
	elif npc_role == "thornwick_beetle":
		if GameState.current_form == "beetle":
			GameState.set_form("normal")
			GameState.emit_signal("toast_requested", "Restored to Bramble & Pip!", Color(1.0, 0.86, 0.32))
		elif GameState.mystic_coins >= 2:
			GameState.set_form("beetle")
			AudioManager.play_sfx("portal")
			GameState.emit_signal("toast_requested", "Form Shift: Moss Beetle! Immune to marsh mire!", Color(0.38, 0.96, 0.56))
		else:
			GameState.emit_signal("toast_requested", "Find 2 Mystic Coins in the marsh first!", Color(0.86, 0.62, 1.0))
	elif npc_role == "thornwick_cloud":
		if GameState.current_form == "cloud_puff":
			GameState.set_form("normal")
		elif GameState.mystic_coins >= 2:
			GameState.set_form("cloud_puff")
			AudioManager.play_sfx("portal")
			GameState.emit_signal("toast_requested", "Form Shift: Cloud Puff! High floaty jumps!", Color(0.82, 0.94, 1.0))
		else:
			GameState.emit_signal("toast_requested", "Find 2 Mystic Coins in Skyroot Canopy first!", Color(0.86, 0.62, 1.0))


func _on_portal_activated(target_zone: String, spawn_name: String) -> void:
	_load_zone(target_zone, spawn_name)


func _on_player_shoot(origin: Vector3, dir: Vector3) -> void:
	var aim_dir := Vector3(dir.x, 0.0, dir.z).normalized()
	if aim_dir.length_squared() < 0.01:
		aim_dir = Vector3.FORWARD

	# Smart front-cone aim-assist: upward ONLY for hovering Lady Vexa on rooftop; flat/center otherwise!
	if GameState.current_zone == "spire_rooftop":
		var boss_target: Node3D = null
		if _active_boss != null and not _active_boss.defeated and _active_boss.phase < 3:
			boss_target = _active_boss
		elif _active_beacon != null and _active_beacon.active:
			boss_target = _active_beacon
		if boss_target != null:
			var aim_pt := boss_target.global_position + Vector3(0, 1.6, 0)
			if boss_target is BossVexa:
				var bv := boss_target as BossVexa
				var dist_est := aim_pt.distance_to(origin)
				var lead_t := minf(dist_est / 38.0, 0.75)
				var omega := 0.52 if bv.phase == 1 else 0.78
				var rad := 10.5 if bv.phase < 3 else 12.0
				var future_t := bv.orbit_t + omega * lead_t
				aim_pt = Vector3(cos(future_t) * rad, aim_pt.y, sin(future_t) * rad)
			var to_t := aim_pt - origin
			if to_t.length() > 0.5 and to_t.length() <= 34.0:
				var flat_t := Vector3(to_t.x, 0.0, to_t.z).normalized()
				if flat_t.dot(aim_dir) > 0.35:
					aim_dir = to_t.normalized()
	else:
		var best_dist := 22.0
		var best_dir := aim_dir
		for child in world_container.get_children():
			if child is Node3D and child.has_method("on_seed_hit"):
				var t_pt := (child as Node3D).global_position + Vector3(0, 0.72, 0)
				var to_c := t_pt - origin
				var dist := to_c.length()
				if dist < 0.6 or dist > best_dist:
					continue
				var flat_c := Vector3(to_c.x, 0.0, to_c.z).normalized()
				if flat_c.dot(aim_dir) > 0.74:
					best_dist = dist
					best_dir = to_c.normalized()
		aim_dir = best_dir

	var shot_speed := 38.0 if GameState.current_zone == "spire_rooftop" else 28.0
	var p := GameProjectile.create(origin, aim_dir, true, shot_speed)
	world_container.add_child(p)


func _on_slam_impact(origin: Vector3, radius: float) -> void:
	for child in world_container.get_children():
		if child is Node3D and child.has_method("on_slam_hit"):
			if (child as Node3D).global_position.distance_to(origin) <= radius:
				child.on_slam_hit()


func _on_player_ko() -> void:
	GameState.restore_after_ko()
	GameState.emit_signal("toast_requested", "Oh no! Returning to zone start...", Color(1.0, 0.45, 0.45))
	_load_zone(GameState.current_zone, GameState.current_spawn)


func _on_quiz_won() -> void:
	var my_token := _zone_load_token
	AudioManager.play_sfx("victory")
	GameState.emit_signal("toast_requested", "Quiz Cleared! Heading to the Spire Rooftop!", Color(1.0, 0.88, 0.24))
	await get_tree().create_timer(1.1).timeout
	if my_token != _zone_load_token or GameState.current_zone != "quiz_tower":
		return
	_load_zone("spire_rooftop", "start")


func _on_quiz_failed() -> void:
	GameState.emit_signal("toast_requested", "Vexa knocked you down! Try again from Whispering Spire.", Color(1.0, 0.45, 0.45))
	_load_zone("whispering_spire", "start")


func _on_boss_defeated() -> void:
	get_tree().call_group("enemy_bolts", "queue_free")
	GameState.boss_defeated = true
	GameState.is_timer_running = false
	GameState.save_game()
	hud.set_boss(false)
	dialogue.show_lines(DialogueData.ENDING_LINES)
	await dialogue.dialogue_finished
	_show_victory_screen()


func _show_victory_screen() -> void:
	if _victory_layer != null:
		return
	_victory_layer = CanvasLayer.new()
	_victory_layer.layer = 20
	add_child(_victory_layer)
	GameState.active_overlay = true

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.06, 0.10, 0.22, 0.86)
	_victory_layer.add_child(bg)

	var p := PanelContainer.new()
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.offset_left = -310; p.offset_right = 310
	p.offset_top = -190; p.offset_bottom = 190
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)

	var t := Label.new()
	t.text = "🎉 VICTORY! MIMI IS SAVED! 🎉"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 28)
	t.add_theme_color_override("font_color", Color(1.0, 0.88, 0.26))
	vb.add_child(t)

	var mins := int(GameState.play_time_seconds) / 60
	var secs := int(GameState.play_time_seconds) % 60
	var s := Label.new()
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s.add_theme_font_size_override("font_size", 20)
	s.text = "★ Star Shards: %d\n♪ Sun Chimes: %d\n✦ Glimps Rescued: %d\nClear Time: %02d:%02d" % [
		GameState.get_total_shards(),
		GameState.get_total_chimes(),
		GameState.get_total_glimps(),
		mins, secs
	]
	vb.add_child(s)

	var btn := Button.new()
	btn.text = "RETURN TO TITLE"
	btn.custom_minimum_size = Vector2(0, 52)
	btn.pressed.connect(func():
		get_tree().change_scene_to_file("res://scenes/main/main_menu.tscn")
	)
	vb.add_child(btn)
	p.add_child(vb)
	_victory_layer.add_child(p)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and _victory_layer != null:
		GameState.is_timer_running = false
		get_tree().change_scene_to_file("res://scenes/main/main_menu.tscn")


func _unhandled_input(event: InputEvent) -> void:
	if _victory_layer != null and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		GameState.is_timer_running = false
		get_tree().change_scene_to_file("res://scenes/main/main_menu.tscn")
