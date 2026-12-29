class_name GameHUD
extends CanvasLayer
## Polished HUD: health berries, Star Shards, Sun Chimes, Glimps, ammo, air meter, toast banners, mode chip, and boss HP bar.

signal pause_pressed
signal interact_pressed

var hp_box: HBoxContainer
var shards_lbl: Label
var chimes_lbl: Label
var glimps_lbl: Label
var seeds_lbl: Label
var wind_lbl: Label
var aegis_lbl: Label
var zone_lbl: Label
var mode_lbl: Label
var air_bar: ProgressBar
var toast_lbl: Label
var prompt_btn: Button
var boss_panel: PanelContainer
var boss_bar: ProgressBar
var boss_title: Label

var _toast_timer: float = 0.0
var _heart_labels: Array[Label] = []


func _ready() -> void:
	layer = 5
	_build_ui()
	GameState.stats_changed.connect(refresh)
	GameState.toast_requested.connect(show_toast)
	refresh()


func _pill_style(bg: Color, border: Color = Color(1, 1, 1, 0.22)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(2)
	s.set_corner_radius_all(14)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	return s


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# Top-left: Health & Collectibles
	var tl := VBoxContainer.new()
	tl.position = Vector2(18, 14)
	tl.add_theme_constant_override("separation", 6)
	root.add_child(tl)

	var hp_panel := PanelContainer.new()
	hp_panel.add_theme_stylebox_override("panel", _pill_style(Color(0.08, 0.12, 0.22, 0.78)))
	hp_box = HBoxContainer.new()
	hp_box.add_theme_constant_override("separation", 6)
	hp_panel.add_child(hp_box)
	tl.add_child(hp_panel)

	var col_panel := PanelContainer.new()
	col_panel.add_theme_stylebox_override("panel", _pill_style(Color(0.08, 0.12, 0.22, 0.78)))
	var col_row := HBoxContainer.new()
	col_row.add_theme_constant_override("separation", 14)
	shards_lbl = _make_lbl("★ 0", Color(1.0, 0.86, 0.24), 20)
	chimes_lbl = _make_lbl("♪ 0", Color(1.0, 0.94, 0.56), 20)
	glimps_lbl = _make_lbl("✦ 0/5", Color(0.45, 0.96, 1.0), 20)
	col_row.add_child(shards_lbl)
	col_row.add_child(chimes_lbl)
	col_row.add_child(glimps_lbl)
	col_panel.add_child(col_row)
	tl.add_child(col_panel)

	var ammo_panel := PanelContainer.new()
	ammo_panel.add_theme_stylebox_override("panel", _pill_style(Color(0.08, 0.12, 0.22, 0.68)))
	var ammo_row := HBoxContainer.new()
	ammo_row.add_theme_constant_override("separation", 12)
	seeds_lbl = _make_lbl("● 40", Color(0.48, 0.88, 1.0), 15)
	wind_lbl = _make_lbl("▲ 25", Color(1.0, 0.48, 0.36), 15)
	aegis_lbl = _make_lbl("◆ 5", Color(1.0, 0.84, 0.22), 15)
	ammo_row.add_child(seeds_lbl)
	ammo_row.add_child(wind_lbl)
	ammo_row.add_child(aegis_lbl)
	ammo_panel.add_child(ammo_row)
	tl.add_child(ammo_panel)

	# Top-right: Zone badge + Mode chip + Pause button
	var tr := HBoxContainer.new()
	tr.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	tr.offset_left = -330
	tr.offset_right = -18
	tr.offset_top = 14
	tr.alignment = BoxContainer.ALIGNMENT_END
	tr.add_theme_constant_override("separation", 8)
	root.add_child(tr)

	var zone_p := PanelContainer.new()
	zone_p.add_theme_stylebox_override("panel", _pill_style(Color(0.08, 0.12, 0.22, 0.78)))
	var zv := HBoxContainer.new()
	zv.add_theme_constant_override("separation", 10)
	zone_lbl = _make_lbl("Clover Valley", Color(0.95, 0.96, 1.0), 16)
	mode_lbl = _make_lbl("RUN", Color(1.0, 0.86, 0.32), 14)
	zv.add_child(zone_lbl)
	zv.add_child(mode_lbl)
	zone_p.add_child(zv)
	tr.add_child(zone_p)

	var pause_btn := Button.new()
	pause_btn.text = "II"
	pause_btn.custom_minimum_size = Vector2(50, 44)
	pause_btn.add_theme_font_size_override("font_size", 18)
	pause_btn.add_theme_stylebox_override("normal", _pill_style(Color(0.16, 0.24, 0.42, 0.88), Color(1, 1, 1, 0.35)))
	pause_btn.pressed.connect(func():
		AudioManager.play_sfx("ui")
		emit_signal("pause_pressed")
	)
	tr.add_child(pause_btn)

	# Air meter (visible when in water)
	air_bar = ProgressBar.new()
	air_bar.set_anchors_preset(Control.PRESET_CENTER_TOP)
	air_bar.offset_left = -120
	air_bar.offset_right = 120
	air_bar.offset_top = 74
	air_bar.custom_minimum_size = Vector2(240, 18)
	air_bar.max_value = 1.0
	air_bar.value = 1.0
	air_bar.show_percentage = false
	air_bar.visible = false
	root.add_child(air_bar)

	# Boss health bar
	boss_panel = PanelContainer.new()
	boss_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	boss_panel.offset_left = -220
	boss_panel.offset_right = 220
	boss_panel.offset_top = 66
	boss_panel.add_theme_stylebox_override("panel", _pill_style(Color(0.24, 0.06, 0.34, 0.90), Color(0.92, 0.42, 1.0)))
	var bv := VBoxContainer.new()
	boss_title = _make_lbl("LADY VEXA — PHASE 1", Color(1.0, 0.88, 0.45), 16)
	boss_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_bar = ProgressBar.new()
	boss_bar.custom_minimum_size = Vector2(400, 18)
	boss_bar.max_value = 9
	boss_bar.value = 9
	boss_bar.show_percentage = false
	bv.add_child(boss_title)
	bv.add_child(boss_bar)
	boss_panel.add_child(bv)
	boss_panel.visible = false
	root.add_child(boss_panel)

	# Center toast banner
	toast_lbl = _make_lbl("", Color(1.0, 0.90, 0.34), 22)
	toast_lbl.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast_lbl.offset_left = -360
	toast_lbl.offset_right = 360
	toast_lbl.offset_top = 122
	toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.08, 0.14))
	toast_lbl.add_theme_constant_override("outline_size", 6)
	toast_lbl.visible = false
	root.add_child(toast_lbl)

	# Contextual NPC Talk prompt
	prompt_btn = Button.new()
	prompt_btn.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	prompt_btn.offset_left = -120
	prompt_btn.offset_right = 120
	prompt_btn.offset_top = -170
	prompt_btn.offset_bottom = -118
	prompt_btn.text = "TALK"
	prompt_btn.add_theme_font_size_override("font_size", 20)
	prompt_btn.add_theme_stylebox_override("normal", _pill_style(Color(0.95, 0.68, 0.16, 0.95), Color(1, 1, 0.85)))
	prompt_btn.pressed.connect(func():
		AudioManager.play_sfx("ui")
		emit_signal("interact_pressed")
	)
	prompt_btn.visible = false
	root.add_child(prompt_btn)


func _make_lbl(txt: String, col: Color, size: int) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_color_override("font_color", col)
	l.add_theme_font_size_override("font_size", size)
	return l


func refresh() -> void:
	# Reuse cached heart Labels (zero GC / UI churn on pickups!)
	if _heart_labels.size() != GameState.max_health:
		for c in hp_box.get_children():
			c.queue_free()
		_heart_labels.clear()
		for i in range(GameState.max_health):
			var lbl := Label.new()
			lbl.add_theme_font_size_override("font_size", 22)
			hp_box.add_child(lbl)
			_heart_labels.append(lbl)
	for i in range(_heart_labels.size()):
		var full := i < GameState.health
		_heart_labels[i].text = "♥" if full else "♡"
		_heart_labels[i].add_theme_color_override("font_color", Color(1.0, 0.28, 0.44) if full else Color(0.55, 0.58, 0.68))

	shards_lbl.text = "★ " + str(GameState.get_total_shards())
	chimes_lbl.text = "♪ " + str(GameState.get_total_chimes())
	glimps_lbl.text = "✦ %d/5" % GameState.get_zone_glimp_count(GameState.current_zone)
	seeds_lbl.text = "● " + str(GameState.seed_pods)
	wind_lbl.text = "▲ " + str(GameState.wind_feathers)
	aegis_lbl.text = "◆ " + str(GameState.aegis_feathers)
	var info: Dictionary = GameState.WORLD_INFO.get(GameState.current_zone, {})
	zone_lbl.text = String(info.get("title", GameState.current_zone))


func set_mode(lbl: String) -> void:
	mode_lbl.text = lbl


func set_air(ratio: float, show: bool) -> void:
	air_bar.visible = show
	air_bar.value = ratio


func set_prompt(show: bool, text: String = "TALK") -> void:
	prompt_btn.visible = show
	prompt_btn.text = text


func set_boss(show: bool, hp: int = 9, max_hp: int = 9, phase: int = 1) -> void:
	boss_panel.visible = show
	boss_bar.max_value = max_hp
	boss_bar.value = hp
	boss_title.text = "LADY VEXA — PHASE %d" % phase


func show_toast(msg: String, accent: Color = Color(1.0, 0.90, 0.34)) -> void:
	toast_lbl.text = msg
	toast_lbl.add_theme_color_override("font_color", accent)
	toast_lbl.visible = true
	_toast_timer = 2.8


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			toast_lbl.visible = false
