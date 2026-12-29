class_name OrbitCamera
extends Node3D
## v2.1 ultra-smooth SpringArm3D orbit camera:
## Exponential yaw/pitch smoothing, touch inertia glide, vertical hop deadzone,
## smooth reset-behind-player, dynamic speed FOV, and live settings support.

@export var target_path: NodePath
var target: Node3D
var spring_arm: SpringArm3D
var camera: Camera3D

var yaw: float = 0.0
var pitch: float = -0.32
var target_yaw: float = 0.0
var target_pitch: float = -0.32
var _yaw_vel: float = 0.0
var _pitch_vel: float = 0.0
var _shake: float = 0.0
var _user_drag_cooldown: float = 0.0
var _follow_y: float = 0.0

const MIN_PITCH := -1.02
const MAX_PITCH := 0.24
const DEFAULT_DIST := 9.4
const BASE_FOV := 62.0


func _ready() -> void:
	top_level = true
	spring_arm = SpringArm3D.new()
	spring_arm.spring_length = DEFAULT_DIST
	spring_arm.margin = 0.40
	spring_arm.collision_mask = 1
	add_child(spring_arm)

	camera = Camera3D.new()
	camera.fov = BASE_FOV
	camera.near = 0.2
	camera.far = 260.0
	camera.current = true
	spring_arm.add_child(camera)
	GameState.settings_changed.connect(_apply_cam_settings)
	_apply_cam_settings()


func _apply_cam_settings() -> void:
	if camera == null:
		return
	match GameState.graphics_quality:
		"low": camera.far = 165.0
		"medium": camera.far = 240.0
		_: camera.far = 310.0


func attach_to(node: Node3D) -> void:
	target = node
	_follow_y = target.global_position.y + 1.85
	global_position = Vector3(target.global_position.x, _follow_y, target.global_position.z)


func rotate_by(delta_yaw: float, delta_pitch: float) -> void:
	var sens := GameState.camera_sensitivity
	var p_sgn := -1.0 if GameState.invert_y else 1.0
	var dy := delta_yaw * sens
	var dp := delta_pitch * sens * p_sgn
	target_yaw -= dy
	target_pitch = clampf(target_pitch - dp, MIN_PITCH, MAX_PITCH)
	_yaw_vel = clampf(-dy * 18.0, -4.5, 4.5)
	_pitch_vel = clampf(-dp * 14.0, -2.5, 2.5)
	_user_drag_cooldown = 1.8


func reset_behind_player() -> void:
	if target is BrambleController:
		target_yaw = (target as BrambleController).facing_angle + PI
		target_pitch = -0.30
		_yaw_vel = 0.0
		_pitch_vel = 0.0
		_user_drag_cooldown = 1.1


func add_shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		rotate_by(event.relative.x * 0.005, event.relative.y * 0.004)


func _physics_process(delta: float) -> void:
	if target == null:
		return
	_user_drag_cooldown = maxf(0.0, _user_drag_cooldown - delta)

	# Velvety inertia deceleration after drag
	if absf(_yaw_vel) > 0.02:
		target_yaw += _yaw_vel * delta
		_yaw_vel = lerpf(_yaw_vel, 0.0, clampf(delta * 9.0, 0.0, 1.0))
	if absf(_pitch_vel) > 0.02:
		target_pitch = clampf(target_pitch + _pitch_vel * delta, MIN_PITCH, MAX_PITCH)
		_pitch_vel = lerpf(_pitch_vel, 0.0, clampf(delta * 10.0, 0.0, 1.0))

	# Gentle auto-follow behind horizontal motion when enabled
	var target_fov := BASE_FOV
	var is_air := false
	if target is BrambleController:
		var bc := target as BrambleController
		is_air = not bc.is_on_floor() and not bc.is_flying and not bc.in_water
		var hvel := Vector2(bc.velocity.x, bc.velocity.z).length()
		if bc.is_flying:
			target_fov = 72.0
		elif bc.is_strutting or bc.is_rolling:
			target_fov = 68.0
		if GameState.auto_follow_cam and _user_drag_cooldown <= 0.0 and hvel > 2.4 and bc.touch_move.x != 0.0:
			var behind_yaw := bc.facing_angle + PI
			target_yaw = lerp_angle(target_yaw, behind_yaw, clampf(delta * 1.15, 0.0, 1.0))

	# Exponential smoothing (buttery silky frame-rate independent!)
	var rot_smooth := 1.0 - exp(-14.0 * delta)
	yaw = lerp_angle(yaw, target_yaw, rot_smooth)
	pitch = lerpf(pitch, target_pitch, rot_smooth)
	camera.fov = lerpf(camera.fov, target_fov, 1.0 - exp(-7.0 * delta))

	# Vertical hop deadzone so small jumps don't jerk the horizon
	var desired_y := target.global_position.y + 1.9
	if is_air and absf(desired_y - _follow_y) < 1.35:
		pass
	else:
		_follow_y = lerpf(_follow_y, desired_y, 1.0 - exp((-6.5 if is_air else -11.5) * delta))

	var pos_smooth := 1.0 - exp(-15.0 * delta)
	global_position.x = lerpf(global_position.x, target.global_position.x, pos_smooth)
	global_position.z = lerpf(global_position.z, target.global_position.z, pos_smooth)
	global_position.y = _follow_y

	rotation.y = yaw
	spring_arm.rotation.x = pitch

	if _shake > 0.01:
		camera.h_offset = randf_range(-_shake, _shake) * 0.28
		camera.v_offset = randf_range(-_shake, _shake) * 0.28
		_shake = maxf(0.0, _shake - delta * 2.4)
	else:
		camera.h_offset = 0.0
		camera.v_offset = 0.0
