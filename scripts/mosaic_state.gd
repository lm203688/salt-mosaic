extends RefCounted
## Pure, deterministic 8x8 block-mosaic rules for Hidden Ones: The Salt Mosaic.
## Fixed polyomino queues are placed on an 8x8 bed; every completed row and
## column is lifted as a "band". Reaching the level target restores the panel.
## Each level ships a proof solution used for a faithful hint when the board
## matches the proof; otherwise a deterministic pressure heuristic suggests a
## legal placement.

const Data = preload("res://scripts/data.gd")
const LevelData = preload("res://scripts/level_data.gd")

const SAVE_VERSION := 1
const GRID := 8
const CELLS := 64
const EMPTY := 0

var chapter_index := 0
var level_index := 0
var chapter_complete := false
var level_complete := false
var board: Array = []            # 64 ints: 0 empty, 1..7 color index + 1
var queue_index := 0
var target_lines := 3
var lines_cleared := 0
var score := 0
var total_score := 0
var combo := 0
var moves := 0
var total_moves := 0
var hints_used := 0
var choices: Array = []
var ending := ""
var stuck := false
var stuck_reason := ""
var last_result := ""
var last_anchor := -1
var last_lines := 0
var last_gain := 0
var last_cleared_rows: Array = []
var last_cleared_cols: Array = []
var last_cleared_cells: Array = []
var history: Array = []

var _level: Dictionary = {}
var _pieces: Array = []
var _solution: Array = []


func _init() -> void:
	start_new_game()


static func _zeros() -> Array:
	var a: Array = []
	a.resize(CELLS)
	a.fill(0)
	return a


static func is_valid_board(raw: Variant) -> bool:
	if not (raw is Array) or raw.size() != CELLS:
		return false
	for v in raw:
		if not (v is int or v is float):
			return false
		var iv := int(v)
		if iv < 0 or iv > Data.TILE_COLORS.size():
			return false
	return true


static func _to_int(raw: Variant, fallback: int) -> int:
	if raw is int or raw is float:
		return int(raw)
	if raw is String:
		var s: String = raw
		if s.is_valid_int():
			return s.to_int()
	return fallback


func cells_for(shape_id: String, anchor: int) -> Array:
	if anchor < 0 or anchor >= CELLS:
		return []
	var cells: Array = []
	var r0 := anchor / GRID
	var c0 := anchor % GRID
	for off in Data.shape_cells(shape_id):
		var r := r0 + int(off[0])
		var c := c0 + int(off[1])
		if r < 0 or r >= GRID or c < 0 or c >= GRID:
			return []
		cells.append(r * GRID + c)
	return cells


func current_piece() -> Array:
	if queue_index < 0 or queue_index >= _pieces.size():
		return []
	return _pieces[queue_index]


func preview_pieces(count: int = 3) -> Array:
	var out: Array = []
	for i in range(count):
		var k := queue_index + i
		if k < _pieces.size():
			out.append(_pieces[k])
	return out


func remaining_shards() -> int:
	return maxi(0, _pieces.size() - queue_index)


func total_shards() -> int:
	return _pieces.size()


func can_place(anchor: int) -> bool:
	if level_complete or chapter_complete or is_finished() or stuck:
		return false
	var piece := current_piece()
	if piece.is_empty():
		return false
	var cells := cells_for(str(piece[0]), anchor)
	if cells.is_empty():
		return false
	for idx in cells:
		if int(board[int(idx)]) != EMPTY:
			return false
	return true


func legal_anchors() -> Array:
	var out: Array = []
	if level_complete or chapter_complete or is_finished() or stuck:
		return out
	var piece := current_piece()
	if piece.is_empty():
		return out
	var shape_id := str(piece[0])
	for anchor in range(CELLS):
		var cells := cells_for(shape_id, anchor)
		if cells.is_empty():
			continue
		var ok := true
		for idx in cells:
			if int(board[int(idx)]) != EMPTY:
				ok = false
				break
		if ok:
			out.append(anchor)
	return out


func _clear_full_lines(arr: Array) -> Dictionary:
	var rows: Array = []
	var cols: Array = []
	for r in range(GRID):
		var full := true
		for c in range(GRID):
			if int(arr[r * GRID + c]) == EMPTY:
				full = false
				break
		if full:
			rows.append(r)
	for c in range(GRID):
		var full := true
		for r in range(GRID):
			if int(arr[r * GRID + c]) == EMPTY:
				full = false
				break
		if full:
			cols.append(c)
	var cleared: Array = []
	for r in rows:
		for c in range(GRID):
			cleared.append(int(r) * GRID + c)
	for c in cols:
		for r in range(GRID):
			var idx := int(r) * GRID + int(c)
			if not cleared.has(idx):
				cleared.append(idx)
	for idx in cleared:
		arr[int(idx)] = EMPTY
	return {"rows": rows, "cols": cols, "cells": cleared, "lines": rows.size() + cols.size()}


func _apply_piece_on_array(arr: Array, shape_id: String, color_value: int, anchor: int) -> Dictionary:
	var cells := cells_for(shape_id, anchor)
	if cells.is_empty():
		return {"ok": false, "lines": 0, "rows": [], "cols": [], "cells": []}
	for idx in cells:
		if int(arr[int(idx)]) != EMPTY:
			return {"ok": false, "lines": 0, "rows": [], "cols": [], "cells": []}
	for idx in cells:
		arr[int(idx)] = color_value
	var cleared := _clear_full_lines(arr)
	cleared["ok"] = true
	return cleared


func _snapshot() -> Dictionary:
	return {
		"board": board.duplicate(),
		"queue_index": queue_index,
		"lines_cleared": lines_cleared,
		"score": score,
		"total_score": total_score,
		"combo": combo,
		"moves": moves,
		"total_moves": total_moves,
		"stuck": stuck,
		"stuck_reason": stuck_reason,
	}


func _restore_snapshot(s: Dictionary) -> void:
	board = s["board"].duplicate()
	queue_index = int(s["queue_index"])
	lines_cleared = int(s["lines_cleared"])
	score = int(s["score"])
	total_score = int(s["total_score"])
	combo = int(s["combo"])
	moves = int(s["moves"])
	total_moves = int(s["total_moves"])
	stuck = bool(s["stuck"])
	stuck_reason = str(s["stuck_reason"])
	last_cleared_rows = []
	last_cleared_cols = []
	last_cleared_cells = []
	last_lines = 0
	last_gain = 0


func place(anchor: int) -> Dictionary:
	if level_complete or chapter_complete or is_finished():
		return {"result": "complete"}
	if stuck:
		return {"result": "stuck"}
	if not can_place(anchor):
		return {"result": "invalid"}
	var piece := current_piece()
	var shape_id := str(piece[0])
	var color_value := int(piece[1]) + 1
	var cells := cells_for(shape_id, anchor)
	history.append(_snapshot())
	for idx in cells:
		board[int(idx)] = color_value
	var res := _clear_full_lines(board)
	last_cleared_rows = res["rows"]
	last_cleared_cols = res["cols"]
	last_cleared_cells = res["cells"]
	last_lines = int(res["lines"])
	last_anchor = anchor
	moves += 1
	total_moves += 1
	if last_lines > 0:
		combo += 1
		last_gain = cells.size() * 10 + last_lines * 100 * combo
	else:
		combo = 0
		last_gain = cells.size() * 10
	score += last_gain
	total_score += last_gain
	lines_cleared += last_lines
	if lines_cleared >= target_lines:
		level_complete = true
		stuck = false
		last_result = "level_complete"
		return {
			"result": "level_complete",
			"anchor": anchor,
			"lines": last_lines,
			"cleared_cells": last_cleared_cells.duplicate(),
			"rows": last_cleared_rows.duplicate(),
			"cols": last_cleared_cols.duplicate(),
			"combo": combo,
			"gain": last_gain,
		}
	queue_index += 1
	if queue_index >= _pieces.size():
		stuck = true
		stuck_reason = "out_of_shards"
		last_result = "stuck"
		return {
			"result": "stuck",
			"reason": stuck_reason,
			"anchor": anchor,
			"lines": last_lines,
			"cleared_cells": last_cleared_cells.duplicate(),
			"rows": last_cleared_rows.duplicate(),
			"cols": last_cleared_cols.duplicate(),
			"combo": combo,
			"gain": last_gain,
		}
	if legal_anchors().is_empty():
		stuck = true
		stuck_reason = "no_room"
		last_result = "stuck"
		return {
			"result": "stuck",
			"reason": stuck_reason,
			"anchor": anchor,
			"lines": last_lines,
			"cleared_cells": last_cleared_cells.duplicate(),
			"rows": last_cleared_rows.duplicate(),
			"cols": last_cleared_cols.duplicate(),
			"combo": combo,
			"gain": last_gain,
		}
	last_result = "placed"
	return {
		"result": "placed",
		"anchor": anchor,
		"lines": last_lines,
		"cleared_cells": last_cleared_cells.duplicate(),
		"rows": last_cleared_rows.duplicate(),
		"cols": last_cleared_cols.duplicate(),
		"combo": combo,
		"gain": last_gain,
	}


func rewind() -> bool:
	if level_complete or chapter_complete or is_finished():
		return false
	if history.is_empty():
		return false
	var s: Dictionary = history.pop_back()
	_restore_snapshot(s)
	last_result = "rewound"
	last_anchor = -1
	return true


func reset_scene() -> void:
	if level_complete or chapter_complete or is_finished():
		return
	total_score = maxi(0, total_score - score)
	total_moves = maxi(0, total_moves - moves)
	board = _zeros()
	queue_index = 0
	lines_cleared = 0
	score = 0
	combo = 0
	moves = 0
	stuck = false
	stuck_reason = ""
	history.clear()
	last_cleared_rows = []
	last_cleared_cols = []
	last_cleared_cells = []
	last_lines = 0
	last_gain = 0
	last_anchor = -1
	last_result = "reset"


func _pressure(arr: Array) -> int:
	var total := 0
	for r in range(GRID):
		var n := 0
		for c in range(GRID):
			if int(arr[r * GRID + c]) != EMPTY:
				n += 1
		if n < GRID:
			total += n * n * n
	for c in range(GRID):
		var n := 0
		for r in range(GRID):
			if int(arr[r * GRID + c]) != EMPTY:
				n += 1
		if n < GRID:
			total += n * n * n
	return total


func _matches_proof() -> bool:
	if queue_index <= 0:
		return board == _zeros()
	if queue_index > _solution.size() or queue_index > _pieces.size():
		return false
	var rb := _zeros()
	for k in range(queue_index):
		var p: Array = _pieces[k]
		var anchor := int(_solution[k])
		var res := _apply_piece_on_array(rb, str(p[0]), int(p[1]) + 1, anchor)
		if not bool(res.get("ok", false)):
			return false
	return rb == board


func find_hint() -> Dictionary:
	if level_complete or chapter_complete or is_finished():
		return {"anchor": -1, "source": "complete"}
	if queue_index >= _solution.size() or queue_index >= _pieces.size():
		return {"anchor": -1, "source": "none"}
	if _matches_proof() and can_place(int(_solution[queue_index])):
		return {"anchor": int(_solution[queue_index]), "source": "solution"}
	var best_anchor := -1
	var best_score := -999999999
	var piece := current_piece()
	if piece.is_empty():
		return {"anchor": -1, "source": "none"}
	var shape_id := str(piece[0])
	var color_value := int(piece[1]) + 1
	for anchor in range(CELLS):
		var cells := cells_for(shape_id, anchor)
		if cells.is_empty():
			continue
		var ok := true
		for idx in cells:
			if int(board[int(idx)]) != EMPTY:
				ok = false
				break
		if not ok:
			continue
		var temp := board.duplicate()
		for idx in cells:
			temp[int(idx)] = color_value
		var res := _clear_full_lines(temp)
		var sc := int(res["lines"]) * 5000 + _pressure(temp) * 2
		if sc > best_score:
			best_score = sc
			best_anchor = anchor
	if best_anchor < 0:
		return {"anchor": -1, "source": "none"}
	return {"anchor": best_anchor, "source": "greedy"}


func goal_progress_text() -> String:
	return "BANDS %d / %d  ·  SHARDS %d / %d  ·  COMBO x%d" % [
		lines_cleared, target_lines, moves, _pieces.size(), combo,
	]


func current_chapter() -> Dictionary:
	return Data.chapter(chapter_index)


func current_level() -> Dictionary:
	return Data.level(chapter_index, level_index)


func current_level_number() -> int:
	return chapter_index * Data.LEVELS_PER_CHAPTER + level_index + 1


func total_levels() -> int:
	return Data.CHAPTERS.size() * Data.LEVELS_PER_CHAPTER


func is_last_chapter() -> bool:
	return chapter_index >= Data.CHAPTERS.size() - 1


func is_finished() -> bool:
	return ending != ""


func start_new_game() -> void:
	chapter_index = 0
	level_index = 0
	chapter_complete = false
	level_complete = false
	choices = []
	ending = ""
	total_score = 0
	total_moves = 0
	hints_used = 0
	start_level(0, 0)


func start_chapter(index: int) -> void:
	chapter_index = clampi(index, 0, Data.CHAPTERS.size() - 1)
	level_index = 0
	chapter_complete = false
	level_complete = false
	start_level(chapter_index, 0)


func start_level(ci: int, li: int, _unused: int = 0) -> void:
	chapter_index = clampi(ci, 0, Data.CHAPTERS.size() - 1)
	level_index = clampi(li, 0, Data.LEVELS_PER_CHAPTER - 1)
	level_complete = false
	chapter_complete = false
	stuck = false
	stuck_reason = ""
	last_result = ""
	last_anchor = -1
	last_lines = 0
	last_gain = 0
	last_cleared_rows = []
	last_cleared_cols = []
	last_cleared_cells = []
	history.clear()
	_level = Data.level(chapter_index, level_index)
	target_lines = int(_level["target"])
	_pieces = _level["pieces"]
	_solution = _level["sol"]
	board = _zeros()
	queue_index = 0
	lines_cleared = 0
	score = 0
	combo = 0
	moves = 0


func advance_level() -> bool:
	if not level_complete:
		return false
	if level_index >= Data.LEVELS_PER_CHAPTER - 1:
		chapter_complete = true
		level_complete = false
		stuck = false
		return true
	level_index += 1
	start_level(chapter_index, level_index)
	return false


func choice_made() -> bool:
	return choices.size() > chapter_index


func choose(choice_id: String) -> String:
	if not chapter_complete or choice_made():
		return "invalid"
	if choice_id != "open" and choice_id != "seal":
		return "invalid"
	choices.append(choice_id)
	if is_last_chapter():
		ending = "open" if open_count() >= Data.OPEN_NEEDED else "seal"
		return ending
	return "chosen"


func open_count() -> int:
	var n := 0
	for c in choices:
		if str(c) == "open":
			n += 1
	return n


func advance_after_choice() -> String:
	if ending != "":
		return "ending"
	if not chapter_complete or not choice_made():
		return "invalid"
	chapter_index += 1
	chapter_complete = false
	level_complete = false
	level_index = 0
	start_level(chapter_index, 0)
	return "next_chapter"


func serialize() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"chapter_index": chapter_index,
		"level_index": level_index,
		"chapter_complete": chapter_complete,
		"level_complete": level_complete,
		"board": board.duplicate(),
		"queue_index": queue_index,
		"lines_cleared": lines_cleared,
		"score": score,
		"combo": combo,
		"moves": moves,
		"total_score": total_score,
		"total_moves": total_moves,
		"hints_used": hints_used,
		"choices": choices.duplicate(),
		"ending": ending,
	}


func load_dict(raw: Variant) -> bool:
	if not (raw is Dictionary):
		return false
	var d: Dictionary = raw
	chapter_index = clampi(_to_int(d.get("chapter_index", 0), 0), 0, Data.CHAPTERS.size() - 1)
	level_index = clampi(_to_int(d.get("level_index", 0), 0), 0, Data.LEVELS_PER_CHAPTER - 1)
	ending = str(d.get("ending", ""))
	if ending != "" and not Data.ENDINGS.has(ending):
		ending = ""
	choices = []
	var raw_choices: Variant = d.get("choices", [])
	if raw_choices is Array:
		for c in raw_choices:
			if str(c) == "open" or str(c) == "seal":
				choices.append(str(c))
	if choices.size() > chapter_index + 1:
		choices.resize(chapter_index + 1)
	total_score = maxi(0, _to_int(d.get("total_score", 0), 0))
	total_moves = maxi(0, _to_int(d.get("total_moves", 0), 0))
	hints_used = maxi(0, _to_int(d.get("hints_used", 0), 0))
	start_level(chapter_index, level_index)
	var raw_board: Variant = d.get("board", [])
	if is_valid_board(raw_board):
		for i in range(CELLS):
			board[i] = int(raw_board[i])
		queue_index = clampi(_to_int(d.get("queue_index", 0), 0), 0, _pieces.size())
		lines_cleared = clampi(_to_int(d.get("lines_cleared", 0), 0), 0, target_lines)
		score = maxi(0, _to_int(d.get("score", 0), 0))
		combo = maxi(0, _to_int(d.get("combo", 0), 0))
		moves = maxi(0, _to_int(d.get("moves", 0), 0))
		level_complete = lines_cleared >= target_lines
		if level_complete:
			queue_index = mini(queue_index, _pieces.size())
			stuck = false
		elif queue_index < _pieces.size():
			stuck = legal_anchors().is_empty()
			stuck_reason = "no_room" if stuck else ""
		else:
			stuck = true
			stuck_reason = "out_of_shards"
		last_result = "level_complete" if level_complete else ""
	else:
		board = _zeros()
		queue_index = 0
		lines_cleared = 0
		score = 0
		combo = 0
		moves = 0
		level_complete = false
		stuck = false
	chapter_complete = bool(d.get("chapter_complete", false))
	if chapter_complete:
		start_level(chapter_index, Data.LEVELS_PER_CHAPTER - 1)
		chapter_complete = true
		level_complete = true
		board = _zeros()
		lines_cleared = target_lines
		queue_index = _pieces.size()
		stuck = false
	history.clear()
	return true
