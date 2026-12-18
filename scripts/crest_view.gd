extends Control
## Title emblem: a circular salt-mosaic wheel with a missing golden shard.

const Data = preload("res://scripts/data.gd")

var anim_time := 0.0
var reduce_motion := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(116, 116)


func _process(delta: float) -> void:
	if reduce_motion:
		return
	anim_time += delta
	queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var pulse := 1.0 + (sin(anim_time * 1.5) * 0.035 if not reduce_motion else 0.0)
	for r in [54.0, 44.0, 33.0]:
		draw_circle(c, r * pulse, Color(0.94, 0.78, 0.48, 0.022 + (54.0 - r) * 0.0015))
	# Outer tide ring: two waves circling the wheel.
	draw_arc(c, 49.0, 0, TAU, 48, Color(0.52, 0.72, 0.82, 0.55), 1.8, true)
	draw_arc(c, 45.0, -0.4, PI * 0.75, 36, Color(0.94, 0.78, 0.48, 0.80), 1.5, true)
	# Disc.
	draw_circle(c, 42.0, Color(0.040, 0.058, 0.082, 0.98))
	draw_arc(c, 42.0, 0, TAU, 48, Color(0.86, 0.70, 0.42, 0.95), 2.2, true)
	# Radial glass tesserae: 8 spokes, 3 rings.
	for ring in range(3):
		var rr := 13.0 + ring * 11.0
		var count := 8 + ring * 4
		for k in range(count):
			var a := float(k) * TAU / float(count) + ring * 0.12 + (anim_time * 0.03 if not reduce_motion else 0.0)
			var p := c + Vector2(cos(a), sin(a)) * rr
			var col: Color = Data.TILE_COLORS[(k + ring * 2) % Data.TILE_COLORS.size()]
			var sz := 4.2 + ring * 0.7
			if ring == 2 and k == 3:
				# Missing shard: a dark socket with a gold outline.
				draw_set_transform(p, a, Vector2.ONE)
				draw_rect(Rect2(-sz, -sz, sz * 2, sz * 2), Color(0.012, 0.020, 0.032, 0.98))
				draw_rect(Rect2(-sz, -sz, sz * 2, sz * 2), Color(1.0, 0.86, 0.50, 0.96), false, 1.4)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				continue
			draw_set_transform(p, a, Vector2.ONE)
			draw_rect(Rect2(-sz, -sz, sz * 2, sz * 2), col.darkened(0.18))
			draw_rect(Rect2(-sz + 1.2, -sz + 1.2, sz * 2 - 2.4, sz * 2 - 2.4), col.lightened(0.24).lerp(Color(1, 0.93, 0.74), 0.22))
			draw_rect(Rect2(-sz, -sz, sz * 2, sz * 2), Color(0.82, 0.66, 0.38, 0.78), false, 1.0)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Center salt star.
	for k in range(4):
		var a2 := float(k) * PI * 0.5 + PI * 0.25
		var d := Vector2(cos(a2), sin(a2))
		draw_line(c, c + d * 10.5, Color(1.0, 0.90, 0.62, 0.86), 1.4, true)
	draw_circle(c, 3.6, Color(0.98, 0.86, 0.56, 0.95))
	# A loose golden shard floating just outside the ring.
	var drop := Vector2(c.x + 37.0, c.y + 37.0 + (sin(anim_time * 1.8) * 1.5 if not reduce_motion else 0.0))
	draw_set_transform(drop, 0.32, Vector2.ONE)
	draw_rect(Rect2(-5.0, -5.0, 10.0, 10.0), Color(0.96, 0.76, 0.34, 0.98))
	draw_rect(Rect2(-5.0, -5.0, 10.0, 10.0), Color(1.0, 0.94, 0.72, 0.95), false, 1.1)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
