extends Node2D

const BubbleScript = preload("res://Bubble.gd")

var is_bubble_wand: bool = true
var is_food: bool = false
var is_toy: bool = false

var radius: float = 20.0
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
var spawn_cooldown: float = 0.0
var last_bubble_pos: Vector2 = Vector2.ZERO

func start_drop_to(spawn_pos: Vector2, landing_y: float):
	global_position = spawn_pos
	target_landing_y = landing_y
	is_dropping = true
	drop_bounces = 0
	velocity = Vector2(rand_range(-20.0, 20.0), 40.0)

func _count_active_bubbles(main) -> int:
	var c = 0
	if main and "active_items" in main:
		for it in main.active_items:
			if is_instance_valid(it) and it.get("is_bubble") == true:
				c += 1
	return c

func puff_bubbles(count: int = 3):
	var main = get_parent()
	if not main or not ("active_items" in main):
		return
	for _i in range(count):
		if _count_active_bubbles(main) >= 14:
			break
		var b = BubbleScript.new()
		b.global_position = global_position + Vector2(rand_range(-10.0, 10.0), -18.0)
		b.velocity = Vector2(rand_range(-55.0, 55.0), rand_range(-70.0, -30.0))
		main.add_child(b)
		main.active_items.append(b)
	if AudioManager:
		AudioManager.play_ball_bounce(1.45)

func _physics_process(delta):
	spawn_cooldown = max(0.0, spawn_cooldown - delta)
	var vp = get_viewport().get_visible_rect().size if get_viewport() else OS.window_size
	var main = get_parent()
	var floor_y = vp.y - radius
	if main and main.has_method("get_play_area_bottom"):
		floor_y = main.call("get_play_area_bottom") - radius

	if is_dragging:
		is_dropping = false
		var mp = prev_mouse_pos if prev_mouse_pos != Vector2.ZERO else get_global_mouse_position()
		mp.x = clamp(mp.x, radius + 8.0, vp.x - radius - 8.0)
		mp.y = clamp(mp.y, radius + 8.0, floor_y)
		if mp.distance_to(last_bubble_pos) > 14.0 and spawn_cooldown <= 0.0:
			spawn_cooldown = 0.18
			last_bubble_pos = mp
			puff_bubbles(1)
		global_position = mp
		velocity = Vector2.ZERO
		var now = OS.get_ticks_msec() * 0.001
		drag_history.append({"pos": mp, "time": now})
		while drag_history.size() > 0 and (now - drag_history[0].time) > 0.14:
			drag_history.remove(0)
	elif is_dropping:
		velocity.y += 380.0 * delta
		global_position += velocity * delta
		global_position.x = clamp(global_position.x, radius + 8.0, vp.x - radius - 8.0)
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
		global_position.x = clamp(global_position.x, radius + 8.0, vp.x - radius - 8.0)
		global_position.y = clamp(global_position.y, radius + 8.0, floor_y)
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
			press_pos = touch_pos
			press_time = now
			was_dragged = false
			prev_mouse_pos = touch_pos
			last_bubble_pos = touch_pos
			drag_history.clear()
			get_tree().set_input_as_handled()
	elif is_release and is_dragging:
		is_dragging = false
		var main = get_parent()
		if main and main.has_method("is_over_trash_can") and main.call("is_over_trash_can", global_position):
			if main.has_method("remove_item"):
				main.call("remove_item", self)
			get_tree().set_input_as_handled()
			return
		if not was_dragged and (now - press_time) < 0.35:
			puff_bubbles(3)
		elif drag_history.size() >= 2:
			var dt = drag_history[drag_history.size() - 1].time - drag_history[0].time
			if dt > 0.005:
				velocity = ((drag_history[drag_history.size() - 1].pos - drag_history[0].pos) / dt).clamped(700.0)
		drag_history.clear()
		get_tree().set_input_as_handled()

func get_click_polygon() -> PoolVector2Array:
	var poly = PoolVector2Array()
	for i in range(8):
		var a = i * TAU / 8.0
		poly.append(global_position + Vector2(cos(a), sin(a)) * radius)
	return poly

func _draw():
	# Cute purple handle
	draw_line(Vector2(0, 20), Vector2(0, -4), Color("ab47bc"), 6.0)
	draw_circle(Vector2(0, 20), 4.0, Color("7b1fa2"))
	# Soap hoop ring with subtle iridescent film
	draw_circle(Vector2(0, -16), 13.0, Color(0.5, 0.9, 1.0, 0.25))
	draw_arc(Vector2(0, -16), 13.0, 0, TAU, 20, Color("e0f7fa"), 4.0)
	draw_arc(Vector2(0, -16), 11.5, 0, TAU, 20, Color("80deea"), 1.6)
