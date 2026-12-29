class_name TouchControls
extends CanvasLayer
## Upgraded v2.0 multitouch controls: left virtual joystick, right camera drag zone,
## tactile spring-scale action buttons, and quick CAM reset button.

var player: BrambleController
var camera_rig: OrbitCamera

var _joy_touch_id: int = -1
var _joy_origin: Vector2 = Vector2.ZERO
var _joy_radius: float = 68.0
var _cam_touch_id: int = -1
var _cam_last: Vector2 = Vector2.ZERO

var _joy_base: Panel
var _joy_knob: Panel


func _ready() -> void:
	layer = 4
	_build_controls()


func _circle_style(bg: Color, border: Color, rad: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(3)
	s.set_corner_radius_all(rad)
	return s


func _build_controls() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# Visual joystick base (left-bottom)
	_joy_base = Panel.new()
	_joy_base.size = Vector2(152, 152)
	_joy_base.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_joy_base.offset_left = 40
	_joy_base.offset_top = -194
	_joy_base.offset_right = 192
	_joy_base.offset_bottom = -42
	_joy_base.add_theme_stylebox_override("panel", _circle_style(Color(0.08, 0.14, 0.24, 0.44), Color(1, 1, 1, 0.38), 76))
	_joy_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_joy_base)

	_joy_knob = Panel.new()
	_joy_knob.size = Vector2(70, 70)
	_joy_knob.position = Vector2(41, 41)
	_joy_knob.add_theme_stylebox_override("panel", _circle_style(Color(1, 1, 1, 0.72), Color(1, 0.90, 0.45, 0.90), 35))
	_joy_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joy_base.add_child(_joy_knob)

	# Action buttons cluster (right-bottom)
	_add_btn(root, "JUMP", Vector2(-132, -142), 100, Color(0.18, 0.74, 0.34, 0.88),
		func(): if player: player.trigger_jump_press(),
		func(): if player: player.trigger_jump_release())

	_add_btn(root, "SLAM\nROLL", Vector2(-236, -116), 80, Color(0.94, 0.42, 0.16, 0.88),
		func(): if player: player.trigger_slam_or_roll(),
		func(): pass)

	_add_btn(root, "STRUT", Vector2(-120, -248), 76, Color(0.96, 0.74, 0.16, 0.88),
		func(): if player: player.touch_strut_held = true,
		func(): if player: player.touch_strut_held = false)

	_add_btn(root, "SHOT", Vector2(-218, -220), 74, Color(0.20, 0.68, 0.98, 0.88),
		func(): if player: player.trigger_shoot(),
		func(): pass)

	_add_btn(root, "AEGIS", Vector2(-312, -174), 70, Color(0.76, 0.40, 0.98, 0.88),
		func(): if player: player.trigger_shield(),
		func(): pass)

	_add_btn(root, "CAM", Vector2(-92, -322), 56, Color(0.16, 0.24, 0.42, 0.82),
		func():
			AudioManager.play_sfx("ui", 1.15)
			if camera_rig: camera_rig.reset_behind_player(),
		func(): pass)


func _add_btn(parent: Control, label: String, bottom_right_offset: Vector2, diam: float, bg: Color, on_down: Callable, on_up: Callable) -> void:
	var btn := Button.new()
	btn.text = label
	btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	btn.offset_left = bottom_right_offset.x
	btn.offset_top = bottom_right_offset.y
	btn.offset_right = bottom_right_offset.x + diam
	btn.offset_bottom = bottom_right_offset.y + diam
	btn.pivot_offset = Vector2(diam * 0.5, diam * 0.5)
	btn.add_theme_font_size_override("font_size", 14 if diam >= 68 else 12)
	btn.add_theme_color_override("font_color", Color.WHITE)
	var st := _circle_style(bg, Color(1, 1, 1, 0.58), int(diam * 0.5))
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
	if player == null:
		return
	var vp_size := get_viewport().get_visible_rect().size
	var joy_center := _joy_base.global_position + _joy_base.size * 0.5

	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			if t.position.x < vp_size.x * 0.45 and _joy_touch_id == -1:
				_joy_touch_id = t.index
				_joy_origin = joy_center
				_update_joy(t.position)
			elif t.position.x >= vp_size.x * 0.45 and t.position.y < vp_size.y * 0.62 and _cam_touch_id == -1:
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
			camera_rig.rotate_by(delta_p.x * 0.006, delta_p.y * 0.0045)


func _update_joy(pos: Vector2) -> void:
	var vec := pos - _joy_origin
	if vec.length() > _joy_radius:
		vec = vec.normalized() * _joy_radius
	var norm := vec / _joy_radius
	player.touch_move = norm
	_joy_knob.position = (_joy_base.size - _joy_knob.size) * 0.5 + vec * 0.65
