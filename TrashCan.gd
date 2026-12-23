extends Node2D

# Size of trash can hit area
const TRASH_RADIUS_DESKTOP = 36.0
const TRASH_RADIUS_TOUCH = 52.0
const TRASH_MARGIN = 55.0

var current_radius: float = TRASH_RADIUS_DESKTOP
var is_hot = false  # true when an item is being dragged nearby
var hot_timer = 0.0

func _ready():
	_update_position()

func _update_position():
	var vp_size = get_viewport_rect().size if get_viewport() else OS.window_size
	var main = get_parent()
	var is_touch = main and ((main.has_method("is_touch_input") and main.call("is_touch_input")) or (main.has_method("is_touch_layout") and main.call("is_touch_layout")))
	if is_touch:
		current_radius = TRASH_RADIUS_TOUCH
		var play_bottom = main.call("get_play_area_bottom") if main.has_method("get_play_area_bottom") else vp_size.y
		global_position = Vector2(vp_size.x - 56.0, play_bottom - 52.0)
	else:
		current_radius = TRASH_RADIUS_DESKTOP
		global_position = Vector2(vp_size.x - TRASH_MARGIN, vp_size.y - TRASH_MARGIN)

func _process(delta):
	_update_position()

	# Detect if any item is being dragged

	# Detect if any item is being dragged
	var main = get_parent()
	var any_dragging = false
	if main and "active_items" in main:
		for item in main.active_items:
			if is_instance_valid(item) and item.get("is_dragging") == true:
				any_dragging = true
				break

	if any_dragging:
		hot_timer = 0.3
	elif hot_timer > 0.0:
		hot_timer -= delta

	is_hot = hot_timer > 0.0
	update()

func is_point_inside(pos: Vector2) -> bool:
	return global_position.distance_to(pos) <= current_radius

func _draw():
	# Only draw when something is being dragged
	if not is_hot:
		return

	var r = current_radius
	var lid_color = Color("ef5350")  # Red lid when active
	var body_color = Color("b71c1c")
	var outline_col = Color(1, 1, 1, 0.9)

	# Shadow
	draw_circle(Vector2(0, 4), r * 0.8, Color(0, 0, 0, 0.3))

	# Bin body (trapezoid via polygon)
	var body_pts = PoolVector2Array([
		Vector2(-r * 0.55, -r * 0.1),
		Vector2( r * 0.55, -r * 0.1),
		Vector2( r * 0.45,  r * 0.7),
		Vector2(-r * 0.45,  r * 0.7),
	])
	draw_colored_polygon(body_pts, body_color)
	draw_polyline(PoolVector2Array([body_pts[0], body_pts[1], body_pts[2], body_pts[3], body_pts[0]]), outline_col, 2.5, true)

	# Stripes on body
	for i in range(3):
		var ty = lerp(-r * 0.05, r * 0.6, float(i + 1) / 4.0)
		draw_line(Vector2(-r * 0.5, ty), Vector2(r * 0.5, ty), Color(1, 1, 1, 0.15), 1.5)

	# Lid
	draw_rect(Rect2(-r * 0.65, -r * 0.22, r * 1.3, r * 0.18), lid_color)
	draw_rect(Rect2(-r * 0.65, -r * 0.22, r * 1.3, r * 0.18), outline_col, false, 2.0)
	# Handle
	draw_rect(Rect2(-r * 0.2, -r * 0.38, r * 0.4, r * 0.18), lid_color)
	draw_rect(Rect2(-r * 0.2, -r * 0.38, r * 0.4, r * 0.18), outline_col, false, 2.0)

	# Glow ring when item is directly over it
	var main = get_parent()
	if main and "active_items" in main:
		for item in main.active_items:
			if is_instance_valid(item) and item.get("is_dragging") == true:
				if is_point_inside(item.global_position):
					draw_arc(Vector2.ZERO, r * 1.1, 0, 2 * PI, 32, Color("ff1744"), 3.0)
					break
