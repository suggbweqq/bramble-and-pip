class_name CollectibleItem
extends Area3D
## Rotating, bobbing collectibles: shard, chime, glimp, berry, hollow, seeds, wind, aegis, coin.

var kind: String = "chime"
var zone_id: String = ""
var item_id: String = ""
var label: String = ""
var _base_y: float = 0.0
var _t: float = 0.0
var _collected: bool = false


static func spawn(parent: Node3D, p_kind: String, p_zone: String, p_id: String, pos: Vector3, p_label: String = "") -> CollectibleItem:
	if p_kind in ["shard", "chime", "glimp", "hollow", "coin"] and p_id != "":
		if GameState.is_collected(p_kind, p_zone, p_id):
			return null
	var c := CollectibleItem.new()
	c.kind = p_kind
	c.zone_id = p_zone
	c.item_id = p_id
	c.label = p_label
	c.position = pos
	parent.add_child(c)
	return c


func _ready() -> void:
	_base_y = position.y
	_t = randf() * TAU
	collision_layer = 8
	collision_mask = 2

	var col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 1.15 if kind == "shard" or kind == "glimp" else 0.85
	col.shape = sph
	add_child(col)

	_build_visual()
	body_entered.connect(_on_body_entered)


func _mat(col: Color, emit_e: float = 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.25
	m.metallic = 0.45 if kind in ["shard", "chime", "coin"] else 0.05
	if emit_e > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = emit_e
	return m


func _build_visual() -> void:
	match kind:
		"shard":
			var star_m := _mat(Color(1.0, 0.84, 0.14), 1.4)
			var core := MeshInstance3D.new()
			var b := BoxMesh.new()
			b.size = Vector3(0.76, 0.76, 0.24)
			core.mesh = b
			core.material_override = star_m
			add_child(core)
			var core2 := MeshInstance3D.new()
			core2.mesh = b
			core2.rotation_degrees = Vector3(0, 0, 45)
			core2.material_override = star_m
			add_child(core2)
		"chime":
			var bell := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.16
			cm.bottom_radius = 0.34
			cm.height = 0.48
			bell.mesh = cm
			bell.material_override = _mat(Color(1.0, 0.90, 0.32), 0.95)
			add_child(bell)
		"glimp":
			var g_col := _glimp_color(label)
			var body := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.44
			sm.height = 0.88
			body.mesh = sm
			body.material_override = _mat(g_col, 1.35)
			add_child(body)
			for sgn in [-1.0, 1.0]:
				var eye := MeshInstance3D.new()
				var es := SphereMesh.new()
				es.radius = 0.09
				es.height = 0.18
				eye.mesh = es
				var em := StandardMaterial3D.new()
				em.albedo_color = Color(0.1, 0.1, 0.15)
				eye.material_override = em
				eye.position = Vector3(sgn * 0.16, 0.08, 0.38)
				add_child(eye)
		"berry":
			var b_mesh := MeshInstance3D.new()
			var bs := SphereMesh.new()
			bs.radius = 0.34
			bs.height = 0.68
			b_mesh.mesh = bs
			b_mesh.material_override = _mat(Color(1.0, 0.24, 0.44), 0.85)
			add_child(b_mesh)
		"hollow":
			var h_mesh := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = 0.22
			tm.outer_radius = 0.42
			h_mesh.mesh = tm
			h_mesh.material_override = _mat(Color(1.0, 0.46, 0.64), 1.05)
			add_child(h_mesh)
		"seeds":
			var s_mesh := MeshInstance3D.new()
			var ss := SphereMesh.new()
			ss.radius = 0.32
			ss.height = 0.64
			s_mesh.mesh = ss
			s_mesh.material_override = _mat(Color(0.45, 0.86, 1.0), 0.85)
			add_child(s_mesh)
		"wind":
			var w_root := Node3D.new()
			var quill := MeshInstance3D.new()
			var qm := CylinderMesh.new(); qm.top_radius = 0.03; qm.bottom_radius = 0.045; qm.height = 0.96
			quill.mesh = qm; quill.material_override = _mat(Color(1.0, 0.96, 0.88), 0.35)
			w_root.add_child(quill)
			var vane_m := _mat(Color(1.0, 0.36, 0.24), 1.1)
			for i in range(3):
				var v := MeshInstance3D.new()
				var vs := SphereMesh.new(); vs.radius = 0.24 - i * 0.04; vs.height = 0.42
				v.mesh = vs; v.scale = Vector3(1.15, 1.0, 0.26)
				v.position = Vector3(0.06, -0.10 + i * 0.22, 0)
				v.material_override = vane_m
				w_root.add_child(v)
			w_root.rotation_degrees = Vector3(0, 0, -24)
			add_child(w_root)
		"aegis":
			var a_root := Node3D.new()
			var quill := MeshInstance3D.new()
			var qm := CylinderMesh.new(); qm.top_radius = 0.035; qm.bottom_radius = 0.05; qm.height = 1.02
			quill.mesh = qm; quill.material_override = _mat(Color(1.0, 0.98, 0.90), 0.65)
			a_root.add_child(quill)
			var gold_m := _mat(Color(1.0, 0.84, 0.16), 1.45)
			for i in range(3):
				var v := MeshInstance3D.new()
				var vs := SphereMesh.new(); vs.radius = 0.26 - i * 0.045; vs.height = 0.44
				v.mesh = vs; v.scale = Vector3(1.22, 1.0, 0.28)
				v.position = Vector3(-0.06, -0.12 + i * 0.23, 0)
				v.material_override = gold_m
				a_root.add_child(v)
			a_root.rotation_degrees = Vector3(0, 0, 22)
			add_child(a_root)
		"coin":
			var c_mesh := MeshInstance3D.new()
			var cc := CylinderMesh.new()
			cc.top_radius = 0.36
			cc.bottom_radius = 0.36
			cc.height = 0.14
			c_mesh.mesh = cc
			c_mesh.rotation_degrees = Vector3(90, 0, 0)
			c_mesh.material_override = _mat(Color(0.76, 0.44, 1.0), 1.15)
			add_child(c_mesh)


func _glimp_color(name_str: String) -> Color:
	match name_str.to_lower():
		"azure": return Color(0.28, 0.74, 1.0)
		"emerald": return Color(0.28, 0.96, 0.56)
		"ruby": return Color(1.0, 0.34, 0.42)
		"amber": return Color(1.0, 0.74, 0.22)
		"violet": return Color(0.84, 0.42, 1.0)
		_: return Color(0.45, 0.96, 1.0)


func _process(delta: float) -> void:
	_t += delta
	rotation.y += delta * (2.6 if kind == "shard" else 1.8)
	position.y = _base_y + sin(_t * 3.0) * 0.20


func _on_body_entered(body: Node3D) -> void:
	if _collected or not (body is BrambleController):
		return
	_collected = true
	match kind:
		"shard":
			GameState.collect_shard(zone_id, item_id, label if label != "" else "Star Shard!")
			AudioManager.play_sfx("shard")
		"chime":
			if GameState.collect_chime(zone_id, item_id):
				var p := 1.0 + float(GameState.chime_combo) * 0.06
				AudioManager.play_sfx("chime", p)
		"glimp":
			GameState.collect_glimp(zone_id, item_id, label if label != "" else "Azure")
			AudioManager.play_sfx("glimp")
		"berry":
			GameState.heal(1)
			AudioManager.play_sfx("chime", 1.2)
		"hollow":
			GameState.collect_hollow_berry(zone_id, item_id)
			AudioManager.play_sfx("shard", 1.1)
		"seeds":
			GameState.add_seed_pods(10)
			AudioManager.play_sfx("ui", 1.25)
		"wind":
			GameState.add_wind_feathers(6)
			AudioManager.play_sfx("flutter", 1.2)
		"aegis":
			GameState.add_aegis_feathers(2)
			AudioManager.play_sfx("shield", 1.1)
		"coin":
			GameState.collect_coin(zone_id, item_id)
			AudioManager.play_sfx("chime", 1.35)
	queue_free()
