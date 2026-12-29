class_name TouchControls
extends CanvasLayer
## v2.3 modern frosted-glass multitouch controls: extra-large neon-ring action buttons,
## dual-ring joystick, smooth camera drag, tactile press glow & live NORMAL/LARGE/XL sizing.

var player: BrambleController
var camera_rig: OrbitCamera

var _joy_touch_id: int = -1
var _joy_origin: Vector2 = Vector2.ZERO
var _joy_radius: float = 84.0
var _cam_touch_id: int = -1
var _cam_last: Vector2 = Vector2.ZERO

var _root: Control
var _joy_base: Panel
var _joy_knob: Panel


func _ready() -> void:
	layer = 4
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	GameState.settings_changed.connect(_rebuild_controls)
	_rebuild_controls()


func _process(_delta: float) -> void:
	var blocked := GameState.active_dialogue or GameState.active_overlay
	_root.visible = not blocked
	if blocked and (_joy_touch_id != -1 or _cam_touch_id != -1):
		_joy_touch_id = -1
		_cam_touch_id = -1
		if player != null:
			player.touch_move = Vector2.ZERO
			player.touch_jump_held = false
			player.touch_strut_held = false
			player.touch_slam_held = false
		if _joy_knob != null and _joy_base != null:
			_joy_knob.position = (_joy_base.size - _joy_knob.size) * 0.5


func _glass_circle(bg: Color, border: Color, rad: int, bw: int = 3) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(rad)
	s.shadow_size = 10
	s.shadow_color = Color(0, 0, 0, 0.38)
	s.shadow_offset = Vector2(0, 3)
	return s


func _rebuild_controls() -> void:
	_joy_touch_id = -1
	_cam_touch_id = -1
	if player != null:
		player.touch_move = Vector2.ZERO
		player.touch_strut_held = false
		player.touch_jump_held = false
		player.touch_slam_held = false
	for c in _root.get_children():
		c.queue_free()

	var sc := GameState.button_scale_factor()
	var joy_sz := 152.0 * clampf(sc, 1.0, 1.24)
	_joy_radius = joy_sz * 0.48
	var knob_sz := joy_sz * 0.44

	# Modern frosted-glass outer joystick ring
	_joy_base = Panel.new()
	_joy_base.size = Vector2(joy_sz, joy_sz)
	_joy_base.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_joy_base.offset_left = 30
	_joy_base.offset_bottom = -30
	_joy_base.offset_top = -30 - joy_sz
	_joy_base.offset_right = 30 + joy_sz
	_joy_base.add_theme_stylebox_override("panel", _glass_circle(Color(0.05, 0.08, 0.16, 0.56), Color(1.0, 0.86, 0.42, 0.55), int(joy_sz * 0.5), 3))
	_joy_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_joy_base)

	var inner_ring := Panel.new()
	var ir_sz := joy_sz * 0.72
	inner_ring.size = Vector2(ir_sz, ir_sz)
	inner_ring.position = Vector2((joy_sz - ir_sz) * 0.5, (joy_sz - ir_sz) * 0.5)
	inner_ring.add_theme_stylebox_override("panel", _glass_circle(Color(0, 0, 0, 0), Color(1, 1, 1, 0.18), int(ir_sz * 0.5), 2))
	inner_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joy_base.add_child(inner_ring)

	_joy_knob = Panel.new()
	_joy_knob.size = Vector2(knob_sz, knob_sz)
	_joy_knob.position = Vector2((joy_sz - knob_sz) * 0.5, (joy_sz - knob_sz) * 0.5)
	_joy_knob.add_theme_stylebox_override("panel", _glass_circle(Color(0.95, 0.96, 1.0, 0.82), Color(1.0, 0.84, 0.30, 0.95), int(knob_sz * 0.5), 3))
	_joy_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joy_base.add_child(_joy_knob)

	# Modern frosted-glass + vibrant neon-ring action buttons (clamped cleanly inside 720p bottom half!)
	var d_jump := minf(96.0 * sc, 130.0)
	var d_slam := minf(76.0 * sc, 102.0)
	var d_strut := minf(74.0 * sc, 98.0)
	var d_shot := minf(72.0 * sc, 94.0)
	var d_aegis := minf(66.0 * sc, 88.0)
	var d_cam := minf(56.0 * clampf(sc, 1.0, 1.15), 64.0)
	var pad := 22.0
	var gap := 12.0

	var j_x := -pad - d_jump
	var j_y := -pad - d_jump
	_add_btn(_root, "▲\nJUMP", Vector2(j_x, j_y), d_jump, Color(0.24, 0.92, 0.52),
		func(): if player: player.trigger_jump_press(),
		func(): if player: player.trigger_jump_release(), 18)

	var sl_x := j_x - gap - d_slam
	var sl_y := -pad - d_slam - 4.0
	_add_btn(_root, "▼\nSLAM", Vector2(sl_x, sl_y), d_slam, Color(1.0, 0.52, 0.22),
		func():
			if player:
				player.touch_slam_held = true
				player.trigger_slam_or_roll(),
		func(): if player: player.touch_slam_held = false, 15)

	var st_x := -pad - d_strut - 4.0
	var st_y := j_y - gap - d_strut
	_add_btn(_root, "⚡\nSTRUT", Vector2(st_x, st_y), d_strut, Color(1.0, 0.82, 0.24),
		func(): if player: player.touch_strut_held = true,
		func(): if player: player.touch_strut_held = false, 15)

	var sh_x := sl_x - 4.0
	var sh_y := sl_y - gap - d_shot - 2.0
	_add_btn(_root, "●\nSHOT", Vector2(sh_x, sh_y), d_shot, Color(0.32, 0.78, 1.0),
		func(): if player: player.trigger_shoot(),
		func(): pass, 15)

	var ae_x := sl_x - gap - d_aegis - 4.0
	var ae_y := -pad - d_aegis - 16.0
	_add_btn(_root, "◆\nAEGIS", Vector2(ae_x, ae_y), d_aegis, Color(0.82, 0.48, 1.0),
		func(): if player: player.trigger_shield(),
		func(): pass, 14)

	var cm_x := -pad - d_cam - 12.0
	var cm_y := st_y - gap - d_cam
	_add_btn(_root, "◎\nCAM", Vector2(cm_x, cm_y), d_cam, Color(0.76, 0.86, 1.0),
		func():
			AudioManager.play_sfx("ui", 1.15)
			if camera_rig: camera_rig.reset_behind_player(),
		func(): pass, 12)


func _add_btn(parent: Control, label: String, br_offset: Vector2, diam: float, accent: Color, on_down: Callable, on_up: Callable, font_sz: int) -> void:
	var btn := Button.new()
	btn.text = label
	btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	btn.offset_left = br_offset.x
	btn.offset_top = br_offset.y
	btn.offset_right = br_offset.x + diam
	btn.offset_bottom = br_offset.y + diam
	btn.pivot_offset = Vector2(diam * 0.5, diam * 0.5)
	btn.add_theme_font_size_override("font_size", font_sz)
	btn.add_theme_color_override("font_color", Color(0.98, 0.99, 1.0))
	var normal_bg := Color(0.06, 0.09, 0.17, 0.68).lerp(accent, 0.20)
	var pressed_bg := accent.darkened(0.10)
	pressed_bg.a = 0.88
	var st_n := _glass_circle(normal_bg, Color(accent.r, accent.g, accent.b, 0.92), int(diam * 0.5), 4)
	var st_p := _glass_circle(pressed_bg, Color(1.0, 0.98, 0.88), int(diam * 0.5), 4)
	btn.add_theme_stylebox_override("normal", st_n)
	btn.add_theme_stylebox_override("hover", st_n)
	btn.add_theme_stylebox_override("pressed", st_p)
	btn.add_theme_stylebox_override("focus", st_n)
	btn.button_down.connect(func():
		btn.scale = Vector2(0.89, 0.89)
		on_down.call()
	)
	btn.button_up.connect(func():
		btn.scale = Vector2.ONE
		on_up.call()
	)
	parent.add_child(btn)


func _input(event: InputEvent) -> void:
	if player == null or _joy_base == null or GameState.active_dialogue or GameState.active_overlay:
		return
	var vp_size := get_viewport().get_visible_rect().size
	var joy_center := _joy_base.global_position + _joy_base.size * 0.5

	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			if t.position.x < vp_size.x * 0.44 and _joy_touch_id == -1:
				_joy_touch_id = t.index
				_joy_origin = joy_center
				_update_joy(t.position)
			elif t.position.x >= vp_size.x * 0.44 and t.position.y < vp_size.y * 0.54 and _cam_touch_id == -1:
				_cam_touch_id = t.index
				_cam_last = t.position
		else:
			if t.index == _joy_touch_id:
				_joy_touch_id = -1
				player.touch_move = Vector2.ZERO
				_joy_knob.position = (_joy_base.size - _joy_knob.size) * 0.5
			if t.index == _cam_touch_id:
				_cam_touch_id = -1
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == _joy_touch_id:
			_update_joy(d.position)
		elif d.index == _cam_touch_id and camera_rig != null:
			var delta_p := d.position - _cam_last
			_cam_last = d.position
			camera_rig.rotate_by(delta_p.x * 0.0055, delta_p.y * 0.0040)


func _update_joy(pos: Vector2) -> void:
	var vec := pos - _joy_origin
	if vec.length() > _joy_radius:
		vec = vec.normalized() * _joy_radius
	var norm := vec / _joy_radius
	player.touch_move = norm
	_joy_knob.position = (_joy_base.size - _joy_knob.size) * 0.5 + vec * 0.44
