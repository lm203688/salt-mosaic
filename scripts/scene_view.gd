extends Control
## Procedural story stage: the flooded undercroft of St. Meren's with a
## luminous salt-mosaic wheel and paper-cut portraits of the four characters.

const Data = preload("res://scripts/data.gd")

var left_id := "iris"
var right_id := "bram"
var active_speaker := ""
var chapter_index := 0
var anim_time := 0.0
var reduce_motion := false
var high_contrast := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true


func _process(delta: float) -> void:
	if reduce_motion:
		return
	anim_time += delta
	queue_redraw()


func set_cast(left: String, right: String, speaker: String = "") -> void:
	left_id = left
	right_id = right
	active_speaker = speaker
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w < 2.0 or h < 2.0:
		return
	var ch: Dictionary = Data.chapter(chapter_index)
	var tint: Color = ch["tint"]
	var accent: Color = ch["accent"]
	draw_rect(Rect2(0, 0, w, h), Color(0.022, 0.034, 0.052, 0.99))
	_vault(w, h, tint, accent)
	# Vignette bands.
	draw_rect(Rect2(0, 0, w, h * 0.12), Color(0.010, 0.016, 0.028, 0.46))
	draw_rect(Rect2(0, h * 0.65, w, h * 0.35), Color(0.012, 0.020, 0.034, 0.44))
	# Portraits.
	var s := clampf(h / 140.0, 0.82, 1.12)
	if left_id == right_id:
		_draw_portrait(Vector2(w * 0.28, h * 0.40), s, left_id, active_speaker == left_id, accent)
	else:
		var lc := Vector2(w * 0.20, h * 0.40)
		var rc := Vector2(w * 0.80, h * 0.40)
		if active_speaker == left_id:
			_spot(lc, s, Color(accent.r, accent.g, accent.b, 0.13))
		elif active_speaker == right_id:
			_spot(rc, s, Color(accent.r, accent.g, accent.b, 0.13))
		_draw_portrait(lc, s, left_id, active_speaker == left_id, accent)
		_draw_portrait(rc, s, right_id, active_speaker == right_id, accent)
		if active_speaker == left_id:
			draw_rect(Rect2(w * 0.56, 0, w * 0.44, h * 0.82), Color(0.012, 0.020, 0.036, 0.36))
		elif active_speaker == right_id:
			draw_rect(Rect2(0, 0, w * 0.44, h * 0.82), Color(0.012, 0.020, 0.036, 0.36))
	# Frame.
	draw_line(Vector2(0, h - 1.0), Vector2(w, h - 1.0), Color(accent.r, accent.g, accent.b, 0.60), 1.0)
	draw_line(Vector2(0, 0), Vector2(w, 0), Color(accent.r, accent.g, accent.b, 0.42), 1.0)
	if high_contrast:
		draw_rect(Rect2(0, 0, w, h), Color(0.92, 0.85, 0.65, 0.78), false, 1.5)


func _vault(w: float, h: float, tint: Color, accent: Color) -> void:
	# Graded stone wall.
	for i in range(10):
		var t := float(i) / 9.0
		var c := Color(tint.r * 0.14 + 0.022, tint.g * 0.14 + 0.026, tint.b * 0.14 + 0.036).lerp(
			Color(tint.r * 0.32 + 0.032, tint.g * 0.28 + 0.034, tint.b * 0.28 + 0.046), t)
		draw_rect(Rect2(0, h * 0.03 + (h * 0.76) * t / 9.0, w, h * 0.76 / 9.0 + 1.0), c)
	# Stone courses.
	for r in range(6):
		var y := h * (0.06 + r * 0.12)
		draw_line(Vector2(0, y), Vector2(w, y), Color(0.015, 0.026, 0.042, 0.16), 1.0)
	for c in range(8):
		var x := w * float(c) / 7.0
		draw_line(Vector2(x, h * 0.04), Vector2(x, h * 0.79), Color(0.015, 0.026, 0.042, 0.09), 1.0)
	# Three pointed arches along the back wall.
	for i in range(3):
		var ax := w * (0.18 + i * 0.32)
		var aw := w * 0.17
		var top := h * 0.10
		var bot := h * 0.75
		var shape := PackedVector2Array([
			Vector2(ax - aw * 0.5, bot), Vector2(ax - aw * 0.5, top + h * 0.12),
			Vector2(ax - aw * 0.24, top + h * 0.035), Vector2(ax, top + h * 0.005),
			Vector2(ax + aw * 0.24, top + h * 0.035), Vector2(ax + aw * 0.5, top + h * 0.12),
			Vector2(ax + aw * 0.5, bot),
		])
		draw_colored_polygon(shape, Color(0.020, 0.038, 0.060, 0.94))
		draw_polyline(PackedVector2Array([
			Vector2(ax - aw * 0.5, bot), Vector2(ax - aw * 0.5, top + h * 0.12),
			Vector2(ax - aw * 0.24, top + h * 0.035), Vector2(ax, top + h * 0.005),
			Vector2(ax + aw * 0.24, top + h * 0.035), Vector2(ax + aw * 0.5, top + h * 0.12),
			Vector2(ax + aw * 0.5, bot),
		]), Color(0.48, 0.38, 0.24, 0.62), 1.4, true)
		# Inner banner: storm sky or faint window.
		for k in range(3):
			var by := top + h * (0.18 + k * 0.10)
			draw_line(Vector2(ax - aw * 0.30, by), Vector2(ax + aw * 0.30, by), Color(0.32, 0.42, 0.50, 0.10), 1.0)
	# Central luminous salt-mosaic wheel on the middle arch.
	var wc := Vector2(w * 0.50, h * 0.30)
	var wr := h * 0.15
	for k in range(5):
		draw_circle(wc, wr * (0.85 + 0.28 * k), Color(accent.r, accent.g, accent.b, 0.022))
	draw_circle(wc, wr, Color(0.015, 0.028, 0.046, 0.98))
	for ring in range(2):
		var rr := wr * (0.70 if ring == 0 else 0.38)
		var cnt := 12 if ring == 0 else 8
		for k in range(cnt):
			var a := float(k) * TAU / float(cnt) + ring * 0.2 + (anim_time * 0.035 if not reduce_motion else 0.0)
			var p := wc + Vector2(cos(a), sin(a)) * rr
			var col: Color = Data.TILE_COLORS[(k + ring * 3 + chapter_index) % Data.TILE_COLORS.size()]
			var sz := wr * (0.17 if ring == 0 else 0.18)
			draw_set_transform(p, a, Vector2.ONE)
			draw_rect(Rect2(-sz * 0.5, -sz * 0.5, sz, sz), Color(col.r, col.g, col.b, 0.72))
			draw_rect(Rect2(-sz * 0.5, -sz * 0.5, sz, sz), Color(0.90, 0.74, 0.42, 0.42), false, 0.8)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_arc(wc, wr, 0, TAU, 36, Color(accent.r, accent.g, accent.b, 0.88), 1.5, true)
	draw_circle(wc, wr * 0.13, Color(1.0, 0.90, 0.68, 0.90))
	# Two side pillars with capitals.
	for side in [0, 1]:
		var px := w * (0.055 if side == 0 else 0.945)
		draw_rect(Rect2(px - w * 0.020, h * 0.04, w * 0.040, h * 0.76), Color(0.030, 0.042, 0.060, 0.94))
		draw_rect(Rect2(px - w * 0.030, h * 0.04, w * 0.060, h * 0.030), Color(0.21, 0.17, 0.11, 0.94))
		draw_rect(Rect2(px - w * 0.027, h * 0.765, w * 0.054, h * 0.035), Color(0.20, 0.16, 0.10, 0.94))
		for k in range(5):
			var ly := h * (0.17 + k * 0.10)
			draw_line(Vector2(px - w * 0.011, ly), Vector2(px + w * 0.011, ly), Color(0.44, 0.36, 0.22, 0.24), 1.0)
	# Hanging lanterns with warm moving flames.
	for side in [0, 1]:
		var lx := w * (0.115 if side == 0 else 0.885)
		var ly2 := h * 0.28
		draw_line(Vector2(lx, 0), Vector2(lx, ly2 - 7.0), Color(0.30, 0.25, 0.16, 0.88), 1.3)
		draw_polyline(PackedVector2Array([
			Vector2(lx - 5.5, ly2 - 6.0), Vector2(lx + 5.5, ly2 - 6.0),
			Vector2(lx + 4.0, ly2 + 3.0), Vector2(lx - 4.0, ly2 + 3.0), Vector2(lx - 5.5, ly2 - 6.0),
		]), Color(0.72, 0.58, 0.34, 0.90), 1.2, true)
		for k in range(3):
			draw_circle(Vector2(lx, ly2 - 2.0), 10.0 + k * 9.0, Color(accent.r, accent.g, accent.b, 0.036))
		var fl := 1.0 + (sin(anim_time * 8.5 + side * 1.7) * 0.16 if not reduce_motion else 0.0)
		draw_colored_polygon(PackedVector2Array([
			Vector2(lx, ly2 - 5.0 * fl), Vector2(lx + 2.8, ly2 - 1.5),
			Vector2(lx, ly2 + 1.4), Vector2(lx - 2.8, ly2 - 1.5),
		]), Color(1.0, 0.82, 0.46, 0.96))
		draw_circle(Vector2(lx, ly2 - 1.2), 1.2, Color(1.0, 0.98, 0.84, 0.95))
	# Flooded floor with reflections.
	var floor_y := h * 0.755
	draw_rect(Rect2(0, floor_y, w, h - floor_y), Color(0.013, 0.034, 0.048, 0.86))
	for i in range(8):
		var ry := floor_y + h * (0.018 + i * 0.022)
		var ph := anim_time * (1.8 + i * 0.17) if not reduce_motion else i * 0.5
		var x1 := w * (0.20 + 0.05 * sin(ph))
		var x2 := w * (0.80 + 0.05 * cos(ph + 0.7))
		draw_line(Vector2(x1, ry), Vector2(x2, ry), Color(accent.r, accent.g, accent.b, 0.12 - i * 0.010), 1.2, true)
	# Vertical golden reflection under the wheel.
	for i in range(6):
		var rx := wc.x + sin(anim_time * 2.0 + i if not reduce_motion else i) * (6.0 + i)
		var ry2 := floor_y + h * (0.015 + i * 0.022)
		draw_line(Vector2(rx - 7.0, ry2), Vector2(rx + 7.0, ry2), Color(accent.r, accent.g, accent.b, 0.17 - i * 0.02), 1.5, true)
	# Stone ledge / worktable in the foreground.
	draw_rect(Rect2(w * 0.30, h * 0.80, w * 0.40, h * 0.045), Color(0.11, 0.085, 0.060, 0.96))
	draw_rect(Rect2(w * 0.30, h * 0.80, w * 0.40, 1.6), Color(0.68, 0.52, 0.30, 0.72))
	for i in range(3):
		var sx := w * (0.345 + i * 0.085)
		var sy := h * 0.778
		draw_set_transform(Vector2(sx, sy), 0.10 * (i - 1), Vector2.ONE)
		var col: Color = Data.TILE_COLORS[(i + chapter_index) % Data.TILE_COLORS.size()]
		draw_rect(Rect2(-w * 0.020, -h * 0.014, w * 0.040, h * 0.028), col.darkened(0.10))
		draw_rect(Rect2(-w * 0.020, -h * 0.014, w * 0.040, h * 0.028), Color(0.88, 0.72, 0.42, 0.84), false, 1.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Drifting salt motes.
	for i in range(16):
		var mx := fmod(float(i) * 89.0 + (anim_time * (4.0 + (i % 4)) if not reduce_motion else i * 17.0), w)
		var my := h * (0.08 + 0.72 * fmod(float(i) * 0.137 + (anim_time * 0.01 if not reduce_motion else 0.0), 1.0))
		draw_circle(Vector2(mx, my), 1.0 + (i % 2) * 0.5, Color(0.94, 0.88, 0.72, 0.18 + 0.08 * (i % 3)))


func _spot(center: Vector2, s: float, col: Color) -> void:
	draw_circle(center + Vector2(0, 6.0 * s), 43.0 * s, col)


func _ellipse(center: Vector2, rx: float, ry: float, col: Color, n: int = 22) -> void:
	var pts := PackedVector2Array()
	for i in range(n):
		var a := TAU * float(i) / float(n)
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, col)


func _poly(center: Vector2, pts: Array, s: float, col: Color) -> void:
	var out := PackedVector2Array()
	for p in pts:
		out.append(center + Vector2(float(p[0]), float(p[1])) * s)
	draw_colored_polygon(out, col)


func _line(center: Vector2, a: Array, b: Array, s: float, col: Color, width: float = 1.0) -> void:
	draw_line(center + Vector2(float(a[0]), float(a[1])) * s, center + Vector2(float(b[0]), float(b[1])) * s, col, width * s, true)


func _draw_portrait(center: Vector2, s: float, character_id: String, active: bool, accent: Color) -> void:
	if not Data.CHARACTERS.has(character_id):
		return
	var ch: Dictionary = Data.CHARACTERS[character_id]
	var coat: Color = ch["coat"]
	var skin: Color = ch["skin"]
	var hair: Color = ch["hair"]
	var hat: Color = ch["hat"]
	var rim := accent if active else Color(0.40, 0.46, 0.46, 0.42)
	# Ground shadow / shoulder silhouette.
	_ellipse(center + Vector2(0, 46.0 * s), 35.0 * s, 8.0 * s, Color(0, 0, 0, 0.30))
	# Coat shoulders.
	_poly(center, [[-34, 49], [-27, 25], [-13, 16], [13, 16], [27, 25], [34, 49]], s, coat)
	# Rim highlight on shoulders.
	_poly(center, [[-27, 25], [-13, 16], [-8, 18], [-21, 28]], s, coat.lightened(0.22))
	_poly(center, [[27, 25], [13, 16], [8, 18], [21, 28]], s, coat.lightened(0.14))
	# Neck.
	draw_rect(Rect2(center.x - 5.8 * s, center.y + 8.5 * s, 11.6 * s, 12.5 * s), skin.darkened(0.16))
	# Face with subtle side shadow.
	_ellipse(center + Vector2(0, -4.0 * s), 15.8 * s, 19.2 * s, skin)
	_ellipse(center + Vector2(4.2 * s, -3.0 * s), 10.2 * s, 16.0 * s, skin.darkened(0.10))
	_ellipse(center + Vector2(-3.2 * s, -5.0 * s), 10.0 * s, 14.0 * s, skin.lightened(0.05))
	# Character-specific silhouette and wardrobe details.
	if character_id == "iris":
		# Copper hair, side braid, teal oilskin collar and brass trowel pin.
		_ellipse(center + Vector2(0, -14.2 * s), 17.4 * s, 12.0 * s, hair)
		_poly(center, [[-17, -15], [-5, -29], [10, -24], [17, -12], [5, -18], [-6, -12]], s, hair.lightened(0.06))
		_line(center, [-15, -4], [-13, 17], s, hair.darkened(0.06), 5.2)
		_line(center, [-13, 17], [-8, 27], s, hair.darkened(0.06), 4.2)
		# Braid ties.
		draw_circle(center + Vector2(-8, 27) * s, 2.2 * s, Color(0.80, 0.64, 0.36, 0.95))
		# High storm collar.
		_poly(center, [[-16, 19], [-6, 14], [0, 21], [6, 14], [16, 19], [11, 29], [0, 31], [-11, 29]], s, coat.lightened(0.18))
		# Brass trowel brooch.
		draw_line(center + Vector2(8, 23) * s, center + Vector2(13, 28) * s, Color(0.94, 0.78, 0.44, 0.96), 2.0 * s, true)
		draw_circle(center + Vector2(7, 22) * s, 2.0 * s, Color(0.96, 0.84, 0.56, 0.96))
		# Satchel strap.
		_line(center, [14, 20], [29, 47], s, Color(0.30, 0.20, 0.12, 0.88), 4.0)
		_line(center, [15.4, 20], [30.4, 47], s, Color(0.62, 0.44, 0.24, 0.55), 1.0)
	elif character_id == "bram":
		# Weathered wool cap, grey beard and heavy oilskin collar.
		_ellipse(center + Vector2(0, -14.4 * s), 17.6 * s, 11.6 * s, hair)
		_poly(center, [[-20, -19], [0, -32], [20, -19], [8, -15], [-8, -15]], s, hat)
		draw_rect(Rect2(center.x - 22.0 * s, center.y - 20.0 * s, 44.0 * s, 3.8 * s), hat.darkened(0.22))
		# Beard with layered strands.
		_ellipse(center + Vector2(0, 12.0 * s), 13.2 * s, 9.2 * s, hair)
		_ellipse(center + Vector2(0, 14.0 * s), 9.5 * s, 6.6 * s, hair.darkened(0.12))
		_poly(center, [[-11, 8.5], [0, 6.8], [11, 8.5], [8, 12.4], [0, 10.6], [-8, 12.4]], s, hair.lightened(0.12))
		_line(center, [-8, 12], [-5, 20], s, hair.darkened(0.18), 1.0)
		_line(center, [8, 12], [5, 20], s, hair.darkened(0.18), 1.0)
		# Heavy collar and toggle.
		_poly(center, [[-17, 20], [0, 25], [17, 20], [12, 29], [0, 25], [-12, 29]], s, coat.lightened(0.16))
		draw_line(center + Vector2(-14, 23) * s, center + Vector2(14, 23) * s, Color(0.70, 0.58, 0.34, 0.92), 2.2 * s, true)
		draw_circle(center + Vector2(0, 26) * s, 2.5 * s, Color(0.94, 0.80, 0.52, 0.96))
		# Old lantern scar on the brow.
		_line(center, [2.5, -13], [5.5, -7.5], s, Color(0.60, 0.38, 0.32, 0.75), 1.1)
	elif character_id == "sabine":
		# Silver-streaked chignon, high wine collar and jet brooch.
		_ellipse(center + Vector2(0, -14.0 * s), 17.6 * s, 11.8 * s, hair)
		draw_circle(center + Vector2(0, -26.0) * s, 8.0 * s, hair.darkened(0.10))
		draw_arc(center + Vector2(0, -26.0) * s, 8.0 * s, 0, TAU, 20, Color(0.68, 0.64, 0.66, 0.55), 1.3 * s, true)
		# Silver streaks.
		_line(center, [-12, -15], [-9, -8], s, Color(0.78, 0.78, 0.80, 0.85), 2.0)
		_line(center, [11, -17], [14, -11], s, Color(0.78, 0.78, 0.80, 0.75), 1.6)
		_line(center, [-16, -7], [-13, 11], s, hair, 5.2)
		_line(center, [16, -7], [13, 11], s, hair, 5.2)
		# High collar with white linen edge.
		_poly(center, [[-16, 18], [-7, 14], [0, 23], [7, 14], [16, 18], [11, 29], [0, 24], [-11, 29]], s, coat.lightened(0.20))
		_poly(center, [[-7, 15], [0, 23], [7, 15], [4, 14], [0, 19], [-4, 14]], s, Color(0.86, 0.82, 0.76, 0.94))
		# Jet-and-gold brooch.
		draw_circle(center + Vector2(0, 25) * s, 3.0 * s, Color(0.92, 0.76, 0.42, 0.96))
		draw_circle(center + Vector2(0, 25) * s, 1.7 * s, Color(0.08, 0.08, 0.10, 0.98))
		# Drop earring.
		draw_line(center + Vector2(14, 5) * s, center + Vector2(14, 10) * s, Color(0.88, 0.74, 0.42, 0.90), 1.2 * s, true)
		draw_circle(center + Vector2(14, 11.2) * s, 1.5 * s, Color(0.92, 0.80, 0.52, 0.95))
	else:
		# Orin: swept white hair, round spectacles, slate cravat and brass loupe.
		_ellipse(center + Vector2(-2, -15.0) * s, 17.0 * s, 11.4 * s, hair)
		_poly(center, [[-15, -15], [-6, -27], [9, -24], [14, -14], [3, -18], [-8, -13]], s, hair.lightened(0.06))
		_line(center, [-14, -8], [-16, 5], s, hair, 5.0)
		_line(center, [12, -8], [15, 5], s, hair, 4.4)
		# Cravat and waistcoat collar.
		_poly(center, [[-15, 19], [0, 24], [15, 19], [10, 30], [0, 25], [-10, 30]], s, coat.lightened(0.18))
		_poly(center, [[-5, 17], [0, 24], [5, 17], [3, 30], [-3, 30]], s, Color(0.55, 0.44, 0.50, 0.95))
		# Brass loupe hanging on a chain.
		_line(center, [-10, 22], [4, 34], s, Color(0.84, 0.70, 0.42, 0.86), 1.2)
		draw_arc(center + Vector2(6, 36) * s, 4.0 * s, 0, TAU, 18, Color(0.94, 0.80, 0.50, 0.96), 1.5 * s, true)
		draw_circle(center + Vector2(6, 36) * s, 2.7 * s, Color(0.44, 0.72, 0.84, 0.42))
		# Spectacles.
		draw_arc(center + Vector2(-5.8, -3.2) * s, 4.5 * s, 0, TAU, 18, Color(0.90, 0.78, 0.54, 0.96), 1.2 * s, true)
		draw_arc(center + Vector2(5.8, -3.2) * s, 4.5 * s, 0, TAU, 18, Color(0.90, 0.78, 0.54, 0.96), 1.2 * s, true)
		_line(center, [-1.4, -3.2], [1.4, -3.2], s, Color(0.90, 0.78, 0.54, 0.96), 1.1)
		draw_circle(center + Vector2(-7.0, -4.2) * s, 1.0 * s, Color(1.0, 0.96, 0.82, 0.55))
		draw_circle(center + Vector2(4.6, -4.2) * s, 1.0 * s, Color(1.0, 0.96, 0.82, 0.55))
	# Eyes: whites, irises, catchlights.
	if character_id != "orin":
		for side in [-1, 1]:
			var ex := float(side) * 5.7
			_ellipse(center + Vector2(ex, -3.0) * s, 3.0 * s, 2.1 * s, Color(0.96, 0.94, 0.88, 0.94))
			draw_circle(center + Vector2(ex + (0.3 if character_id == "sabine" else 0.0), -3.0) * s, 1.35 * s, Color(0.16, 0.20, 0.22))
			draw_circle(center + Vector2(ex - 0.4, -3.5) * s, 0.55 * s, Color(1.0, 1.0, 1.0, 0.90))
	# Brows differ by temperament.
	var brow_col := hair.darkened(0.26)
	if character_id == "sabine":
		_line(center, [-9.2, -8.0], [-3.0, -8.7], s, brow_col, 1.35)
		_line(center, [9.2, -8.0], [3.0, -8.7], s, brow_col, 1.35)
	elif character_id == "bram":
		_line(center, [-9.4, -7.4], [-3.2, -8.4], s, brow_col, 1.45)
		_line(center, [9.4, -7.4], [3.2, -8.4], s, brow_col, 1.45)
	else:
		_line(center, [-9.2, -7.8], [-3.2, -8.2], s, brow_col, 1.25)
		_line(center, [9.2, -7.8], [3.2, -8.2], s, brow_col, 1.25)
	# Nose.
	_line(center, [0.4, -1.8], [-1.2, 4.4], s, skin.darkened(0.28), 1.05)
	_line(center, [-1.2, 4.4], [1.2, 4.8], s, skin.darkened(0.22), 0.95)
	# Mouth: distinct per character.
	var lip := Color(0.56, 0.25, 0.25, 0.95)
	if character_id == "bram":
		_line(center, [-4.5, 9.6], [0.0, 8.6], s, lip, 1.4)
		_line(center, [0.0, 8.6], [4.5, 9.6], s, lip, 1.4)
	elif character_id == "sabine":
		_line(center, [-4.0, 9.4], [0.0, 9.0], s, lip, 1.35)
		_line(center, [0.0, 9.0], [4.0, 9.4], s, lip, 1.35)
	elif character_id == "orin":
		_line(center, [-4.2, 9.0], [0.0, 9.8], s, lip, 1.35)
		_line(center, [0.0, 9.8], [4.2, 9.0], s, lip, 1.35)
	else:
		_line(center, [-4.2, 9.1], [0.0, 9.7], s, lip, 1.4)
		_line(center, [0.0, 9.7], [4.2, 9.1], s, lip, 1.4)
	# Cheek warmth.
	draw_circle(center + Vector2(-9.4, 2.6) * s, 2.4 * s, Color(skin.r * 1.02, skin.g * 0.84, skin.b * 0.80, 0.35))
	draw_circle(center + Vector2(9.4, 2.6) * s, 2.1 * s, Color(skin.r * 1.02, skin.g * 0.84, skin.b * 0.80, 0.28))
	# Active halo rim.
	draw_arc(center + Vector2(0, 2.0 * s), 38.5 * s, PI * 1.08, PI * 1.92, 20, Color(rim.r, rim.g, rim.b, 0.88 if active else 0.32), 2.2 if active else 1.2, true)
	if active:
		draw_arc(center + Vector2(0, 2.0 * s), 32.0 * s, PI * 1.16, PI * 1.84, 16, Color(rim.r, rim.g, rim.b, 0.24), 1.2, true)
	if high_contrast:
		draw_arc(center + Vector2(0, 2.0 * s), 39.5 * s, 0, TAU, 28, Color(0.96, 0.90, 0.70, 0.82), 1.2, true)
