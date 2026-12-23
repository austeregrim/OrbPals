extends Node2D

const PALETTE = ["ff5252", "ffab40", "ffd740", "69f0ae", "40c4ff", "b388ff", "ff80ab"]

var is_crayon: bool = true
var is_food: bool = false
var is_toy: bool = false

var radius: float = 18.0
var color_idx: int = 0
var velocity: Vector2 = Vector2.ZERO
var is_dragging: bool = false
var prev_mouse_pos: Vector2 = Vector2.ZERO
var press_pos: Vector2 = Vector2.ZERO
var press_time: float = 0.0
var was_dragged: bool = false
var drag_history: Array = []

var is_dropping: bool = false
var target_landing_y: float = -1.0
var drop_bounces: int = 0
var active_stroke_idx: int = -1
var pet_squiggle_timer: float = 0.0

func _ready():
	color_idx = randi() % PALETTE.size()

func get_current_color() -> Color:
	return Color(PALETTE[color_idx % PALETTE.size()])

func start_drop_to(spawn_pos: Vector2, landing_y: float):
	global_position = spawn_pos
	target_landing_y = landing_y
	is_dropping = true
	drop_bounces = 0
	velocity = Vector2(rand_range(-20.0, 20.0), 40.0)

func apply_pet_nudge(dir: Vector2):
	var main = get_parent()
	velocity = dir.normalized() * 140.0
	is_dropping = false
	pet_squiggle_timer = 0.75
	if main and "doodle_canvas" in main and is_instance_valid(main.doodle_canvas):
		active_stroke_idx = main.doodle_canvas.start_stroke(global_position + Vector2(0, 14.0), get_current_color(), 4.5)

func _physics_process(delta):
	var vp = get_viewport().get_visible_rect().size if get_viewport() else OS.window_size
	var main = get_parent()
	var floor_y = vp.y - radius
	if main and main.has_method("get_play_area_bottom"):
		floor_y = main.call("get_play_area_bottom") - radius

	if is_dragging:
		is_dropping = false
		var mp = prev_mouse_pos if prev_mouse_pos != Vector2.ZERO else get_global_mouse_position()
		mp.x = clamp(mp.x, radius + 6.0, vp.x - radius - 6.0)
		mp.y = clamp(mp.y, radius + 6.0, floor_y)
		global_position = mp
		velocity = Vector2.ZERO
		if main and "doodle_canvas" in main and is_instance_valid(main.doodle_canvas):
			var tip_pos = global_position + Vector2(0, 14.0)
			if active_stroke_idx == -1:
				active_stroke_idx = main.doodle_canvas.start_stroke(tip_pos, get_current_color(), 5.0)
			else:
				main.doodle_canvas.append_point(active_stroke_idx, tip_pos)
			if "active_pets" in main:
				for p in main.active_pets:
					if is_instance_valid(p) and p.has_method("on_doodle_drawn"):
						p.call("on_doodle_drawn", tip_pos)
		var now = OS.get_ticks_msec() * 0.001
		drag_history.append({"pos": mp, "time": now})
		while drag_history.size() > 0 and (now - drag_history[0].time) > 0.14:
			drag_history.remove(0)
	elif is_dropping:
		velocity.y += 380.0 * delta
		global_position += velocity * delta
		global_position.x = clamp(global_position.x, radius + 6.0, vp.x - radius - 6.0)
		if global_position.y >= target_landing_y:
			global_position.y = target_landing_y
			if drop_bounces < 1 and abs(velocity.y) > 80.0:
				velocity.y = -velocity.y * 0.28
				velocity.x *= 0.5
				drop_bounces += 1
			else:
				velocity = Vector2.ZERO
				is_dropping = false
	else:
		velocity *= 0.92
		global_position += velocity * delta
		global_position.x = clamp(global_position.x, radius + 6.0, vp.x - radius - 6.0)
		global_position.y = clamp(global_position.y, radius + 6.0, floor_y)
		if pet_squiggle_timer > 0.0:
			pet_squiggle_timer -= delta
			if main and "doodle_canvas" in main and is_instance_valid(main.doodle_canvas):
				main.doodle_canvas.append_point(active_stroke_idx, global_position + Vector2(0, 14.0))
			if pet_squiggle_timer <= 0.0:
				active_stroke_idx = -1
	update()

func _input(event):
	if event is InputEventMouseButton and event.device == -1:
		return
	var touch_pos = Vector2.ZERO
	var is_press = false
	var is_release = false
	var now = OS.get_ticks_msec() * 0.001
	if event is InputEventMouseButton and event.button_index == BUTTON_LEFT:
		touch_pos = event.global_position
		is_press = event.pressed
		is_release = not event.pressed
	elif event is InputEventMouseMotion and is_dragging:
		touch_pos = event.global_position
		prev_mouse_pos = touch_pos
		if touch_pos.distance_to(press_pos) > 12.0:
			was_dragged = true
		return
	elif event is InputEventScreenTouch:
		touch_pos = event.position
		is_press = event.pressed
		is_release = not event.pressed
	elif event is InputEventScreenDrag and is_dragging:
		touch_pos = event.position
		prev_mouse_pos = touch_pos
		if touch_pos.distance_to(press_pos) > 12.0:
			was_dragged = true
		return

	if is_press:
		var is_mobile = (OS.get_name() == "Android" or OS.has_feature("mobile"))
		var grab_r = max(radius * 2.4, 48.0) if is_mobile else radius * 1.8
		if touch_pos.distance_to(global_position) <= grab_r:
			is_dragging = true
			active_stroke_idx = -1
			press_pos = touch_pos
			press_time = now
			was_dragged = false
			prev_mouse_pos = touch_pos
			drag_history.clear()
			get_tree().set_input_as_handled()
	elif is_release and is_dragging:
		is_dragging = false
		active_stroke_idx = -1
		var main = get_parent()
		if main and main.has_method("is_over_trash_can") and main.call("is_over_trash_can", global_position):
			if main.has_method("remove_item"):
				main.call("remove_item", self)
			get_tree().set_input_as_handled()
			return
		if not was_dragged and (now - press_time) < 0.35:
			color_idx = (color_idx + 1) % PALETTE.size()
			if AudioManager:
				AudioManager.play_button_beep()
		drag_history.clear()
		get_tree().set_input_as_handled()

func get_click_polygon() -> PoolVector2Array:
	var poly = PoolVector2Array()
	for i in range(8):
		var a = i * TAU / 8.0
		poly.append(global_position + Vector2(cos(a), sin(a)) * radius)
	return poly

func _draw():
	var col = get_current_color()
	# Crayon body
	draw_rect(Rect2(Vector2(-7, -18), Vector2(14, 26)), col)
	draw_rect(Rect2(Vector2(-7, -18), Vector2(14, 26)), Color.white, false, 1.5)
	# Paper wrapper band
	draw_rect(Rect2(Vector2(-7, -10), Vector2(14, 12)), Color(0.96, 0.96, 0.98, 0.92))
	draw_line(Vector2(-7, -4), Vector2(7, -4), col.darkened(0.25), 2.0)
	# Colored tip pointing downward
	var tip = PoolVector2Array([Vector2(-6, 8), Vector2(6, 8), Vector2(0, 18)])
	draw_colored_polygon(tip, col)
	draw_polyline(PoolVector2Array([tip[0], tip[1], tip[2], tip[0]]), Color.black, 1.5, true)
