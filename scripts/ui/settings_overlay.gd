class_name SettingsOverlay
extends CanvasLayer
## Persistent Settings menu: Graphics Quality (LOW/MEDIUM/HIGH), Button Size (NORMAL/LARGE/XL),
## Camera Sensitivity, Auto-Follow Camera, Invert Y, Music, SFX, and Vibration.

signal closed

var _gfx_btns: Dictionary = {}
var _size_btns: Dictionary = {}
var _sens_lbl: Label
var _auto_btn: Button
var _inv_btn: Button
var _music_btn: Button
var _sfx_btn: Button
var _vib_btn: Button


func _ready() -> void:
	layer = 18
	_build_ui()
	refresh()


func _pill(bg: Color, border: Color = Color(1, 1, 1, 0.25)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(2)
	s.set_corner_radius_all(12)
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.04, 0.07, 0.16, 0.78)
	root.add_child(dim)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -360
	panel.offset_right = 360
	panel.offset_top = -275
	panel.offset_bottom = 275
	panel.add_theme_stylebox_override("panel", _pill(Color(0.09, 0.13, 0.26, 0.97), Color(1.0, 0.84, 0.28)))
	root.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)

	var title := Label.new()
	title.text = "⚙ SETTINGS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.30))
	vb.add_child(title)

	# Graphics Quality row
	vb.add_child(_row_label("Graphics Quality (FPS vs Visuals)"))
	var g_row := HBoxContainer.new()
	g_row.add_theme_constant_override("separation", 10)
	for q in ["low", "medium", "high"]:
		var b := Button.new()
		b.text = String(q).to_upper()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 44)
		b.add_theme_font_size_override("font_size", 16)
		var qid: String = q
		b.pressed.connect(func():
			AudioManager.play_sfx("ui")
			GameState.set_graphics_quality(qid)
			refresh()
		)
		g_row.add_child(b)
		_gfx_btns[qid] = b
	vb.add_child(g_row)

	# Button Size row
	vb.add_child(_row_label("Touch Button Size"))
	var s_row := HBoxContainer.new()
	s_row.add_theme_constant_override("separation", 10)
	for sz in ["normal", "large", "xl"]:
		var b := Button.new()
		b.text = String(sz).to_upper()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 44)
		b.add_theme_font_size_override("font_size", 16)
		var sid: String = sz
		b.pressed.connect(func():
			AudioManager.play_sfx("ui")
			GameState.button_size = sid
			GameState.emit_signal("settings_changed")
			GameState.save_game()
			refresh()
		)
		s_row.add_child(b)
		_size_btns[sid] = b
	vb.add_child(s_row)

	# Camera Sensitivity row
	vb.add_child(_row_label("Camera Sensitivity"))
	var c_row := HBoxContainer.new()
	c_row.add_theme_constant_override("separation", 12)
	var minus_b := Button.new()
	minus_b.text = "−"
	minus_b.custom_minimum_size = Vector2(68, 42)
	minus_b.add_theme_font_size_override("font_size", 22)
	minus_b.pressed.connect(func():
		GameState.camera_sensitivity = clampf(GameState.camera_sensitivity - 0.2, 0.6, 1.8)
		GameState.emit_signal("settings_changed")
		GameState.save_game()
		refresh()
	)
	_sens_lbl = Label.new()
	_sens_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sens_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sens_lbl.add_theme_font_size_override("font_size", 18)
	var plus_b := Button.new()
	plus_b.text = "+"
	plus_b.custom_minimum_size = Vector2(68, 42)
	plus_b.add_theme_font_size_override("font_size", 22)
	plus_b.pressed.connect(func():
		GameState.camera_sensitivity = clampf(GameState.camera_sensitivity + 0.2, 0.6, 1.8)
		GameState.emit_signal("settings_changed")
		GameState.save_game()
		refresh()
	)
	c_row.add_child(minus_b)
	c_row.add_child(_sens_lbl)
	c_row.add_child(plus_b)
	vb.add_child(c_row)

	# Toggle grid (Auto-Follow, Invert Y, Music, SFX, Vibration)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)

	_auto_btn = _mk_toggle(func():
		GameState.auto_follow_cam = not GameState.auto_follow_cam
		GameState.emit_signal("settings_changed")
		GameState.save_game()
		refresh()
	)
	_inv_btn = _mk_toggle(func():
		GameState.invert_y = not GameState.invert_y
		GameState.emit_signal("settings_changed")
		GameState.save_game()
		refresh()
	)
	_music_btn = _mk_toggle(func():
		AudioManager.set_music_enabled(not AudioManager.music_enabled)
		GameState.save_game()
		refresh()
	)
	_sfx_btn = _mk_toggle(func():
		AudioManager.set_sfx_enabled(not AudioManager.sfx_enabled)
		GameState.save_game()
		refresh()
	)
	_vib_btn = _mk_toggle(func():
		GameState.vibration_enabled = not GameState.vibration_enabled
		GameState.save_game()
		refresh()
	)
	grid.add_child(_auto_btn)
	grid.add_child(_inv_btn)
	grid.add_child(_music_btn)
	grid.add_child(_sfx_btn)
	grid.add_child(_vib_btn)
	vb.add_child(grid)

	var done_btn := Button.new()
	done_btn.text = "DONE ✓"
	done_btn.custom_minimum_size = Vector2(0, 48)
	done_btn.add_theme_font_size_override("font_size", 18)
	done_btn.add_theme_stylebox_override("normal", _pill(Color(0.18, 0.72, 0.36), Color(1, 1, 0.75)))
	done_btn.pressed.connect(func():
		AudioManager.play_sfx("ui")
		visible = false
		emit_signal("closed")
	)
	vb.add_child(done_btn)
	visible = false


func _row_label(txt: String) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", 15)
	l.add_theme_color_override("font_color", Color(0.80, 0.88, 1.0))
	return l


func _mk_toggle(cb: Callable) -> Button:
	var b := Button.new()
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 42)
	b.add_theme_font_size_override("font_size", 15)
	b.pressed.connect(func():
		AudioManager.play_sfx("ui")
		cb.call()
	)
	return b


func open_settings() -> void:
	refresh()
	visible = true


func refresh() -> void:
	for k in _gfx_btns.keys():
		var b: Button = _gfx_btns[k]
		var active: bool = (GameState.graphics_quality == k)
		b.add_theme_stylebox_override("normal", _pill(Color(0.96, 0.64, 0.16) if active else Color(0.18, 0.24, 0.40), Color(1, 1, 0.7) if active else Color(1, 1, 1, 0.2)))
	for k in _size_btns.keys():
		var b: Button = _size_btns[k]
		var active: bool = (GameState.button_size == k)
		b.add_theme_stylebox_override("normal", _pill(Color(0.22, 0.68, 0.96) if active else Color(0.18, 0.24, 0.40), Color(1, 1, 0.7) if active else Color(1, 1, 1, 0.2)))
	_sens_lbl.text = "%.1fx" % GameState.camera_sensitivity
	_auto_btn.text = "Auto-Cam: " + ("ON" if GameState.auto_follow_cam else "OFF")
	_inv_btn.text = "Invert Y: " + ("ON" if GameState.invert_y else "OFF")
	_music_btn.text = "Music: " + ("ON" if AudioManager.music_enabled else "OFF")
	_sfx_btn.text = "SFX: " + ("ON" if AudioManager.sfx_enabled else "OFF")
	_vib_btn.text = "Vibration: " + ("ON" if GameState.vibration_enabled else "OFF")
