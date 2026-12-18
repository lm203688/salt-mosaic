extends Control
## Interactive 8x8 mosaic bed: recessed sockets, bevelled glass tesserae,
## line-clear flashes, particle showers, ghost preview and proof hints.

signal cell_clicked(anchor: int)

const Data = preload("res://scripts/data.gd")

var state: RefCounted = null
var anim_time := 0.0
var reduce_motion := false
var high_contrast := false
var accent := Color(0.94, 0.78, 0.48)
var tint := Color(0.14, 0.27, 0.37)
var hover_anchor := -1
var hint_anchor := -1
var flash_age := 99.0
var flash_rows: Array = []
var flash_cols: Array = []
var deny_time := 0.0
var pop_anims: Array = []
var particles: Array = []
var last_combo := 0
var last_lines := 0
var _last_touch_ms := -1000


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = false


func set_chapter(ci: int) -> void:
	var ch: Dictionary = Data.chapter(ci)
	accent = ch["accent"]
	tint = ch["tint"]
	queue_redraw()


func _process(delta: float) -> void:
	if not reduce_motion:
		anim_time += delta
	flash_age += delta
	deny_time = maxf(0.0, deny_time - delta)
	for i in range(pop_anims.size() - 1, -1, -1):
		pop_anims[i]["age"] = float(pop_anims[i]["age"]) + delta
		if float(pop_anims[i]["age"]) > 0.38:
			pop_anims.remove_at(i)
	for i in range(particles.size() - 1, -1, -1):
		var p: Dictionary = particles[i]
		p["life"] = float(p["life"]) - delta
		if float(p["life"]) <= 0.0:
			particles.remove_at(i)
			continue
		var vel: Vector2 = p["vel"]
		vel.y += 150.0 * delta
		vel.x *= 0.992
		p["vel"] = vel
		p["pos"] = p["pos"] + vel * delta
		p["rot"] = float(p["rot"]) + float(p["spin"]) * delta
	queue_redraw()


func _border() -> float:
	return clampf(size.x * 0.026, 6.5, 12.0)


func inner_rect() -> Rect2:
	var b := _border()
	return Rect2(b, b, size.x - b * 2.0, size.y - b * 2.0)


func cell_size() -> float:
	return inner_rect().size.x / 8.0


func cell_rect(idx: int) -> Rect2:
	var r := idx / 8
	var c := idx % 8
	var ir := inner_rect()
	var cs := ir.size.x / 8.0
	return Rect2(ir.position.x + c * cs, ir.position.y + r * cs, cs, cs)


func cell_center(idx: int) -> Vector2:
	return cell_rect(idx).get_center()


func anchor_from_pos(pos: Vector2) -> int:
	var ir := inner_rect()
	if not ir.has_point(pos):
		return -1
	var cs := ir.size.x / 8.0
	var c := int(floor((pos.x - ir.position.x) / cs))
	var r := int(floor((pos.y - ir.position.y) / cs))
	if r < 0 or r >= 8 or c < 0 or c >= 8:
		return -1
	return r * 8 + c


func _gui_input(event: InputEvent) -> void:
	if state == null:
		return
	if event is InputEventMouseMotion:
		var a := anchor_from_pos(event.position)
		if a != hover_anchor:
			hover_anchor = a
			queue_redraw()
	elif event is InputEventScreenTouch:
		if event.pressed:
			_last_touch_ms = Time.get_ticks_msec()
			var a2 := anchor_from_pos(event.position)
			if a2 >= 0:
				cell_clicked.emit(a2)
				accept_event()
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			if Time.get_ticks_msec() - _last_touch_ms < 180:
				return
			var a3 := anchor_from_pos(event.position)
			if a3 >= 0:
				cell_clicked.emit(a3)
				accept_event()


func play_deny() -> void:
	deny_time = 0.22
	queue_redraw()


func play_result(res: Dictionary, placed_cells: Array, color_idx: int) -> void:
	for idx in placed_cells:
		pop_anims.append({"idx": int(idx), "age": 0.0, "color_idx": color_idx})
	var lines := int(res.get("lines", 0))
	if lines > 0:
		flash_age = 0.0
		flash_rows = res.get("rows", []).duplicate()
		flash_cols = res.get("cols", []).duplicate()
		last_combo = int(res.get("combo", 0))
		last_lines = lines
		var cleared: Array = res.get("cleared_cells", [])
		var per_cell := 2 if reduce_motion else 4
		for idx in cleared:
			for k in range(per_cell):
				var ang := float((idx * 13 + k * 71) % 360) * PI / 180.0
				var speed := 28.0 + float((idx * 7 + k * 11) % 46)
				var base_col: Color = Data.TILE_COLORS[(idx + k + color_idx) % Data.TILE_COLORS.size()]
				particles.append({
					"pos": cell_center(int(idx)) + Vector2(float((k % 3) - 1) * 3.0, float((k % 2) - 0.5) * 3.0),
					"vel": Vector2(cos(ang), sin(ang) - 0.4) * speed,
					"life": 0.55 + 0.04 * (k % 3),
					"max": 0.55 + 0.04 * (k % 3),
					"color": base_col.lightened(0.16),
					"size": 2.4 + float((idx + k) % 3) * 0.8,
					"rot": ang,
					"spin": -2.4 + float((idx + k) % 5) * 1.1,
				})
	else:
		last_lines = 0
		last_combo = 0
	queue_redraw()


func play_hint(anchor: int) -> void:
	hint_anchor = anchor
	queue_redraw()


func clear_hint() -> void:
	hint_anchor = -1


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w < 20.0 or h < 20.0 or state == null:
		return
	var b := _border()
	# Outer drop shadow and brass/stone frame.
	draw_rect(Rect2(2.0, 4.0, w - 4.0, h - 2.0), Color(0.0, 0.0, 0.0, 0.42))
	draw_rect(Rect2(0, 0, w, h), Color(0.092, 0.075, 0.056, 0.99))
	draw_rect(Rect2(3.0, 3.0, w - 6.0, h - 6.0), Color(accent.r * 0.42, accent.g * 0.36, accent.b * 0.26, 0.72), false, 1.6)
	draw_rect(Rect2(b - 1.5, b - 1.5, w - (b - 1.5) * 2.0, h - (b - 1.5) * 2.0), Color(0.012, 0.022, 0.036, 0.99))
	# Corner brass plates and salt studs.
	for corner in [Vector2(0, 0), Vector2(w, 0), Vector2(0, h), Vector2(w, h)]:
		var dirx := 1.0 if corner.x == 0.0 else -1.0
		var diry := 1.0 if corner.y == 0.0 else -1.0
		draw_colored_polygon(PackedVector2Array([
			corner, corner + Vector2(dirx * 14.0, 0), corner + Vector2(dirx * 10.0, diry * 6.0),
			corner + Vector2(dirx * 6.0, diry * 10.0), corner + Vector2(0, diry * 14.0),
		]), Color(0.30, 0.23, 0.14, 0.96))
		draw_circle(corner + Vector2(dirx * 6.2, diry * 6.2), 2.0, Color(1.0, 0.88, 0.58, 0.92))
	# Board bed gradient.
	var ir := inner_rect()
	draw_rect(ir, Color(tint.r * 0.14 + 0.012, tint.g * 0.16 + 0.016, tint.b * 0.18 + 0.028, 0.98))
	# Recessed fade toward centre.
	for k in range(4):
		draw_rect(ir.grow(-float(k) * 6.0), Color(accent.r, accent.g, accent.b, 0.011))
	# Compute row/column occupancy for near-complete tension cues.
	var row_n := [0, 0, 0, 0, 0, 0, 0, 0]
	var col_n := [0, 0, 0, 0, 0, 0, 0, 0]
	for idx in range(64):
		if int(state.board[idx]) != 0:
			row_n[idx / 8] += 1
			col_n[idx % 8] += 1
	# Sockets and grout.
	var cs := cell_size()
	for idx in range(64):
		var r := idx / 8
		var c := idx % 8
		var cr := cell_rect(idx)
		var gap := 1.15
		var socket := Rect2(cr.position.x + gap, cr.position.y + gap, cr.size.x - gap * 2.0, cr.size.y - gap * 2.0)
		# Grout shadow and recess.
		draw_rect(socket, Color(0.020, 0.032, 0.048, 0.98))
		draw_rect(Rect2(socket.position.x + 1.2, socket.position.y + 1.2, socket.size.x - 2.4, socket.size.y - 2.4), Color(0.028, 0.044, 0.064, 0.98))
		draw_rect(Rect2(socket.position.x, socket.position.y, socket.size.x, 1.2), Color(0.44, 0.36, 0.24, 0.22))
		# Empty socket motif: tiny four-point salt mark.
		if int(state.board[idx]) == 0:
			var ccenter := cr.get_center()
			draw_line(ccenter + Vector2(-3.0, 0), ccenter + Vector2(3.0, 0), Color(0.72, 0.66, 0.52, 0.060), 0.8)
			draw_line(ccenter + Vector2(0, -3.0), ccenter + Vector2(0, 3.0), Color(0.72, 0.66, 0.52, 0.060), 0.8)
			# Near-complete row or column cue.
			if row_n[r] >= 6 or col_n[c] >= 6:
				var near := maxf(float(row_n[r]), float(col_n[c]))
				var pulse := 0.07 + 0.04 * sin(anim_time * 3.0 + idx * 0.6) if not reduce_motion else 0.08
				draw_rect(Rect2(socket.position.x + 1.2, socket.position.y + 1.2, socket.size.x - 2.4, socket.size.y - 2.4),
					Color(accent.r, accent.g, accent.b, pulse * (near - 4.5)))
	# Placed tessera glass.
	for idx in range(64):
		var val := int(state.board[idx])
		if val <= 0:
			continue
		_draw_tessera(idx, val - 1, 1.0)
	# Pop animations.
	for anim in pop_anims:
		var t := clampf(float(anim["age"]) / 0.38, 0.0, 1.0)
		var center := cell_center(int(anim["idx"]))
		var col: Color = Data.TILE_COLORS[int(anim["color_idx"]) % Data.TILE_COLORS.size()]
		draw_arc(center, cs * (0.20 + t * 0.44), 0, TAU, 20, Color(col.r, col.g, col.b, (1.0 - t) * 0.75), 1.8, true)
		draw_circle(center, cs * 0.20 * (1.0 - t * 0.6), Color(1.0, 0.95, 0.78, (1.0 - t) * 0.20))
	# Ghost preview of the active piece under the pointer.
	var piece: Array = state.current_piece()
	if not piece.is_empty() and hover_anchor >= 0 and not state.level_complete and not state.chapter_complete and not state.stuck:
		var shape_id := str(piece[0])
		var col2: Color = Data.TILE_COLORS[int(piece[1]) % Data.TILE_COLORS.size()]
		var cells: Array = state.cells_for(shape_id, hover_anchor)
		if not cells.is_empty():
			var ok: bool = state.can_place(hover_anchor)
			for idx in cells:
				var cr2 := cell_rect(int(idx))
				var inset := 2.0
				var rr := Rect2(cr2.position.x + inset, cr2.position.y + inset, cr2.size.x - inset * 2.0, cr2.size.y - inset * 2.0)
				draw_rect(rr, Color(col2.r, col2.g, col2.b, 0.44 if ok else 0.10))
				draw_rect(rr, Color(1.0, 0.93, 0.72, 0.76 if ok else 0.32), false, 1.4)
			if ok:
				# Corner brackets around the whole piece for a crisp "set here" cue.
				_draw_piece_brackets(cells, Color(1.0, 0.90, 0.62, 0.78), 1.6)
		else:
			# Off-board overhang: mark the tapped socket instead of pretending it fits.
			var cr3 := cell_rect(hover_anchor)
			draw_rect(cr3.grow(-2.0), Color(0.86, 0.28, 0.24, 0.28), false, 1.5)
	# Hint outline.
	if hint_anchor >= 0 and not piece.is_empty():
		var hcells: Array = state.cells_for(str(piece[0]), hint_anchor)
		if not hcells.is_empty():
			var hp := 0.62 + 0.32 * sin(anim_time * 4.2) if not reduce_motion else 0.92
			for idx in hcells:
				var cr4 := cell_rect(int(idx))
				var r4 := cr4.grow(-1.6)
				draw_rect(r4, Color(1.0, 0.84, 0.42, hp), false, 2.3)
				draw_rect(r4.grow(-2.6), Color(1.0, 0.95, 0.74, hp * 0.28), false, 1.0)
			_draw_piece_brackets(hcells, Color(1.0, 0.80, 0.34, hp), 2.0)
	# Line-clear flash: bands across the cleared rows/columns.
	if flash_age < 0.58:
		var tt := clampf(flash_age / 0.58, 0.0, 1.0)
		var alpha := (1.0 - tt) * (1.0 - tt)
		for r in flash_rows:
			var y := ir.position.y + float(int(r)) * cs
			draw_rect(Rect2(ir.position.x - 2.0, y, ir.size.x + 4.0, cs), Color(1.0, 0.92, 0.66, alpha * 0.46))
			draw_rect(Rect2(ir.position.x - 2.0, y + cs * 0.42, ir.size.x + 4.0, cs * 0.16), Color(1.0, 0.98, 0.86, alpha * 0.88))
		for c in flash_cols:
			var x := ir.position.x + float(int(c)) * cs
			draw_rect(Rect2(x, ir.position.y - 2.0, cs, ir.size.y + 4.0), Color(1.0, 0.92, 0.66, alpha * 0.42))
			draw_rect(Rect2(x + cs * 0.42, ir.position.y - 2.0, cs * 0.16, ir.size.y + 4.0), Color(1.0, 0.98, 0.86, alpha * 0.84))
	# Particles.
	for p in particles:
		var life := clampf(float(p["life"]) / float(p["max"]), 0.0, 1.0)
		var pc: Color = p["color"]
		var sz := float(p["size"])
		draw_set_transform(p["pos"], float(p["rot"]), Vector2.ONE)
		draw_rect(Rect2(-sz, -sz, sz * 2.0, sz * 2.0), Color(pc.r, pc.g, pc.b, life * 0.90))
		draw_rect(Rect2(-sz * 0.5, -sz * 0.5, sz, sz), Color(1.0, 0.96, 0.82, life * 0.55))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Deny flash.
	if deny_time > 0.0:
		var da := clampf(deny_time / 0.22, 0.0, 1.0)
		draw_rect(Rect2(1.0, 1.0, w - 2.0, h - 2.0), Color(0.90, 0.26, 0.22, da * 0.55), false, 2.4)
		draw_rect(ir, Color(0.90, 0.26, 0.22, da * 0.08))
	# High contrast frame.
	if high_contrast:
		draw_rect(Rect2(0, 0, w, h), Color(0.95, 0.87, 0.64, 0.82), false, 1.8)


func _draw_tessera(idx: int, color_idx: int, scale: float) -> void:
	var cr := cell_rect(idx)
	var center := cr.get_center()
	var base: Color = Data.TILE_COLORS[clampi(color_idx, 0, Data.TILE_COLORS.size() - 1)]
	var vary := float((idx * 37) % 9) / 9.0
	var inset := 1.9 + vary * 1.0
	var half := (cr.size.x - inset * 2.0) * 0.5 * scale
	var angle := (vary - 0.5) * 0.045
	draw_set_transform(center + Vector2(0.9, 1.2), angle, Vector2.ONE)
	draw_rect(Rect2(-half, -half, half * 2.0, half * 2.0), Color(0.0, 0.0, 0.0, 0.42))
	draw_set_transform(center, angle, Vector2.ONE)
	# Grout rim.
	draw_rect(Rect2(-half, -half, half * 2.0, half * 2.0), Color(base.r * 0.40, base.g * 0.36, base.b * 0.30, 0.95))
	# Body.
	var body := half - 1.1
	draw_rect(Rect2(-body, -body, body * 2.0, body * 2.0), base.darkened(0.16 + vary * 0.08))
	# Top-left lit facet.
	draw_colored_polygon(PackedVector2Array([
		Vector2(-body, -body), Vector2(body, -body), Vector2(body * 0.62, -body * 0.28),
		Vector2(-body * 0.28, -body * 0.28), Vector2(-body * 0.28, body * 0.62), Vector2(-body, body * 0.62),
	]), base.lightened(0.30).lerp(Color(1.0, 0.94, 0.78), 0.18))
	# Bottom-right shadow facet.
	draw_colored_polygon(PackedVector2Array([
		Vector2(body, body), Vector2(-body, body), Vector2(-body * 0.60, body * 0.34),
		Vector2(body * 0.34, body * 0.34), Vector2(body * 0.34, -body * 0.58), Vector2(body, -body * 0.58),
	]), base.darkened(0.38))
	# Inner specular core and catchlight.
	draw_rect(Rect2(-body * 0.62, -body * 0.62, body * 1.24, body * 1.24), Color(base.r, base.g, base.b, 0.66))
	draw_rect(Rect2(-body * 0.46, -body * 0.46, body * 0.92, body * 0.92), base.lightened(0.20), false, 0.8)
	draw_circle(Vector2(-body * 0.34, -body * 0.34), maxf(0.9, body * 0.16), Color(1.0, 0.97, 0.88, 0.58))
	draw_rect(Rect2(-body, -body, body * 2.0, body * 2.0), Color(0.95, 0.82, 0.56, 0.42), false, 0.8)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_piece_brackets(cells: Array, col: Color, width: float) -> void:
	# Outline the union perimeter of the piece with a bright edge.
	for idx in cells:
		var cr := cell_rect(int(idx))
		var r := int(idx) / 8
		var c := int(idx) % 8
		var x0 := cr.position.x + 1.6
		var y0 := cr.position.y + 1.6
		var x1 := cr.end.x - 1.6
		var y1 := cr.end.y - 1.6
		if r == 0 or not cells.has((r - 1) * 8 + c):
			draw_line(Vector2(x0, y0), Vector2(x1, y0), col, width, true)
		if r == 7 or not cells.has((r + 1) * 8 + c):
			draw_line(Vector2(x0, y1), Vector2(x1, y1), col, width, true)
		if c == 0 or not cells.has(r * 8 + c - 1):
			draw_line(Vector2(x0, y0), Vector2(x0, y1), col, width, true)
		if c == 7 or not cells.has(r * 8 + c + 1):
			draw_line(Vector2(x1, y0), Vector2(x1, y1), col, width, true)
