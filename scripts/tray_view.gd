extends Control
## Three-shard preview tray: one active shard plus the next two in the queue,
## rendered as glowing miniature tesserae so players can plan ahead.

const Data = preload("res://scripts/data.gd")
const FONT_BOLD = preload("res://assets/fonts/DejaVuSerif-Bold.ttf")

var state: RefCounted = null
var anim_time := 0.0
var reduce_motion := false
var high_contrast := false
var accent := Color(0.94, 0.78, 0.48)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if reduce_motion:
		return
	anim_time += delta
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w < 20.0 or h < 18.0 or state == null:
		return
	var pieces: Array = state.preview_pieces(3)
	if pieces.is_empty():
		draw_rect(Rect2(0, 0, w, h), Color(0.040, 0.058, 0.078, 0.94))
		draw_rect(Rect2(0, 0, w, h), Color(accent.r, accent.g, accent.b, 0.55), false, 1.2)
		return
	var gap := 5.0
	var active_w := w * 0.42
	var rest_w := (w - active_w - gap * 2.0) * 0.5
	var rects := [
		Rect2(0, 0, active_w, h),
		Rect2(active_w + gap, 0, rest_w, h),
		Rect2(active_w + gap + rest_w + gap, 0, rest_w, h),
	]
	var labels := ["SET THIS SHARD", "NEXT", "AFTER"]
	for i in range(3):
		var r: Rect2 = rects[i]
		var has_piece := i < pieces.size()
		var dim := 1.0 if i == 0 else 0.72
		draw_rect(Rect2(r.position.x + 1.0, r.position.y + 2.0, r.size.x, r.size.y), Color(0, 0, 0, 0.34))
		draw_rect(r, Color(0.038 + i * 0.006, 0.055 + i * 0.008, 0.076 + i * 0.010, 0.97))
		if i == 0:
			var pulse := 0.72 + 0.24 * sin(anim_time * 2.8) if not reduce_motion else 0.86
			draw_rect(r, Color(accent.r, accent.g, accent.b, pulse), false, 1.7)
			draw_rect(r.grow(-2.5), Color(accent.r, accent.g, accent.b, 0.24), false, 0.9)
			draw_colored_polygon(PackedVector2Array([
				Vector2(r.position.x + 5.0, r.position.y), Vector2(r.position.x + 5.0, r.position.y + 3.0),
				Vector2(r.position.x + 2.0, r.position.y + 3.0),
			]), Color(accent.r, accent.g, accent.b, 0.95))
		else:
			draw_rect(r, Color(accent.r, accent.g, accent.b, 0.26), false, 1.0)
		# Label strip.
		var lab_col := Color(accent.r, accent.g, accent.b, 0.96) if i == 0 else Color(0.68, 0.70, 0.68, 0.62)
		var fs := 7 if i == 0 else 6
		draw_string(FONT_BOLD, r.position + Vector2(7.0, 12.0), labels[i], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 12.0, fs, lab_col)
		if not has_piece:
			draw_string(FONT_BOLD, r.position + Vector2(7.0, r.size.y * 0.60), "—", HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 14.0, 11, Color(0.55, 0.60, 0.62, 0.42))
			continue
		var piece: Array = pieces[i]
		var shape_id := str(piece[0])
		var col_idx := int(piece[1])
		_draw_piece(r, shape_id, col_idx, i == 0, dim)
	# Divider ticks.
	draw_line(Vector2(0, h - 0.5), Vector2(w, h - 0.5), Color(accent.r, accent.g, accent.b, 0.30), 1.0)
	if high_contrast:
		draw_rect(Rect2(0, 0, w, h), Color(0.92, 0.86, 0.68, 0.55), false, 1.0)


func _draw_piece(rect: Rect2, shape_id: String, col_idx: int, active: bool, dim: float) -> void:
	var cells: Array = Data.shape_cells(shape_id)
	if cells.is_empty():
		return
	var max_r := 0
	var max_c := 0
	for off in cells:
		max_r = maxi(max_r, int(off[0]))
		max_c = maxi(max_c, int(off[1]))
	var grid_w := max_c + 1
	var grid_h := max_r + 1
	var area_top := rect.position.y + 15.0
	var area_h := rect.size.y - 19.0
	var area_w := rect.size.x - 12.0
	var cs := minf(area_w / float(grid_w + 0.9), area_h / float(grid_h + 0.5))
	cs = minf(cs, 16.0 if active else 12.0)
	var origin := Vector2(
		rect.position.x + (rect.size.x - grid_w * cs) * 0.5,
		area_top + (area_h - grid_h * cs) * 0.5
	)
	var base: Color = Data.TILE_COLORS[clampi(col_idx, 0, Data.TILE_COLORS.size() - 1)]
	if active:
		for k in range(2):
			draw_rect(Rect2(origin.x - 3.0, origin.y - 3.0, grid_w * cs + 6.0, grid_h * cs + 6.0), Color(base.r, base.g, base.b, 0.05))
	for off in cells:
		var cx := origin.x + (float(int(off[1])) + 0.5) * cs
		var cy := origin.y + (float(int(off[0])) + 0.5) * cs
		var half := cs * 0.43
		draw_rect(Rect2(cx - half - 0.6, cy - half - 0.6, half * 2.0 + 1.2, half * 2.0 + 1.2), Color(base.r * 0.40, base.g * 0.36, base.b * 0.30, 0.95 * dim))
		draw_rect(Rect2(cx - half, cy - half, half * 2.0, half * 2.0), base.darkened(0.15).lerp(Color(0.08, 0.10, 0.13), 1.0 - dim))
		draw_rect(Rect2(cx - half + 1.0, cy - half + 1.0, half * 2.0 - 2.0, half * 2.0 - 2.0), base.lightened(0.18).lerp(Color(0.16, 0.18, 0.20), 1.0 - dim))
		draw_circle(Vector2(cx - half * 0.32, cy - half * 0.32), maxf(0.8, half * 0.22), Color(1.0, 0.96, 0.84, 0.62 * dim))
		draw_rect(Rect2(cx - half, cy - half, half * 2.0, half * 2.0), Color(0.96, 0.82, 0.52, 0.48 * dim), false, 0.8)
	if active:
		# A small "tap the mosaic" chevron.
		var ty := rect.end.y - 6.0
		var tx := rect.position.x + rect.size.x * 0.5
		var bob := sin(anim_time * 3.2) * 1.2 if not reduce_motion else 0.0
		draw_polyline(PackedVector2Array([
			Vector2(tx - 5.0, ty - 3.0 - bob), Vector2(tx, ty + 1.0 - bob), Vector2(tx + 5.0, ty - 3.0 - bob),
		]), Color(accent.r, accent.g, accent.b, 0.78), 1.3, true)
