class_name SettingsOverlay
extends CanvasLayer
## v2.3 Premium frosted-glass Settings menu:
## Graphics (LOW/MEDIUM/HIGH), Brightness slider (0.7x-1.2x), Button Size (NORMAL/LARGE/XL),
## Camera Sensitivity, Auto-Cam, Invert Y, Music, SFX, and Vibration.

signal closed

var _gfx_btns: Dictionary = {}
var _size_btns: Dictionary = {}
var _sens_lbl: Label
var _bright_lbl: Label
var _auto_btn: Button
var _inv_btn: Button
var _music_btn: Button
var _sfx_btn: Button
var _vib_btn: Button


func _ready() -> void:
	layer = 18
	_build_ui()
	refresh()


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.05, 0.12, 0.80)
	root.add_child(dim)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -380
	panel.offset_right = 380
	panel.offset_top = -310
	panel.offset_bottom = 310
	panel.add_theme_stylebox_override("panel", UIStyle.glass_panel(UIStyle.BG_DARK, UIStyle.GOLD_SOFT, 24, 28, 20, 18))
	root.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)

	var title := Label.new()
	title.text = "⚙  GRAPHICS & SETTINGS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", UIStyle.GOLD)
	vb.add_child(title)
	vb.add_child(UIStyle.divider())

	# Graphics Quality
	vb.add_child(_row_label("Graphics Quality"))
	var g_row := HBoxContainer.new()
	g_row.add_theme_constant_override("separation", 10)
	for q in ["low", "medium", "high"]:
		var b := Button.new()
		b.text = String(q).to_upper()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 44)
		b.add_theme_font_size_override("font_size", 15)
		var qid: String = q
		b.pressed.connect(func():
			AudioManager.play_sfx("ui")
			GameState.set_graphics_quality(qid)
			refresh()
		)
		g_row.add_child(b)
		_gfx_btns[qid] = b
	vb.add_child(g_row)

	# Brightness (prevents washed-out glare on bright phones!)
	vb.add_child(_row_label("Screen Brightness / Exposure"))
	var b_row := HBoxContainer.new()
	b_row.add_theme_constant_override("separation", 12)
	var bm := _step_btn("−", func():
		GameState.brightness = clampf(GameState.brightness - 0.05, 0.70, 1.20)
		GameState.emit_signal("settings_changed")
		GameState.save_game()
		refresh()
	)
	_bright_lbl = _center_lbl()
	var bp := _step_btn("+", func():
		GameState.brightness = clampf(GameState.brightness + 0.05, 0.70, 1.20)
		GameState.emit_signal("settings_changed")
		GameState.save_game()
		refresh()
	)
	b_row.add_child(bm); b_row.add_child(_bright_lbl); b_row.add_child(bp)
	vb.add_child(b_row)

	# Button Size
	vb.add_child(_row_label("Touch Button Size"))
	var s_row := HBoxContainer.new()
	s_row.add_theme_constant_override("separation", 10)
	for sz in ["normal", "large", "xl"]:
		var b := Button.new()
		b.text = String(sz).to_upper()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 44)
		b.add_theme_font_size_override("font_size", 15)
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

	# Camera Sensitivity
	vb.add_child(_row_label("Camera Sensitivity"))
	var c_row := HBoxContainer.new()
	c_row.add_theme_constant_override("separation", 12)
	var cm := _step_btn("−", func():
		GameState.camera_sensitivity = clampf(GameState.camera_sensitivity - 0.2, 0.6, 1.8)
		GameState.emit_signal("settings_changed")
		GameState.save_game()
		refresh()
	)
	_sens_lbl = _center_lbl()
	var cp := _step_btn("+", func():
		GameState.camera_sensitivity = clampf(GameState.camera_sensitivity + 0.2, 0.6, 1.8)
		GameState.emit_signal("settings_changed")
		GameState.save_game()
		refresh()
	)
	c_row.add_child(cm); c_row.add_child(_sens_lbl); c_row.add_child(cp)
	vb.add_child(c_row)

	# Toggles
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	_auto_btn = _mk_toggle(func(): GameState.auto_follow_cam = not GameState.auto_follow_cam; GameState.emit_signal("settings_changed"); GameState.save_game(); refresh())
	_inv_btn = _mk_toggle(func(): GameState.invert_y = not GameState.invert_y; GameState.emit_signal("settings_changed"); GameState.save_game(); refresh())
	_music_btn = _mk_toggle(func(): AudioManager.set_music_enabled(not AudioManager.music_enabled); GameState.save_game(); refresh())
	_sfx_btn = _mk_toggle(func(): AudioManager.set_sfx_enabled(not AudioManager.sfx_enabled); GameState.save_game(); refresh())
	_vib_btn = _mk_toggle(func(): GameState.vibration_enabled = not GameState.vibration_enabled; GameState.save_game(); refresh())
	grid.add_child(_auto_btn); grid.add_child(_inv_btn)
	grid.add_child(_music_btn); grid.add_child(_sfx_btn)
	grid.add_child(_vib_btn)
	vb.add_child(grid)

	var done_btn := Button.new()
	done_btn.text = "✓  DONE"
	done_btn.custom_minimum_size = Vector2(0, 50)
	done_btn.add_theme_font_size_override("font_size", 18)
	UIStyle.style_button(done_btn, UIStyle.EMERALD, Color(0.65, 1.0, 0.78), 16, 8)
	done_btn.pressed.connect(func():
		AudioManager.play_sfx("ui")
		visible = false
		emit_signal("closed")
	)
	vb.add_child(done_btn)
	visible = false


func _step_btn(sym: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = sym
	b.custom_minimum_size = Vector2(72, 42)
	b.add_theme_font_size_override("font_size", 22)
	UIStyle.style_button(b, UIStyle.SLATE, UIStyle.GOLD_SOFT, 12, 4)
	b.pressed.connect(func(): AudioManager.play_sfx("ui"); cb.call())
	return b


func _center_lbl() -> Label:
	var l := Label.new()
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 18)
	l.add_theme_color_override("font_color", Color(0.98, 0.96, 0.86))
	return l


func _row_label(txt: String) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", Color(0.76, 0.86, 1.0))
	return l


func _mk_toggle(cb: Callable) -> Button:
	var b := Button.new()
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 42)
	b.add_theme_font_size_override("font_size", 14)
	b.pressed.connect(func(): AudioManager.play_sfx("ui"); cb.call())
	return b


func open_settings() -> void:
	refresh()
	visible = true


func close_settings() -> void:
	visible = false
	emit_signal("closed")


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and visible:
		close_settings()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close_settings()


func refresh() -> void:
	for k in _gfx_btns.keys():
		var b: Button = _gfx_btns[k]
		var act: bool = (GameState.graphics_quality == k)
		UIStyle.style_button(b, UIStyle.AMBER if act else UIStyle.SLATE, UIStyle.GOLD if act else Color(1, 1, 1, 0.22), 12, 6 if act else 2)
	for k in _size_btns.keys():
		var b: Button = _size_btns[k]
		var act: bool = (GameState.button_size == k)
		UIStyle.style_button(b, UIStyle.AZURE if act else UIStyle.SLATE, UIStyle.GOLD if act else Color(1, 1, 1, 0.22), 12, 6 if act else 2)
	_bright_lbl.text = "%d%%" % int(round(GameState.brightness * 100.0))
	_sens_lbl.text = "%.1fx" % GameState.camera_sensitivity
	for pair in [
		[_auto_btn, "Auto-Cam", GameState.auto_follow_cam],
		[_inv_btn, "Invert Y", GameState.invert_y],
		[_music_btn, "Music", AudioManager.music_enabled],
		[_sfx_btn, "SFX", AudioManager.sfx_enabled],
		[_vib_btn, "Vibration", GameState.vibration_enabled]
	]:
		var btn: Button = pair[0]
		var on: bool = pair[2]
		btn.text = "%s: %s" % [pair[1], "ON" if on else "OFF"]
		UIStyle.style_button(btn, Color(0.16, 0.42, 0.34, 0.92) if on else UIStyle.SLATE, Color(0.45, 0.95, 0.72, 0.65) if on else Color(1, 1, 1, 0.18), 12, 3)
