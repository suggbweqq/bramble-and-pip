class_name TouchControls
extends CanvasLayer
## v2.1 enlarged, ergonomic multitouch controls with live Button Size scaling
## (NORMAL / LARGE / XL), bigger joystick, silky camera drag, and CAM reset button.

var player: BrambleController
var camera_rig: OrbitCamera

var _joy_touch_id: int = -1
var _joy_origin: Vector2 = Vector2.ZERO
var _joy_radius: float = 80.0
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


func _circle_style(bg: Color, border: Color, rad: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(3)
	s.set_corner_radius_all(rad)
	return s


func _rebuild_controls() -> void:
	_joy_touch_id = -1
	_cam_touch_id = -1
	if player != null:
		player.touch_move = Vector2.ZERO
		player.touch_strut_held = false
		player.touch_jump_held = false
	for c in _root.get_children():
		c.queue_free()

	var sc := GameState.button_scale_factor()
	var joy_sz := 148.0 * clampf(sc, 1.0, 1.24)
	_joy_radius = joy_sz * 0.48
	var knob_sz := joy_sz * 0.46

	_joy_base = Panel.new()
	_joy_base.size = Vector2(joy_sz, joy_sz)
	_joy_base.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_joy_base.offset_left = 34
	_joy_base.offset_bottom = -34
	_joy_base.offset_top = -34 - joy_sz
	_joy_base.offset_right = 34 + joy_sz
	_joy_base.add_theme_stylebox_override("panel", _circle_style(Color(0.08, 0.14, 0.24, 0.48), Color(1, 1, 1, 0.48), int(joy_sz * 0.5)))
	_joy_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_joy_base)

	_joy_knob = Panel.new()
	_joy_knob.size = Vector2(knob_sz, knob_sz)
	_joy_knob.position = Vector2((joy_sz - knob_sz) * 0.5, (joy_sz - knob_sz) * 0.5)
	_joy_knob.add_theme_stylebox_override("panel", _circle_style(Color(1, 1, 1, 0.78), Color(1, 0.90, 0.45, 0.95), int(knob_sz * 0.5)))
	_joy_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joy_base.add_child(_joy_knob)

	# Generous ergonomic cluster scaled by Button Size preset (default LARGE = 1.22x!)
	var d_jump := 96.0 * sc
	var d_slam := 76.0 * sc
	var d_strut := 74.0 * sc
	var d_shot := 72.0 * sc
	var d_aegis := 68.0 * sc
	var d_cam := 56.0 * clampf(sc, 1.0, 1.20)
	var pad := 28.0
	var gap := 14.0

	var j_x := -pad - d_jump
	var j_y := -pad - d_jump
	_add_btn(_root, "JUMP", Vector2(j_x, j_y), d_jump, Color(0.18, 0.76, 0.34, 0.90),
		func(): if player: player.trigger_jump_press(),
		func(): if player: player.trigger_jump_release(), 18)

	var sl_x := j_x - gap - d_slam
	var sl_y := -pad - d_slam - 6.0
	_add_btn(_root, "SLAM\nROLL", Vector2(sl_x, sl_y), d_slam, Color(0.95, 0.42, 0.16, 0.90),
		func(): if player: player.trigger_slam_or_roll(),
		func(): pass, 15)

	var st_x := -pad - d_strut - 4.0
	var st_y := j_y - gap - d_strut
	_add_btn(_root, "STRUT", Vector2(st_x, st_y), d_strut, Color(0.96, 0.74, 0.14, 0.90),
		func(): if player: player.touch_strut_held = true,
		func(): if player: player.touch_strut_held = false, 15)

	var sh_x := sl_x - 8.0
	var sh_y := sl_y - gap - d_shot
	_add_btn(_root, "SHOT", Vector2(sh_x, sh_y), d_shot, Color(0.20, 0.68, 0.98, 0.90),
		func(): if player: player.trigger_shoot(),
		func(): pass, 15)

	var ae_x := sl_x - gap - d_aegis
	var ae_y := -pad - d_aegis - 34.0
	_add_btn(_root, "AEGIS", Vector2(ae_x, ae_y), d_aegis, Color(0.76, 0.40, 0.98, 0.90),
		func(): if player: player.trigger_shield(),
		func(): pass, 14)

	var cm_x := -pad - d_cam - 10.0
	var cm_y := st_y - gap - d_cam
	_add_btn(_root, "CAM", Vector2(cm_x, cm_y), d_cam, Color(0.16, 0.24, 0.44, 0.88),
		func():
			AudioManager.play_sfx("ui", 1.15)
			if camera_rig: camera_rig.reset_behind_player(),
		func(): pass, 13)


func _add_btn(parent: Control, label: String, br_offset: Vector2, diam: float, bg: Color, on_down: Callable, on_up: Callable, font_sz: int) -> void:
	var btn := Button.new()
	btn.text = label
	btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	btn.offset_left = br_offset.x
	btn.offset_top = br_offset.y
	btn.offset_right = br_offset.x + diam
	btn.offset_bottom = br_offset.y + diam
	btn.pivot_offset = Vector2(diam * 0.5, diam * 0.5)
	btn.add_theme_font_size_override("font_size", font_sz)
	btn.add_theme_color_override("font_color", Color.WHITE)
	var st := _circle_style(bg, Color(1, 1, 1, 0.65), int(diam * 0.5))
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("pressed", _circle_style(bg.lightened(0.24), Color(1, 1, 0.68), int(diam * 0.5)))
	btn.button_down.connect(func():
		btn.scale = Vector2(0.90, 0.90)
		on_down.call()
	)
	btn.button_up.connect(func():
		btn.scale = Vector2.ONE
		on_up.call()
	)
	parent.add_child(btn)


func _input(event: InputEvent) -> void:
	if player == null or _joy_base == null:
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
			elif t.position.x >= vp_size.x * 0.44 and t.position.y < vp_size.y * 0.56 and _cam_touch_id == -1:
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
	_joy_knob.position = (_joy_base.size - _joy_knob.size) * 0.5 + vec * 0.58
