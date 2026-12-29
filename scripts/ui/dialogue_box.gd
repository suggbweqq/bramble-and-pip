class_name DialogueBox
extends CanvasLayer
## Animated fairytale speaker dialogue box with Next / Skip support.

signal dialogue_finished

var panel: PanelContainer
var speaker_lbl: Label
var body_lbl: Label
var next_btn: Button

var _lines: Array = []
var _index: int = 0


func _ready() -> void:
	layer = 12
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	panel = PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_left = 48
	panel.offset_right = -48
	panel.offset_top = -188
	panel.offset_bottom = -26
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.08, 0.11, 0.22, 0.94)
	st.border_color = Color(1.0, 0.84, 0.28)
	st.set_border_width_all(3)
	st.set_corner_radius_all(18)
	st.content_margin_left = 24
	st.content_margin_right = 24
	st.content_margin_top = 16
	st.content_margin_bottom = 16
	panel.add_theme_stylebox_override("panel", st)
	root.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	speaker_lbl = Label.new()
	speaker_lbl.add_theme_font_size_override("font_size", 22)
	body_lbl = Label.new()
	body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body_lbl.add_theme_font_size_override("font_size", 20)
	body_lbl.add_theme_color_override("font_color", Color(0.96, 0.96, 0.99))
	body_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	next_btn = Button.new()
	next_btn.text = "NEXT ▸"
	next_btn.custom_minimum_size = Vector2(130, 44)
	next_btn.add_theme_font_size_override("font_size", 18)
	next_btn.pressed.connect(_advance)
	row.add_child(next_btn)

	vb.add_child(speaker_lbl)
	vb.add_child(body_lbl)
	vb.add_child(row)
	panel.add_child(vb)
	panel.visible = false


func show_lines(lines: Array) -> void:
	if lines.is_empty():
		emit_signal("dialogue_finished")
		return
	_lines = lines
	_index = 0
	GameState.active_dialogue = true
	panel.visible = true
	_render_line()


func _render_line() -> void:
	var item: Dictionary = _lines[_index]
	speaker_lbl.text = String(item.get("speaker", "Pip"))
	speaker_lbl.add_theme_color_override("font_color", item.get("color", Color(1.0, 0.84, 0.25)))
	body_lbl.text = String(item.get("text", ""))
	next_btn.text = "DONE ✓" if _index == _lines.size() - 1 else "NEXT ▸"


func _advance() -> void:
	AudioManager.play_sfx("ui")
	_index += 1
	if _index >= _lines.size():
		panel.visible = false
		GameState.active_dialogue = false
		emit_signal("dialogue_finished")
	else:
		_render_line()
