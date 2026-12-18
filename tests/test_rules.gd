extends SceneTree
## Pure rules, content, proof solutions, hints, rewind, save/load, endings
## and meta persistence checks for Hidden Ones: The Salt Mosaic.

const Data = preload("res://scripts/data.gd")
const LevelData = preload("res://scripts/level_data.gd")
const MosaicState = preload("res://scripts/mosaic_state.gd")
const MetaState = preload("res://scripts/meta_state.gd")

var checks := 0
var failures := 0


func check(cond: bool, label: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		print("FAIL ", label)


func _initialize() -> void:
	_test_data()
	_test_shapes()
	_test_fresh_state_and_serialization_shape()
	_test_line_clearing_core()
	_test_placement_rewind_and_score()
	_test_combo_and_stuck()
	_test_hints_and_deviation()
	_test_all_levels_proof_and_hint_playthrough()
	_test_chapter_progression_and_endings()
	_test_save_load_and_corruption()
	_test_meta_state()
	print("RULES ", "PASS" if failures == 0 else "FAIL", " ", checks, " checks, ", failures, " failures")
	quit(0 if failures == 0 else 1)


func _test_data() -> void:
	check(Data.CHAPTERS.size() == 6, "six chapters")
	check(Data.LEVEL_STORY.size() == 24, "24 level stories")
	check(Data.LEVEL_AFTER.size() == 24, "24 aftermath lines")
	check(Data.LEVELS_PER_CHAPTER == 4 and Data.TOTAL_LEVELS == 24, "four panels per chapter")
	check(Data.GRID == 8 and Data.CELLS == 64, "eight-by-eight board constants")
	check(Data.OPEN_NEEDED == 4, "four open readings needed")
	check(Data.CHARACTERS.size() == 4, "four named characters")
	for cid in ["iris", "bram", "sabine", "orin"]:
		var ch: Dictionary = Data.CHARACTERS[cid]
		check(ch.has("name") and ch.has("role") and ch.has("bio"), "cast fields " + cid)
		check(str(ch["name"]).length() >= 8, "cast name " + cid)
		check(str(ch["role"]).length() >= 14, "cast role " + cid)
		check(str(ch["bio"]).length() >= 80, "cast bio substantial " + cid)
		check(ch["coat"] is Color and ch["skin"] is Color and ch["hair"] is Color and ch["hat"] is Color, "cast palette " + cid)
	check(Data.TILE_COLORS.size() == 7 and Data.TILE_NAMES.size() == 7, "seven glass colours")
	for c in Data.TILE_COLORS:
		check(c is Color, "tile colour type")
	check(Data.ENDINGS.has("open") and Data.ENDINGS.has("seal"), "two endings")
	check(str(Data.ENDINGS["open"]["title"]) == "READ THE TIDE", "open ending title")
	check(str(Data.ENDINGS["seal"]["title"]) == "KEEP THE SEAL", "seal ending title")
	for eid in ["open", "seal"]:
		check(str(Data.ENDINGS[eid]["sub"]).length() >= 20, "ending subtitle " + eid)
		check(str(Data.ENDINGS[eid]["body"]).length() >= 300, "ending body substantial " + eid)
	check(str(Data.STORE_COPY["tagline"]) == "Every shard remembers.", "store tagline")
	check(str(Data.STORE_COPY["line"]) == "A story-rich mosaic mystery", "store line")
	var expected_titles := ["The Causeway", "The Salt Undercroft", "The Abbot's Parlour", "The Drowned Choir", "The Sluice Gate", "The Salt Mosaic"]
	var expected_nums := ["I", "II", "III", "IV", "V", "VI"]
	for ci in range(6):
		var ch: Dictionary = Data.CHAPTERS[ci]
		check(str(ch["num"]) == expected_nums[ci], "chapter numeral %d" % ci)
		check(str(ch["title"]) == expected_titles[ci], "chapter title %d" % ci)
		check(ch.has("room") and str(ch["room"]).length() >= 12, "chapter room %d" % ci)
		check(ch["tint"] is Color and ch["accent"] is Color, "chapter palette %d" % ci)
		check(ch["intro"].size() == 4, "four intro lines %d" % ci)
		check(ch["choice"].has("prompt") and ch["choice"].has("left") and ch["choice"].has("right"), "choice fields %d" % ci)
		check(ch["choice"]["left"].has("label") and ch["choice"]["left"].has("desc"), "choice left %d" % ci)
		check(ch["choice"]["right"].has("label") and ch["choice"]["right"].has("desc"), "choice right %d" % ci)
		check(str(ch["choice"]["left"]["label"]) != str(ch["choice"]["right"]["label"]), "choice labels differ %d" % ci)
		check(str(ch["choice"]["left"]["desc"]).length() >= 60, "choice left desc %d" % ci)
		check(str(ch["choice"]["right"]["desc"]).length() >= 60, "choice right desc %d" % ci)
		check(ch["outro"].has("open") and ch["outro"].has("seal"), "outro branches %d" % ci)
		for line in ch["intro"]:
			check(Data.CHARACTERS.has(str(line[0])) or str(line[0]) == "narrator", "intro speaker valid %d" % ci)
			check(str(line[1]).length() > 40, "intro line substantial %d" % ci)
		for branch in ["open", "seal"]:
			check(ch["outro"][branch].size() >= 2, "outro branch count %d %s" % [ci, branch])
			for line in ch["outro"][branch]:
				check(Data.CHARACTERS.has(str(line[0])) or str(line[0]) == "narrator", "outro speaker valid %d" % ci)
				check(str(line[1]).length() > 30, "outro line substantial %d" % ci)
	var expected_levels := [
		"The First Shard", "Low Water Mark", "The Warden's Lantern", "Salt on the Step",
		"The Drowned Arch", "Seven Names", "The Missing Ledger", "A Line of Brine",
		"The Sealed Cupboard", "A Father's Hand", "The Tide Table", "What the Seal Covers",
		"Jory's Bell", "Nineteen Chairs", "The Choir Stairs", "Salt in the Throat",
		"The Wheel Room", "Orin's Trowel", "The Cut Chain", "The Sluice Ledger",
		"The Twenty-Fourth Panel", "The Names in Glass", "The Last Mortar", "The Salt Mosaic",
	]
	var piece_plan := [9, 12, 15, 18, 21, 24]
	var target_plan := [3, 4, 5, 6, 7, 8]
	for g in range(24):
		var lv: Dictionary = Data.level(g / 4, g % 4)
		check(str(lv["name"]) == expected_levels[g], "level name %d" % (g + 1))
		check(int(lv["seed"]) == g + 1 and int(lv["index"]) == g, "level identity %d" % g)
		check(lv["cast"].size() == 2, "level cast size %d" % g)
		check(str(lv["cast"][0]) == "iris", "iris always left %d" % g)
		check(Data.CHARACTERS.has(str(lv["cast"][1])) and str(lv["cast"][1]) != "iris", "second cast valid %d" % g)
		check(lv["line"].size() == 2, "level line pair %d" % g)
		check(Data.CHARACTERS.has(str(lv["line"][0])) or str(lv["line"][0]) == "narrator", "level speaker valid %d" % g)
		check(str(lv["line"][1]).length() > 40, "level line substantial %d" % g)
		check(str(lv["after"]).length() > 40, "level aftermath substantial %d" % g)
		var ci: int = g / 4
		check(int(lv["target"]) == target_plan[ci], "target plan %d" % g)
		check(lv["pieces"].size() == piece_plan[ci], "piece count plan %d" % g)
		check(lv["sol"].size() == lv["pieces"].size(), "solution covers every piece %d" % g)
		for p in lv["pieces"]:
			check(p.size() == 2, "piece pair %d" % g)
			check(LevelData.SHAPES.has(str(p[0])), "piece shape exists %d %s" % [g, str(p[0])])
			check(int(p[1]) >= 0 and int(p[1]) < Data.TILE_COLORS.size(), "piece colour valid %d" % g)
		for a in lv["sol"]:
			check(int(a) >= 0 and int(a) < 64, "proof anchor range %d" % g)
	check(str(Data.level(0, 0)["name"]) == "The First Shard", "first level name")
	check(str(Data.level(5, 3)["name"]) == "The Salt Mosaic", "last level name")
	check(str(Data.level(99, 99)["name"]) == "The Salt Mosaic", "level clamps high")
	check(str(Data.level(-5, -5)["name"]) == "The First Shard", "level clamps low")
	check(Data.speaker_name("narrator") == "THE SALT MOSAIC", "narrator label")
	check(Data.speaker_name("iris") == "IRIS CALLOWAY", "iris label")
	check(Data.speaker_name("bram") == "BRAM CORROW", "bram label")
	check(Data.speaker_name("sabine") == "SABINE HARROW", "sabine label")
	check(Data.speaker_name("orin") == "ORIN VALE", "orin label")
	check(Data.speaker_name("unknown") == "UNKNOWN", "unknown speaker uppercased")
	check(Data.speaker_color("narrator").is_equal_approx(Color(0.94, 0.78, 0.48)), "narrator colour")
	check(Data.speaker_color("iris").is_equal_approx(Color(0.94, 0.80, 0.54)), "iris colour")
	# Story length / density baseline (this is the "novel-scale" promise).
	for ci in range(6):
		var ch2: Dictionary = Data.CHAPTERS[ci]
		var total_chars := 0
		for line in ch2["intro"]:
			total_chars += str(line[1]).length()
		for branch in ["open", "seal"]:
			for line in ch2["outro"][branch]:
				total_chars += str(line[1]).length()
		total_chars += str(ch2["choice"]["prompt"]).length()
		check(total_chars >= 700, "chapter %d narrative density" % ci)
	check(str(Data.ENDINGS["open"]["body"]).length() > str(Data.ENDINGS["seal"]["body"]).length() * 0.8, "both endings balanced")


func _test_shapes() -> void:
	check(LevelData.SHAPES.size() == 24, "24 shape pool")
	var signatures := {}
	for sid in LevelData.SHAPES.keys():
		var cells: Array = LevelData.SHAPES[sid]
		check(cells.size() >= 1 and cells.size() <= 5, "shape size 1..5 " + str(sid))
		var min_r := 99
		var min_c := 99
		var max_r := -1
		var max_c := -1
		for cell in cells:
			check(cell.size() == 2, "shape cell pair " + str(sid))
			min_r = mini(min_r, int(cell[0]))
			min_c = mini(min_c, int(cell[1]))
			max_r = maxi(max_r, int(cell[0]))
			max_c = maxi(max_c, int(cell[1]))
		# Shapes may start at row/col 1 but most start at 0; anchors rely on the given origin.
		check(min_r >= 0 and min_c >= 0, "shape non-negative " + str(sid))
		check(max_r <= 4 and max_c <= 4, "shape compact " + str(sid))
		# Connectivity via orthogonal adjacency.
		var seen := {0: true}
		var q := [0]
		while not q.is_empty():
			var i: int = q.pop_back()
			var r0 := int(cells[i][0])
			var c0 := int(cells[i][1])
			for j in range(cells.size()):
				if seen.has(j):
					continue
				var dr := absi(int(cells[j][0]) - r0)
				var dc := absi(int(cells[j][1]) - c0)
				if dr + dc == 1:
					seen[j] = true
					q.append(j)
		check(seen.size() == cells.size(), "shape connected " + str(sid))
		var norm: Array = []
		for cell in cells:
			norm.append([int(cell[0]) - min_r, int(cell[1]) - min_c])
		norm.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
		var sig := str(norm)
		check(not signatures.has(sig), "shape unique up to translation " + str(sid))
		signatures[sig] = true
	# Every shape fits somewhere on the empty board.
	var st = MosaicState.new()
	for sid in LevelData.SHAPES.keys():
		var count := 0
		for a in range(64):
			if not st.cells_for(str(sid), a).is_empty():
				count += 1
		check(count >= 16, "shape has legal anchors " + str(sid))


func _test_fresh_state_and_serialization_shape() -> void:
	var st = MosaicState.new()
	check(st.chapter_index == 0 and st.level_index == 0, "fresh state starts chapter 1 panel 1")
	check(st.board.size() == 64, "fresh board has 64 cells")
	check(st.board == st._zeros(), "fresh board is empty")
	check(st.target_lines == 3 and st.lines_cleared == 0 and st.queue_index == 0, "fresh target and queue")
	check(st.level_complete == false and st.chapter_complete == false and st.is_finished() == false and st.stuck == false, "fresh flags")
	check(st.moves == 0 and st.total_moves == 0 and st.score == 0 and st.total_score == 0 and st.combo == 0, "fresh counters")
	check(st.hints_used == 0 and st.choices == [] and st.ending == "", "fresh choices and hints")
	check(st.current_level_number() == 1 and st.total_levels() == 24, "fresh numbering")
	check(st.current_piece().size() == 2 and st.current_piece() == st._pieces[0], "current piece is first")
	var preview: Array = st.preview_pieces(3)
	check(preview.size() == 3 and preview[0] == st.current_piece(), "preview three with active first")
	check(st.preview_pieces(99).size() == st._pieces.size(), "preview clamps at queue end")
	check(st.remaining_shards() == st.total_shards() and st.total_shards() == 9, "remaining equals total at start")
	var snap: Dictionary = st.serialize()
	check(int(snap["version"]) == 1, "save version")
	for key in ["chapter_index", "level_index", "chapter_complete", "level_complete", "board", "queue_index", "lines_cleared", "score", "combo", "moves", "total_score", "total_moves", "hints_used", "choices", "ending"]:
		check(snap.has(key), "save field " + key)
	check(snap["board"].size() == 64, "save board length")
	check(MosaicState.is_valid_board(snap["board"]), "fresh board valid")
	check(not MosaicState.is_valid_board([0, 0, 0]), "short board invalid")
	check(not MosaicState.is_valid_board("x"), "string board invalid")
	check(not MosaicState.is_valid_board([0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, -1]), "negative cell invalid")
	check(not MosaicState.is_valid_board([8, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]), "overflow cell invalid")
	var b := st._zeros()
	b[0] = 7
	b[63] = 1
	check(MosaicState.is_valid_board(b), "boundary colours valid")
	check(st.goal_progress_text().begins_with("BANDS 0 / 3"), "goal progress text")


func _test_line_clearing_core() -> void:
	var arr: Array = []
	for i in range(64):
		arr.append(0)
	for c in range(7):
		arr[3 * 8 + c] = 2
	for r in range(8):
		arr[r * 8 + 2] = 3
	arr[3 * 8 + 7] = 1  # completes row 3; col 2 was already full
	var res: Dictionary = MosaicState.new()._clear_full_lines(arr)
	check(int(res["lines"]) == 2, "row and column clear together")
	check(res["rows"] == [3] and res["cols"] == [2], "cleared row and column indices")
	check(int(res["cells"].size()) == 15, "intersection counted once")
	for idx in res["cells"]:
		check(int(arr[int(idx)]) == 0, "cleared cell emptied %d" % int(idx))
	check(int(arr[0]) == 0 and int(arr[63]) == 0, "non-crossing cells remain empty")
	# Full board clears 8 rows + 8 columns as 16 bands.
	var full: Array = []
	for i in range(64):
		full.append(1)
	var rfull: Dictionary = MosaicState.new()._clear_full_lines(full)
	check(int(rfull["lines"]) == 16 and rfull["rows"].size() == 8 and rfull["cols"].size() == 8, "full board clears sixteen bands")
	check(int(rfull["cells"].size()) == 64, "full board clears all cells")
	check(full == MosaicState.new()._zeros(), "full board emptied")
	# Dot placement on a almost-complete row.
	var a2: Array = []
	for i in range(64):
		a2.append(0)
	for c in range(7):
		a2[c] = 4
	var r2: Dictionary = MosaicState.new()._apply_piece_on_array(a2, "dot", 2, 7)
	check(bool(r2["ok"]) and int(r2["lines"]) == 1 and r2["rows"] == [0] and r2["cols"] == [], "dot completes row")
	check(int(r2["cells"].size()) == 8, "completed row has eight cells")
	check(int(a2[7]) == 0 and int(a2[0]) == 0, "placed dot cleared with row")
	# Overlapping piece rejected by array helper.
	var a3: Array = []
	for i in range(64):
		a3.append(0)
	a3[0] = 1
	var r3: Dictionary = MosaicState.new()._apply_piece_on_array(a3, "d2h", 3, 0)
	check(not bool(r3["ok"]) and int(r3["lines"]) == 0, "overlap rejected by array helper")
	var r4: Dictionary = MosaicState.new()._apply_piece_on_array(a3, "i5h", 3, 7)
	check(not bool(r4["ok"]), "overhang rejected by array helper")
	# Filling a row and column simultaneously should yield a 2-band gain with combo.
	var a4: Array = []
	for i in range(64):
		a4.append(0)
	for c in range(7):
		a4[32 + c] = 1  # row 4 cols 0..6
	for r in range(8):
		if r != 4:
			a4[r * 8 + 7] = 1  # col 7 rows except 4
	a4[4 * 8 + 7] = 9
	var rr: Dictionary = MosaicState.new()._clear_full_lines(a4)
	check(int(rr["lines"]) == 2 and rr["rows"] == [4] and rr["cols"] == [7], "late intersection clears two bands")


func _place_str(st: MosaicState, anchor: int) -> Dictionary:
	var res: Dictionary = st.place(anchor)
	return res


func _test_placement_rewind_and_score() -> void:
	var st = MosaicState.new()
	st.start_level(0, 0)
	check(not st.can_place(-1), "negative anchor cannot place")
	check(not st.can_place(64), "anchor 64 cannot place")
	check(not st.can_place(65), "anchor 65 cannot place")
	check(st.cells_for("d2h", 7).is_empty(), "horizontal domino overhangs right edge")
	check(st.cells_for("d2v", 56).is_empty(), "vertical domino overhangs bottom edge")
	check(st.cells_for("dot", 0) == [0], "dot cell mapping")
	check(st.cells_for("d2h", 0) == [0, 1], "horizontal domino cells")
	check(st.cells_for("d2v", 0) == [0, 8], "vertical domino cells")
	check(st.cells_for("bogus", 0).is_empty(), "unknown shape has no cells")
	var lv: Dictionary = st.current_level()
	var sol: Array = lv["sol"]
	var pieces: Array = lv["pieces"]
	var anchor0 := int(sol[0])
	var shape0 := str(pieces[0][0])
	var cells0: Array = st.cells_for(shape0, anchor0)
	check(st.can_place(anchor0), "proof first anchor legal")
	check(not cells0.is_empty(), "proof first piece has cells")
	var before_board: Array = st.board.duplicate()
	var res: Dictionary = st.place(anchor0)
	check(str(res["result"]) == "placed", "first proof placement lands")
	check(int(res["anchor"]) == anchor0 and int(res["gain"]) > 0, "placement reports anchor and gain")
	check(st.moves == 1 and st.total_moves == 1 and st.queue_index == 1, "placement advances counters")
	check(st.score == int(res["gain"]) and st.total_score == st.score, "score updated")
	check(st.remaining_shards() == st.total_shards() - 1, "remaining shards drops by one")
	for idx in cells0:
		check(int(st.board[int(idx)]) == int(pieces[0][1]) + 1, "board stores colour value")
	# Overlapping placement is invalid and free.
	var overlay_anchor := anchor0
	var board_before_bad: Array = st.board.duplicate()
	var moves_before_bad: int = st.moves
	var bad: Dictionary = st.place(overlay_anchor)
	check(str(bad["result"]) == "invalid", "occupied anchor rejected")
	check(st.board == board_before_bad and st.moves == moves_before_bad and st.queue_index == 1, "invalid tap costs nothing")
	check(st.find_hint()["source"] == "solution" and int(st.find_hint()["anchor"]) == int(sol[1]), "proof continues after first placement")
	# Rewind one placement restores the exact pre-placement snapshot.
	check(st.rewind(), "rewind after placement")
	check(st.board == before_board, "rewind restores board")
	check(st.queue_index == 0 and st.moves == 0 and st.total_moves == 0, "rewind restores queue and moves")
	check(st.score == 0 and st.total_score == 0 and st.combo == 0, "rewind restores score and combo")
	check(st.last_result == "rewound" and st.history.is_empty(), "rewind sets last result")
	check(not st.rewind(), "nothing left to rewind")
	# Redo and test reset_scene.
	var _r1: Dictionary = st.place(anchor0)
	check(st.moves == 1 and st.score > 0, "redo works")
	st.reset_scene()
	check(st.board == before_board and st.queue_index == 0 and st.lines_cleared == 0, "reset restores board and queue")
	check(st.score == 0 and st.combo == 0 and st.moves == 0 and st.total_score == 0 and st.total_moves == 0, "reset restores score and moves")
	check(st.history.is_empty() and st.last_result == "reset" and not st.stuck, "reset clears history")
	# Full proof run on level 1, then reset only the new panel's stats.
	for k in range(sol.size()):
		if st.level_complete:
			break
		var r: Dictionary = st.place(int(sol[k]))
		check(str(r["result"]) in ["placed", "level_complete"], "proof step valid %d" % k)
	check(st.level_complete and st.lines_cleared == st.target_lines, "first level completes by proof")
	check(not st.rewind(), "cannot rewind a completed panel")
	var frozen_board: Array = st.board.duplicate()
	var kept_lines: int = st.lines_cleared
	st.reset_scene()
	check(st.level_complete and st.board == frozen_board and st.lines_cleared == kept_lines, "reset ignored after completion")
	var score0: int = st.score
	var used0: int = st.moves
	check(st.advance_level() == false and st.level_index == 1, "advance to second panel")
	check(st.lines_cleared == 0 and st.moves == 0 and st.score == 0 and st.level_complete == false, "next panel starts fresh")
	check(st.total_score == score0 and st.total_moves == used0, "totals carry across panels")
	var p1: Array = st.current_level()["sol"]
	var r2: Dictionary = st.place(int(p1[0]))
	check(st.total_score > score0 and st.total_moves == used0 + 1, "new panel score adds to totals")
	st.reset_scene()
	check(st.board == st._zeros() and st.queue_index == 0, "reset clears new panel")
	check(st.total_score == score0 and st.total_moves == used0, "reset subtracts only current panel totals")
	check(st.find_hint()["source"] == "solution" and int(st.find_hint()["anchor"]) == int(p1[0]), "hint resets with panel")


func _setup_custom(st: MosaicState, shapes: Array, target: int) -> void:
	st.start_level(0, 0)
	var pcs: Array = []
	for s in shapes:
		pcs.append([str(s), 0])
	st._pieces = pcs
	st._solution = []
	st.board = st._zeros()
	st.queue_index = 0
	st.target_lines = target
	st.lines_cleared = 0
	st.score = 0
	st.total_score = 0
	st.combo = 0
	st.moves = 0
	st.total_moves = 0
	st.history.clear()
	st.level_complete = false
	st.chapter_complete = false
	st.stuck = false
	st.stuck_reason = ""
	st.last_result = ""
	st.last_anchor = -1


func _test_combo_and_stuck() -> void:
	# Consecutive band placements raise the combo: three rows are pre-filled except
	# for a single final socket each, filled by three dots in a row.
	var st = MosaicState.new()
	_setup_custom(st, ["dot", "dot", "dot"], 3)
	for rr in range(3):
		for cc in range(7):
			st.board[rr * 8 + cc] = 1
	var expected_gains := [110, 210, 310]
	var expected_combos := [1, 2, 3]
	for k in range(3):
		var res: Dictionary = st.place(k * 8 + 7)
		check(int(res["lines"]) == 1, "band %d lifts one line" % (k + 1))
		check(int(res["combo"]) == expected_combos[k] and int(res["gain"]) == expected_gains[k], "band %d combo and gain" % (k + 1))
		check(res["rows"] == [k] and res["cols"] == [], "band %d clears row %d" % [k + 1, k])
		if k < 2:
			check(str(res["result"]) == "placed", "band %d keeps playing" % (k + 1))
		else:
			check(str(res["result"]) == "level_complete", "third consecutive band completes target")
			check(int(res["combo"]) == 3, "final combo is three")
			check(st.level_complete and st.lines_cleared == 3, "combo run completes level")
			check(st.score == 630 and st.total_score == 630, "combo score arithmetic")
			check(st.moves == 3 and st.combo == 3, "combo run final counters")
	check(int(st.find_hint()["anchor"]) == -1 and str(st.find_hint()["source"]) == "complete", "no hint after completion")
	check(not st.can_place(0) and st.legal_anchors().is_empty(), "completed state has no legal placements")
	check(str(st.place(0)["result"]) == "complete", "taps ignored after completion")
	check(not st.rewind(), "no rewind after completion")
	# A non-clearing placement between bands resets the combo.
	var st2 = MosaicState.new()
	_setup_custom(st2, ["dot", "dot", "dot"], 3)
	for cc in range(7):
		st2.board[cc] = 1  # row 0 waits for one final dot at anchor 7
	var r_first: Dictionary = st2.place(7)
	check(st2.combo == 1 and int(r_first["gain"]) == 110 and st2.lines_cleared == 1, "first band starts combo")
	check(str(r_first["result"]) == "placed", "first band non-final")
	var r_reset: Dictionary = st2.place(56)  # row 7 col 0, no line completes
	check(st2.combo == 0 and int(r_reset["lines"]) == 0, "non-clearing placement resets combo")
	check(int(r_reset["gain"]) == 10 and st2.lines_cleared == 1, "plain dot gain and band count")
	var r_next: Dictionary = st2.place(8)  # row 1 col 0
	check(st2.combo == 0 and str(r_next["result"]) == "stuck", "tray spent without target is stuck")
	check(st2.stuck and st2.stuck_reason == "out_of_shards", "spent tray flags")
	# Out of shards: recoverable stuck state with full result fields and rewind.
	var st3 = MosaicState.new()
	_setup_custom(st3, ["dot"], 2)
	var r3: Dictionary = st3.place(0)
	check(str(r3["result"]) == "stuck" and str(r3["reason"]) == "out_of_shards", "empty tray enters stuck")
	check(st3.stuck and st3.stuck_reason == "out_of_shards" and not st3.level_complete, "stuck flags")
	for key in ["anchor", "lines", "cleared_cells", "rows", "cols", "combo", "gain"]:
		check(r3.has(key), "stuck result field " + key)
	check(int(st3.board[0]) == 1 and st3.queue_index == 1 and st3.moves == 1, "stuck placement persists")
	check(not st3.can_place(0) and st3.legal_anchors().is_empty(), "stuck state has no legal placements")
	check(str(st3.place(0)["result"]) == "stuck", "further taps report stuck")
	check(st3.rewind(), "stuck can rewind")
	check(st3.board == st3._zeros() and st3.queue_index == 0 and not st3.stuck and st3.moves == 0, "rewind from stuck restores pre-move")
	# No room for the next shard: two holes per row and per column, so placing the
	# dot leaves every row with a gap and i5h cannot fit anywhere horizontally.
	var st4 = MosaicState.new()
	_setup_custom(st4, ["dot", "i5h"], 3)
	for i in range(64):
		st4.board[i] = 1
	for rr in range(8):
		for cc in [rr, (rr + 3) % 8]:
			st4.board[rr * 8 + cc] = 0
	st4.queue_index = 0
	check(st4.legal_anchors().size() == 16, "sixteen isolated holes for dot")
	check(st4.legal_anchors().has(0), "anchor zero is a legal dot hole")
	var r4: Dictionary = st4.place(0)
	check(str(r4["result"]) == "stuck" and str(r4["reason"]) == "no_room", "no room enters stuck")
	check(st4.stuck and st4.stuck_reason == "no_room" and st4.queue_index == 1, "no-room flags")
	check(int(st4.board[0]) == 1 and st4.lines_cleared == 0, "no-room placement stayed on board")
	check(st4.legal_anchors().is_empty(), "no-room stuck has no legal anchors")
	check(st4.rewind(), "rewind from no-room stuck")
	check(st4.stuck == false and st4.queue_index == 0 and int(st4.board[0]) == 0, "rewind restores no-room board")
	check(st4.legal_anchors().size() == 16, "legal sockets return after rewind")
	# A stuck state can be reset.
	var _r5: Dictionary = st4.place(0)
	check(st4.stuck, "stuck again")
	st4.reset_scene()
	check(st4.board == st4._zeros() and st4.queue_index == 0 and not st4.stuck and st4.moves == 0, "reset recovers stuck state")
	check(not st4.history.is_empty() == false, "reset clears history after stuck")


func _test_hints_and_deviation() -> void:
	# Fresh board hints always follow the proof.
	for g in range(24):
		var st = MosaicState.new()
		st.start_level(g / 4, g % 4)
		var h: Dictionary = st.find_hint()
		check(str(h["source"]) == "solution", "fresh hint uses proof %d" % g)
		check(int(h["anchor"]) == int(st._solution[0]), "fresh hint anchor proof %d" % g)
		check(st.can_place(int(h["anchor"])), "fresh hint legal %d" % g)
	# A legal deviation switches to the deterministic greedy hint.
	var dev = MosaicState.new()
	var alt_level := -1
	var alt_anchor := -1
	for g in range(24):
		var st2 = MosaicState.new()
		st2.start_level(g / 4, g % 4)
		var proof0 := int(st2._solution[0])
		for a in range(64):
			if a != proof0 and st2.can_place(a):
				alt_level = g
				alt_anchor = a
				break
		if alt_level >= 0:
			break
	check(alt_level >= 0 and alt_anchor >= 0, "found legal deviation from proof")
	if alt_level >= 0:
		dev.start_level(alt_level / 4, alt_level % 4)
		var proof_first := int(dev._solution[0])
		check(dev._matches_proof(), "fresh matches proof")
		var res: Dictionary = dev.place(alt_anchor)
		check(str(res["result"]) in ["placed", "stuck"], "deviation placement legal")
		check(not dev._matches_proof(), "deviation no longer matches proof")
		if not dev.stuck:
			var h2: Dictionary = dev.find_hint()
			check(str(h2["source"]) == "greedy", "deviation hint falls back to greedy")
			var ha := int(h2["anchor"])
			check(ha >= 0 and dev.can_place(ha), "greedy hint is legal")
			# Following greedy hints remains legal for a few steps.
			for _k in range(3):
				if dev.level_complete or dev.stuck:
					break
				var hh: Dictionary = dev.find_hint()
				var aa := int(hh["anchor"])
				check(aa >= 0 and dev.can_place(aa), "greedy chain legal")
				if aa < 0:
					break
				dev.place(aa)
	# Hints never point at an illegal cell across every level at a few proof prefixes.
	for g in range(24):
		var st3 = MosaicState.new()
		st3.start_level(g / 4, g % 4)
		var steps := 0
		while not st3.level_complete and steps < 40:
			var h3: Dictionary = st3.find_hint()
			var a3 := int(h3["anchor"])
			check(a3 >= 0 and st3.can_place(a3), "hint always legal level %d step %d" % [g, steps])
			if a3 < 0:
				break
			var rr: Dictionary = st3.place(a3)
			check(str(rr["result"]) != "invalid", "hint placement never invalid %d" % g)
			steps += 1
		check(st3.level_complete, "hint path finishes level %d" % g)
	# Empty queue edge cases on a crafted complete state.
	var st4 = MosaicState.new()
	_setup_custom(st4, [], 1)
	st4.queue_index = 0
	var hempty: Dictionary = st4.find_hint()
	check(int(hempty["anchor"]) == -1 and str(hempty["source"]) == "none", "empty queue has no hint")
	check(st4.current_piece().is_empty() and st4.preview_pieces(3).is_empty(), "empty queue previews empty")
	check(st4.legal_anchors().is_empty() and not st4.can_place(0), "empty queue has no legal anchors")


func _play_proof(st: MosaicState) -> int:
	var sol: Array = st._solution
	var used := 0
	for k in range(sol.size()):
		if st.level_complete:
			break
		if not st.can_place(int(sol[k])):
			return -1
		var r: Dictionary = st.place(int(sol[k]))
		used += 1
		if str(r["result"]) != "placed" and str(r["result"]) != "level_complete":
			return -1
		if st.level_complete:
			check(str(r["result"]) == "level_complete", "proof last move reports level_complete")
			break
	return used


func _test_all_levels_proof_and_hint_playthrough() -> void:
	var prev_target := 0
	var prev_pieces := 0
	var total_removed := 0
	for g in range(24):
		var st = MosaicState.new()
		st.start_level(g / 4, g % 4)
		var lv: Dictionary = st.current_level()
		var ci: int = g / 4
		check(st.target_lines == [3, 4, 5, 6, 7, 8][ci], "level target %d" % (g + 1))
		check(st.target_lines >= prev_target and st.total_shards() >= prev_pieces, "difficulty non-decreasing %d" % (g + 1))
		prev_target = st.target_lines
		prev_pieces = st.total_shards()
		var sol: Array = lv["sol"]
		var pieces: Array = lv["pieces"]
		var used := -1
		for k in range(sol.size()):
			if st.level_complete:
				break
			var anchor := int(sol[k])
			var sid := str(pieces[k][0])
			var cells: Array = st.cells_for(sid, anchor)
			if cells.is_empty() or not st.can_place(anchor):
				check(false, "proof anchor legal level %d step %d" % [g + 1, k])
				used = -1
				break
			var before_lines: int = st.lines_cleared
			var res: Dictionary = st.place(anchor)
			if str(res["result"]) == "placed" or str(res["result"]) == "level_complete":
				pass
			else:
				check(false, "proof placement result level %d step %d" % [g + 1, k])
				used = -1
				break
			if st.level_complete:
				used = k + 1
				check(str(res["result"]) == "level_complete", "final proof result level %d" % (g + 1))
				check(before_lines < st.target_lines, "target reached only now level %d" % (g + 1))
				check(st.lines_cleared == st.target_lines, "bands equal target level %d" % (g + 1))
				check(st.lines_cleared - before_lines < 8, "band batch sane level %d" % (g + 1))
		check(used >= 1 and used <= pieces.size(), "proof solves level %d within its shards" % (g + 1))
		check(st.level_complete and st.lines_cleared == st.target_lines and not st.stuck, "level %d complete and not stuck" % (g + 1))
		check(st.moves == used and st.total_moves == used, "level %d move counts" % (g + 1))
		check(st.combo >= 1 and st.score > 0 and st.total_score == st.score, "level %d positive score" % (g + 1))
		check(st.find_hint()["source"] == "complete" and int(st.find_hint()["anchor"]) == -1, "completed level %d has no hint" % (g + 1))
		check(str(st.place(0)["result"]) == "complete", "completed level %d ignores taps" % (g + 1))
		check(not st.rewind(), "completed level %d refuses rewind" % (g + 1))
		check(st.advance_after_choice() == "invalid", "completed level %d refuses choice advance" % (g + 1))
		# Replay the same panel using only free hints.
		var sh = MosaicState.new()
		sh.start_level(g / 4, g % 4)
		var steps := 0
		while not sh.level_complete and steps < 40:
			var h: Dictionary = sh.find_hint()
			if str(h["source"]) != "solution":
				check(false, "hint source solution level %d step %d" % [g + 1, steps])
			var a := int(h["anchor"])
			if a < 0 or not sh.can_place(a):
				check(false, "hint path legal level %d step %d" % [g + 1, steps])
				break
			if a != int(sh._solution[steps]):
				check(false, "hint follows stored proof level %d step %d" % [g + 1, steps])
			var r2: Dictionary = sh.place(a)
			if steps == used - 1:
				check(str(r2["result"]) == "level_complete", "hint last step is completion level %d" % (g + 1))
			steps += 1
		check(sh.level_complete and steps == used, "hint replay matches proof length level %d" % (g + 1))
		total_removed += 1
	check(total_removed == 24, "all 24 levels solved by proof and hint replay")
	# Increasing chapter starts.
	for ci in range(1, 6):
		var a: Dictionary = Data.level(ci - 1, 3)
		var b: Dictionary = Data.level(ci, 0)
		check(int(b["target"]) > int(a["target"]), "chapter %d target rises" % ci)
		check(b["pieces"].size() > a["pieces"].size(), "chapter %d shard count rises" % ci)
	check(Data.level(4, 1)["cast"] == ["iris", "orin"], "orin joins at panel 18")
	check(Data.level(0, 0)["cast"] == ["iris", "bram"], "first panel cast iris and bram")


func _test_chapter_progression_and_endings() -> void:
	var st = MosaicState.new()
	check(st.choose("open") == "invalid", "cannot choose at fresh state")
	check(st.choose("bogus") == "invalid", "bogus choice rejected before chapter end")
	# Solve chapter 1 organically, panel by panel, through proof anchors.
	for li in range(4):
		check(st.chapter_index == 0 and st.level_index == li, "chapter 1 panel %d position" % li)
		check(st.level_complete == false and st.chapter_complete == false, "panel %d starts open" % li)
		var used := _play_proof(st)
		check(used > 0 and st.level_complete, "panel %d solved" % li)
		var ended: bool = st.advance_level()
		if li < 3:
			check(not ended and st.level_index == li + 1 and not st.chapter_complete, "panel %d advances within chapter" % li)
			check(st.moves == 0 and st.board == st._zeros(), "panel %d next fresh" % li)
		else:
			check(ended and st.chapter_complete and st.level_index == 3, "panel 4 closes chapter")
	check(st.choose("bogus") == "invalid", "bogus choice after chapter end")
	check(st.choose("open") == "chosen", "open choice accepted")
	check(st.choice_made() and st.choices == ["open"] and st.open_count() == 1, "choice recorded")
	check(st.choose("seal") == "invalid", "second choice in same chapter rejected")
	check(st.advance_after_choice() == "next_chapter", "advance to chapter 2")
	check(st.chapter_index == 1 and st.level_index == 0 and not st.chapter_complete and not st.level_complete, "chapter 2 starts fresh")
	check(st.moves == 0 and st.board == st._zeros() and st.lines_cleared == 0, "chapter 2 board fresh")
	check(st.total_score > 0 and st.total_moves > 0, "totals carry across chapters")
	# Fourth panel unlock condition: advance_level cannot skip completion.
	check(not st.advance_level(), "cannot advance unsolved panel")
	st.level_complete = true
	check(not st.advance_level() and st.level_index == 1, "first panel advances after completion")
	# Opening count boundary tests via scripted chapter completion.
	var patterns := [
		[["open", "open", "seal", "open", "open", "seal"], "open", 4],
		[["seal", "open", "open", "open", "open", "seal"], "open", 4],
		[["open", "open", "open", "seal", "seal", "seal"], "seal", 3],
		[["seal", "seal", "seal", "seal", "seal", "seal"], "seal", 0],
		[["open", "open", "open", "open", "open", "open"], "open", 6],
		[["open", "seal", "open", "seal", "open", "seal"], "seal", 3],
	]
	for pat in patterns:
		var s = MosaicState.new()
		s.start_new_game()
		for ci in range(6):
			check(s.chapter_index == ci, "pattern at chapter %d" % ci)
			# Complete chapter legitimately by marking the final panel solved after playing proof.
			s.start_level(ci, 3)
			var u := _play_proof(s)
			check(u > 0 and s.level_complete, "chapter %d final panel solvable" % ci)
			check(s.advance_level(), "chapter %d closes" % ci)
			check(s.chapter_complete, "chapter %d pending choice" % ci)
			var got: String = s.choose(str(pat[0][ci]))
			if ci < 5:
				check(got == "chosen", "chapter %d choice recorded" % ci)
				check(s.advance_after_choice() == "next_chapter", "chapter %d advances" % ci)
			else:
				var expect_end := str(pat[1])
				check(got == expect_end, "chapter 6 triggers %s" % expect_end)
				check(s.ending == expect_end and s.is_finished(), "ending is %s" % expect_end)
				check(s.open_count() == int(pat[2]), "open count %d" % int(pat[2]))
				check(s.advance_after_choice() == "ending", "ending remains terminal")
		check(s.choose("open") == "invalid" and s.choose("seal") == "invalid", "no choice after ending")
		check(s.advance_level() == false, "cannot advance after ending")
		check(s.rewind() == false and not s.can_place(0), "ending state frozen")
	# New game resets choices and ending but keeps total stats reset.
	var g = MosaicState.new()
	g.start_new_game()
	for ci in range(6):
		g.chapter_complete = true
		g.choose("open")
		g.advance_after_choice()
	check(g.ending == "open", "scripted ending reached")
	g.start_new_game()
	check(g.ending == "" and g.choices == [] and g.chapter_index == 0 and g.level_index == 0, "new game clears ending")
	check(g.total_score == 0 and g.total_moves == 0 and g.hints_used == 0 and not g.is_finished(), "new game clears totals")


func _test_save_load_and_corruption() -> void:
	# Mid-panel save/load (after two proof moves of level 10).
	var st = MosaicState.new()
	st.start_level(2, 1)
	var sol: Array = st.current_level()["sol"]
	st.place(int(sol[0]))
	st.place(int(sol[1]))
	st.hints_used = 2
	var snap: Dictionary = st.serialize()
	check(snap["board"].size() == 64 and int(snap["queue_index"]) == 2, "mid-panel snapshot")
	var re = MosaicState.new()
	check(re.load_dict(snap), "load accepts mid-panel save")
	check(re.chapter_index == 2 and re.level_index == 1, "load restores chapter and level")
	check(re.board == st.board and re.queue_index == 2, "load restores board and queue")
	check(re.lines_cleared == st.lines_cleared and re.score == st.score and re.combo == st.combo, "load restores metrics")
	check(re.moves == st.moves and re.total_moves == st.total_moves and re.hints_used == 2, "load restores move counters")
	check(not re.level_complete and not re.stuck, "loaded mid-panel open")
	check(re.find_hint()["source"] == "solution" and int(re.find_hint()["anchor"]) == int(sol[2]), "loaded panel matches proof for hints")
	var steps := 2
	while not re.level_complete and steps < 40:
		var a := int(re.find_hint()["anchor"])
		check(a >= 0 and re.can_place(a), "loaded panel hint legal")
		if a < 0:
			break
		re.place(a)
		steps += 1
	check(re.level_complete and re.lines_cleared == re.target_lines, "loaded panel finishes through hints")
	# Completed panel save/load.
	var done = MosaicState.new()
	done.start_level(0, 0)
	_play_proof(done)
	var dr = MosaicState.new()
	dr.load_dict(done.serialize())
	check(dr.level_complete and dr.lines_cleared == dr.target_lines and dr.score == done.score, "completed panel restored")
	check(dr.moves == done.moves and dr.total_moves == done.total_moves, "completed counters restored")
	check(dr.find_hint()["source"] == "complete", "completed loaded panel has no hint")
	# Pending chapter choice save/load.
	var ch = MosaicState.new()
	ch.start_new_game()
	ch.start_level(0, 3)
	_play_proof(ch)
	check(ch.advance_level() and ch.chapter_complete, "chapter pending choice prepared")
	ch.choose("open")
	var cr = MosaicState.new()
	cr.load_dict(ch.serialize())
	check(cr.chapter_complete and cr.choice_made() and cr.choices == ["open"], "pending choice restored")
	check(cr.chapter_index == 0 and cr.level_index == 3 and cr.level_complete, "pending choice rebuilds final panel")
	check(cr.advance_after_choice() == "next_chapter" and cr.chapter_index == 1, "loaded pending choice advances")
	# Ending save/load.
	var e = MosaicState.new()
	e.start_new_game()
	for ci in range(6):
		e.chapter_complete = true
		e.choose("seal")
		e.advance_after_choice()
	check(e.ending == "seal" and e.is_finished(), "seal ending reached")
	var er = MosaicState.new()
	er.load_dict(e.serialize())
	check(er.ending == "seal" and er.is_finished(), "ending restored")
	check(er.chapter_index == 5 and er.choices == ["seal", "seal", "seal", "seal", "seal", "seal"], "ending choices restored")
	check(er.open_count() == 0 and er.advance_after_choice() == "ending", "loaded ending terminal")
	# Stuck save/load: queue exhausted before reaching the target.
	var stuck_st = MosaicState.new()
	stuck_st.start_level(0, 0)
	var ss: Dictionary = stuck_st.serialize()
	ss["queue_index"] = stuck_st.total_shards()
	ss["board"] = stuck_st._zeros()
	ss["lines_cleared"] = 0
	var sr = MosaicState.new()
	sr.load_dict(ss)
	check(sr.stuck and sr.stuck_reason == "out_of_shards" and sr.lines_cleared == 0, "spent-queue stuck state restored")
	check(sr.queue_index == sr.total_shards() and sr.moves == 0 and not sr.level_complete, "spent-queue stuck restored counts")
	sr.reset_scene()
	check(sr.board == sr._zeros() and sr.queue_index == 0 and not sr.stuck and sr.moves == 0, "spent-queue stuck load can be reset")
	check(sr.find_hint()["source"] == "solution", "reset loaded panel offers proof hint")
	# Stuck save/load: no room for the next real shard on a nearly full board.
	var live = MosaicState.new()
	live.start_level(0, 0)
	var next_piece: Array = live._pieces[1]
	check(Data.shape_cells(str(next_piece[0])).size() >= 3, "second shard has at least three cells")
	var nr: Dictionary = live.serialize()
	var near: Array = []
	for i in range(64):
		near.append(1)
	for rr2 in range(8):
		for cc2 in [rr2, (rr2 + 3) % 8]:
			near[rr2 * 8 + cc2] = 0
	nr["board"] = near
	nr["queue_index"] = 1
	nr["lines_cleared"] = 0
	nr["moves"] = 1
	var sroom = MosaicState.new()
	sroom.load_dict(nr)
	check(sroom.stuck and sroom.stuck_reason == "no_room", "loaded nearly-full board is stuck with no room")
	check(sroom.queue_index == 1 and sroom.moves == 1 and not sroom.level_complete, "no-room load restores queue and moves")
	check(sroom.legal_anchors().is_empty() and not sroom.can_place(0), "no-room loaded state has no legal placement")
	check(sroom.find_hint()["source"] == "none" and int(sroom.find_hint()["anchor"]) == -1, "no-room loaded state has no hint")
	sroom.reset_scene()
	check(sroom.board == sroom._zeros() and sroom.queue_index == 0 and not sroom.stuck, "no-room loaded state resets")
	check(sroom.legal_anchors().size() > 0 and sroom.find_hint()["source"] == "solution", "no-room reset restores playable state")
	# Invalid endings/choices sanitised.
	var bad = MosaicState.new()
	bad.load_dict({"chapter_index": 2, "level_index": 1, "ending": "explode", "choices": ["open", "hack", "seal"]})
	check(bad.ending == "" and bad.choices == ["open", "seal"], "bad ending and choices sanitised")
	# Corrupt board rebuilt to a fresh valid panel.
	var corrupt_payloads := [
		{},
		{"board": [1, 2, 3], "queue_index": 99, "lines_cleared": 99, "score": -5, "moves": "many"},
		{"board": ["x", "y", "z"], "chapter_index": 99, "level_index": -5},
		{"board": [], "turns": -12},
		{"chapter_index": "x", "level_index": 999, "lines_cleared": "none", "total_score": -50, "total_moves": -3, "hints_used": "a"},
		{"board": [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 9]},
	]
	for i in range(corrupt_payloads.size()):
		var b = MosaicState.new()
		var ok: bool = b.load_dict(corrupt_payloads[i])
		check(ok, "corrupt payload %d still returns true" % i)
		check(b.board.size() == 64 and MosaicState.is_valid_board(b.board), "corrupt payload %d valid board" % i)
		check(b.chapter_index >= 0 and b.chapter_index < 6 and b.level_index >= 0 and b.level_index < 4, "corrupt payload %d indices clamped" % i)
		check(b.queue_index >= 0 and b.queue_index <= b.total_shards(), "corrupt payload %d queue clamped" % i)
		check(b.lines_cleared >= 0 and b.lines_cleared <= b.target_lines, "corrupt payload %d lines clamped" % i)
		check(b.score >= 0 and b.moves >= 0 and b.total_score >= 0 and b.total_moves >= 0 and b.hints_used >= 0, "corrupt payload %d counters non-negative" % i)
		if not (corrupt_payloads[i] as Dictionary).has("board") or not MosaicState.is_valid_board((corrupt_payloads[i] as Dictionary).get("board", [])):
			check(b.board == b._zeros() and b.queue_index == 0 and b.lines_cleared == 0 and not b.level_complete, "corrupt payload %d rebuilt fresh" % i)
	check(MosaicState.new().load_dict("not a dict") == false, "non-dict load rejected")
	check(MosaicState.new().load_dict(123) == false, "int load rejected")
	check(MosaicState.new().load_dict(null) == false, "null load rejected")
	check(MosaicState.new().load_dict([]) == false, "array load rejected")
	# Queue index beyond the queue saturates safely.
	var over = MosaicState.new()
	over.start_level(0, 0)
	var over_snap: Dictionary = over.serialize()
	over_snap["queue_index"] = 999
	over_snap["board"] = over._zeros()
	over.load_dict(over_snap)
	check(over.queue_index <= over.total_shards(), "oversized queue clamps")
	check(over.level_complete or over.stuck or over.queue_index < over.total_shards(), "oversized queue gives coherent state")
	# Negative/over target lines clamp.
	var lines_st = MosaicState.new()
	lines_st.start_level(0, 0)
	var ls: Dictionary = lines_st.serialize()
	ls["lines_cleared"] = 999
	lines_st.load_dict(ls)
	check(lines_st.lines_cleared <= lines_st.target_lines and lines_st.level_complete, "over-target lines clamp and complete")


func _test_meta_state() -> void:
	check(MetaState.DEFAULT_SAVE_PATH == "user://salt_mosaic_save.json", "default save path namespaced")
	var path := "user://salt_mosaic_rules_test.json"
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var m = MetaState.new(path)
	check(m.save_path == path, "custom save path kept")
	check(m.get_setting("sound_on") == true and m.get_setting("reduce_motion") == false, "default settings")
	check(m.get_setting("high_contrast") == false and m.get_setting("large_text") == false, "default accessibility off")
	check(not m.has_progress() and m.seen_characters.is_empty() and m.endings_seen.is_empty(), "fresh meta empty")
	check(not m.has_ending("open") and not m.has_ending("bogus"), "fresh meta no endings")
	m.set_setting("reduce_motion", true)
	m.seen_howto = true
	var s0 = MosaicState.new()
	m.save_progress(s0)
	check(m.has_progress(), "progress stored")
	check(m.seen_characters.has("iris") and m.seen_characters.has("bram"), "chapter 1 cast marked seen")
	check(not m.seen_characters.has("sabine") and not m.seen_characters.has("orin"), "later cast hidden at chapter 1")
	s0.start_level(1, 0)
	m.save_progress(s0)
	check(m.seen_characters.has("sabine"), "sabine unlocked in chapter 2")
	check(not m.seen_characters.has("orin"), "orin still hidden in chapter 2")
	s0.start_level(4, 0)
	m.save_progress(s0)
	check(m.seen_characters.has("orin"), "orin unlocked in chapter 5")
	m.mark_character("iris")
	m.mark_character("bogus")
	check(m.seen_characters.count("iris") == 1 and not m.seen_characters.has("bogus"), "mark_character dedupes and validates")
	m.mark_ending("open")
	check(m.has_ending("open") and not m.has_ending("seal"), "ending marked")
	m.mark_ending("bogus")
	check(not m.has_ending("bogus") and m.endings_seen == ["open"], "unknown ending ignored")
	m.mark_ending("open")
	check(m.endings_seen.size() == 1, "ending marked once")
	# save_progress also records ending automatically.
	var end_state = MosaicState.new()
	end_state.start_new_game()
	end_state.ending = "seal"
	m.save_progress(end_state)
	check(m.has_ending("seal") and m.endings_seen.size() == 2, "save_progress records ending")
	var m2 = MetaState.new(path)
	check(not m2.has_progress(), "unloaded meta empty before load")
	m2.load_save()
	check(m2.get_setting("reduce_motion") == true and m2.get_setting("sound_on") == true, "setting persists")
	check(m2.seen_howto == true, "howto flag persists")
	check(m2.seen_characters == m.seen_characters, "cast persists")
	check(m2.endings_seen.size() == 2 and m2.has_ending("open") and m2.has_ending("seal"), "endings persist")
	check(m2.has_progress() and int(m2.load_progress()["ending"]) == 0, "progress persists")
	# load_progress returns a copy, not a live reference.
	var prog: Dictionary = m2.load_progress()
	prog["chapter_index"] = 5
	check(int(m2.load_progress()["chapter_index"]) == 0, "load_progress returns copy")
	check(m2.get_setting("bogus_key") == false, "unknown setting false")
	m2.set_setting("bogus_key", true)
	check(not m2.get_setting("bogus_key"), "unknown setting not added")
	m2.reset_all()
	var m3 = MetaState.new(path)
	m3.load_save()
	check(not m3.has_progress() and not m3.get_setting("reduce_motion") and not m3.seen_howto, "reset clears save")
	check(m3.seen_characters.is_empty() and m3.endings_seen.is_empty(), "reset clears meta collections")
	# Corrupt JSON file is ignored safely.
	var f = FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string("{not valid json")
		f.close()
	var m4 = MetaState.new(path)
	m4.load_save()
	check(not m4.has_progress() and m4.get_setting("sound_on") == true, "corrupt save falls back to defaults")
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
