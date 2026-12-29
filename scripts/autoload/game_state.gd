extends Node
## Central game state, progression, collectibles, world registry, and JSON save/load.

signal stats_changed
signal zone_requested(zone_id: String, spawn_name: String)
signal toast_requested(message: String, accent: Color)
signal form_changed(form_id: String)
signal settings_changed

const SAVE_PATH := "user://bramble_save.json"
const MAX_SEED_PODS := 100
const MAX_WIND_FEATHERS := 50
const MAX_AEGIS_FEATHERS := 10

const WORLD_ORDER := [
	"clover_valley",
	"whispering_spire",
	"sunlit_cove",
	"mossfang_marsh",
	"frostbell_peak",
	"skyroot_canopy",
	"quiz_tower",
	"spire_rooftop"
]

const WORLD_INFO := {
	"clover_valley": {
		"title": "Clover Valley",
		"subtitle": "Starter Meadow",
		"shard_cost": 0,
		"chime_cost": 0,
		"music": "meadow"
	},
	"whispering_spire": {
		"title": "Whispering Spire",
		"subtitle": "Central Hub",
		"shard_cost": 0,
		"chime_cost": 0,
		"music": "hub"
	},
	"sunlit_cove": {
		"title": "Sunlit Cove",
		"subtitle": "Lighthouse Island",
		"shard_cost": 1,
		"chime_cost": 0,
		"music": "cove"
	},
	"mossfang_marsh": {
		"title": "Mossfang Marsh",
		"subtitle": "Misty Lily Swamp",
		"shard_cost": 4,
		"chime_cost": 20,
		"music": "marsh"
	},
	"frostbell_peak": {
		"title": "Frostbell Peak",
		"subtitle": "Alpine Snow Mountain",
		"shard_cost": 8,
		"chime_cost": 45,
		"music": "snow"
	},
	"skyroot_canopy": {
		"title": "Skyroot Canopy",
		"subtitle": "Autumn Giant Tree",
		"shard_cost": 12,
		"chime_cost": 75,
		"music": "canopy"
	},
	"quiz_tower": {
		"title": "Vexa's Quiz Tower",
		"subtitle": "Final Trivia Floor",
		"shard_cost": 16,
		"chime_cost": 100,
		"music": "quiz"
	},
	"spire_rooftop": {
		"title": "Spire Rooftop",
		"subtitle": "Lady Vexa Showdown",
		"shard_cost": 0,
		"chime_cost": 0,
		"music": "boss"
	}
}

# Core progression
var current_zone: String = "clover_valley"
var current_spawn: String = "start"
var has_started: bool = false
var intro_seen: bool = false
var quiz_cleared: bool = false
var boss_defeated: bool = false
var play_time_seconds: float = 0.0
var is_timer_running: bool = false

# Player vitals & inventory
var health: int = 5
var max_health: int = 5
var hollow_berries: int = 0
var seed_pods: int = 40
var wind_feathers: int = 25
var aegis_feathers: int = 5
var mystic_coins: int = 0
var current_form: String = "normal" # normal, beetle, cloud_puff

# Persistent collected IDs (unique per zone: "zone:id")
var collected_shards: Dictionary = {}
var collected_chimes: Dictionary = {}
var collected_glimps: Dictionary = {}
var collected_hollows: Dictionary = {}
var collected_coins: Dictionary = {}
var unlocked_portals: Dictionary = {
	"clover_valley": true,
	"whispering_spire": true
}
var opened_gates: Dictionary = {}
var clara_secrets_learned: Dictionary = {}
var talk_flags: Dictionary = {}
var world_glimp_bonus_claimed: Dictionary = {}

# Runtime-only controls
var active_dialogue: bool = false
var active_overlay: bool = false
var last_chime_time: float = -10.0
var chime_combo: int = 0

# Persistent player settings
var graphics_quality: String = "high" # low, medium, high
var camera_sensitivity: float = 1.0   # 0.6 .. 1.8
var brightness: float = 0.90          # 0.70 .. 1.20 (prevents mobile glare!)
var invert_y: bool = false
var auto_follow_cam: bool = true
var button_size: String = "large"     # normal, large, xl
var vibration_enabled: bool = true


func set_graphics_quality(q: String) -> void:
	if not (q in ["low", "medium", "high"]):
		q = "medium"
	graphics_quality = q
	emit_signal("settings_changed")
	save_game()


func apply_graphics_to_root(root_node: Node) -> void:
	if root_node == null:
		return
	var q := graphics_quality
	var shadow_on := (q != "low")
	var glow_on := (q == "high")
	var fog_on := (q != "low")
	var far_clip := 165.0 if q == "low" else (240.0 if q == "medium" else 310.0)
	var shadow_size := 1024 if q == "medium" else 2048

	RenderingServer.directional_shadow_atlas_set_size(shadow_size, true)
	for node in root_node.find_children("*", "", true, false):
		if node is DirectionalLight3D:
			(node as DirectionalLight3D).shadow_enabled = shadow_on
		elif node is WorldEnvironment and (node as WorldEnvironment).environment != null:
			var env := (node as WorldEnvironment).environment
			env.glow_enabled = glow_on
			env.glow_intensity = 0.16
			env.glow_bloom = 0.0
			env.fog_enabled = fog_on
			env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
			env.tonemap_exposure = clampf(brightness, 0.70, 1.20)
			env.adjustment_enabled = true
			env.adjustment_brightness = clampf(brightness, 0.75, 1.15)
			env.adjustment_contrast = 1.08 if q != "low" else 1.04
			env.adjustment_saturation = 1.10 if q == "high" else 1.04
		elif node is Camera3D:
			(node as Camera3D).far = far_clip
		elif node is WorldEntities.AmbientFX:
			(node as CPUParticles3D).visible = (q != "low")
			(node as CPUParticles3D).speed_scale = 0.7 if q == "medium" else 1.0


func vibrate(ms: int) -> void:
	if vibration_enabled:
		Input.vibrate_handheld(ms)


func button_scale_factor() -> float:
	match button_size:
		"normal": return 1.12
		"xl": return 1.48
		_: return 1.32


func _process(delta: float) -> void:
	if is_timer_running and not active_dialogue and not active_overlay:
		play_time_seconds += delta


func reset_new_game() -> void:
	current_zone = "clover_valley"
	current_spawn = "start"
	has_started = true
	intro_seen = false
	quiz_cleared = false
	boss_defeated = false
	play_time_seconds = 0.0
	health = 5
	max_health = 5
	hollow_berries = 0
	seed_pods = 40
	wind_feathers = 25
	aegis_feathers = 5
	mystic_coins = 0
	current_form = "normal"
	collected_shards.clear()
	collected_chimes.clear()
	collected_glimps.clear()
	collected_hollows.clear()
	collected_coins.clear()
	unlocked_portals = {
		"clover_valley": true,
		"whispering_spire": true
	}
	opened_gates.clear()
	clara_secrets_learned.clear()
	talk_flags.clear()
	world_glimp_bonus_claimed.clear()
	save_game()
	emit_signal("stats_changed")


func get_total_shards() -> int:
	return collected_shards.size()


func get_total_chimes() -> int:
	return collected_chimes.size()


func get_total_glimps() -> int:
	return collected_glimps.size()


func get_zone_glimp_count(zone_id: String) -> int:
	var prefix := zone_id + ":"
	var count := 0
	for k in collected_glimps.keys():
		if String(k).begins_with(prefix):
			count += 1
	return count


func get_zone_chime_count(zone_id: String) -> int:
	var prefix := zone_id + ":"
	var count := 0
	for k in collected_chimes.keys():
		if String(k).begins_with(prefix):
			count += 1
	return count


func get_zone_shard_count(zone_id: String) -> int:
	var prefix := zone_id + ":"
	var count := 0
	for k in collected_shards.keys():
		if String(k).begins_with(prefix):
			count += 1
	return count


func is_collected(kind: String, zone_id: String, item_id: String) -> bool:
	var key := zone_id + ":" + item_id
	match kind:
		"shard":
			return collected_shards.has(key)
		"chime":
			return collected_chimes.has(key)
		"glimp":
			return collected_glimps.has(key)
		"hollow":
			return collected_hollows.has(key)
		"coin":
			return collected_coins.has(key)
	return false


func collect_shard(zone_id: String, item_id: String, label: String = "Star Shard!") -> bool:
	var key := zone_id + ":" + item_id
	if collected_shards.has(key):
		return false
	collected_shards[key] = true
	emit_signal("toast_requested", "★ " + label + " (" + str(get_total_shards()) + " total)", Color(1.0, 0.86, 0.24))
	emit_signal("stats_changed")
	save_game()
	return true


func collect_chime(zone_id: String, item_id: String) -> bool:
	var key := zone_id + ":" + item_id
	if collected_chimes.has(key):
		return false
	collected_chimes[key] = true
	var now := Time.get_ticks_msec() * 0.001
	if now - last_chime_time < 1.35:
		chime_combo = mini(chime_combo + 1, 8)
	else:
		chime_combo = 0
	last_chime_time = now
	emit_signal("stats_changed")
	save_game()
	return true


func collect_glimp(zone_id: String, item_id: String, color_name: String = "Glimp") -> bool:
	var key := zone_id + ":" + item_id
	if collected_glimps.has(key):
		return false
	collected_glimps[key] = true
	var count := get_zone_glimp_count(zone_id)
	emit_signal("toast_requested", "✦ Rescued " + color_name + " Glimp! (" + str(count) + "/5)", Color(0.45, 0.96, 1.0))
	if count >= 5 and not world_glimp_bonus_claimed.has(zone_id):
		world_glimp_bonus_claimed[zone_id] = true
		collect_shard(zone_id, "glimp_bonus", "All 5 Glimps Rescued! Bonus Star Shard!")
	emit_signal("stats_changed")
	save_game()
	return true


func collect_hollow_berry(zone_id: String, item_id: String) -> bool:
	var key := zone_id + ":" + item_id
	if collected_hollows.has(key):
		return false
	collected_hollows[key] = true
	hollow_berries += 1
	if hollow_berries >= 3:
		hollow_berries -= 3
		max_health = mini(max_health + 1, 8)
		health = max_health
		emit_signal("toast_requested", "♥ Max Health Upgraded to " + str(max_health) + "!", Color(1.0, 0.42, 0.56))
	else:
		emit_signal("toast_requested", "♡ Hollow Berry (" + str(hollow_berries) + "/3 for +1 Max HP)", Color(1.0, 0.65, 0.72))
	emit_signal("stats_changed")
	save_game()
	return true


func collect_coin(zone_id: String, item_id: String) -> bool:
	var key := zone_id + ":" + item_id
	if collected_coins.has(key):
		return false
	collected_coins[key] = true
	mystic_coins += 1
	emit_signal("toast_requested", "◆ Mystic Coin (" + str(mystic_coins) + ")", Color(0.75, 0.58, 1.0))
	emit_signal("stats_changed")
	save_game()
	return true


func heal(amount: int) -> void:
	health = mini(max_health, health + amount)
	emit_signal("stats_changed")


func damage(amount: int) -> bool:
	health = maxi(0, health - amount)
	emit_signal("stats_changed")
	return health <= 0


func restore_after_ko() -> void:
	health = max_health
	seed_pods = maxi(seed_pods, 25)
	wind_feathers = maxi(wind_feathers, 15)
	aegis_feathers = maxi(aegis_feathers, 3)
	emit_signal("stats_changed")


func add_seed_pods(amount: int) -> void:
	seed_pods = mini(MAX_SEED_PODS, seed_pods + amount)
	emit_signal("stats_changed")


func consume_seed_pod() -> bool:
	if seed_pods <= 0:
		return false
	seed_pods -= 1
	emit_signal("stats_changed")
	return true


func add_wind_feathers(amount: int) -> void:
	wind_feathers = mini(MAX_WIND_FEATHERS, wind_feathers + amount)
	emit_signal("stats_changed")


func consume_wind_feather() -> bool:
	if wind_feathers <= 0:
		return false
	wind_feathers -= 1
	emit_signal("stats_changed")
	return true


func add_aegis_feathers(amount: int) -> void:
	aegis_feathers = mini(MAX_AEGIS_FEATHERS, aegis_feathers + amount)
	emit_signal("stats_changed")


func consume_aegis_feather() -> bool:
	if aegis_feathers <= 0:
		return false
	aegis_feathers -= 1
	emit_signal("stats_changed")
	return true


func set_form(form_id: String) -> void:
	if current_form == form_id:
		return
	current_form = form_id
	emit_signal("form_changed", form_id)
	emit_signal("stats_changed")


func learn_clara_secret(secret_id: String) -> void:
	clara_secrets_learned[secret_id] = true
	save_game()


func can_enter_world(world_id: String) -> Dictionary:
	if unlocked_portals.has(world_id):
		return {"ok": true, "reason": ""}
	if world_id == "spire_rooftop":
		if quiz_cleared:
			return {"ok": true, "reason": ""}
		return {"ok": false, "reason": "Clear Vexa's Quiz Tower first!"}
	var info: Dictionary = WORLD_INFO.get(world_id, {})
	var need_shards: int = int(info.get("shard_cost", 0))
	var need_chimes: int = int(info.get("chime_cost", 0))
	if get_total_shards() < need_shards:
		return {"ok": false, "reason": "Need %d Star Shards (have %d)" % [need_shards, get_total_shards()]}
	if get_total_chimes() < need_chimes:
		return {"ok": false, "reason": "Need %d Sun Chimes (have %d)" % [need_chimes, get_total_chimes()]}
	return {"ok": true, "reason": ""}


func unlock_world(world_id: String) -> void:
	unlocked_portals[world_id] = true
	save_game()
	emit_signal("stats_changed")


func request_zone_change(zone_id: String, spawn_name: String = "start") -> void:
	current_zone = zone_id
	current_spawn = spawn_name
	if zone_id != "mossfang_marsh" and zone_id != "skyroot_canopy":
		set_form("normal")
	save_game()
	emit_signal("zone_requested", zone_id, spawn_name)


func save_exists() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func save_game() -> void:
	var data := {
		"version": 1,
		"current_zone": current_zone,
		"current_spawn": current_spawn,
		"has_started": has_started,
		"intro_seen": intro_seen,
		"quiz_cleared": quiz_cleared,
		"boss_defeated": boss_defeated,
		"play_time_seconds": play_time_seconds,
		"health": health,
		"max_health": max_health,
		"hollow_berries": hollow_berries,
		"seed_pods": seed_pods,
		"wind_feathers": wind_feathers,
		"aegis_feathers": aegis_feathers,
		"mystic_coins": mystic_coins,
		"current_form": current_form,
		"collected_shards": collected_shards,
		"collected_chimes": collected_chimes,
		"collected_glimps": collected_glimps,
		"collected_hollows": collected_hollows,
		"collected_coins": collected_coins,
		"unlocked_portals": unlocked_portals,
		"opened_gates": opened_gates,
		"clara_secrets_learned": clara_secrets_learned,
		"talk_flags": talk_flags,
		"world_glimp_bonus_claimed": world_glimp_bonus_claimed,
		"settings": {
			"graphics_quality": graphics_quality,
			"camera_sensitivity": camera_sensitivity,
			"brightness": brightness,
			"invert_y": invert_y,
			"auto_follow_cam": auto_follow_cam,
			"button_size": button_size,
			"vibration_enabled": vibration_enabled,
			"music_enabled": AudioManager.music_enabled,
			"sfx_enabled": AudioManager.sfx_enabled
		}
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data, "\t"))
		f.close()


func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var text := f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var d: Dictionary = parsed
	current_zone = str(d.get("current_zone", "clover_valley"))
	current_spawn = str(d.get("current_spawn", "start"))
	has_started = bool(d.get("has_started", true))
	intro_seen = bool(d.get("intro_seen", false))
	quiz_cleared = bool(d.get("quiz_cleared", false))
	boss_defeated = bool(d.get("boss_defeated", false))
	play_time_seconds = float(d.get("play_time_seconds", 0.0))
	health = int(d.get("health", 5))
	max_health = int(d.get("max_health", 5))
	hollow_berries = int(d.get("hollow_berries", 0))
	seed_pods = int(d.get("seed_pods", 40))
	wind_feathers = int(d.get("wind_feathers", 25))
	aegis_feathers = int(d.get("aegis_feathers", 5))
	mystic_coins = int(d.get("mystic_coins", 0))
	current_form = str(d.get("current_form", "normal"))
	collected_shards = d.get("collected_shards", {})
	collected_chimes = d.get("collected_chimes", {})
	collected_glimps = d.get("collected_glimps", {})
	collected_hollows = d.get("collected_hollows", {})
	collected_coins = d.get("collected_coins", {})
	unlocked_portals = d.get("unlocked_portals", {"clover_valley": true, "whispering_spire": true})
	opened_gates = d.get("opened_gates", {})
	clara_secrets_learned = d.get("clara_secrets_learned", {})
	talk_flags = d.get("talk_flags", {})
	world_glimp_bonus_claimed = d.get("world_glimp_bonus_claimed", {})
	if d.has("settings") and typeof(d["settings"]) == TYPE_DICTIONARY:
		var st: Dictionary = d["settings"]
		graphics_quality = str(st.get("graphics_quality", graphics_quality))
		camera_sensitivity = clampf(float(st.get("camera_sensitivity", camera_sensitivity)), 0.6, 1.8)
		brightness = clampf(float(st.get("brightness", brightness)), 0.70, 1.20)
		invert_y = bool(st.get("invert_y", invert_y))
		auto_follow_cam = bool(st.get("auto_follow_cam", auto_follow_cam))
		button_size = str(st.get("button_size", button_size))
		vibration_enabled = bool(st.get("vibration_enabled", vibration_enabled))
		AudioManager.set_music_enabled(bool(st.get("music_enabled", true)))
		AudioManager.set_sfx_enabled(bool(st.get("sfx_enabled", true)))
	emit_signal("settings_changed")
	emit_signal("stats_changed")
	return true
