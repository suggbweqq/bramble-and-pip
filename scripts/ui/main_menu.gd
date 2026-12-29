extends Node3D
## Live 3D title screen featuring Bramble & Pip on a sunny floating Clover Island.

var _turntable: Node3D
var _mascot: BrambleMesh
var _dialogue: DialogueBox
var _settings: SettingsOverlay
var _continue_btn: Button


func _ready() -> void:
	GameState.is_timer_running = false
	GameState.active_dialogue = false
	GameState.active_overlay = false
	if GameState.save_exists():
		GameState.load_game()
	AudioManager.play_music("meadow")
	_build_showcase()
	_build_ui()
	GameState.settings_changed.connect(func(): GameState.apply_graphics_to_root(self))
	GameState.apply_graphics_to_root(self)


func _build_showcase() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.24, 0.62, 0.98)
	sm.sky_horizon_color = Color(0.76, 0.92, 1.0)
	sm.ground_bottom_color = Color(0.18, 0.44, 0.68)
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.92, 1.0)
	env.ambient_light_energy = 0.6
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 34, 0)
	sun.light_energy = 1.35
	add_child(sun)

	_turntable = Node3D.new()
	add_child(_turntable)

	var island := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 4.8
	cy.bottom_radius = 2.6
	cy.height = 2.6
	island.mesh = cy
	var im := TextureFactory.get_material("grass", Color.WHITE, Vector3(2.2, 1.0, 2.2), 0.78)
	island.material_override = im
	island.position = Vector3(0, -1.3, 0)
	_turntable.add_child(island)

	_mascot = BrambleMesh.new()
	_mascot.scale = Vector3.ONE * 1.45
	_turntable.add_child(_mascot)

	# Floating golden Star Shard beside them
	CollectibleItem.spawn(_turntable, "shard", "", "", Vector3(2.4, 2.2, 0.0))

	var cam := Camera3D.new()
	cam.position = Vector3(-2.6, 2.7, 7.6)
	cam.look_at(Vector3(-0.6, 1.6, 0.0), Vector3.UP)
	cam.current = true
	add_child(cam)


func _build_ui() -> void:
	var cl := CanvasLayer.new()
	add_child(cl)

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	cl.add_child(root)

	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	card.offset_left = 48
	card.offset_right = 468
	card.offset_top = -220
	card.offset_bottom = 220
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.08, 0.12, 0.24, 0.88)
	st.border_color = Color(1.0, 0.84, 0.26)
	st.set_border_width_all(4)
	st.set_corner_radius_all(24)
	st.content_margin_left = 28
	st.content_margin_right = 28
	st.content_margin_top = 24
	st.content_margin_bottom = 24
	card.add_theme_stylebox_override("panel", st)
	root.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)

	var title := Label.new()
	title.text = "BRAMBLE & PIP"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.26))
	vb.add_child(title)

	var sub := Label.new()
	sub.text = "Climb Whispering Spire • Rescue Mimi"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 17)
	sub.add_theme_color_override("font_color", Color(0.84, 0.94, 1.0))
	vb.add_child(sub)

	_continue_btn = _make_btn("CONTINUE ADVENTURE", Color(0.18, 0.72, 0.36))
	_continue_btn.visible = GameState.save_exists()
	_continue_btn.pressed.connect(func():
		AudioManager.play_sfx("shard")
		GameState.load_game()
		get_tree().change_scene_to_file("res://scenes/game/world_scene.tscn")
	)
	vb.add_child(_continue_btn)

	var new_btn := _make_btn("NEW ADVENTURE", Color(0.95, 0.56, 0.16))
	new_btn.pressed.connect(func():
		AudioManager.play_sfx("portal")
		GameState.reset_new_game()
		get_tree().change_scene_to_file("res://scenes/game/world_scene.tscn")
	)
	vb.add_child(new_btn)

	var story_btn := _make_btn("STORY PREVIEW", Color(0.28, 0.56, 0.92))
	story_btn.pressed.connect(func():
		AudioManager.play_sfx("ui")
		_dialogue.show_lines(DialogueData.INTRO_LINES)
	)
	vb.add_child(story_btn)

	var settings_btn := _make_btn("⚙ SETTINGS", Color(0.44, 0.34, 0.72))
	settings_btn.pressed.connect(func():
		AudioManager.play_sfx("ui")
		_settings.open_settings()
	)
	vb.add_child(settings_btn)

	var ver := Label.new()
	ver.text = "8 Original 3D Worlds • Mobile Collectathon APK • v2.2"
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ver.add_theme_font_size_override("font_size", 13)
	ver.add_theme_color_override("font_color", Color(0.72, 0.80, 0.92))
	vb.add_child(ver)

	card.add_child(vb)

	_dialogue = DialogueBox.new()
	add_child(_dialogue)
	_settings = SettingsOverlay.new()
	add_child(_settings)


func _make_btn(txt: String, col: Color) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(0, 54)
	b.add_theme_font_size_override("font_size", 20)
	var st := StyleBoxFlat.new()
	st.bg_color = col
	st.set_corner_radius_all(14)
	st.border_color = Color(1, 1, 1, 0.45)
	st.set_border_width_all(2)
	b.add_theme_stylebox_override("normal", st)
	b.add_theme_stylebox_override("hover", st)
	return b


func _process(delta: float) -> void:
	if _turntable != null:
		_turntable.rotation.y += delta * 0.42
	if _mascot != null:
		_mascot.update_anim(delta, {"hspeed": 2.0, "grounded": true, "strut": false})
