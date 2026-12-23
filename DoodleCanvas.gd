extends Node2D

const MAX_STROKES = 40
const MAX_POINTS_PER_STROKE = 60
const STROKE_LIFETIME = 35.0
const FADE_DURATION = 6.0

var strokes: Array = []

func start_stroke(pos: Vector2, color: Color, width: float = 4.5) -> int:
	if strokes.size() >= MAX_STROKES:
		strokes.remove(0)
	var pts = PoolVector2Array()
	pts.append(pos)
	strokes.append({
		"points": pts,
		"color": color,
		"age": 0.0,
		"width": width
	})
	update()
	return strokes.size() - 1

func append_point(stroke_idx: int, pos: Vector2):
	if stroke_idx < 0 or stroke_idx >= strokes.size():
		return
	var s = strokes[stroke_idx]
	var pts: PoolVector2Array = s["points"]
	if pts.size() >= MAX_POINTS_PER_STROKE:
		return
	if pts.size() > 0 and pts[pts.size() - 1].distance_to(pos) < 5.0:
		return
	pts.append(pos)
	s["points"] = pts
	s["age"] = 0.0
	update()

func erase_in_radius(pos: Vector2, rad: float):
	if strokes.empty():
		return
	var removed = false
	var i = strokes.size() - 1
	while i >= 0:
		var pts: PoolVector2Array = strokes[i]["points"]
		var hit = false
		for p in pts:
			if p.distance_to(pos) <= rad:
				hit = true
				break
		if hit:
			strokes.remove(i)
			removed = true
		i -= 1
	if removed:
		update()

func _process(delta):
	if strokes.empty():
		return
	var i = strokes.size() - 1
	while i >= 0:
		strokes[i]["age"] += delta
		if strokes[i]["age"] >= STROKE_LIFETIME:
			strokes.remove(i)
		i -= 1
	update()

func _draw():
	for s in strokes:
		var pts: PoolVector2Array = s["points"]
		if pts.size() < 2:
			if pts.size() == 1:
				var dc: Color = s["color"]
				dc.a = 0.9
				draw_circle(pts[0], float(s["width"]) * 0.6, dc)
			continue
		var age = float(s["age"])
		var alpha = 1.0
		if age > STROKE_LIFETIME - FADE_DURATION:
			alpha = clamp((STROKE_LIFETIME - age) / FADE_DURATION, 0.0, 1.0)
		var col: Color = s["color"]
		col.a = alpha * 0.92
		draw_polyline(pts, col, float(s["width"]), true)
