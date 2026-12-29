class_name PauseOverlay
extends CanvasLayer
## Pause menu with stats, quick warp to hub, audio toggles, controls guide, and save/quit.

signal resumed
signal settings_requested
signal warp_hub_requested
signal quit_to_menu

var stats_lbl: Label
var music_btn: Button
var sfx_btn: Button


func _ready() -> void:
	layer = 15
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.05, 0.08, 0.16, 0.72)
	root.add_child(dim)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -300
	panel.offset_right = 300
	panel.offset_top = -230
	panel.offset_bottom = 230
	panel.add_theme_stylebox_override("panel", UIStyle.glass_panel(UIStyle.BG_DARK, UIStyle.GOLD_SOFT, 24, 28, 20, 18))
	root.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	var title := Label.new()
	title.text = "PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.32))
	vb.add_child(title)

	stats_lbl = Label.new()
	stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats_lbl.add_theme_font_size_override("font_size", 16)
	stats_lbl.add_theme_color_override("font_color", Color(0.90, 0.94, 1.0))
	vb.add_child(stats_lbl)

	var resume_btn := _btn("RESUME")
	resume_btn.pressed.connect(func():
		close_pause()
		emit_signal("resumed")
	)
	vb.add_child(resume_btn)

	var settings_btn := _btn("⚙ GRAPHICS & SETTINGS")
	settings_btn.pressed.connect(func():
		visible = false
		emit_signal("settings_requested")
	)
	vb.add_child(settings_btn)

	var hub_btn := _btn("WARP TO WHISPERING SPIRE")
	hub_btn.pressed.connect(func():
		close_pause()
		emit_signal("warp_hub_requested")
	)
	vb.add_child(hub_btn)

	var toggles := HBoxContainer.new()
	toggles.add_theme_constant_override("separation", 10)
	music_btn = _btn("MUSIC: ON")
	music_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	music_btn.pressed.connect(func():
		AudioManager.set_music_enabled(not AudioManager.music_enabled)
		GameState.save_game()
		music_btn.text = "MUSIC: " + ("ON" if AudioManager.music_enabled else "OFF")
	)
	sfx_btn = _btn("SFX: ON")
	sfx_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sfx_btn.pressed.connect(func():
		AudioManager.set_sfx_enabled(not AudioManager.sfx_enabled)
		GameState.save_game()
		sfx_btn.text = "SFX: " + ("ON" if AudioManager.sfx_enabled else "OFF")
	)
	toggles.add_child(music_btn)
	toggles.add_child(sfx_btn)
	vb.add_child(toggles)

	var tips := Label.new()
	tips.text = "Move: Joystick / WASD  •  Jump/Glide: Space\nStrut: Shift  •  Roll/Slam: E  •  Shot: F  •  Aegis: Q"
	tips.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tips.add_theme_font_size_override("font_size", 13)
	tips.add_theme_color_override("font_color", Color(0.75, 0.82, 0.94))
	vb.add_child(tips)

	var quit_btn := _btn("SAVE & MAIN MENU")
	quit_btn.pressed.connect(func():
		GameState.save_game()
		close_pause()
		emit_signal("quit_to_menu")
	)
	vb.add_child(quit_btn)

	panel.add_child(vb)
	visible = false


func _btn(txt: String) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(0, 46)
	b.add_theme_font_size_override("font_size", 16)
	UIStyle.style_button(b, UIStyle.SLATE, UIStyle.GOLD_SOFT, 14, 6)
	return b


func open_pause() -> void:
	var mins := int(GameState.play_time_seconds) / 60
	var secs := int(GameState.play_time_seconds) % 60
	stats_lbl.text = "★ Shards: %d   ♪ Chimes: %d   ✦ Glimps: %d   ◆ Coins: %d\nClara Secrets: %d/3   Time: %02d:%02d" % [
		GameState.get_total_shards(),
		GameState.get_total_chimes(),
		GameState.get_total_glimps(),
		GameState.mystic_coins,
		GameState.clara_secrets_learned.size(),
		mins, secs
	]
	music_btn.text = "MUSIC: " + ("ON" if AudioManager.music_enabled else "OFF")
	sfx_btn.text = "SFX: " + ("ON" if AudioManager.sfx_enabled else "OFF")
	GameState.active_overlay = true
	visible = true


func close_pause() -> void:
	visible = false
	GameState.active_overlay = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and visible:
		close_pause()
		emit_signal("resumed")


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close_pause()
		emit_signal("resumed")
