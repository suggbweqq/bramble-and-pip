class_name OrbitCamera
extends Node3D
## Smooth third-person SpringArm3D orbit camera with mobile touch drag & gentle auto-follow.

@export var target_path: NodePath
var target: Node3D
var spring_arm: SpringArm3D
var camera: Camera3D

var yaw: float = 0.0
var pitch: float = -0.32
var _shake: float = 0.0
var _user_drag_cooldown: float = 0.0

const MIN_PITCH := -1.05
const MAX_PITCH := 0.25
const DEFAULT_DIST := 8.8


func _ready() -> void:
	top_level = true
	spring_arm = SpringArm3D.new()
	spring_arm.spring_length = DEFAULT_DIST
	spring_arm.margin = 0.35
	spring_arm.collision_mask = 1 # World geometry only
	add_child(spring_arm)

	camera = Camera3D.new()
	camera.fov = 62.0
	camera.near = 0.2
	camera.far = 260.0
	camera.current = true
	spring_arm.add_child(camera)


func attach_to(node: Node3D) -> void:
	target = node
	global_position = target.global_position + Vector3(0, 1.8, 0)


func rotate_by(delta_yaw: float, delta_pitch: float) -> void:
	yaw -= delta_yaw
	pitch = clampf(pitch - delta_pitch, MIN_PITCH, MAX_PITCH)
	_user_drag_cooldown = 1.4


func add_shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		rotate_by(event.relative.x * 0.005, event.relative.y * 0.004)


func _physics_process(delta: float) -> void:
	if target == null:
		return
	_user_drag_cooldown = maxf(0.0, _user_drag_cooldown - delta)

	var desired_pos := target.global_position + Vector3(0, 1.85, 0)
	global_position = global_position.lerp(desired_pos, clampf(delta * 12.0, 0.0, 1.0))

	rotation.y = yaw
	spring_arm.rotation.x = pitch

	if _shake > 0.01:
		camera.h_offset = randf_range(-_shake, _shake) * 0.28
		camera.v_offset = randf_range(-_shake, _shake) * 0.28
		_shake = maxf(0.0, _shake - delta * 2.2)
	else:
		camera.h_offset = 0.0
		camera.v_offset = 0.0
