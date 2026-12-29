extends Node3D
## v2.3 Premium Title Screen: balanced golden-hour 3D Clover Island showcase
## with frosted-glass hero card, eyebrow badge, live save progress chip & modern pill CTAs.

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
	sm.sky_top_color = Color(0.14, 0.30, 0.56)
	sm.sky_horizon_color = Color(0.68, 0.52, 0.44)
	sm.ground_bottom_color = Color(0.08, 0.14, 0.26)
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.56, 0.62, 0.78)
	env.ambient_light_energy = 0.34
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = GameState.brightness
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-34, 42, 0)
	sun.light_color = Color(1.0, 0.88, 0.68)
	sun.light_energy = 0.96
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 40.0
	add_child(sun)

	_turntable = Node3D.new()
	_turntable.position = Vector3(1.8, -0.3, 0)
	add_child(_turntable)

	var island := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 4.9; cy.bottom_radius = 2.6; cy.height = 2.8
	island.mesh = cy
	island.material_override = TextureFactory.get_material("grass", Color.WHITE, Vector3(2.2, 1.0, 2.2), 0.82)
	island.position = Vector3(0, -1.4, 0)
	_turntable.add_child(island)

	# Decorative cliff underside & golden Star Shard
	var rim := MeshInstance3D.new()
	var rcy := CylinderMesh.new()
	rcy.top_radius = 5.05; rcy.bottom_radius = 4.2; rcy.height = 0.75
	rim.mesh = rcy
	rim.material_override = TextureFactory.get_material("cliff", Color(0.86, 0.82, 0.76), Vector3(2.0, 0.8, 2.0), 0.9)
	rim.position = Vector3(0, -0.55, 0)
	_turntable.add_child(rim)

	_mascot = BrambleMesh.new()
	_mascot.scale = Vector3.ONE * 1.48
	_turntable.add_child(_mascot)

	CollectibleItem.spawn(_turntable, "shard", "", "", Vector3(2.5, 2.3, 0.0))
	WorldEntities.AmbientFX.create(self, "pollen", 10.0)

	var cam := Camera3D.new()
	cam.position = Vector3(-1.4, 2.5, 8.2)
	cam.look_at(Vector3(0.0, 1.3, 0.0), Vector3.UP)
	cam.fov = 56.0
	cam.current = true
	add_child(cam)


func _build_ui() -> void:
	var cl := CanvasLayer.new()
	add_child(cl)

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	cl.add_child(root)

	# Subtle left vignette so hero card pops against the 3D scene
	var vig := ColorRect.new()
	vig.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	vig.offset_right = 540
	vig.color = Color(0.03, 0.05, 0.12, 0.42)
	root.add_child(vig)

	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	card.offset_left = 44
	card.offset_right = 474
	card.offset_top = -256
	card.offset_bottom = 256
	card.add_theme_stylebox_override("panel", UIStyle.glass_panel(UIStyle.BG_DARK, UIStyle.GOLD_SOFT, 26, 30, 24, 18))
	root.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	# Eyebrow badge
	var eyebrow := Label.new()
	eyebrow.text = "★  ORIGINAL 3D COLLECTATHON  ★"
	eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	eyebrow.add_theme_font_size_override("font_size", 12)
	eyebrow.add_theme_color_override("font_color", Color(0.76, 0.88, 1.0))
	vb.add_child(eyebrow)

	var title := Label.new()
	title.text = "BRAMBLE & PIP"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 42)
	title.add_theme_color_override("font_color", UIStyle.GOLD)
	title.add_theme_color_override("font_outline_color", Color(0.08, 0.04, 0.02))
	title.add_theme_constant_override("outline_size", 8)
	vb.add_child(title)

	var sub := Label.new()
	sub.text = "Climb Whispering Spire  •  Rescue Mimi"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 16)
	sub.add_theme_color_override("font_color", Color(0.88, 0.94, 1.0))
	vb.add_child(sub)

	vb.add_child(UIStyle.divider())

	# Live saved progress pill (when save exists)
	if GameState.save_exists():
		var chip := PanelContainer.new()
		chip.add_theme_stylebox_override("panel", UIStyle.pill_badge(Color(0.08, 0.14, 0.26, 0.82), Color(1.0, 0.84, 0.30, 0.40), 12))
		var pl := Label.new()
		pl.text = "SAVE:  ★ %d Shards   ♪ %d Chimes   ✦ %d Glimps" % [GameState.get_total_shards(), GameState.get_total_chimes(), GameState.get_total_glimps()]
		pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pl.add_theme_font_size_override("font_size", 13)
		pl.add_theme_color_override("font_color", Color(0.95, 0.92, 0.72))
		chip.add_child(pl)
		vb.add_child(chip)

	_continue_btn = _make_btn("▶  CONTINUE ADVENTURE", UIStyle.EMERALD, Color(0.56, 1.0, 0.74), 56, 20)
	_continue_btn.visible = GameState.save_exists()
	_continue_btn.pressed.connect(func():
		AudioManager.play_sfx("shard")
		GameState.load_game()
		get_tree().change_scene_to_file("res://scenes/game/world_scene.tscn")
	)
	vb.add_child(_continue_btn)

	var new_btn := _make_btn("✦  NEW ADVENTURE", UIStyle.AMBER, Color(1.0, 0.84, 0.46), 54, 19)
	new_btn.pressed.connect(func():
		AudioManager.play_sfx("portal")
		GameState.reset_new_game()
		get_tree().change_scene_to_file("res://scenes/game/world_scene.tscn")
	)
	vb.add_child(new_btn)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var story_btn := _make_btn("📖  STORY", UIStyle.AZURE, Color(0.62, 0.86, 1.0), 48, 16)
	story_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	story_btn.pressed.connect(func():
		AudioManager.play_sfx("ui")
		_dialogue.show_lines(DialogueData.INTRO_LINES)
	)
	var settings_btn := _make_btn("⚙  SETTINGS", UIStyle.VIOLET, Color(0.84, 0.68, 1.0), 48, 16)
	settings_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settings_btn.pressed.connect(func():
		AudioManager.play_sfx("ui")
		_settings.open_settings()
	)
	row.add_child(story_btn)
	row.add_child(settings_btn)
	vb.add_child(row)

	var ver := Label.new()
	ver.text = "8 3D Worlds  •  Mobile Edition  •  v2.5.1"
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ver.add_theme_font_size_override("font_size", 12)
	ver.add_theme_color_override("font_color", Color(0.66, 0.76, 0.90))
	vb.add_child(ver)

	_dialogue = DialogueBox.new()
	add_child(_dialogue)
	_settings = SettingsOverlay.new()
	add_child(_settings)


func _make_btn(txt: String, col: Color, border: Color, h: int, fsz: int) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(0, h)
	b.add_theme_font_size_override("font_size", fsz)
	UIStyle.style_button(b, col, border, 16, 10)
	return b


func _process(delta: float) -> void:
	if _turntable != null:
		_turntable.rotation.y += delta * 0.36
	if _mascot != null:
		_mascot.update_anim(delta, {"hspeed": 2.0, "grounded": true, "strut": false})
