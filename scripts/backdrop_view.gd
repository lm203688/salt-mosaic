extends Control

const Data = preload("res://scripts/data.gd")
## Full-screen storm-night backdrop: Carrow Strand, the tidal Abbey of
## St. Meren and its great salt mosaic glowing through rain and sea spray.

var anim_time := 0.0
var reduce_motion := false
var high_contrast := false
var tint := Color(0.14, 0.27, 0.37)
var glow := Color(0.95, 0.78, 0.48)
var accent := Color(0.38, 0.66, 0.84)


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
	if w < 2.0 or h < 2.0:
		return
	# Deep storm-night gradient.
	for i in range(30):
		var t := float(i) / 29.0
		var c := Color(0.008, 0.014, 0.028).lerp(
			Color(tint.r * 0.24 + 0.016, tint.g * 0.25 + 0.020, tint.b * 0.27 + 0.038), t * 0.90)
		draw_rect(Rect2(0, h * t, w, h / 29.0 + 1.0), c)
	# Lightning flare (two quick pulses every eleven seconds).
	var flash := 0.0
	if not reduce_motion:
		var lf := fmod(anim_time, 11.0)
		if lf > 4.1 and lf < 4.24:
			flash = 0.16 * (1.0 - absf(lf - 4.17) / 0.07)
		elif lf > 4.38 and lf < 4.48:
			flash = 0.10 * (1.0 - absf(lf - 4.43) / 0.05)
	if flash > 0.001:
		draw_rect(Rect2(0, 0, w, h), Color(0.72, 0.82, 1.0, flash))
		# Branching bolt behind the abbey.
		if fmod(anim_time, 11.0) < 4.28:
			var bx := w * 0.70
			var by := h * 0.10
			var pts := PackedVector2Array()
			var offs := [Vector2(0, 0), Vector2(-18, 64), Vector2(10, 128), Vector2(-22, 196), Vector2(8, 262)]
			for p in offs:
				pts.append(Vector2(bx + p.x, by + p.y))
			draw_polyline(pts, Color(0.88, 0.94, 1.0, 0.55), 2.2, true)
	# Moon behind cloud.
	var moon := Vector2(w * 0.20, h * 0.14)
	for k in range(4):
		draw_circle(moon, 16.0 + k * 13.0, Color(0.66, 0.76, 0.88, 0.020))
	draw_circle(moon, 9.0, Color(0.86, 0.90, 0.94, 0.17))
	# Drifting cloud bands.
	for i in range(8):
		var cy := h * (0.055 + i * 0.048)
		var cx := fmod(float(i) * 117.0 + anim_time * (3.0 + i * 0.45), w + 180.0) - 90.0 if not reduce_motion else w * (0.10 + 0.11 * i)
		_ellipse(Vector2(cx, cy), w * 0.25, h * 0.020, Color(0.10, 0.14, 0.22, 0.22))
	# Far headland.
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, h * 0.50), Vector2(w * 0.18, h * 0.455), Vector2(w * 0.34, h * 0.485),
		Vector2(w * 0.56, h * 0.43), Vector2(w * 0.78, h * 0.468), Vector2(w, h * 0.44),
		Vector2(w, h), Vector2(0, h),
	]), Color(0.013, 0.026, 0.044, 0.97))
	# Sea bands.
	for i in range(7):
		var y := h * (0.535 + i * 0.038)
		var alpha := 0.13 + i * 0.018
		draw_rect(Rect2(0, y, w, h * 0.04), Color(accent.r * 0.22 + 0.015, accent.g * 0.28 + 0.020, accent.b * 0.32 + 0.032, alpha))
	# Animated wave lines.
	for i in range(12):
		var y2 := h * (0.545 + i * 0.031)
		var phase := float(i) * 1.7 + (anim_time * (1.4 + i * 0.12) if not reduce_motion else 0.0)
		var pts := PackedVector2Array()
		for k in range(19):
			var x := w * float(k) / 18.0
			var yy := y2 + sin(phase + float(k) * 0.72) * (2.0 + i * 0.28)
			pts.append(Vector2(x, yy))
		draw_polyline(pts, Color(0.58, 0.78, 0.90, 0.065 + 0.016 * (i % 3)), 1.0, true)
	# Low Carrow ruins under the water, faint.
	for i in range(5):
		var rx := w * (0.08 + i * 0.105)
		var ry := h * (0.685 + 0.012 * (i % 2))
		draw_rect(Rect2(rx, ry, w * 0.055, h * 0.032), Color(0.015, 0.030, 0.048, 0.72))
		draw_colored_polygon(PackedVector2Array([
			Vector2(rx - 2, ry), Vector2(rx + w * 0.0275, ry - h * 0.018), Vector2(rx + w * 0.055 + 2, ry),
		]), Color(0.018, 0.034, 0.052, 0.78))
	# Tidal abbey on its rock (centre-right).
	var cx := w * 0.63
	var base := h * 0.70
	draw_colored_polygon(PackedVector2Array([
		Vector2(cx - w * 0.29, base + h * 0.03), Vector2(cx - w * 0.21, base - h * 0.015),
		Vector2(cx + w * 0.12, base - h * 0.010), Vector2(cx + w * 0.28, base + h * 0.035),
		Vector2(cx + w * 0.24, base + h * 0.07), Vector2(cx - w * 0.25, base + h * 0.07),
	]), Color(0.018, 0.026, 0.042, 0.99))
	# Nave.
	draw_rect(Rect2(cx - w * 0.16, base - h * 0.145, w * 0.32, h * 0.155), Color(0.018, 0.028, 0.046, 0.995))
	draw_colored_polygon(PackedVector2Array([
		Vector2(cx - w * 0.19, base - h * 0.145), Vector2(cx - w * 0.06, base - h * 0.212),
		Vector2(cx + w * 0.08, base - h * 0.212), Vector2(cx + w * 0.20, base - h * 0.145),
	]), Color(0.023, 0.034, 0.054, 0.995))
	# Broken arches along the nave.
	for i in range(4):
		var ax := cx - w * 0.13 + i * w * 0.085
		var ay := base - h * 0.090
		draw_arc(Vector2(ax, ay), w * 0.026, PI, TAU, 12, Color(0.035, 0.050, 0.074, 0.95), 2.2, true)
		draw_rect(Rect2(ax - w * 0.027, ay, 2.0, h * 0.09), Color(0.035, 0.050, 0.074, 0.90))
		# Faint blue window behind each arch.
		if i % 2 == 0:
			draw_rect(Rect2(ax - w * 0.010, ay - h * 0.030, w * 0.020, h * 0.030), Color(0.20, 0.44, 0.66, 0.20))
	# Bell tower.
	var tx := cx - w * 0.115
	draw_rect(Rect2(tx - w * 0.043, base - h * 0.305, w * 0.086, h * 0.205), Color(0.019, 0.030, 0.050, 0.995))
	draw_colored_polygon(PackedVector2Array([
		Vector2(tx - w * 0.054, base - h * 0.305), Vector2(tx, base - h * 0.405),
		Vector2(tx + w * 0.054, base - h * 0.305),
	]), Color(0.023, 0.036, 0.057, 0.995))
	draw_rect(Rect2(tx - w * 0.020, base - h * 0.358, w * 0.040, h * 0.038), Color(0.010, 0.019, 0.032, 0.97))
	draw_arc(Vector2(tx, base - h * 0.345), w * 0.014, 0, TAU, 12, Color(0.60, 0.66, 0.64, 0.55), 1.2, true)
	# The great salt mosaic wheel glowing in the abbey floor/west front.
	var wheel_c := Vector2(cx + w * 0.065, base - h * 0.085)
	var wr := w * 0.115
	for k in range(6):
		draw_circle(wheel_c, wr * (0.75 + 0.30 * k), Color(glow.r, glow.g, glow.b, 0.020 + 0.004 * (5 - k)))
	# Rays behind the wheel.
	for k in range(16):
		var a := float(k) * TAU / 16.0 + (anim_time * 0.035 if not reduce_motion else 0.0)
		var d := Vector2(cos(a), sin(a))
		draw_line(wheel_c + d * wr * 0.95, wheel_c + d * wr * 2.25, Color(glow.r, glow.g, glow.b, 0.030), 1.4, true)
	# Wheel disc.
	draw_circle(wheel_c, wr, Color(0.018, 0.030, 0.050, 0.98))
	# 8x8 suggestive tessera ring (two concentric rings of colored glass).
	for ring in range(2):
		var rr := wr * (0.72 if ring == 0 else 0.38)
		var count := 16 if ring == 0 else 8
		for k in range(count):
			var a2 := float(k) * TAU / float(count) + ring * 0.19
			var p := wheel_c + Vector2(cos(a2), sin(a2)) * rr
			var col: Color = Data.TILE_COLORS[(k + ring * 3) % Data.TILE_COLORS.size()]
			var sz := wr * (0.15 if ring == 0 else 0.16)
			draw_set_transform(p, a2, Vector2.ONE)
			draw_rect(Rect2(-sz * 0.5, -sz * 0.5, sz, sz), Color(col.r, col.g, col.b, 0.72))
			draw_rect(Rect2(-sz * 0.5, -sz * 0.5, sz, sz), Color(glow.r, glow.g, glow.b, 0.50), false, 1.0)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_arc(wheel_c, wr, 0, TAU, 48, Color(glow.r, glow.g, glow.b, 0.92), 2.0, true)
	draw_arc(wheel_c, wr * 0.58, 0, TAU, 36, Color(glow.r, glow.g, glow.b, 0.65), 1.2, true)
	draw_circle(wheel_c, wr * 0.16, Color(1.0, 0.92, 0.72, 0.88))
	# Water reflections of the wheel.
	for i in range(9):
		var ry2 := base + h * (0.055 + i * 0.016)
		var rw := wr * (1.25 - i * 0.09) * (0.65 + 0.35 * sin(anim_time * 2.2 + i if not reduce_motion else i))
		draw_line(wheel_c + Vector2(-rw, ry2 - base), wheel_c + Vector2(rw, ry2 - base), Color(glow.r, glow.g, glow.b, 0.10 - i * 0.008), 1.5, true)
	# Causeway stones fading into tide.
	for i in range(7):
		var sx := w * (0.06 + i * 0.058)
		var sy := h * (0.755 + i * 0.010)
		draw_circle(Vector2(sx, sy), 2.2, Color(0.26, 0.34, 0.40, 0.32 - i * 0.025))
	# Lanterns along the shore.
	for i in range(3):
		var lx := w * (0.17 + i * 0.07)
		var ly := h * (0.735 + i * 0.012)
		for k in range(2):
			draw_circle(Vector2(lx, ly), 12.0 + k * 14.0, Color(glow.r, glow.g, glow.b, 0.030))
		draw_circle(Vector2(lx, ly), 1.8, Color(1.0, 0.88, 0.60, 0.78))
	# Sea mist.
	for i in range(5):
		var mx := fmod(float(i) * 131.0 + anim_time * (5.0 + i), w + 140.0) - 70.0 if not reduce_motion else w * (0.1 + i * 0.2)
		_ellipse(Vector2(mx, h * (0.775 + 0.032 * i)), w * 0.34, h * 0.022, Color(0.56, 0.66, 0.76, 0.026))
	# Slanted rain.
	for i in range(82):
		var speed := 230.0 + (i % 9) * 21.0
		var ln := h * (0.017 + (i % 5) * 0.004)
		var rx := fmod(float(i) * 73.0 + (anim_time * speed * 0.22 if not reduce_motion else 0.0), w + 80.0) - 20.0
		var ry := fmod(float(i) * 127.0 + (anim_time * speed if not reduce_motion else float(i) * 31.0), h + ln) - ln
		draw_line(Vector2(rx, ry), Vector2(rx - ln * 0.22, ry + ln), Color(0.72, 0.82, 0.94, 0.060 + 0.030 * (i % 3)), 0.9, true)
	# Side bronze rails.
	draw_line(Vector2(0, h * 0.07), Vector2(0, h * 0.93), Color(glow.r, glow.g, glow.b, 0.11), 2.0)
	draw_line(Vector2(w - 1.0, h * 0.07), Vector2(w - 1.0, h * 0.93), Color(glow.r, glow.g, glow.b, 0.11), 2.0)
	if high_contrast:
		draw_rect(Rect2(0, 0, w, h), Color(0.01, 0.02, 0.03, 0.22))


func _ellipse(center: Vector2, rx: float, ry: float, col: Color, n: int = 24) -> void:
	var pts := PackedVector2Array()
	for i in range(n):
		var a := TAU * float(i) / float(n)
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, col)
