class_name QuizOverlay
extends CanvasLayer
## Interactive board-game quiz challenge for Vexa's Quiz Tower!

signal quiz_won
signal quiz_failed

var panel: PanelContainer
var progress_lbl: Label
var prompt_lbl: Label
var feedback_lbl: Label
var option_btns: Array[Button] = []

var _index: int = 0
var _lives: int = 3
var _locked: bool = false


func _ready() -> void:
	layer = 14
	_build_ui()


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.08, 0.04, 0.16, 0.72)
	root.add_child(dim)

	panel = PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -380
	panel.offset_right = 380
	panel.offset_top = -230
	panel.offset_bottom = 230
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.16, 0.08, 0.28, 0.96)
	st.border_color = Color(1.0, 0.80, 0.22)
	st.set_border_width_all(4)
	st.set_corner_radius_all(20)
	st.content_margin_left = 26
	st.content_margin_right = 26
	st.content_margin_top = 20
	st.content_margin_bottom = 20
	panel.add_theme_stylebox_override("panel", st)
	root.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	progress_lbl = Label.new()
	progress_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	progress_lbl.add_theme_font_size_override("font_size", 18)
	progress_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.30))

	prompt_lbl = Label.new()
	prompt_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_lbl.add_theme_font_size_override("font_size", 22)
	prompt_lbl.add_theme_color_override("font_color", Color.WHITE)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 12)
	for i in range(4):
		var b := Button.new()
		b.custom_minimum_size = Vector2(310, 60)
		b.add_theme_font_size_override("font_size", 18)
		var idx := i
		b.pressed.connect(func(): _answer(idx))
		grid.add_child(b)
		option_btns.append(b)

	feedback_lbl = Label.new()
	feedback_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	feedback_lbl.add_theme_font_size_override("font_size", 19)

	vb.add_child(progress_lbl)
	vb.add_child(prompt_lbl)
	vb.add_child(grid)
	vb.add_child(feedback_lbl)
	panel.add_child(vb)
	visible = false


func start_quiz() -> void:
	_index = 0
	_lives = 3
	_locked = false
	GameState.active_overlay = true
	visible = true
	_show_q()


func _show_q() -> void:
	var q: Dictionary = DialogueData.QUIZ_QUESTIONS[_index]
	progress_lbl.text = "VEXA'S QUIZ TOWER  •  Question %d/%d  •  Lives: %s" % [_index + 1, DialogueData.QUIZ_QUESTIONS.size(), "♥".repeat(_lives)]
	prompt_lbl.text = String(q["prompt"])
	var opts: Array = q["options"]
	for i in range(4):
		option_btns[i].text = String(opts[i])
	var sec := String(q.get("secret_id", ""))
	if sec != "" and GameState.clara_secrets_learned.has(sec):
		feedback_lbl.text = "✦ Pip remembers Clara's secret for this one!"
		feedback_lbl.add_theme_color_override("font_color", Color(0.55, 0.96, 0.78))
	else:
		feedback_lbl.text = ""


func _answer(idx: int) -> void:
	if _locked:
		return
	_locked = true
	var q: Dictionary = DialogueData.QUIZ_QUESTIONS[_index]
	if idx == int(q["answer"]):
		AudioManager.play_sfx("quiz_ok")
		feedback_lbl.text = "CORRECT! Step forward!"
		feedback_lbl.add_theme_color_override("font_color", Color(0.45, 0.98, 0.56))
		await get_tree().create_timer(0.85).timeout
		_index += 1
		if _index >= DialogueData.QUIZ_QUESTIONS.size():
			visible = false
			GameState.active_overlay = false
			GameState.quiz_cleared = true
			GameState.save_game()
			emit_signal("quiz_won")
			return
		_locked = false
		_show_q()
	else:
		AudioManager.play_sfx("quiz_bad")
		_lives -= 1
		feedback_lbl.text = "OOPS! Lady Vexa laughs — %d lives left!" % _lives
		feedback_lbl.add_theme_color_override("font_color", Color(1.0, 0.42, 0.42))
		await get_tree().create_timer(0.95).timeout
		if _lives <= 0:
			visible = false
			GameState.active_overlay = false
			emit_signal("quiz_failed")
			return
		_locked = false
		_show_q()
