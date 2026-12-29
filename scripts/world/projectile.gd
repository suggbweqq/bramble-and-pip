class_name GameProjectile
extends Area3D
## Seed Shot (player) and Violet Bolt (enemy/boss) projectiles.

var velocity: Vector3 = Vector3.ZERO
var is_player_shot: bool = true
var gravity_scale: float = 0.25
var lifetime: float = 2.6
var damage: int = 1


static func create(origin: Vector3, dir: Vector3, player_shot: bool, speed: float = 28.0) -> GameProjectile:
	var p := GameProjectile.new()
	p.is_player_shot = player_shot
	p.velocity = dir.normalized() * speed
	p.gravity_scale = 0.0
	p.lifetime = 1.6 if player_shot else 4.0
	p.position = origin
	return p


func _ready() -> void:
	collision_layer = 16
	collision_mask = 1 | 2 | 4 | 8
	if not is_player_shot:
		add_to_group("enemy_bolts")

	var col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.36 if is_player_shot else 0.42
	col.shape = sph
	add_child(col)

	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = sph.radius
	sm.height = sph.radius * 2.0
	mi.mesh = sm
	var mat := StandardMaterial3D.new()
	if is_player_shot:
		mat.albedo_color = Color(0.98, 0.80, 0.24)
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.72, 0.16)
		mat.emission_energy_multiplier = 1.6
	else:
		mat.albedo_color = Color(0.86, 0.28, 1.0)
		mat.emission_enabled = true
		mat.emission = Color(0.92, 0.20, 1.0)
		mat.emission_energy_multiplier = 2.2
	mi.material_override = mat
	add_child(mi)

	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)


func _physics_process(delta: float) -> void:
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()
		return
	velocity.y -= 28.0 * gravity_scale * delta
	global_position += velocity * delta


func _on_body_entered(body: Node3D) -> void:
	if is_player_shot:
		if body.has_method("on_seed_hit"):
			body.on_seed_hit()
			queue_free()
		elif body is StaticBody3D:
			queue_free()
	else:
		if body is BrambleController:
			(body as BrambleController).apply_damage(damage, global_position)
			queue_free()
		elif body is StaticBody3D:
			queue_free()


func _on_area_entered(area: Area3D) -> void:
	if not is_player_shot:
		return
	if area is WorldEntities.GlimpBeacon and not (area as WorldEntities.GlimpBeacon).active:
		return
	if area.has_method("on_seed_hit"):
		area.on_seed_hit()
		queue_free()
