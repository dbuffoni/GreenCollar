class_name Sign
extends Control
## The drawing of a card category, so that colour is never the only clue: aim, crate, cross, lightning.
var cat := 0
var tint := Ui.INK


func _init(c: int, px: float, col: Color) -> void:
	cat = c
	tint = col
	custom_minimum_size = Vector2(px, px)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var s := minf(size.x, size.y)
	var o := (size - Vector2(s, s)) * 0.5
	var w := maxf(2.0, s * 0.09)
	var at := func(x: float, y: float) -> Vector2: return o + Vector2(x, y) * s
	match cat:
		0:
			draw_arc(at.call(0.5, 0.5), s * 0.32, 0.0, TAU, 40, tint, w, true)
			for d: Array in [[0.5, 0.0, 0.5, 0.32], [0.5, 0.68, 0.5, 1.0], [0.0, 0.5, 0.32, 0.5], [0.68, 0.5, 1.0, 0.5]]:
				draw_line(at.call(d[0], d[1]), at.call(d[2], d[3]), tint, w, true)
		1:
			draw_rect(Rect2(at.call(0.08, 0.14), Vector2(0.84, 0.74) * s), tint, false, w)
			draw_line(at.call(0.13, 0.51), at.call(0.87, 0.51), tint, w)
			draw_line(at.call(0.5, 0.19), at.call(0.5, 0.46), tint, w)
		2:
			draw_rect(Rect2(at.call(0.36, 0.06), Vector2(0.28, 0.88) * s), tint)
			for x: float in [0.06, 0.64]:                    # no overlap: it may be see-through
				draw_rect(Rect2(at.call(x, 0.36), Vector2(0.3, 0.28) * s), tint)
		3:
			draw_colored_polygon(PackedVector2Array([at.call(0.62, 0.0), at.call(0.16, 0.58), at.call(0.46, 0.58), at.call(0.36, 1.0), at.call(0.84, 0.38), at.call(0.54, 0.38)]), tint)
