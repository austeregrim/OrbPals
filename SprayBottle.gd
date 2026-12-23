extends Node2D

var is_spray_bottle: bool = true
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
var spray_cooldown: float = 0.0
var mist_particles: Array = []

func start_drop_to(spawn_pos: Vector2, landing_y: float):
	global_position = spawn_pos
	target_landing_y = landing_y
	is_dropping = true
	drop_bounces = 0
	velocity = Vector2(rand_range(-20.0, 20.0), 40.0)

func spray_now():
	var main = get_parent()
	for _i in range(7):
		mist_particles.append({
			"pos": Vector2(-8.0, -14.0),
			"vel": Vector2(rand_range(-90.0, -20.0), rand_range(-40.0, 30.0)),
			"life": 0.45,
			"max_life": 0.45
		})
	if AudioManager:
		AudioManager.play_mop_sweep()
	if not main:
		return
	if "doodle_canvas" in main and is_instance_valid(main.doodle_canvas):
		main.doodle_canvas.erase_in_radius(global_position, 60.0)
	if "active_pets" in main:
		for p in main.active_pets:
			if is_instance_valid(p) and p.global_position.distance_to(global_position) < 88.0:
				if p.has_method("on_sprayed_water"):
					p.call("on_sprayed_water")
	# Also wash away nearby scorch marks
	if "active_items" in main:
		var to_clean = []
		for it in main.active_items:
			if is_instance_valid(it) and it.get("effect_type") == "scorch_mark":
				if it.global_position.distance_to(global_position) < 70.0:
					to_clean.append(it)
		for it in to_clean:
			main.remove_item(it)

func _physics_process(delta):
	spray_cooldown = max(0.0, spray_cooldown - delta)
	var i = mist_particles.size() - 1
	while i >= 0:
		mist_particles[i]["life"] -= delta
		if mist_particles[i]["life"] <= 0.0:
			mist_particles.remove(i)
		else:
			mist_particles[i]["pos"] += mist_particles[i]["vel"] * delta
		i -= 1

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
		global_position = mp
		velocity = Vector2.ZERO
		if spray_cooldown <= 0.0:
			spray_cooldown = 0.22
			spray_now()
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
			spray_now()
		drag_history.clear()
		get_tree().set_input_as_handled()

func get_click_polygon() -> PoolVector2Array:
	var poly = PoolVector2Array()
	for i in range(8):
		var a = i * TAU / 8.0
		poly.append(global_position + Vector2(cos(a), sin(a)) * radius)
	return poly

func _draw():
	# Bottle body
	draw_rect(Rect2(Vector2(-10, -4), Vector2(20, 22)), Color("29b6f6"))
	draw_rect(Rect2(Vector2(-10, -4), Vector2(20, 22)), Color.white, false, 1.8)
	# Bottle neck & sprayer head
	draw_rect(Rect2(Vector2(-4, -12), Vector2(8, 8)), Color("eceff1"))
	draw_rect(Rect2(Vector2(-10, -18), Vector2(18, 6)), Color("eceff1"))
	draw_line(Vector2(6, -12), Vector2(12, -6), Color("ffffff"), 2.8)
	# Water droplet emblem on bottle
	draw_circle(Vector2(0, 9), 4.0, Color("e1f5fe"))
	draw_colored_polygon(PoolVector2Array([Vector2(-3.5, 8), Vector2(3.5, 8), Vector2(0, 1)]), Color("e1f5fe"))
	# Sparkling mist droplets
	for mp in mist_particles:
		var a = clamp(mp["life"] / mp["max_life"], 0.0, 1.0)
		draw_circle(mp["pos"], 2.8, Color(0.7, 0.95, 1.0, a * 0.9))
