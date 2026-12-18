extends Node2D
## Hidden Ones: The Salt Mosaic — scene shell, story flow, overlays,
## audio and pointer UI for the 8x8 polyomino mosaic.

const Data = preload("res://scripts/data.gd")
const MosaicState = preload("res://scripts/mosaic_state.gd")
const MetaState = preload("res://scripts/meta_state.gd")
const BackdropView = preload("res://scripts/backdrop_view.gd")
const SceneView = preload("res://scripts/scene_view.gd")
const BoardView = preload("res://scripts/board_view.gd")
const TrayView = preload("res://scripts/tray_view.gd")
const CrestView = preload("res://scripts/crest_view.gd")

const FONT_SERIF = preload("res://assets/fonts/DejaVuSerif.ttf")
const FONT_BOLD = preload("res://assets/fonts/DejaVuSerif-Bold.ttf")
const FONT_ITALIC = preload("res://assets/fonts/DejaVuSerif-Italic.ttf")

const COL_TEXT := Color(0.95, 0.92, 0.83)
const COL_DIM := Color(0.74, 0.72, 0.64)
const COL_FAINT := Color(0.54, 0.52, 0.46)
const COL_ACCENT := Color(0.96, 0.80, 0.50)
const COL_GREEN := Color(0.62, 0.86, 0.78)
const COL_CARD := Color(0.036, 0.056, 0.076, 0.985)
const COL_BORDER := Color(0.52, 0.42, 0.25, 0.95)

var state: MosaicState
var meta: MetaState
var backdrop: Control
var scene_view: Control
var board_view: Control
var tray_view: Control

var ui_layer: CanvasLayer
var ui_root: Control
var overlay_layer: CanvasLayer
var overlay_root: Control
var overlay_kind := ""
var sub_return := "title"
var screen := "title"
var capture_mode := false
var test_mode := false

var chapter_label: Label
var chapter_title_label: Label
var scene_counter_label: Label
var hint_btn: Button
var undo_btn: Button
var menu_btn: Button
var goal_panel: Panel
var goal_step_label: Label
var goal_title_label: Label
var goal_progress_label: Label
var band_pips: Control
var dialogue_panel: Panel
var speaker_label: Label
var dialogue_label: Label
var info_label: Label
var footer_label: Label
var board_view_shown := false

var pending_choice_id := ""
var complete_delay := 0.0

var ambient_player: AudioStreamPlayer
var sfx_player: AudioStreamPlayer
var sfx_cache: Dictionary = {}
var last_sfx := ""
var last_result := ""


func _ready() -> void:
	capture_mode = OS.get_environment("DECK_CAPTURE") == "1"
	test_mode = OS.get_environment("DECK_TEST") == "1"
	var save_path := MetaState.DEFAULT_SAVE_PATH
	if capture_mode:
		save_path = "user://salt_mosaic_capture_save.json"
	elif test_mode:
		save_path = "user://salt_mosaic_test_save.json"
	meta = MetaState.new(save_path)
	if not (capture_mode or test_mode):
		meta.load_save()
	state = MosaicState.new()
	if meta.has_progress():
		state.load_dict(meta.load_progress())
	_build_scene()
	_build_ui()
	_build_audio()
	_layout_ui()
	get_viewport().size_changed.connect(_on_view_resized)
	_apply_settings()
	show_title()


func _process(delta: float) -> void:
	if complete_delay > 0.0:
		complete_delay = maxf(0.0, complete_delay - delta)
		if complete_delay <= 0.0 and overlay_kind == "" and state != null and state.level_complete:
			_on_level_completed()


func _build_scene() -> void:
	backdrop = BackdropView.new()
	backdrop.name = "Backdrop"
	backdrop.size = get_viewport_rect().size
	add_child(backdrop)
	scene_view = SceneView.new()
	scene_view.name = "SceneView"
	add_child(scene_view)
	board_view = BoardView.new()
	board_view.name = "BoardView"
	board_view.state = state
	add_child(board_view)
	board_view.cell_clicked.connect(_on_cell_tapped)
	tray_view = TrayView.new()
	tray_view.name = "TrayView"
	tray_view.state = state
	add_child(tray_view)
	overlay_layer = CanvasLayer.new()
	overlay_layer.layer = 5
	add_child(overlay_layer)


func _build_ui() -> void:
	ui_layer = CanvasLayer.new()
	ui_layer.layer = 2
	add_child(ui_layer)
	ui_root = Control.new()
	ui_root.name = "GameUI"
	ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(ui_root)

	goal_panel = Panel.new()
	goal_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	goal_panel.add_theme_stylebox_override("panel", _stylebox(Color(0.042, 0.060, 0.078, 0.96), COL_BORDER, 1, 5, 8, 4))
	ui_root.add_child(goal_panel)

	dialogue_panel = Panel.new()
	dialogue_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dialogue_panel.add_theme_stylebox_override("panel", _stylebox(Color(0.024, 0.038, 0.056, 0.94), Color(0.50, 0.42, 0.27, 0.95), 1, 4, 8, 4))
	ui_root.add_child(dialogue_panel)

	chapter_label = _make_label("CHAPTER I · PANEL 1 OF 4", 8, COL_ACCENT, FONT_BOLD)
	ui_root.add_child(chapter_label)
	chapter_title_label = _make_label("The Causeway", 14, COL_TEXT, FONT_SERIF)
	chapter_title_label.clip_text = true
	ui_root.add_child(chapter_title_label)
	scene_counter_label = _make_label("PANEL 01 / 24", 8, COL_GREEN, FONT_BOLD)
	scene_counter_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ui_root.add_child(scene_counter_label)

	hint_btn = Button.new()
	hint_btn.text = "HINT"
	hint_btn.focus_mode = Control.FOCUS_NONE
	hint_btn.pressed.connect(_on_hint_pressed)
	ui_root.add_child(hint_btn)

	undo_btn = Button.new()
	undo_btn.text = "UNDO"
	undo_btn.focus_mode = Control.FOCUS_NONE
	undo_btn.pressed.connect(_on_undo_pressed)
	ui_root.add_child(undo_btn)

	menu_btn = Button.new()
	menu_btn.text = "MENU"
	menu_btn.focus_mode = Control.FOCUS_NONE
	menu_btn.pressed.connect(_on_menu_pressed)
	ui_root.add_child(menu_btn)

	goal_step_label = _make_label("PANEL 1 OF 24", 7, COL_ACCENT, FONT_BOLD)
	ui_root.add_child(goal_step_label)
	goal_title_label = _make_label("", 10, COL_TEXT, FONT_BOLD)
	goal_title_label.clip_text = true
	ui_root.add_child(goal_title_label)
	goal_progress_label = _make_label("", 8, COL_GREEN, FONT_BOLD)
	goal_progress_label.clip_text = true
	ui_root.add_child(goal_progress_label)

	band_pips = Control.new()
	band_pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band_pips.draw.connect(_draw_band_pips)
	ui_root.add_child(band_pips)

	speaker_label = _make_label("", 8, COL_ACCENT, FONT_BOLD)
	ui_root.add_child(speaker_label)
	dialogue_label = _make_label("", 9, COL_TEXT, FONT_SERIF)
	dialogue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	dialogue_label.clip_text = true
	ui_root.add_child(dialogue_label)

	info_label = _make_label("Tap an open socket to set the shard · HINT and UNDO are free", 8, COL_DIM, FONT_SERIF)
	info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info_label.clip_text = true
	ui_root.add_child(info_label)
	footer_label = _make_label("No timer · No ads · No in-app purchases · Offline", 7, COL_FAINT, FONT_SERIF)
	footer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui_root.add_child(footer_label)


func _make_label(text: String, fs: int, color: Color, font: Font) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _fs(base: int) -> int:
	return base + (2 if meta != null and meta.get_setting("large_text") else 0)


func _build_audio() -> void:
	ambient_player = _make_audio("storm_drone.wav", true)
	sfx_player = _make_audio("set.wav", false)
	for n in ["set", "clear", "combo", "hint", "undo", "deny", "open", "seal", "chime", "click"]:
		var path := "res://assets/audio/%s.wav" % n
		if ResourceLoader.exists(path):
			sfx_cache[n] = load(path)


func _make_audio(file_name: String, loop: bool) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	add_child(p)
	var path := "res://assets/audio/" + file_name
	if ResourceLoader.exists(path):
		var st = load(path)
		if loop and st is AudioStreamWAV:
			st.loop_mode = AudioStreamWAV.LOOP_FORWARD
			st.loop_begin = 0
			st.loop_end = int(st.get_length() * st.mix_rate)
		p.stream = st
	return p


func _sfx(sfx_name: String) -> void:
	last_sfx = sfx_name
	if meta == null or not meta.get_setting("sound_on"):
		return
	if sfx_cache.has(sfx_name) and sfx_player != null:
		sfx_player.stream = sfx_cache[sfx_name]
		sfx_player.play()


func _apply_settings() -> void:
	var rm := meta.get_setting("reduce_motion")
	var hc := meta.get_setting("high_contrast")
	if backdrop != null:
		backdrop.reduce_motion = rm
		backdrop.high_contrast = hc
	if scene_view != null:
		scene_view.reduce_motion = rm
		scene_view.high_contrast = hc
	if board_view != null:
		board_view.reduce_motion = rm
		board_view.high_contrast = hc
	if tray_view != null:
		tray_view.reduce_motion = rm
		tray_view.high_contrast = hc
	if ambient_player != null:
		ambient_player.volume_db = -19.0 if meta.get_setting("sound_on") else -80.0
		if ambient_player.stream != null and not ambient_player.playing and meta.get_setting("sound_on"):
			ambient_player.play()
	_layout_ui()
	if overlay_kind != "":
		_open_overlay(overlay_kind)
	if screen == "game":
		_refresh_game_ui()


func _on_view_resized() -> void:
	_layout_ui()
	if overlay_kind != "":
		_open_overlay(overlay_kind)


func _stylebox(bg: Color, border: Color, bw: int = 1, radius: int = 4, pad_h: int = 10, pad_v: int = 6) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb


func _style_button(btn: Button, primary: bool = false, font_size: int = 10, accent: Color = COL_ACCENT) -> void:
	var normal_bg := Color(0.075, 0.105, 0.135, 0.96)
	var hover_bg := Color(0.12, 0.165, 0.205, 0.98)
	var pressed_bg := Color(0.05, 0.075, 0.10, 1.0)
	var font_col := COL_TEXT
	if primary:
		normal_bg = Color(accent.r * 0.26, accent.g * 0.22, accent.b * 0.14, 0.97)
		hover_bg = Color(accent.r * 0.40, accent.g * 0.34, accent.b * 0.22, 0.99)
		pressed_bg = Color(accent.r * 0.20, accent.g * 0.16, accent.b * 0.10, 0.98)
		font_col = Color(1.0, 0.95, 0.84)
	btn.add_theme_stylebox_override("normal", _stylebox(normal_bg, accent.darkened(0.25), 1, 4, 8, 4))
	btn.add_theme_stylebox_override("hover", _stylebox(hover_bg, accent, 1, 4, 8, 4))
	btn.add_theme_stylebox_override("pressed", _stylebox(pressed_bg, accent, 1, 4, 8, 4))
	btn.add_theme_stylebox_override("focus", _stylebox(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 4, 8, 4))
	btn.add_theme_stylebox_override("disabled", _stylebox(Color(0.048, 0.064, 0.080, 0.72), Color(0.22, 0.25, 0.28, 0.50), 1, 4, 8, 4))
	btn.add_theme_color_override("font_color", font_col)
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.96, 0.86))
	btn.add_theme_color_override("font_pressed_color", Color(0.94, 0.88, 0.75))
	btn.add_theme_color_override("font_disabled_color", Color(0.40, 0.42, 0.42, 0.82))
	btn.add_theme_font_override("font", FONT_BOLD if primary else FONT_SERIF)
	btn.add_theme_font_size_override("font_size", font_size)


func _layout_ui() -> void:
	var vp := get_viewport_rect().size
	var vw := vp.x
	var vh := vp.y
	if backdrop != null:
		backdrop.position = Vector2.ZERO
		backdrop.size = vp
	var cw := minf(vw, 452.0)
	var x0 := (vw - cw) * 0.5
	if ui_root != null:
		ui_root.position = Vector2.ZERO
		ui_root.size = vp

	# Header: chapter, title, panel counter and two compact action buttons.
	chapter_label.position = Vector2(x0 + 10.0, 4.0)
	chapter_label.size = Vector2(cw - 140.0, 12.0)
	chapter_title_label.position = Vector2(x0 + 10.0, 15.0)
	chapter_title_label.size = Vector2(cw - 170.0, 22.0)
	scene_counter_label.position = Vector2(x0 + cw - 122.0, 4.0)
	scene_counter_label.size = Vector2(112.0, 12.0)
	var menu_x := x0 + cw - 6.0 - 48.0
	var undo_x := menu_x - 4.0 - 42.0
	var hint_x := undo_x - 4.0 - 42.0
	hint_btn.position = Vector2(hint_x, 17.0)
	hint_btn.size = Vector2(42.0, 23.0)
	undo_btn.position = Vector2(undo_x, 17.0)
	undo_btn.size = Vector2(42.0, 23.0)
	menu_btn.position = Vector2(menu_x, 17.0)
	menu_btn.size = Vector2(48.0, 23.0)
	chapter_title_label.size = Vector2(maxf(hint_x - x0 - 14.0, 120.0), 22.0)

	# Story scene with its inner dialogue strip.
	var scene_rect := Rect2(x0 + 8.0, 42.0, cw - 16.0, 136.0)
	if scene_view != null:
		scene_view.position = scene_rect.position
		scene_view.size = scene_rect.size
	var dp := Rect2(scene_rect.position.x + 6.0, scene_rect.position.y + scene_rect.size.y - 62.0, scene_rect.size.x - 12.0, 59.0)
	dialogue_panel.position = dp.position
	dialogue_panel.size = dp.size
	speaker_label.position = dp.position + Vector2(8.0, 3.0)
	speaker_label.size = Vector2(dp.size.x - 16.0, 11.0)
	dialogue_label.position = dp.position + Vector2(8.0, 14.0)
	dialogue_label.size = Vector2(dp.size.x - 16.0, 43.0)

	# Goal strip with band pips.
	var goal_rect := Rect2(x0 + 8.0, 181.0, cw - 16.0, 41.0)
	goal_panel.position = goal_rect.position
	goal_panel.size = goal_rect.size
	goal_step_label.position = goal_rect.position + Vector2(9.0, 2.0)
	goal_step_label.size = Vector2(goal_rect.size.x - 124.0, 10.0)
	goal_title_label.position = goal_rect.position + Vector2(9.0, 11.0)
	goal_title_label.size = Vector2(goal_rect.size.x - 130.0, 15.0)
	goal_progress_label.position = goal_rect.position + Vector2(9.0, 25.0)
	goal_progress_label.size = Vector2(goal_rect.size.x - 128.0, 12.0)
	band_pips.position = Vector2(goal_rect.position.x + goal_rect.size.x - 114.0, goal_rect.position.y + 8.0)
	band_pips.size = Vector2(104.0, 26.0)

	# Square mosaic bed, then the tray directly beneath it.
	var tray_h := 72.0
	var footer_y := vh - 18.0
	var info_y := footer_y - 13.0
	var tray_bottom := info_y - 2.0
	var board_top := 226.0
	var max_board_h := maxf(tray_bottom - 4.0 - board_top - tray_h, 220.0)
	var board_w := minf(cw - 16.0, max_board_h)
	var bx := x0 + (cw - board_w) * 0.5
	if board_view != null:
		board_view.position = Vector2(bx, board_top)
		board_view.size = Vector2(board_w, board_w)
	var tray_y := board_top + board_w + 4.0
	if tray_view != null:
		tray_view.position = Vector2(bx, tray_y)
		tray_view.size = Vector2(board_w, tray_h)
	info_label.position = Vector2(x0 + 8.0, tray_y + tray_h + 1.0)
	info_label.size = Vector2(cw - 16.0, 12.0)
	footer_label.position = Vector2(x0 + 8.0, footer_y)
	footer_label.size = Vector2(cw - 16.0, 12.0)
	_style_chrome()
	if overlay_root != null:
		overlay_root.position = Vector2.ZERO
		overlay_root.size = vp


func _style_chrome() -> void:
	_style_button(hint_btn, false, _fs(8), COL_DIM)
	_style_button(undo_btn, false, _fs(8), COL_DIM)
	_style_button(menu_btn, false, _fs(8), COL_DIM)
	chapter_label.add_theme_font_size_override("font_size", _fs(8))
	chapter_title_label.add_theme_font_size_override("font_size", _fs(14))
	scene_counter_label.add_theme_font_size_override("font_size", _fs(8))
	goal_step_label.add_theme_font_size_override("font_size", _fs(7))
	goal_title_label.add_theme_font_size_override("font_size", _fs(10))
	goal_progress_label.add_theme_font_size_override("font_size", _fs(8))
	speaker_label.add_theme_font_size_override("font_size", _fs(8))
	dialogue_label.add_theme_font_size_override("font_size", _fs(9))
	info_label.add_theme_font_size_override("font_size", _fs(8))
	footer_label.add_theme_font_size_override("font_size", _fs(7))


func _draw_band_pips() -> void:
	if band_pips == null or state == null:
		return
	var w := band_pips.size.x
	var h := band_pips.size.y
	var target := clampi(state.target_lines, 1, 8)
	var filled := clampi(state.lines_cleared, 0, target)
	var col: Color = Data.chapter(state.chapter_index)["accent"]
	band_pips.draw_string(FONT_BOLD, Vector2(0, 15), "BANDS", HORIZONTAL_ALIGNMENT_LEFT, 34.0, 6, Color(0.68, 0.68, 0.62, 0.72))
	var spacing := 8.5
	var start := w - target * spacing + 1.0
	var pulse := 0.55 + 0.35 * sin(board_view.anim_time * 3.0) if (board_view != null and not board_view.reduce_motion) else 0.8
	for i in range(target):
		var r := Rect2(start + i * spacing, 8.0, 6.5, 12.0)
		if i < filled:
			band_pips.draw_rect(r, col.darkened(0.10))
			band_pips.draw_rect(Rect2(r.position.x + 1.0, r.position.y + 1.0, r.size.x - 2.0, r.size.y * 0.42), col.lightened(0.35))
			band_pips.draw_rect(r, Color(1.0, 0.94, 0.78, 0.72), false, 0.8)
		else:
			var bc := Color(col.r, col.g, col.b, pulse) if i == filled and state.lines_cleared < state.target_lines else Color(0.48, 0.44, 0.34, 0.48)
			band_pips.draw_rect(r, Color(0.028, 0.044, 0.062, 0.96))
			band_pips.draw_rect(r, bc, false, 1.1)
	band_pips.draw_line(Vector2(0, h - 0.5), Vector2(w, h - 0.5), Color(col.r, col.g, col.b, 0.24), 1.0)


func _set_gameplay_visible(v: bool) -> void:
	for node in [chapter_label, chapter_title_label, scene_counter_label, hint_btn, undo_btn, menu_btn,
			goal_panel, goal_step_label, goal_title_label, goal_progress_label, band_pips,
			dialogue_panel, speaker_label, dialogue_label, info_label, footer_label]:
		node.visible = v
	if scene_view != null:
		scene_view.visible = v
	if board_view != null:
		board_view.visible = v
		board_view.mouse_filter = Control.MOUSE_FILTER_STOP if v else Control.MOUSE_FILTER_IGNORE
	if tray_view != null:
		tray_view.visible = v
	board_view_shown = v


func _board_locked() -> bool:
	return overlay_kind != "" or not board_view_shown or screen != "game" or complete_delay > 0.0


func _default_info() -> String:
	return "Tap an open socket to set the shard · HINT and UNDO are free"


# ------------------------------------------------------------------ title / flow

func show_title() -> void:
	screen = "title"
	_set_gameplay_visible(false)
	_overlay_title()


func _overlay_title() -> void:
	screen = "title"
	var vbox := _start_overlay("title", 332.0, 0.74)
	var crest := CrestView.new()
	crest.custom_minimum_size = Vector2(112, 112)
	crest.reduce_motion = meta.get_setting("reduce_motion")
	crest.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vbox.add_child(crest)
	_ov_label(vbox, "HIDDEN ONES", _fs(10), COL_ACCENT, FONT_BOLD)
	_ov_label(vbox, "The Salt Mosaic", _fs(23), COL_TEXT, FONT_SERIF, HORIZONTAL_ALIGNMENT_CENTER, 2)
	_ov_label(vbox, Data.STORE_COPY["tagline"], _fs(10), COL_DIM, FONT_ITALIC)
	_ov_label(vbox, "A story-rich mosaic mystery · 6 chapters · 24 panels", _fs(8), COL_FAINT, FONT_SERIF)
	_ov_spacer(vbox, 3)
	_ov_button(vbox, _title_cta_text(), _on_title_primary, true, _fs(11), COL_ACCENT)
	if meta.has_progress() and not state.is_finished():
		_ov_button(vbox, "NEW GAME", _on_new_game, false, _fs(9), COL_DIM)
	_ov_button(vbox, "HOW TO PLAY", _on_open_howto, false, _fs(9), COL_GREEN)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	vbox.add_child(row)
	var b1 := Button.new()
	b1.text = "CHARACTERS"
	b1.focus_mode = Control.FOCUS_NONE
	_style_button(b1, false, _fs(8), COL_DIM)
	b1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b1.pressed.connect(_on_open_characters)
	row.add_child(b1)
	var b2 := Button.new()
	b2.text = "SETTINGS"
	b2.focus_mode = Control.FOCUS_NONE
	_style_button(b2, false, _fs(8), COL_DIM)
	b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b2.pressed.connect(_on_open_settings)
	row.add_child(b2)
	_ov_label(vbox, "No timer · No ads · No in-app purchases", _fs(8), COL_FAINT, FONT_SERIF)


func _title_cta_text() -> String:
	if not meta.has_progress():
		return "BEGIN THE RESTORATION"
	if state.is_finished():
		return "BEGIN AGAIN"
	return "CONTINUE CHAPTER %s" % str(Data.chapter(state.chapter_index)["num"])


func _on_title_primary() -> void:
	if meta.has_progress() and not state.is_finished():
		_resume_progress()
	else:
		start_new_game()


func _on_new_game() -> void:
	start_new_game()


func start_new_game() -> void:
	state.start_new_game()
	screen = "game"
	complete_delay = 0.0
	pending_choice_id = ""
	meta.save_progress(state)
	_show_chapter_intro()


func _resume_progress() -> void:
	screen = "game"
	_clear_overlay()
	overlay_kind = ""
	if state.is_finished():
		_open_overlay("ending")
	elif state.chapter_complete:
		if state.choice_made():
			pending_choice_id = str(state.choices[state.chapter_index])
			_open_overlay("chapter_outro")
		else:
			_open_overlay("choice")
	else:
		_begin_chapter_play()


func _show_chapter_intro() -> void:
	screen = "game"
	_set_gameplay_visible(true)
	_refresh_game_ui()
	_open_overlay("chapter_intro")


func _build_chapter_intro_overlay() -> void:
	var ch: Dictionary = state.current_chapter()
	var vbox := _start_overlay("chapter_intro", 334.0, 0.86)
	_ov_label(vbox, "CHAPTER %s · %s" % [str(ch["num"]), str(ch["room"])], _fs(8), COL_ACCENT, FONT_BOLD)
	_ov_label(vbox, str(ch["title"]), _fs(19), COL_TEXT, FONT_SERIF)
	_ov_spacer(vbox, 2)
	var intro: Array = ch["intro"]
	for line in intro:
		var sid := str(line[0])
		var l := _ov_label(vbox, "%s — %s" % [Data.speaker_name(sid), str(line[1])], _fs(9), COL_TEXT, FONT_SERIF, HORIZONTAL_ALIGNMENT_LEFT, 2)
		# Visitor lines carry a faint speaker-coloured spark in front.
		pass
	_ov_spacer(vbox, 3)
	_ov_button(vbox, "BEGIN THE PANELS", _on_chapter_begin, true, _fs(10), COL_ACCENT)
	_ov_label(vbox, "HINT and UNDO are free · No timer · No fail state", _fs(8), COL_FAINT, FONT_ITALIC)


func _on_chapter_begin() -> void:
	overlay_kind = ""
	_clear_overlay()
	screen = "game"
	_set_gameplay_visible(true)
	_board_enable()
	_refresh_game_ui()
	_set_info(_default_info())
	meta.save_progress(state)
	_sfx("click")


func _board_enable() -> void:
	if board_view != null:
		board_view.mouse_filter = Control.MOUSE_FILTER_STOP
	board_view_shown = true


func _begin_chapter_play() -> void:
	overlay_kind = ""
	_clear_overlay()
	screen = "game"
	_set_gameplay_visible(true)
	_board_enable()
	_refresh_game_ui()
	_set_info(_default_info())
	if state.chapter_complete:
		_open_overlay("choice")
	elif state.level_complete:
		_open_overlay("level_complete")
	elif state.stuck:
		_open_overlay("stuck")


func _refresh_game_ui() -> void:
	if state == null:
		return
	var ch: Dictionary = state.current_chapter()
	var lv: Dictionary = state.current_level()
	chapter_label.text = "CHAPTER %s · PANEL %d OF %d" % [str(ch["num"]), state.level_index + 1, Data.LEVELS_PER_CHAPTER]
	chapter_title_label.text = str(ch["title"])
	scene_counter_label.text = "PANEL %02d / %d" % [state.current_level_number(), state.total_levels()]
	goal_step_label.text = "PANEL %d OF %d  ·  %s" % [state.current_level_number(), state.total_levels(), str(ch["title"])]
	goal_title_label.text = str(lv["name"])
	goal_progress_label.text = "BANDS %d / %d  ·  SHARDS %d / %d  ·  COMBO x%d" % [
		state.lines_cleared, state.target_lines, state.moves, state.total_shards(), state.combo,
	]
	scene_view.chapter_index = state.chapter_index
	var cast: Array = lv["cast"]
	var cast_left := str(cast[0]) if cast.size() > 0 else "iris"
	var cast_right := str(cast[1]) if cast.size() > 1 else "bram"
	var line: Array = lv["line"]
	var sid := str(line[0])
	var active := sid if (sid == cast_left or sid == cast_right) else ""
	scene_view.set_cast(cast_left, cast_right, active)
	speaker_label.text = Data.speaker_name(sid)
	speaker_label.add_theme_color_override("font_color", Data.speaker_color(sid))
	dialogue_label.text = str(line[1])
	if backdrop != null:
		backdrop.tint = ch["tint"]
		backdrop.glow = ch["accent"]
	if board_view != null:
		board_view.state = state
		board_view.set_chapter(state.chapter_index)
		board_view.queue_redraw()
	if tray_view != null:
		tray_view.state = state
		tray_view.accent = ch["accent"]
		tray_view.queue_redraw()
	if band_pips != null:
		band_pips.queue_redraw()
	if hint_btn != null:
		hint_btn.disabled = state.level_complete or state.chapter_complete or state.is_finished() or state.stuck
	if undo_btn != null:
		undo_btn.disabled = state.history.is_empty() or state.level_complete or state.chapter_complete or state.is_finished() or state.stuck
	_style_chrome()
	if meta != null:
		meta.mark_character(cast_left)
		meta.mark_character(cast_right)
		if sid != "narrator" and Data.CHARACTERS.has(sid):
			meta.mark_character(sid)


func _set_info(text: String) -> void:
	if info_label != null:
		info_label.text = text


# ------------------------------------------------------------------ gameplay handlers

func _on_cell_tapped(anchor: int) -> void:
	if _board_locked():
		return
	if state.stuck:
		_open_overlay("stuck")
		return
	if state.level_complete or state.chapter_complete or state.is_finished():
		return
	var piece: Array = state.current_piece()
	if piece.is_empty():
		return
	var cells: Array = state.cells_for(str(piece[0]), anchor)
	var color_idx := int(piece[1])
	var res: Dictionary = state.place(anchor)
	_handle_place_result(res, cells, color_idx)


func _handle_place_result(res: Dictionary, cells: Array, color_idx: int) -> void:
	var result := str(res.get("result", ""))
	last_result = result
	if result == "invalid":
		if board_view != null:
			board_view.play_deny()
			board_view.hover_anchor = -1
		_sfx("deny")
		_set_info("That socket is already set. Try another — nothing is lost.")
		return
	if result == "complete":
		return
	if result == "stuck" and int(res.get("anchor", -1)) < 0:
		return
	if board_view != null:
		board_view.clear_hint()
		board_view.hover_anchor = -1
		board_view.play_result(res, cells, color_idx)
	var lines := int(res.get("lines", 0))
	var combo := int(res.get("combo", 0))
	var gain := int(res.get("gain", 0))
	_refresh_game_ui()
	if result == "level_complete":
		_sfx("chime")
		meta.save_progress(state)
		complete_delay = 0.25 if meta.get_setting("reduce_motion") else 0.55
		_set_info("The last band settles. The panel is whole.")
		return
	if result == "stuck":
		if lines > 0:
			_sfx("combo" if combo >= 2 else "clear")
		else:
			_sfx("set")
		meta.save_progress(state)
		_set_info("The tide holds — undo one shard or restart this panel. Nothing is lost.")
		_open_overlay("stuck")
		return
	# Normal placement.
	_meta_save_soft()
	if lines > 0:
		_sfx("combo" if combo >= 2 else "clear")
		var remain := maxi(0, state.target_lines - state.lines_cleared)
		if combo >= 2:
			_set_info("COMBO x%d · +%d · %d band%s to go." % [combo, gain, remain, "" if remain == 1 else "s"])
		elif lines >= 2:
			_set_info("DOUBLE BAND! +%d · %d band%s to go." % [gain, remain, "" if remain == 1 else "s"])
		else:
			_set_info("Band lifted · +%d · %d band%s to go." % [gain, remain, "" if remain == 1 else "s"])
	else:
		_sfx("set")
		var to_go := maxi(0, state.target_lines - state.lines_cleared)
		var left := state.remaining_shards()
		_set_info("Shard set · %d band%s to go · %d shard%s left." % [to_go, "" if to_go == 1 else "s", left, "" if left == 1 else "s"])


func _meta_save_soft() -> void:
	if state.level_complete or state.chapter_complete or state.is_finished():
		return
	meta.save_progress(state)


func _on_level_completed() -> void:
	complete_delay = 0.0
	_sfx("chime")
	_open_overlay("level_complete")


func _build_level_complete_overlay() -> void:
	var lv: Dictionary = state.current_level()
	var vbox := _start_overlay("level_complete", 326.0, 0.72)
	_ov_label(vbox, "PANEL RESTORED · %d OF 24" % state.current_level_number(), _fs(8), COL_ACCENT, FONT_BOLD)
	_ov_label(vbox, str(lv["name"]), _fs(17), COL_TEXT, FONT_SERIF)
	_ov_label(vbox, "Bands %d / %d · Shards set %d · Score %d" % [state.lines_cleared, state.target_lines, state.moves, state.score], _fs(9), COL_GREEN, FONT_BOLD)
	_ov_spacer(vbox, 2)
	_ov_label(vbox, str(lv["after"]), _fs(9), COL_TEXT, FONT_ITALIC, HORIZONTAL_ALIGNMENT_LEFT, 3)
	_ov_spacer(vbox, 3)
	var is_last := state.level_index >= Data.LEVELS_PER_CHAPTER - 1
	_ov_button(vbox, "FACE THE CHOICE" if is_last else "NEXT PANEL", _on_complete_next, true, _fs(10), COL_ACCENT)
	_ov_label(vbox, "Chapter %s · %d %s behind you" % [str(state.current_chapter()["num"]), state.current_level_number(), "panel" if state.current_level_number() == 1 else "panels"], _fs(8), COL_FAINT, FONT_SERIF)


func _on_complete_next() -> void:
	var chapter_ended := state.advance_level()
	meta.save_progress(state)
	overlay_kind = ""
	_clear_overlay()
	complete_delay = 0.0
	_refresh_game_ui()
	if chapter_ended:
		_open_overlay("choice")
	else:
		if board_view != null:
			board_view.hint_anchor = -1
			board_view.hover_anchor = -1
			board_view.queue_redraw()
		_board_enable()
		_set_info(_default_info())
		_sfx("click")


func _build_choice_overlay() -> void:
	var ch: Dictionary = state.current_chapter()
	var choice: Dictionary = ch["choice"]
	var vbox := _start_overlay("choice", 334.0, 0.80)
	_ov_label(vbox, "WHAT WILL YOU DO?", _fs(9), COL_ACCENT, FONT_BOLD)
	_ov_label(vbox, str(ch["title"]), _fs(16), COL_TEXT, FONT_SERIF)
	_ov_label(vbox, str(choice["prompt"]), _fs(9), COL_TEXT, FONT_SERIF, HORIZONTAL_ALIGNMENT_LEFT, 2)
	_ov_spacer(vbox, 3)
	var left: Dictionary = choice["left"]
	var right: Dictionary = choice["right"]
	_ov_label(vbox, str(left["desc"]), _fs(8), COL_DIM, FONT_ITALIC, HORIZONTAL_ALIGNMENT_LEFT)
	_ov_button(vbox, str(left["label"]), _on_choice.bind("open"), true, _fs(10), COL_ACCENT)
	_ov_spacer(vbox, 2)
	_ov_label(vbox, str(right["desc"]), _fs(8), COL_DIM, FONT_ITALIC, HORIZONTAL_ALIGNMENT_LEFT)
	_ov_button(vbox, str(right["label"]), _on_choice.bind("seal"), false, _fs(10), COL_GREEN)


func _on_choice(choice_id: String) -> void:
	var got := state.choose(choice_id)
	if got == "invalid":
		return
	pending_choice_id = choice_id
	meta.save_progress(state)
	_sfx("seal" if choice_id == "seal" else "open")
	_open_overlay("chapter_outro")


func _build_chapter_outro_overlay() -> void:
	var ch: Dictionary = state.current_chapter()
	var outro: Dictionary = ch["outro"]
	if not outro.has(pending_choice_id):
		pending_choice_id = str(state.choices[state.chapter_index]) if state.choice_made() else "open"
	var lines: Array = outro.get(pending_choice_id, outro["open"])
	var vbox := _start_overlay("chapter_outro", 332.0, 0.82)
	_ov_label(vbox, "CHAPTER %s CLOSES" % str(ch["num"]), _fs(9), COL_ACCENT, FONT_BOLD)
	_ov_label(vbox, str(ch["title"]), _fs(16), COL_TEXT, FONT_SERIF)
	for line in lines:
		var sid := str(line[0])
		_ov_label(vbox, "%s — %s" % [Data.speaker_name(sid), str(line[1])], _fs(9), COL_TEXT, FONT_SERIF, HORIZONTAL_ALIGNMENT_LEFT, 2)
	_ov_spacer(vbox, 3)
	var last := state.is_last_chapter()
	_ov_button(vbox, "SEE THE ENDING" if last else "CONTINUE", _on_outro_continue, true, _fs(10), COL_ACCENT)
	_ov_label(vbox, "Read the tide %d %s so far · %d needed for the open reading" % [state.open_count(), "time" if state.open_count() == 1 else "times", Data.OPEN_NEEDED], _fs(8), COL_FAINT, FONT_SERIF)


func _on_outro_continue() -> void:
	var next := state.advance_after_choice()
	meta.save_progress(state)
	if next == "ending":
		if state.ending != "":
			meta.mark_ending(state.ending)
		_open_overlay("ending")
	elif next == "next_chapter":
		_show_chapter_intro()
	else:
		_resume_progress()


func _build_ending_overlay() -> void:
	var end_id := state.ending
	if not Data.ENDINGS.has(end_id):
		end_id = "open"
	var ending: Dictionary = Data.ENDINGS[end_id]
	if backdrop != null:
		if end_id == "open":
			backdrop.tint = Color(0.16, 0.29, 0.40)
			backdrop.glow = Color(0.98, 0.86, 0.58)
		else:
			backdrop.tint = Color(0.11, 0.17, 0.25)
			backdrop.glow = Color(0.72, 0.78, 0.84)
	var vbox := _start_overlay("ending", 338.0, 0.86)
	_ov_label(vbox, "THE SALT MOSAIC · ENDING", _fs(9), COL_ACCENT, FONT_BOLD)
	_ov_label(vbox, str(ending["title"]), _fs(21), COL_TEXT, FONT_SERIF)
	_ov_label(vbox, str(ending["sub"]), _fs(10), COL_GREEN, FONT_ITALIC)
	_ov_label(vbox, str(ending["body"]), _fs(9), COL_TEXT, FONT_SERIF, HORIZONTAL_ALIGNMENT_LEFT, 3)
	_ov_spacer(vbox, 3)
	_ov_label(vbox, "You chose to read the tide %d %s out of 6." % [state.open_count(), "time" if state.open_count() == 1 else "times"], _fs(8), COL_DIM, FONT_SERIF)
	var found_other := meta.has_ending("open") and meta.has_ending("seal")
	if found_other:
		_ov_label(vbox, "Both readings discovered. The floor remembers both.", _fs(8), COL_GREEN, FONT_ITALIC)
	else:
		_ov_label(vbox, "One other reading waits behind the mosaic.", _fs(8), COL_FAINT, FONT_ITALIC)
	_ov_button(vbox, "RETURN TO TITLE", _on_ending_title, true, _fs(10), COL_ACCENT)


func _on_ending_title() -> void:
	if state.ending != "":
		meta.mark_ending(state.ending)
	meta.save_progress(state)
	show_title()


func _on_hint_pressed() -> void:
	if _board_locked():
		return
	if state.stuck:
		_open_overlay("stuck")
		return
	var h: Dictionary = state.find_hint()
	var hi := int(h.get("anchor", -1))
	if hi >= 0:
		board_view.play_hint(hi)
		_sfx("hint")
		state.hints_used += 1
		var src := str(h.get("source", ""))
		if src == "solution":
			_set_info("Hint: set the shard inside the golden ring. HINT is always free.")
		else:
			_set_info("Hint: the golden ring is a safe next set. HINT is always free.")
		_meta_save_soft()
	else:
		if board_view != null:
			board_view.clear_hint()
			board_view.queue_redraw()
		_sfx("deny")
		_set_info("No shard fits — UNDO or RESTART PANEL are free.")


func _on_undo_pressed() -> void:
	if _board_locked():
		return
	if state.rewind():
		last_result = "rewound"
		if board_view != null:
			board_view.clear_hint()
			board_view.hover_anchor = -1
			board_view.pop_anims.clear()
			board_view.queue_redraw()
		_sfx("undo")
		_refresh_game_ui()
		_set_info("One shard lifted back into the tray. UNDO is free.")
		meta.save_progress(state)
	else:
		_sfx("deny")
		_set_info("Nothing to undo yet.")


func _on_menu_pressed() -> void:
	if screen != "game":
		return
	_open_overlay("menu")


func _build_menu_overlay() -> void:
	var vbox := _start_overlay("menu", 304.0, 0.78)
	_ov_label(vbox, "PAUSED", _fs(9), COL_ACCENT, FONT_BOLD)
	_ov_label(vbox, "The Salt Mosaic", _fs(17), COL_TEXT, FONT_SERIF)
	_ov_label(vbox, "Chapter %s · Panel %d of %d" % [str(state.current_chapter()["num"]), state.level_index + 1, Data.LEVELS_PER_CHAPTER], _fs(9), COL_DIM, FONT_SERIF)
	_ov_spacer(vbox, 3)
	_ov_button(vbox, "RESUME", _on_resume, true, _fs(10), COL_ACCENT)
	if not (state.level_complete or state.chapter_complete or state.is_finished()):
		_ov_button(vbox, "RESTART THIS PANEL", _on_restart_panel, false, _fs(9), COL_DIM)
	_ov_button(vbox, "CHARACTERS", _on_menu_characters, false, _fs(9), COL_GREEN)
	_ov_button(vbox, "HOW TO PLAY", _on_menu_howto, false, _fs(9), COL_GREEN)
	_ov_button(vbox, "SETTINGS", _on_menu_settings, false, _fs(9), COL_DIM)
	if not state.is_finished():
		_ov_button(vbox, "RESTART CHAPTER", _on_restart_chapter, false, _fs(9), COL_DIM)
	_ov_button(vbox, "SAVE & RETURN TO TITLE", _on_menu_title, false, _fs(9), COL_DIM)


func _on_resume() -> void:
	meta.save_progress(state)
	_begin_chapter_play()


func _on_menu_settings() -> void:
	sub_return = "menu"
	_open_overlay("settings")


func _on_menu_howto() -> void:
	sub_return = "menu"
	_open_overlay("howto")


func _on_menu_characters() -> void:
	sub_return = "menu"
	_open_overlay("characters")


func _on_restart_panel() -> void:
	if state.level_complete or state.chapter_complete or state.is_finished() or state.stuck:
		return
	state.reset_scene()
	_after_panel_reset("The bed is clean again. Every other panel stays restored.")


func _after_panel_reset(msg: String) -> void:
	last_result = "reset"
	if board_view != null:
		board_view.clear_hint()
		board_view.hover_anchor = -1
		board_view.pop_anims.clear()
		board_view.particles.clear()
		board_view.flash_age = 99.0
		board_view.queue_redraw()
	meta.save_progress(state)
	overlay_kind = ""
	_clear_overlay()
	screen = "game"
	_set_gameplay_visible(true)
	_board_enable()
	_refresh_game_ui()
	_set_info(msg)
	_sfx("undo")


func _on_restart_chapter() -> void:
	state.start_chapter(state.chapter_index)
	meta.save_progress(state)
	overlay_kind = ""
	_clear_overlay()
	_show_chapter_intro()


func _on_menu_title() -> void:
	meta.save_progress(state)
	show_title()


func _on_open_howto() -> void:
	sub_return = "title"
	_open_overlay("howto")


func _on_open_characters() -> void:
	sub_return = "title"
	_open_overlay("characters")


func _on_open_settings() -> void:
	sub_return = "title"
	_open_overlay("settings")


func _build_stuck_overlay() -> void:
	var vbox := _start_overlay("stuck", 324.0, 0.78)
	_ov_label(vbox, "THE TIDE HOLDS", _fs(9), COL_ACCENT, FONT_BOLD)
	_ov_label(vbox, "No shard fits the open sockets.", _fs(16), COL_TEXT, FONT_SERIF)
	var can_undo := not state.history.is_empty()
	if can_undo:
		_ov_label(vbox, "This panel can be recovered. Take back one shard, or wash the bed clean and begin it again. Nothing you have solved is lost, and there is no penalty.", _fs(9), COL_DIM, FONT_ITALIC, HORIZONTAL_ALIGNMENT_LEFT, 3)
		_ov_spacer(vbox, 3)
		_ov_button(vbox, "UNDO ONE SHARD", _on_stuck_undo, true, _fs(10), COL_ACCENT)
		_ov_button(vbox, "RESTART THIS PANEL", _on_stuck_restart, false, _fs(10), COL_DIM)
	else:
		_ov_label(vbox, "The tray is spent before the bands were filled. Wash the bed clean and set the panel again — every other panel stays restored, and there is no penalty.", _fs(9), COL_DIM, FONT_ITALIC, HORIZONTAL_ALIGNMENT_LEFT, 3)
		_ov_spacer(vbox, 3)
		_ov_button(vbox, "RESTART THIS PANEL", _on_stuck_restart, true, _fs(10), COL_ACCENT)
	_ov_label(vbox, "The panel waits. So does the tide.", _fs(8), COL_FAINT, FONT_ITALIC)


func _on_stuck_undo() -> void:
	if state.rewind():
		last_result = "rewound"
		if board_view != null:
			board_view.clear_hint()
			board_view.hover_anchor = -1
			board_view.flash_age = 99.0
			board_view.queue_redraw()
		meta.save_progress(state)
		overlay_kind = ""
		_clear_overlay()
		screen = "game"
		_set_gameplay_visible(true)
		_board_enable()
		_refresh_game_ui()
		_sfx("undo")
		_set_info("One shard lifted back into the tray. UNDO is free.")
	else:
		_on_stuck_restart()


func _on_stuck_restart() -> void:
	state.reset_scene()
	_after_panel_reset("The bed is clean again. Every other panel stays restored.")


func _build_howto_overlay() -> void:
	var vbox := _start_overlay("howto", 334.0, 0.80)
	_ov_label(vbox, "HOW TO SET THE SALT MOSAIC", _fs(9), COL_ACCENT, FONT_BOLD)
	_ov_label(vbox, "Every shard remembers", _fs(18), COL_TEXT, FONT_SERIF)
	_ov_label(vbox, "Each panel is an eight-by-eight bed of salt-glass. Three shards wait in the tray: the active shard and the next two. Shards cannot be rotated.", _fs(9), COL_TEXT, FONT_SERIF, HORIZONTAL_ALIGNMENT_LEFT, 2)
	_ov_label(vbox, "Tap an open socket to set the active shard. Whenever a full row or full column is completed, every full line lifts together as a band. Reach the panel's band quota to restore it.", _fs(9), COL_TEXT, FONT_SERIF, HORIZONTAL_ALIGNMENT_LEFT, 2)
	_ov_label(vbox, "Consecutive bands build a combo multiplier for your score, but there is no timer, no move limit and no way to lose. If no shard fits, UNDO and RESTART are free. HINT is always free and unlimited.", _fs(9), COL_GREEN, FONT_SERIF, HORIZONTAL_ALIGNMENT_LEFT, 2)
	_ov_label(vbox, "Every fourth panel closes a chapter and asks what you will do with what the floor has shown you. Six choices shape which of two endings the tide leaves behind.", _fs(9), COL_DIM, FONT_ITALIC, HORIZONTAL_ALIGNMENT_LEFT, 2)
	_ov_button(vbox, "BACK", _on_sub_back, true, _fs(10), COL_ACCENT)


func _char_unlocked(cid: String) -> bool:
	if cid == "iris" or cid == "bram":
		return true
	return meta != null and meta.seen_characters.has(cid)


func _build_characters_overlay() -> void:
	var vbox := _start_overlay("characters", 334.0, 0.80)
	_ov_label(vbox, "THE PEOPLE OF ST. MEREN'S", _fs(9), COL_ACCENT, FONT_BOLD)
	_ov_label(vbox, "Who remembers the tide?", _fs(18), COL_TEXT, FONT_SERIF)
	for cid in ["iris", "bram", "sabine", "orin"]:
		var ch: Dictionary = Data.CHARACTERS[cid]
		var unlocked := _char_unlocked(cid)
		_ov_label(vbox, "%s — %s" % [str(ch["name"]), str(ch["role"])], _fs(10), Data.speaker_color(cid), FONT_BOLD, HORIZONTAL_ALIGNMENT_LEFT)
		if unlocked:
			_ov_label(vbox, str(ch["bio"]), _fs(8), COL_DIM, FONT_SERIF, HORIZONTAL_ALIGNMENT_LEFT, 2)
		else:
			_ov_label(vbox, "Not yet met. Continue the restoration to learn their part in what happened in 1876.", _fs(8), COL_FAINT, FONT_ITALIC, HORIZONTAL_ALIGNMENT_LEFT, 2)
	_ov_spacer(vbox, 3)
	_ov_button(vbox, "BACK", _on_sub_back, true, _fs(10), COL_ACCENT)


func _build_settings_overlay() -> void:
	var vbox := _start_overlay("settings", 322.0, 0.80)
	_ov_label(vbox, "SETTINGS", _fs(9), COL_ACCENT, FONT_BOLD)
	_ov_label(vbox, "Comfort & Accessibility", _fs(17), COL_TEXT, FONT_SERIF)
	_ov_label(vbox, "Nothing here is timed. Change what helps you.", _fs(9), COL_DIM, FONT_ITALIC)
	var defs := [
		["reduce_motion", "REDUCE MOTION", "Still rain, still water, no pulsing hints or particles."],
		["high_contrast", "HIGH CONTRAST", "Stronger borders around shards, sockets and scenes."],
		["large_text", "LARGE TEXT", "Enlarge labels and story text."],
		["sound_on", "SOUND", "Storm drone, tide wash and soft glass chimes."],
	]
	for d in defs:
		var key := str(d[0])
		var state_txt := "ON" if meta.get_setting(key) else "OFF"
		_ov_button(vbox, "%s — %s" % [str(d[1]), state_txt], _on_toggle_setting.bind(key), false, _fs(9), COL_GREEN if meta.get_setting(key) else COL_DIM)
		_ov_label(vbox, str(d[2]), _fs(8), COL_FAINT, FONT_ITALIC, HORIZONTAL_ALIGNMENT_LEFT)
	_ov_spacer(vbox, 3)
	_ov_button(vbox, "BACK", _on_sub_back, true, _fs(10), COL_ACCENT)
	_ov_label(vbox, "Endings discovered: %d of 2" % meta.endings_seen.size(), _fs(8), COL_FAINT, FONT_SERIF)


func _on_toggle_setting(key: String) -> void:
	if meta == null:
		return
	meta.set_setting(key, not meta.get_setting(key))
	_apply_settings()


# ------------------------------------------------------------------ overlay plumbing

func _clear_overlay() -> void:
	if overlay_root != null:
		overlay_root.queue_free()
		overlay_root = null
	overlay_card = null
	overlay_vbox = null


var overlay_card: PanelContainer = null
var overlay_vbox: VBoxContainer = null


func _start_overlay(kind: String, card_width: float = 326.0, dim_alpha: float = 0.80) -> VBoxContainer:
	overlay_kind = kind
	if board_view != null:
		board_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
		board_view.hint_anchor = -1
		board_view.queue_redraw()
	_clear_overlay()
	var vp := get_viewport_rect().size
	overlay_root = Control.new()
	overlay_root.name = "Overlay_" + kind
	overlay_root.position = Vector2.ZERO
	overlay_root.size = vp
	overlay_root.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay_layer.add_child(overlay_root)
	var dim := ColorRect.new()
	dim.color = Color(0.014, 0.024, 0.036, dim_alpha)
	dim.position = Vector2.ZERO
	dim.size = vp
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay_root.add_child(dim)
	var center := CenterContainer.new()
	center.position = Vector2.ZERO
	center.size = vp
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay_root.add_child(center)
	var card := PanelContainer.new()
	var sb := _stylebox(COL_CARD, COL_BORDER, 1, 7, 16, 13)
	sb.shadow_color = Color(0, 0, 0, 0.55)
	sb.shadow_size = 14
	sb.shadow_offset = Vector2(0, 4)
	card.add_theme_stylebox_override("panel", sb)
	card.custom_minimum_size = Vector2(minf(card_width, vp.x - 24.0), 0.0)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	center.add_child(card)
	overlay_card = card
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_child(vbox)
	overlay_vbox = vbox
	return vbox


func _ov_label(vbox: VBoxContainer, text: String, fs: int, color: Color, font: Font, align: int = HORIZONTAL_ALIGNMENT_CENTER, spacing: int = 0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if spacing > 0:
		l.add_theme_constant_override("line_spacing", spacing)
	vbox.add_child(l)
	return l


func _ov_button(vbox: VBoxContainer, text: String, action: Callable, primary: bool = false, fs: int = 10, accent: Color = COL_ACCENT) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(0, 31)
	_style_button(btn, primary, fs, accent)
	btn.pressed.connect(action)
	vbox.add_child(btn)
	return btn


func _ov_spacer(vbox: VBoxContainer, height: float) -> void:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, height)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(c)


func _open_overlay(kind: String) -> void:
	match kind:
		"title": _overlay_title()
		"howto": _build_howto_overlay()
		"characters": _build_characters_overlay()
		"settings": _build_settings_overlay()
		"menu": _build_menu_overlay()
		"chapter_intro": _build_chapter_intro_overlay()
		"level_complete": _build_level_complete_overlay()
		"choice": _build_choice_overlay()
		"chapter_outro": _build_chapter_outro_overlay()
		"ending": _build_ending_overlay()
		"stuck": _build_stuck_overlay()
		_: _overlay_title()


func _on_sub_back() -> void:
	if sub_return == "menu":
		_open_overlay("menu")
	elif sub_return == "game":
		overlay_kind = ""
		_clear_overlay()
		if board_view != null:
			board_view.mouse_filter = Control.MOUSE_FILTER_STOP
	else:
		_open_overlay("title")
