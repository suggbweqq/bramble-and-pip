class_name BrambleController
extends CharacterBody3D
## N64-era collectathon 3D character controller with full moveset:
## Variable jump + coyote time + jump buffer, double-jump flutter & glide, Strut Mode (steep slopes),
## Roll Attack, Ground Slam shockwave, Seed Shot, Aegis Shield Burst, Swim & Dive, Flight Pad 3D flying.

signal shoot_requested(origin: Vector3, direction: Vector3)
signal slam_impact(origin: Vector3, radius: float)
signal player_damaged(hp: int)
signal player_ko
signal air_changed(air_ratio: float, in_water: bool)
signal mode_changed(mode_label: String)

# Core physics tuning
const WALK_SPEED := 9.2
const STRUT_SPEED := 14.4
const BEETLE_SPEED := 12.8
const CLOUD_SPEED := 10.2
const ROLL_SPEED := 18.0
const FLY_SPEED := 17.2
const SWIM_SPEED := 8.0
const ACCEL_GROUND := 48.0
const ACCEL_AIR := 22.0
const ACCEL_ICE := 7.5
const FRICTION_GROUND := 38.0
const FRICTION_ICE := 2.2
const TURN_BOOST := 1.85
const JUMP_VEL := 13.0
const FLUTTER_VEL := 11.0
const BEETLE_JUMP_VEL := 15.4
const CLOUD_JUMP_VEL := 14.5
const GRAVITY := 28.0
const APEX_GRAVITY_MULT := 0.62
const GLIDE_FALL_SPEED := -4.0
const SLAM_DROP_SPEED := -29.0
const COYOTE_TIME := 0.16
const JUMP_BUFFER_TIME := 0.16
const ROLL_DURATION := 0.42
const SHIELD_DURATION := 3.2
const MAX_AIR := 12.0

var visual: BrambleMesh
var camera_rig: Node3D

# External input state (set by touch controls + keyboard)
var touch_move: Vector2 = Vector2.ZERO
var touch_jump_held: bool = false
var touch_strut_held: bool = false
var touch_slam_held: bool = false
var _jump_queued: bool = false
var _slam_queued: bool = false
var _shoot_queued: bool = false
var _shield_queued: bool = false

# Runtime physics state
var coyote_timer: float = 0.0
var jump_buffer_timer: float = 0.0
var can_flutter: bool = true
var is_fluttering: bool = false
var is_strutting: bool = false
var is_rolling: bool = false
var roll_timer: float = 0.0
var roll_dir: Vector3 = Vector3.FORWARD
var is_slamming: bool = false
var slam_stall_timer: float = 0.0
var slam_ring_t: float = 0.0
var is_shielded: bool = false
var shield_timer: float = 0.0
var invuln_timer: float = 0.0
var shoot_cooldown: float = 0.0
var is_flying: bool = false
var fly_feather_timer: float = 0.0
var in_water: bool = false
var water_surface_y: float = -999.0
var is_submerged: bool = false
var on_ice: bool = false
var in_toxic: bool = false
var air_remaining: float = MAX_AIR
var spawn_point: Vector3 = Vector3(0, 2, 0)
var controls_locked: bool = false
var backward_shot_mode: bool = false
var facing_angle: float = PI

var _col_shape: CollisionShape3D
var _was_on_floor: bool = true
var _last_mode: String = ""
var _last_air_ratio: float = 1.0
var _skip_jump_cut: bool = false
var _swim_exit_grace: float = 0.0


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 4 | 8 # World + Enemies/Crates + Interactables
	floor_max_angle = deg_to_rad(44.0)
	floor_snap_length = 0.55

	_col_shape = CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.45
	cap.height = 1.65
	_col_shape.shape = cap
	_col_shape.position = Vector3(0, 0.85, 0)
	add_child(_col_shape)

	visual = BrambleMesh.new()
	add_child(visual)

	GameState.form_changed.connect(_on_form_changed)
	_on_form_changed(GameState.current_form)


func _on_form_changed(form_id: String) -> void:
	if visual != null:
		visual.set_form(form_id)
	if form_id == "beetle":
		floor_max_angle = deg_to_rad(62.0)
	else:
		floor_max_angle = deg_to_rad(56.0 if is_strutting else 42.0)


func trigger_jump_press() -> void:
	_jump_queued = true
	touch_jump_held = true


func trigger_jump_release() -> void:
	touch_jump_held = false


func trigger_slam_or_roll() -> void:
	_slam_queued = true


func trigger_shoot() -> void:
	_shoot_queued = true


func trigger_shield() -> void:
	_shield_queued = true


func set_water_state(inside: bool, surface_y: float = -999.0, toxic: bool = false) -> void:
	if inside and not in_water:
		AudioManager.play_sfx("splash")
		is_flying = false
		is_slamming = false
		is_rolling = false
	in_water = inside
	water_surface_y = surface_y
	in_toxic = toxic
	if not inside:
		is_submerged = false
		air_remaining = MAX_AIR
		_last_air_ratio = 1.0
		emit_signal("air_changed", 1.0, false)


func launch_flight(boost_y: float = 13.5) -> void:
	if GameState.wind_feathers <= 0:
		GameState.emit_signal("toast_requested", "Need Wind Feathers to fly!", Color(0.55, 0.88, 1.0))
		return
	is_flying = true
	is_slamming = false
	is_rolling = false
	in_water = false
	velocity.y = boost_y
	AudioManager.play_sfx("flutter", 1.15)
	GameState.emit_signal("toast_requested", "Flight Mode! Hold JUMP to climb, SLAM to dive.", Color(0.55, 0.92, 1.0))


func bounce(impulse_y: float = 14.0) -> void:
	velocity.y = impulse_y
	can_flutter = true
	is_slamming = false
	_skip_jump_cut = true
	if visual != null:
		visual.trigger_squash(-0.28)
	GameState.vibrate(22)


func apply_damage(amount: int, from_pos: Vector3) -> void:
	if is_shielded or invuln_timer > 0.0 or controls_locked:
		return
	invuln_timer = 1.25
	var push := (global_position - from_pos)
	push.y = 0.0
	if push.length_squared() < 0.01:
		push = Vector3(-sin(facing_angle), 0.0, -cos(facing_angle))
	push = push.normalized()
	velocity = push * 9.5 + Vector3(0, 7.8, 0)
	AudioManager.play_sfx("hurt")
	GameState.vibrate(65)
	var ko := GameState.damage(amount)
	emit_signal("player_damaged", GameState.health)
	if ko:
		emit_signal("player_ko")


func teleport_to(pos: Vector3, yaw: float = PI) -> void:
	global_position = pos
	velocity = Vector3.ZERO
	facing_angle = yaw
	visual.rotation.y = yaw
	is_flying = false
	is_slamming = false
	is_rolling = false
	spawn_point = pos


func is_attacking_roll() -> bool:
	return is_rolling or is_shielded


func _read_move_input() -> Vector2:
	var kb := Vector2.ZERO
	if Input.is_action_pressed("move_right"): kb.x += 1.0
	if Input.is_action_pressed("move_left"): kb.x -= 1.0
	if Input.is_action_pressed("move_back"): kb.y += 1.0
	if Input.is_action_pressed("move_forward"): kb.y -= 1.0
	var v := kb + touch_move
	if v.length() > 1.0:
		v = v.normalized()
	return v


func _physics_process(delta: float) -> void:
	# Timers
	invuln_timer = maxf(0.0, invuln_timer - delta)
	shoot_cooldown = maxf(0.0, shoot_cooldown - delta)
	slam_ring_t = maxf(0.0, slam_ring_t - delta * 2.8)
	_swim_exit_grace = maxf(0.0, _swim_exit_grace - delta)

	if is_shielded:
		shield_timer -= delta
		if shield_timer <= 0.0:
			is_shielded = false

	# Blink visual when hurt
	if invuln_timer > 0.0:
		visual.visible = int(invuln_timer * 14.0) % 2 == 0
	else:
		visual.visible = true

	if controls_locked or GameState.active_dialogue or GameState.active_overlay:
		velocity.x = lerpf(velocity.x, 0.0, delta * 10.0)
		velocity.z = lerpf(velocity.z, 0.0, delta * 10.0)
		if not is_flying and not in_water:
			velocity.y -= GRAVITY * delta
		move_and_slide()
		visual.update_anim(delta, {"hspeed": 0.0, "grounded": is_on_floor(), "shielded": is_shielded, "slam_ring_t": slam_ring_t})
		return

	# Read action triggers
	var jump_just := _jump_queued or Input.is_action_just_pressed("action_jump")
	var jump_held := touch_jump_held or Input.is_action_pressed("action_jump")
	var strut_held := touch_strut_held or Input.is_action_pressed("action_strut")
	var slam_just := _slam_queued or Input.is_action_just_pressed("action_slam")
	var shoot_just := _shoot_queued or Input.is_action_just_pressed("action_shoot")
	var shield_just := _shield_queued or Input.is_action_just_pressed("action_shield")
	_jump_queued = false
	_slam_queued = false
	_shoot_queued = false
	_shield_queued = false

	var input_2d := _read_move_input()
	var move_dir := _camera_relative_dir(input_2d)

	# Shield Burst
	if shield_just and not is_shielded and GameState.current_form == "normal":
		if GameState.consume_aegis_feather():
			is_shielded = true
			shield_timer = SHIELD_DURATION
			AudioManager.play_sfx("shield")
		else:
			GameState.emit_signal("toast_requested", "No Aegis Feathers left!", Color(1.0, 0.78, 0.28))

	# Seed Shot (dead-flat straight shot in facing direction!)
	if shoot_just and shoot_cooldown <= 0.0 and not is_slamming and GameState.current_form == "normal":
		if GameState.consume_seed_pod():
			shoot_cooldown = 0.24
			var shot_dir := Vector3(sin(facing_angle), 0.0, cos(facing_angle)).normalized()
			if backward_shot_mode:
				shot_dir = -shot_dir
			var origin := global_position + Vector3(0, 0.80, 0) + shot_dir * 0.65
			AudioManager.play_sfx("shoot", randf_range(0.95, 1.12))
			emit_signal("shoot_requested", origin, shot_dir)
		else:
			GameState.emit_signal("toast_requested", "Out of Seed Pods!", Color(0.96, 0.85, 0.45))

	# Toxic marsh check (Moss Beetle is immune!)
	if in_toxic and GameState.current_form != "beetle" and not is_shielded:
		apply_damage(1, global_position + Vector3(0, -1, 0))

	if is_flying:
		_process_flight(delta, move_dir, jump_held, slam_just)
	elif in_water:
		_process_swim(delta, move_dir, jump_held, slam_just)
	else:
		_process_ground_air(delta, move_dir, jump_just, jump_held, strut_held, slam_just)

	# Fall-out-of-world safety respawn
	if global_position.y < -28.0:
		teleport_to(spawn_point, facing_angle)
		apply_damage(1, spawn_point)

	# Smooth facing rotation
	var flat_vel := Vector2(velocity.x, velocity.z)
	if move_dir.length_squared() > 0.04 and not is_rolling:
		var target_yaw := atan2(move_dir.x, move_dir.z)
		facing_angle = lerp_angle(facing_angle, target_yaw, delta * (12.0 if not is_flying else 7.0))
	visual.rotation.y = facing_angle

	# Emit mode label for HUD
	var mode_lbl := "RUN"
	if is_flying: mode_lbl = "FLY"
	elif in_water: mode_lbl = "DIVE" if is_submerged else "SWIM"
	elif is_shielded: mode_lbl = "AEGIS"
	elif is_slamming: mode_lbl = "SLAM"
	elif is_rolling: mode_lbl = "ROLL"
	elif is_strutting: mode_lbl = "STRUT"
	elif GameState.current_form == "beetle": mode_lbl = "BEETLE"
	elif GameState.current_form == "cloud_puff": mode_lbl = "CLOUD"
	if mode_lbl != _last_mode:
		_last_mode = mode_lbl
		emit_signal("mode_changed", mode_lbl)

	visual.update_anim(delta, {
		"hspeed": flat_vel.length(),
		"grounded": is_on_floor(),
		"strut": is_strutting,
		"rolling": is_rolling,
		"slamming": is_slamming,
		"flying": is_flying,
		"swimming": in_water,
		"fluttering": is_fluttering,
		"shielded": is_shielded,
		"slam_ring_t": slam_ring_t
	})


func _process_ground_air(delta: float, move_dir: Vector3, jump_just: bool, jump_held: bool, strut_held: bool, slam_just: bool) -> void:
	var on_floor := is_on_floor()

	if on_floor:
		if not _was_on_floor and visual != null:
			visual.trigger_squash(0.26)
		coyote_timer = COYOTE_TIME
		can_flutter = true
		is_fluttering = false
		if velocity.y <= 0.5:
			_skip_jump_cut = false
		if is_slamming:
			is_slamming = false
			slam_ring_t = 1.0
			if visual != null:
				visual.trigger_squash(0.40)
			AudioManager.play_sfx("slam")
			GameState.vibrate(45)
			emit_signal("slam_impact", global_position, 4.4)
			velocity.y = 4.4
			if camera_rig != null and camera_rig.has_method("add_shake"):
				camera_rig.add_shake(0.50)
	else:
		coyote_timer = maxf(0.0, coyote_timer - delta)

	if jump_just:
		jump_buffer_timer = JUMP_BUFFER_TIME
	else:
		jump_buffer_timer = maxf(0.0, jump_buffer_timer - delta)

	# Strut Mode (Pip steep-slope sprint)
	is_strutting = strut_held and GameState.current_form == "normal" and not is_rolling and not is_slamming
	floor_max_angle = deg_to_rad(62.0 if (GameState.current_form == "beetle" or is_strutting) else 42.0)

	# Roll / Ground Slam trigger
	if slam_just and not is_slamming:
		if not on_floor and GameState.current_form == "normal":
			is_slamming = true
			is_rolling = false
			slam_stall_timer = 0.14
			velocity.x *= 0.25
			velocity.z *= 0.25
			velocity.y = 2.0
		elif on_floor and not is_rolling:
			is_rolling = true
			roll_timer = ROLL_DURATION
			roll_dir = move_dir.normalized() if move_dir.length_squared() > 0.04 else Vector3(sin(facing_angle), 0, cos(facing_angle))
			velocity.x = roll_dir.x * ROLL_SPEED
			velocity.z = roll_dir.z * ROLL_SPEED
			AudioManager.play_sfx("roll")

	if is_rolling:
		roll_timer -= delta
		velocity.x = roll_dir.x * ROLL_SPEED * (0.65 + 0.35 * (roll_timer / ROLL_DURATION))
		velocity.z = roll_dir.z * ROLL_SPEED * (0.65 + 0.35 * (roll_timer / ROLL_DURATION))
		if roll_timer <= 0.0:
			is_rolling = false
	elif is_slamming:
		if slam_stall_timer > 0.0:
			slam_stall_timer -= delta
			velocity.y = 0.0
		else:
			velocity.y = SLAM_DROP_SPEED
	else:
		var target_speed := WALK_SPEED
		if GameState.current_form == "beetle":
			target_speed = BEETLE_SPEED
		elif GameState.current_form == "cloud_puff":
			target_speed = CLOUD_SPEED
		elif is_strutting:
			target_speed = STRUT_SPEED

		var accel := ACCEL_GROUND if on_floor else ACCEL_AIR
		var fric := FRICTION_GROUND if on_floor else 6.0
		if on_ice and on_floor and not is_strutting:
			accel = ACCEL_ICE
			fric = FRICTION_ICE

		var target_vx := move_dir.x * target_speed
		var target_vz := move_dir.z * target_speed
		if move_dir.length_squared() > 0.02:
			# Crisp counter-steering turn boost for tight N64-style direction reversals
			var cur_flat := Vector2(velocity.x, velocity.z)
			var des_flat := Vector2(target_vx, target_vz)
			if cur_flat.length_squared() > 1.0 and cur_flat.normalized().dot(des_flat.normalized()) < -0.15 and not on_ice:
				accel *= TURN_BOOST
			velocity.x = move_toward(velocity.x, target_vx, accel * delta)
			velocity.z = move_toward(velocity.z, target_vz, accel * delta)
		else:
			velocity.x = move_toward(velocity.x, 0.0, fric * delta)
			velocity.z = move_toward(velocity.z, 0.0, fric * delta)

	# Jump / Double-jump Flutter / Glide + Roll-Jump Momentum Trick + Apex Hang-time
	if not is_slamming:
		if jump_buffer_timer > 0.0 and coyote_timer > 0.0:
			var jvel := JUMP_VEL
			if GameState.current_form == "beetle": jvel = BEETLE_JUMP_VEL
			elif GameState.current_form == "cloud_puff": jvel = CLOUD_JUMP_VEL
			elif is_strutting: jvel = JUMP_VEL * 1.08
			if is_rolling:
				# Classic roll-jump speed boost!
				velocity.x = roll_dir.x * (ROLL_SPEED * 0.92)
				velocity.z = roll_dir.z * (ROLL_SPEED * 0.92)
				jvel *= 1.06
			velocity.y = jvel
			coyote_timer = 0.0
			jump_buffer_timer = 0.0
			is_rolling = false
			if visual != null:
				visual.trigger_squash(-0.25)
			AudioManager.play_sfx("jump")
		elif jump_just and not on_floor and can_flutter and GameState.current_form == "normal":
			can_flutter = false
			is_fluttering = true
			velocity.y = maxf(velocity.y, 0.0) * 0.28 + FLUTTER_VEL
			AudioManager.play_sfx("flutter")

		# Variable jump cut (NEVER cuts BounceMushroom / enemy stomp bounces!) + Apex hang-time + Pip glide
		if velocity.y <= 0.0:
			_skip_jump_cut = false
		if not jump_held and not _skip_jump_cut and not is_fluttering and velocity.y > 4.5:
			velocity.y *= 0.87
		var grav_mult := APEX_GRAVITY_MULT if (not on_floor and absf(velocity.y) < 2.2) else 1.0
		velocity.y -= GRAVITY * grav_mult * delta
		if (jump_held and velocity.y < GLIDE_FALL_SPEED and (GameState.current_form == "normal" or GameState.current_form == "cloud_puff")):
			velocity.y = GLIDE_FALL_SPEED
			is_fluttering = true
		elif on_floor:
			is_fluttering = false

	move_and_slide()
	_was_on_floor = on_floor


func _process_swim(delta: float, move_dir: Vector3, jump_held: bool, slam_just: bool) -> void:
	var depth := water_surface_y - global_position.y
	is_submerged = depth > 1.15
	if is_submerged:
		air_remaining = maxf(0.0, air_remaining - delta)
		if air_remaining <= 0.0:
			apply_damage(1, global_position + Vector3(0, 1, 0))
			air_remaining = 3.0
	else:
		air_remaining = minf(MAX_AIR, air_remaining + delta * 3.2)
	var air_ratio := air_remaining / MAX_AIR
	if absf(air_ratio - _last_air_ratio) > 0.015:
		_last_air_ratio = air_ratio
		emit_signal("air_changed", air_ratio, true)

	var target_vx := move_dir.x * SWIM_SPEED
	var target_vz := move_dir.z * SWIM_SPEED
	velocity.x = lerpf(velocity.x, target_vx, delta * 6.5)
	velocity.z = lerpf(velocity.z, target_vz, delta * 6.5)

	if slam_just or touch_slam_held or Input.is_action_pressed("action_slam"):
		velocity.y = -6.8
	elif jump_held and _swim_exit_grace <= 0.0:
		if global_position.y >= water_surface_y - 0.55:
			# Jump cleanly out of water while letting WaterVolume remain the source of truth if player drops back in!
			velocity.y = 10.6
			_swim_exit_grace = 0.35
			AudioManager.play_sfx("jump")
		else:
			velocity.y = 6.2
	elif _swim_exit_grace > 0.0:
		velocity.y -= GRAVITY * 0.72 * delta
	else:
		var buoyancy := clampf((water_surface_y - 0.75 - global_position.y) * 4.5, -2.5, 4.0)
		velocity.y = lerpf(velocity.y, buoyancy, delta * 4.0)
	move_and_slide()


func _process_flight(delta: float, move_dir: Vector3, jump_held: bool, slam_just: bool) -> void:
	fly_feather_timer += delta
	if fly_feather_timer >= 1.15:
		fly_feather_timer = 0.0
		if not GameState.consume_wind_feather():
			is_flying = false
			GameState.emit_signal("toast_requested", "Out of Wind Feathers!", Color(0.55, 0.88, 1.0))
			return

	var target_v := move_dir * FLY_SPEED
	velocity.x = lerpf(velocity.x, target_v.x, delta * 7.5)
	velocity.z = lerpf(velocity.z, target_v.z, delta * 7.5)
	if jump_held:
		velocity.y = lerpf(velocity.y, 9.5, delta * 6.0)
	elif slam_just or touch_slam_held or Input.is_action_pressed("action_slam"):
		velocity.y = -15.0
	else:
		velocity.y = lerpf(velocity.y, -0.8, delta * 5.0)
	move_and_slide()
	if is_on_floor() and velocity.y <= 0.1:
		is_flying = false


func _camera_relative_dir(input_2d: Vector2) -> Vector3:
	if input_2d.length_squared() < 0.01:
		return Vector3.ZERO
	var yaw := 0.0
	if camera_rig != null:
		yaw = camera_rig.rotation.y
	var right := Vector3(cos(yaw), 0.0, -sin(yaw))
	var back := Vector3(sin(yaw), 0.0, cos(yaw))
	var d := right * input_2d.x + back * input_2d.y
	if d.length() > 1.0:
		d = d.normalized()
	return d
