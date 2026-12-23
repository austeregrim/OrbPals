extends Control

export(String) var icon_kind: String = "spray"

func setup(kind: String):
	icon_kind = kind
	anchor_right = 1.0
	anchor_bottom = 1.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	update()

func _draw():
	var c = rect_size * 0.5
	var s = min(rect_size.x, rect_size.y) * 0.34
	var w = Color.white
	match icon_kind:
		"spray":
			draw_rect(Rect2(c + Vector2(-s * 0.55, -s * 0.15), Vector2(s * 1.1, s * 1.15)), w)
			draw_rect(Rect2(c + Vector2(-s * 0.22, -s * 0.55), Vector2(s * 0.44, s * 0.45)), w)
			draw_rect(Rect2(c + Vector2(-s * 0.58, -s * 0.9), Vector2(s * 1.0, s * 0.38)), w)
			draw_circle(c + Vector2(-s * 0.95, -s * 0.7), 1.8, w)
			draw_circle(c + Vector2(-s * 1.1, -s * 0.4), 1.5, w)
		"bed":
			draw_rect(Rect2(c + Vector2(-s * 1.0, -s * 0.2), Vector2(s * 2.0, s * 0.75)), w)
			draw_circle(c + Vector2(-s * 0.85, s * 0.18), s * 0.38, w)
			draw_circle(c + Vector2(s * 0.85, s * 0.18), s * 0.38, w)
			draw_circle(c + Vector2(-s * 0.45, -s * 0.35), s * 0.36, Color(0.92, 0.94, 1.0))
			draw_circle(c + Vector2(s * 0.45, -s * 0.35), s * 0.36, Color(0.92, 0.94, 1.0))
		"bubble_wand":
			draw_line(c + Vector2(-s * 0.7, s * 0.9), c + Vector2(s * 0.15, -s * 0.05), w, 3.0)
			draw_arc(c + Vector2(s * 0.45, -s * 0.45), s * 0.52, 0, TAU, 16, w, 2.8)
			draw_circle(c + Vector2(-s * 0.45, -s * 0.65), 2.4, w)
		"trampoline":
			draw_rect(Rect2(c + Vector2(-s * 1.0, -s * 0.1), Vector2(s * 2.0, s * 0.38)), w)
			draw_line(c + Vector2(-s * 0.8, s * 0.25), c + Vector2(-s * 0.8, s * 0.88), w, 2.8)
			draw_line(c + Vector2(s * 0.8, s * 0.25), c + Vector2(s * 0.8, s * 0.88), w, 2.8)
			draw_arc(c + Vector2(0, -s * 0.25), s * 0.45, PI * 1.15, PI * 1.85, 8, w, 2.0)
		"crayon":
			var p = c + Vector2(-s * 0.15, 0)
			draw_line(p + Vector2(-s * 0.55, s * 0.55), p + Vector2(s * 0.65, -s * 0.65), w, 7.5)
			var tip = PoolVector2Array([
				p + Vector2(-s * 0.72, s * 0.36),
				p + Vector2(-s * 0.36, s * 0.72),
				p + Vector2(-s * 0.95, s * 0.95)
			])
			draw_colored_polygon(tip, w)
