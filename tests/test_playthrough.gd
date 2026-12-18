extends SceneTree
## Drives the real Main scene through title, overlays, all 24 mosaic panels,
## free hint/undo/restart/stuck recovery, both endings and resume paths.

const Data = preload("res://scripts/data.gd")

var checks := 0
var failures := 0
var main: Node


func check(cond: bool, label: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		print("FAIL ", label)


func _initialize() -> void:
	OS.set_environment("DECK_TEST", "1")
	_run.call_deferred()


func _run() -> void:
	var path := "user://salt_mosaic_test_save.json"
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	main = load("res://scenes/Main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	_test_title_and_overlays()
	_test_new_game_and_board_controls()
	_test_hint_undo_and_restart()
	_test_stuck_recovery_flow()
	_test_full_campaign_open_ending()
	_test_continue_and_menu_settings()
	_test_restart_chapter_and_sealed_ending()
	print("PLAYTHROUGH ", "PASS" if failures == 0 else "FAIL", " ", checks, " checks, ", failures, " failures")
	main.queue_free()
	await process_frame
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	quit(0 if failures == 0 else 1)


func _overlay_has_text(fragment: String) -> bool:
	if main.overlay_vbox == null:
		return false
	for child in main.overlay_vbox.get_children():
		if child is Label or child is Button:
			if child.text.contains(fragment):
				return true
	return false


func _test_title_and_overlays() -> void:
	check(main.screen == "title", "starts on title")
	check(main.overlay_kind == "title", "title overlay open")
	check(main.scene_view.visible == false and main.board_view.visible == false and main.tray_view.visible == false, "gameplay hidden on title")
	check(main._title_cta_text() == "BEGIN THE RESTORATION", "fresh CTA")
	check(_overlay_has_text("The Salt Mosaic"), "title name shown")
	check(_overlay_has_text("Every shard remembers."), "title tagline shown")
	check(_overlay_has_text("24 panels"), "title scope shown")
	main._on_open_howto()
	check(main.overlay_kind == "howto", "howto opens")
	check(main.overlay_vbox.get_child_count() >= 5, "howto has content")
	check(_overlay_has_text("eight-by-eight"), "howto explains board")
	check(_overlay_has_text("HINT is always free"), "howto promises free hint")
	main._on_sub_back()
	check(main.overlay_kind == "title", "howto returns to title")
	main._on_open_characters()
	check(main.overlay_kind == "characters", "characters opens")
	check(main.overlay_vbox.get_child_count() >= 8, "characters lists four cast entries")
	check(_overlay_has_text("IRIS CALLOWAY"), "iris listed")
	check(_overlay_has_text("BRAM CORROW"), "bram listed")
	check(_overlay_has_text("SABINE HARROW"), "sabine listed")
	check(_overlay_has_text("ORIN VALE"), "orin listed")
	check(_overlay_has_text("Not yet met"), "sabine and orin teased as unmet")
	main._on_sub_back()
	check(main.overlay_kind == "title", "characters returns to title")
	main._on_open_settings()
	check(main.overlay_kind == "settings", "settings opens")
	check(main.meta.get_setting("reduce_motion") == false, "motion default off")
	main._on_toggle_setting("reduce_motion")
	check(main.meta.get_setting("reduce_motion") == true, "reduce motion toggled")
	check(main.backdrop.reduce_motion == true and main.board_view.reduce_motion == true and main.scene_view.reduce_motion == true and main.tray_view.reduce_motion == true, "motion applied to all views")
	main._on_toggle_setting("high_contrast")
	check(main.meta.get_setting("high_contrast") == true and main.backdrop.high_contrast == true and main.board_view.high_contrast == true and main.scene_view.high_contrast == true and main.tray_view.high_contrast == true, "high contrast applied")
	main._on_toggle_setting("large_text")
	check(main.meta.get_setting("large_text") == true, "large text toggled")
	main._on_toggle_setting("sound_on")
	check(main.meta.get_setting("sound_on") == false, "sound toggled off")
	main._on_toggle_setting("reduce_motion")
	main._on_toggle_setting("high_contrast")
	main._on_toggle_setting("large_text")
	main._on_toggle_setting("sound_on")
	check(main.meta.get_setting("sound_on") == true, "sound restored")
	check(main.backdrop.reduce_motion == false and main.board_view.high_contrast == false, "accessibility restored")
	main._on_sub_back()
	check(main.overlay_kind == "title", "settings returns to title")


func _test_new_game_and_board_controls() -> void:
	main._on_title_primary()
	check(main.screen == "game", "game screen after begin")
	check(main.state.chapter_index == 0 and main.state.level_index == 0, "state fresh")
	check(main.overlay_kind == "chapter_intro", "chapter intro opens")
	check(_overlay_has_text("The Causeway"), "intro names chapter")
	check(_overlay_has_text("Iris Calloway"), "intro names iris")
	check(main.board_view.mouse_filter == Control.MOUSE_FILTER_IGNORE, "board locked during chapter intro")
	check(main.scene_view.visible == true and main.board_view.visible == true and main.tray_view.visible == true, "scene, board and tray visible under intro")
	var locked_anchor := int(main.state.find_hint()["anchor"])
	main._on_cell_tapped(locked_anchor)
	check(main.state.moves == 0, "tap ignored while intro open")
	main._on_chapter_begin()
	check(main.overlay_kind == "", "intro closes")
	check(main.board_view.mouse_filter == Control.MOUSE_FILTER_STOP, "board unlocked")
	check(main.chapter_label.text.contains("CHAPTER I"), "header chapter label")
	check(main.chapter_title_label.text == "The Causeway", "chapter title shown")
	check(main.goal_title_label.text == "The First Shard", "first panel name shown")
	check(main.scene_counter_label.text == "PANEL 01 / 24", "panel counter shown")
	check(main.goal_step_label.text.contains("PANEL 1 OF 24"), "goal step shown")
	check(main.scene_view.left_id == "iris" and main.scene_view.right_id == "bram", "scene cast starts iris and bram")
	check(main.speaker_label.text == "THE SALT MOSAIC", "narrator speaker label")
	check(main.dialogue_label.text.length() > 40, "dialogue line shown")
	check(main.board_view.state == main.state and main.tray_view.state == main.state, "views bound to state")
	check(main.info_label.text.contains("HINT and UNDO are free"), "info line mentions free help")
	check(main.goal_progress_label.text.begins_with("BANDS 0 / 3"), "progress label starts at zero")
	check(main.footer_label.text.contains("No ads"), "footer shows no ads")
	# Board square & cell hit-testing for all 64 sockets.
	check(is_equal_approx(main.board_view.size.x, main.board_view.size.y), "board is square")
	check(is_equal_approx(main.tray_view.size.x, main.board_view.size.x), "tray matches board width")
	check(main.tray_view.position.y > main.board_view.position.y + main.board_view.size.y, "tray sits below board")
	check(main.tray_view.position.y + main.tray_view.size.y < main.info_label.position.y + 2.0, "info sits below tray")
	check(main.board_view.position.y >= 220.0 and main.board_view.size.x >= 280.0, "board has comfortable size on 360x640")
	for i in range(64):
		check(main.board_view.anchor_from_pos(main.board_view.cell_center(i)) == i, "cell centre maps to anchor %d" % i)
	check(main.board_view.anchor_from_pos(Vector2(-5, -5)) == -1, "outside board misses")
	check(main.board_view.anchor_from_pos(Vector2(9999, 9999)) == -1, "far point misses")
	# Hover preview tracks a legal proof anchor.
	var first_hint := int(main.state.find_hint()["anchor"])
	main.board_view.hover_anchor = first_hint
	check(main.state.can_place(first_hint), "proof anchor placeable")
	check(main.board_view.hover_anchor == first_hint, "hover anchor stored")
	main.board_view.hover_anchor = -1


func _test_hint_undo_and_restart() -> void:
	var first_hint := int(main.state.find_hint()["anchor"])
	main._on_hint_pressed()
	check(main.board_view.hint_anchor == first_hint, "hint highlights proof anchor")
	check(main.state.hints_used == 1, "hint counter increments")
	check(main.info_label.text.contains("golden ring"), "hint info shown")
	check(main.board_view.hint_anchor >= 0 and main.state.can_place(main.board_view.hint_anchor), "hinted anchor legal")
	main._on_cell_tapped(first_hint)
	check(main.last_result == "placed", "hinted shard placed")
	check(main.state.moves == 1 and main.state.queue_index == 1, "move counted")
	check(main.board_view.hint_anchor == -1 and main.board_view.hover_anchor == -1, "hint and hover clear after placement")
	check(main.board_view.pop_anims.size() > 0, "placement pop animation queued")
	check(main.tray_view.state.queue_index == 1, "tray advances with state")
	check(main.info_label.text.contains("Shard set"), "placement info shown")
	check(main.goal_progress_label.text.begins_with("BANDS 0 / 3") and main.goal_progress_label.text.contains("SHARDS 1 / 9"), "progress label updates after move")
	check(main.meta.has_progress(), "progress saved during play")
	# Invalid tap on a blocked anchor is free and flashes the deny state.
	var blocked := -1
	for a in range(64):
		if not main.state.can_place(a):
			blocked = a
			break
	check(blocked >= 0, "found blocked anchor")
	var moves_before: int = main.state.moves
	var score_before: int = main.state.score
	main._on_cell_tapped(blocked)
	check(main.last_result == "invalid", "blocked tap reports invalid")
	check(main.state.moves == moves_before and main.state.score == score_before, "invalid tap costs nothing")
	check(main.board_view.deny_time > 0.0, "deny flash triggered")
	check(main.info_label.text.contains("already set"), "deny info shown")
	# Free single-step undo restores the exact first state.
	main._on_undo_pressed()
	check(main.last_result == "rewound", "undo reports rewound")
	check(main.state.moves == 0 and main.state.queue_index == 0 and main.state.board.size() == 64, "undo restores queue and moves")
	for v in main.state.board:
		check(int(v) == 0, "undo empties board cell")
	check(main.board_view.hint_anchor == -1 and main.board_view.hover_anchor == -1, "undo clears hint")
	check(main.info_label.text.contains("UNDO is free"), "undo info shown")
	check(main.undo_btn.disabled == true, "undo button disables with empty history")
	main._on_undo_pressed()
	check(main.info_label.text.contains("Nothing to undo yet"), "undo with empty history is gentle")
	check(main.state.moves == 0, "empty undo leaves state untouched")
	# Two placements, then rewind once returns to one placement.
	var h1 := int(main.state.find_hint()["anchor"])
	main._on_cell_tapped(h1)
	var mid_board: Array = main.state.board.duplicate()
	var h2 := int(main.state.find_hint()["anchor"])
	main._on_cell_tapped(h2)
	check(main.state.moves == 2, "two shards placed")
	main._on_undo_pressed()
	check(main.state.moves == 1 and main.state.board == mid_board, "undo restores previous placement exactly")
	check(main.state.queue_index == 1, "undo restores queue index")
	# Menu locks board; resume restores; restart panel clears current panel only.
	main._on_menu_pressed()
	check(main.overlay_kind == "menu" and main.board_view.mouse_filter == Control.MOUSE_FILTER_IGNORE, "menu locks board")
	check(_overlay_has_text("The Salt Mosaic"), "menu names game")
	main._on_menu_howto()
	check(main.overlay_kind == "howto", "howto opens from menu")
	main._on_sub_back()
	check(main.overlay_kind == "menu", "howto returns to menu")
	main._on_menu_characters()
	check(main.overlay_kind == "characters", "characters opens from menu")
	main._on_sub_back()
	check(main.overlay_kind == "menu", "characters returns to menu")
	main._on_resume()
	check(main.overlay_kind == "" and main.board_view.mouse_filter == Control.MOUSE_FILTER_STOP, "resume unlocks board")
	check(main.state.moves == 1, "resume keeps panel progress")
	main._on_menu_pressed()
	main._on_restart_panel()
	check(main.overlay_kind == "", "restart panel returns to board")
	check(main.board_view.mouse_filter == Control.MOUSE_FILTER_STOP, "restart panel unlocks board")
	check(main.state.moves == 0 and main.state.queue_index == 0 and main.state.score == 0, "restart panel resets current panel")
	for v in main.state.board:
		check(int(v) == 0, "restart panel empties board cell")
	check(main.info_label.text.contains("clean again"), "restart panel info shown")
	check(main.state.find_hint()["source"] == "solution", "restart restores proof hint")


func _test_stuck_recovery_flow() -> void:
	# Craft a one-shard tray whose single placement cannot hit the target.
	main.state.start_level(0, 0)
	main.state._pieces = [["dot", 0]]
	main.state._solution = []
	main.state.board = main.state._zeros()
	main.state.queue_index = 0
	main.state.target_lines = 2
	main.state.lines_cleared = 0
	main.state.score = 0
	main.state.combo = 0
	main.state.moves = 0
	main.state.history.clear()
	main.state.level_complete = false
	main.state.chapter_complete = false
	main.state.stuck = false
	main.state.stuck_reason = ""
	main._refresh_game_ui()
	main._set_info(main._default_info())
	main._on_cell_tapped(0)
	check(main.last_result == "stuck", "spent tray reports stuck to main")
	check(main.state.stuck and main.state.stuck_reason == "out_of_shards", "main state is stuck")
	check(main.overlay_kind == "stuck", "stuck overlay opens")
	check(main.board_view.mouse_filter == Control.MOUSE_FILTER_IGNORE, "board locked under stuck overlay")
	check(_overlay_has_text("THE TIDE HOLDS"), "stuck overlay title shown")
	check(_overlay_has_text("UNDO ONE SHARD"), "stuck overlay offers undo")
	check(main.info_label.text.contains("tide holds"), "stuck info shown")
	check(main.state.moves == 1 and int(main.state.board[0]) == 1, "stuck placement persists before recovery")
	main._on_stuck_undo()
	check(main.overlay_kind == "" and not main.state.stuck, "stuck undo closes overlay and clears stuck")
	check(main.state.moves == 0 and main.state.queue_index == 0 and int(main.state.board[0]) == 0, "stuck undo restores pre-move state")
	check(main.board_view.mouse_filter == Control.MOUSE_FILTER_STOP, "stuck undo unlocks board")
	check(main.info_label.text.contains("One shard lifted"), "stuck undo info shown")
	# Hit stuck again and recover by restarting the panel.
	main._on_cell_tapped(0)
	check(main.overlay_kind == "stuck" and main.state.stuck, "stuck again")
	main._on_stuck_restart()
	check(main.overlay_kind == "" and not main.state.stuck, "stuck restart closes overlay")
	check(main.state.moves == 0 and main.state.queue_index == 0 and main.state.board == main.state._zeros(), "stuck restart clears board")
	check(main.state.target_lines == 2, "custom target stays while resetting test panel")
	check(main.info_label.text.contains("clean again"), "stuck restart info shown")
	# Restore the real first panel for the campaign.
	main.state.start_level(0, 0)
	main._refresh_game_ui()
	main._board_enable()
	main._set_info(main._default_info())
	check(main.state.target_lines == 3 and main.state.total_shards() == 9, "real first panel restored")
	check(main.state.find_hint()["source"] == "solution", "real first panel hints restored")


func _finish_panel() -> void:
	if main.overlay_kind == "chapter_intro":
		main._on_chapter_begin()
	check(main.overlay_kind == "", "panel starts with board open")
	var safety := 0
	while not main.state.level_complete and safety < 45:
		var h: Dictionary = main.state.find_hint()
		var a := int(h["anchor"])
		if a < 0:
			break
		main._on_cell_tapped(a)
		safety += 1
	check(main.state.level_complete, "panel completes via real handler")
	check(main.last_result == "level_complete", "final placement reports level_complete")
	if main.overlay_kind != "level_complete":
		main._on_level_completed()
	check(main.overlay_kind == "level_complete", "panel complete overlay opens")
	var lv: Dictionary = main.state.current_level()
	check(_overlay_has_text("PANEL RESTORED"), "panel restored heading shown")
	check(_overlay_has_text(str(lv["name"])), "panel name shown on completion")
	check(_overlay_has_text(str(lv["after"])), "aftermath line shown on completion")
	main._on_complete_next()


func _test_full_campaign_open_ending() -> void:
	_finish_panel()
	check(main.state.level_index == 1, "advances to panel 2")
	check(main.state.moves == 0 and not main.state.level_complete, "next panel fresh")
	check(main.goal_title_label.text == "Low Water Mark", "panel 2 name shown")
	check(main.overlay_kind == "", "next panel unlocks board")
	check(main.board_view.mouse_filter == Control.MOUSE_FILTER_STOP, "board unlocked for panel 2")
	check(main.scene_view.right_id == "bram" and main.speaker_label.text == "BRAM CORROW", "panel 2 speaker bram")
	for _i in range(3):
		_finish_panel()
	check(main.overlay_kind == "choice", "chapter I choice opens after fourth panel")
	check(main.state.chapter_complete, "state chapter complete")
	check(main.board_view.mouse_filter == Control.MOUSE_FILTER_IGNORE, "board locked under choice")
	check(_overlay_has_text("WHAT WILL YOU DO?"), "choice heading shown")
	check(_overlay_has_text("READ THE FLOOR"), "left choice shown")
	check(_overlay_has_text("LOCK THE GATE"), "right choice shown")
	main._on_choice("open")
	check(main.state.choice_made() and main.state.choices == ["open"], "open choice recorded")
	check(main.overlay_kind == "chapter_outro", "chapter outro opens")
	check(_overlay_has_text("CHAPTER I CLOSES"), "outro heading shown")
	main._on_outro_continue()
	check(main.overlay_kind == "chapter_intro", "chapter II intro opens")
	check(main.state.chapter_index == 1 and main.state.level_index == 0, "chapter II loaded")
	main._on_chapter_begin()
	check(main.overlay_kind == "", "chapter II begins")
	check(main.scene_view.chapter_index == 1, "scene chapter updated")
	check(main.chapter_title_label.text == "The Salt Undercroft", "chapter II title")
	check(main.goal_title_label.text == "The Drowned Arch", "chapter II first panel")
	check(main.speaker_label.text == "THE SALT MOSAIC", "chapter II first speaker narrator")
	check(main.meta.seen_characters.has("iris") and main.meta.seen_characters.has("bram") and main.meta.seen_characters.has("sabine"), "sabine unlocked after chapter II begins")
	# Choices chapters II-VI: seal, open, open, seal, open -> 4 open readings total.
	var choices := ["seal", "open", "open", "seal", "open"]
	var chapter_titles := ["The Salt Undercroft", "The Abbot's Parlour", "The Drowned Choir", "The Sluice Gate", "The Salt Mosaic"]
	var first_names := ["The Drowned Arch", "The Sealed Cupboard", "Jory's Bell", "The Wheel Room", "The Twenty-Fourth Panel"]
	for ci in range(1, 6):
		check(main.chapter_title_label.text == chapter_titles[ci - 1], "chapter %d title shown" % (ci + 1))
		check(main.goal_title_label.text == first_names[ci - 1], "chapter %d first panel name" % (ci + 1))
		if ci == 2:
			for _i in range(4):
				_finish_panel()
		elif ci == 4:
			# Panel 17 first, then panel 18 brings Orin onto the stage.
			_finish_panel()
			check(main.state.level_index == 1, "chapter V panel 2 reached")
			check(main.goal_title_label.text == "Orin's Trowel", "panel 18 name shown")
			check(main.scene_view.right_id == "orin", "orin appears on panel 18")
			check(main.speaker_label.text == "THE SALT MOSAIC", "panel 18 opens with narration")
			check(main.meta.seen_characters.has("orin"), "orin recorded as met")
			check(main.scene_view.left_id == "iris", "iris still left in chapter V")
			for _i in range(3):
				_finish_panel()
		else:
			for _i in range(4):
				_finish_panel()
		check(main.overlay_kind == "choice", "chapter %d choice opens" % (ci + 1))
		check(_overlay_has_text("WHAT WILL YOU DO?"), "chapter %d choice heading" % (ci + 1))
		var cid: String = choices[ci - 1]
		main._on_choice(cid)
		check(main.overlay_kind == "chapter_outro", "chapter %d outro opens" % (ci + 1))
		if ci < 5:
			main._on_outro_continue()
			check(main.overlay_kind == "chapter_intro", "chapter %d intro opens next" % (ci + 2))
			main._on_chapter_begin()
	check(main.state.ending == "open", "open ending computed")
	check(main.state.open_count() == 4, "four open choices")
	check(main.state.is_finished(), "state finished")
	check(main.state.choices.size() == 6, "six choices recorded")
	main._on_outro_continue()
	check(main.overlay_kind == "ending", "ending overlay opens")
	check(_overlay_has_text("READ THE TIDE"), "open ending title shown")
	check(_overlay_has_text("The tide takes the seal. The names stay."), "open ending subtitle shown")
	check(_overlay_has_text("nineteen names"), "open ending body shown")
	check(_overlay_has_text("read the tide 4 times out of 6"), "open count shown in ending")
	check(main.meta.has_ending("open"), "open ending recorded in meta")
	check(main.meta.seen_characters.has("orin") and main.meta.seen_characters.has("sabine"), "all cast recorded in meta")
	main._on_ending_title()
	check(main.screen == "title" and main.overlay_kind == "title", "ending returns to title")
	check(main._title_cta_text() == "BEGIN AGAIN", "finished CTA changes")
	main._on_open_characters()
	check(_overlay_has_text(str(Data.CHARACTERS["sabine"]["bio"])), "sabine bio unlocked")
	check(_overlay_has_text(str(Data.CHARACTERS["orin"]["bio"])), "orin bio unlocked")
	main._on_sub_back()
	check(main.overlay_kind == "title", "characters returns to title")


func _test_continue_and_menu_settings() -> void:
	main._on_title_primary()
	check(main.screen == "game" and main.state.chapter_index == 0 and main.state.ending == "", "begin again resets state")
	check(main.overlay_kind == "chapter_intro", "new game shows chapter intro")
	main._on_chapter_begin()
	_finish_panel()
	check(main.state.level_index == 1, "progressed to panel 2")
	main._on_menu_pressed()
	check(main.overlay_kind == "menu", "menu opens")
	check(main.board_view.mouse_filter == Control.MOUSE_FILTER_IGNORE, "board locked under menu")
	main._on_menu_settings()
	check(main.overlay_kind == "settings", "settings opens from menu")
	main._on_toggle_setting("reduce_motion")
	check(main.meta.get_setting("reduce_motion") == true and main.tray_view.reduce_motion == true, "motion toggled in game settings")
	main._on_toggle_setting("reduce_motion")
	main._on_sub_back()
	check(main.overlay_kind == "menu", "settings back to menu")
	main._on_resume()
	check(main.overlay_kind == "", "resume closes overlay")
	check(main.board_view.mouse_filter == Control.MOUSE_FILTER_STOP, "resume unlocks board")
	check(main.state.level_index == 1, "resume keeps panel progress")
	main._on_menu_pressed()
	main._on_menu_title()
	check(main.screen == "title" and main.overlay_kind == "title", "menu title returns")
	check(main._title_cta_text() == "CONTINUE CHAPTER I", "continue CTA shown")
	main._on_title_primary()
	check(main.screen == "game" and main.state.level_index == 1, "continue resumes progress")
	check(main.overlay_kind == "", "continue re-enters board without replaying intro")
	check(main.board_view.mouse_filter == Control.MOUSE_FILTER_STOP, "continue unlocks board")
	check(main.goal_title_label.text == "Low Water Mark", "continue restores panel title")


func _test_restart_chapter_and_sealed_ending() -> void:
	var legal := int(main.state.find_hint()["anchor"])
	main._on_cell_tapped(legal)
	check(main.state.moves == 1, "move before restart chapter")
	main._on_menu_pressed()
	main._on_restart_chapter()
	check(main.state.level_index == 0 and main.state.moves == 0 and main.state.queue_index == 0, "restart chapter resets panel")
	for v in main.state.board:
		check(int(v) == 0, "restart chapter clears board cell")
	check(main.overlay_kind == "chapter_intro", "restart shows intro")
	main._on_chapter_begin()
	check(main.overlay_kind == "", "restart begins")
	main._on_menu_pressed()
	main._on_menu_title()
	check(main.screen == "title", "final title")
	main._on_new_game()
	check(main.state.chapter_index == 0 and main.state.level_index == 0, "new game from title resets")
	main._on_chapter_begin()
	var choices := ["open", "open", "seal", "seal", "seal", "seal"]
	for ci in range(6):
		for _i in range(4):
			_finish_panel()
		check(main.overlay_kind == "choice", "sealed run chapter %d choice" % (ci + 1))
		main._on_choice(choices[ci])
		if ci < 5:
			main._on_outro_continue()
			check(main.overlay_kind == "chapter_intro", "sealed run next intro %d" % (ci + 1))
			main._on_chapter_begin()
	check(main.state.ending == "seal", "two open readings trigger sealed ending")
	check(main.state.open_count() == 2, "sealed run open count two")
	main._on_outro_continue()
	check(main.overlay_kind == "ending", "sealed ending overlay opens")
	check(_overlay_has_text("KEEP THE SEAL"), "sealed ending title shown")
	check(_overlay_has_text("The floor holds. The letters wait."), "sealed ending subtitle shown")
	check(_overlay_has_text("forty families"), "sealed ending body shown")
	check(_overlay_has_text("Both readings discovered"), "both endings acknowledged")
	check(main.meta.has_ending("seal"), "seal ending recorded in meta")
	check(main.meta.has_ending("open"), "open ending still recorded in meta")
	check(main.meta.endings_seen.size() == 2, "both endings stored")
	main._on_ending_title()
	check(main._title_cta_text() == "BEGIN AGAIN", "sealed ending returns to finished title")
	main._on_open_settings()
	check(main.overlay_kind == "settings", "settings reachable after both endings")
	check(_overlay_has_text("Endings discovered: 2 of 2"), "settings reports both endings")
	main._on_sub_back()
	check(main.overlay_kind == "title", "final back to title")
