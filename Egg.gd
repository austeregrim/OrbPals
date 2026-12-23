extends Node2D

signal hatched(egg_node, pet_data, hatch_pos)

var is_egg: bool = true
var is_food: bool = false
var is_toy: bool = false

var pet_data: Dictionary = {}
var incubation_duration: float = 120.0 # 2 minutes real time
var incubation_progress: float = 0.0

var radius: float = 24.0
var velocity: Vector2 = Vector2.ZERO
var gravity: float = 360.0
var bounce: float = 0.45

var is_dragging: bool = false
var press_pos: Vector2 = Vector2.ZERO
var press_time: float = 0.0
var was_dragged: bool = false
var prev_mouse_pos: Vector2 = Vector2.ZERO
var drag_history: Array = []

var wobble_timer: float = 0.0
var wobble_strength: float = 0.0
var tap_boost_cooldown: float = 0.0
var warmth_glow: float = 0.0
var chirp_timer: float = 0.0
var fx_particles: Array = []
var is_hatched: bool = false

var shell_color: Color = Color("fff3e0")
var spot_color: Color = Color("ab47bc")
var glow_color: Color = Color("d1c4e9")

func setup(data: Dictionary, start_progress: float = 0.0):
	pet_data = data.duplicate(true)
	incubation_progress = clamp(start_progress, 0.0, incubation_duration)
	var p_col = Color("ab47bc")
	if pet_data.has("primary_color"):
		p_col = Color(String(pet_data["primary_color"]))
	shell_color = p_col.lightened(0.32)
	spot_color = Color(String(pet_data.get("pattern_color", p_col.to_html())))
	glow_color = Color(String(pet_data.get("glow_color", "ffffff")))
	update()

func get_save_dict() -> Dictionary:
	return {
		"pet_data": pet_data,
		"incubation_progress": incubation_progress,
		"pos_x": global_position.x,
		"pos_y": global_position.y
	}

func apply_warmth(amount: float):
	if is_hatched:
		return
	incubation_progress = clamp(incubation_progress + amount, 0.0, incubation_duration)
	warmth_glow = 0.65
	wobble_strength = max(wobble_strength, 0.16)
	if randf() < 0.35:
		_spawn_particle("heart" if randf() < 0.6 else "sparkle")

func _spawn_particle(ptype: String):
	var col = Color("ff6b9d") if ptype == "heart" else Color("ffe066")
	fx_particles.append({
		"type": ptype,
		"pos": Vector2(rand_range(-14.0, 14.0), -radius * 1.1),
		"vel": Vector2(rand_range(-20.0, 20.0), rand_range(-46.0, -24.0)),
		"life": 1.0,
		"max_life": 1.0,
		"color": col
	})

func _input(event):
	if is_hatched:
		return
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
		if touch_pos.distance_to(press_pos) > 14.0:
			was_dragged = true
		return
	elif event is InputEventScreenTouch:
		touch_pos = event.position
		is_press = event.pressed
		is_release = not event.pressed
	elif event is InputEventScreenDrag and is_dragging:
		touch_pos = event.position
		prev_mouse_pos = touch_pos
		if touch_pos.distance_to(press_pos) > 14.0:
			was_dragged = true
		return

	if is_press:
		var is_mobile = (OS.get_name() == "Android" or OS.has_feature("mobile"))
		var grab_r = max(radius * 2.4, 52.0) if is_mobile else radius * 1.7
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
		if not was_dragged and (now - press_time) < 0.35:
			# Tap/pet the egg to warm & speed up hatching!
			if tap_boost_cooldown <= 0.0:
				tap_boost_cooldown = 0.35
				apply_warmth(6.0)
				wobble_strength = 0.25
				_spawn_particle("heart")
				_spawn_particle("sparkle")
				if AudioManager:
					AudioManager.play_button_beep()
		else:
			if drag_history.size() >= 2:
				var oldest = drag_history[0]
				var newest = drag_history[drag_history.size() - 1]
				var dt = newest.time - oldest.time
				if dt > 0.005:
					velocity = ((newest.pos - oldest.pos) / dt).clamped(650.0)
		drag_history.clear()
		get_tree().set_input_as_handled()

func _physics_process(delta):
	if is_hatched:
		return

	tap_boost_cooldown = max(0.0, tap_boost_cooldown - delta)
	warmth_glow = max(0.0, warmth_glow - delta)
	wobble_timer += delta * 14.0
	wobble_strength = max(0.0, wobble_strength - delta * 0.45)

	# Update FX particles
	var i = fx_particles.size() - 1
	while i >= 0:
		var pt = fx_particles[i]
		pt["life"] -= delta
		if pt["life"] <= 0.0:
			fx_particles.remove(i)
		else:
			pt["pos"] += pt["vel"] * delta
		i -= 1

	# Physics / dragging
	var vp = get_viewport().get_visible_rect().size if get_viewport() else OS.window_size
	var main = get_parent()
	var floor_y = vp.y - radius
	if main and main.has_method("get_play_area_bottom"):
		floor_y = main.call("get_play_area_bottom") - radius

	if is_dragging:
		var target_pos = prev_mouse_pos if prev_mouse_pos != Vector2.ZERO else get_global_mouse_position()
		target_pos.x = clamp(target_pos.x, radius + 12.0, vp.x - radius - 12.0)
		target_pos.y = clamp(target_pos.y, radius + 12.0, floor_y)
		global_position = target_pos
		velocity = Vector2.ZERO
		var now = OS.get_ticks_msec() * 0.001
		drag_history.append({"pos": target_pos, "time": now})
		while drag_history.size() > 0 and (now - drag_history[0].time) > 0.14:
			drag_history.remove(0)
	else:
		velocity.y += gravity * delta
		global_position += velocity * delta
		if global_position.y >= floor_y:
			global_position.y = floor_y
			if abs(velocity.y) > 40.0:
				velocity.y = -velocity.y * bounce
			else:
				velocity.y = 0.0
			velocity.x *= 0.85
		if global_position.x < radius + 8.0:
			global_position.x = radius + 8.0
			velocity.x = -velocity.x * bounce
		elif global_position.x > vp.x - radius - 8.0:
			global_position.x = vp.x - radius - 8.0
			velocity.x = -velocity.x * bounce

	# Advance incubation (2 minutes default, sped up by tapping & adult cuddles)
	incubation_progress += delta
	var pct = clamp(incubation_progress / max(1.0, incubation_duration), 0.0, 1.0)

	if pct >= 0.5 and pct < 0.85:
		chirp_timer += delta
		if chirp_timer >= 6.5:
			chirp_timer = 0.0
			wobble_strength = max(wobble_strength, 0.18)
			if AudioManager and not Settings.desktop_quiet_mode:
				AudioManager.play_button_beep()
	elif pct >= 0.85 and pct < 1.0:
		wobble_strength = max(wobble_strength, 0.14)
		chirp_timer += delta
		if chirp_timer >= 2.2:
			chirp_timer = 0.0
			wobble_strength = 0.28
			_spawn_particle("sparkle")

	if pct >= 1.0 and not is_hatched:
		is_hatched = true
		if AudioManager:
			AudioManager.play_material_pickup()
		emit_signal("hatched", self, pet_data, global_position)

	update()

func get_click_polygon() -> PoolVector2Array:
	var poly = PoolVector2Array()
	var rx = radius * 1.15
	var ry = radius * 1.4
	for i in range(10):
		var a = i * PI * 2.0 / 10.0
		poly.append(global_position + Vector2(cos(a) * rx, sin(a) * ry))
	return poly

func _draw():
	var pct = clamp(incubation_progress / max(1.0, incubation_duration), 0.0, 1.0)
	var angle = sin(wobble_timer) * wobble_strength

	# Ground shadow
	draw_circle(Vector2(0, radius * 0.92), radius * 0.72, Color(0, 0, 0, 0.24))

	# Warmth halo when tapped or warmed by older OrbPal
	if warmth_glow > 0.0:
		draw_circle(Vector2.ZERO, radius * (1.28 + warmth_glow * 0.3), Color(1.0, 0.85, 0.45, warmth_glow * 0.32))

	draw_set_transform(Vector2(0, radius * 0.35), angle, Vector2.ONE)
	var offset_y = -radius * 0.35

	# Build egg silhouette (wider at bottom, gently tapered at top)
	var egg_pts = PoolVector2Array()
	var steps = 20
	for i in range(steps):
		var a = i * PI * 2.0 / float(steps)
		var sx = cos(a) * radius * 0.88
		var sy = sin(a) * radius * 1.18
		if sy < 0:
			sx *= 0.82
		egg_pts.append(Vector2(sx, sy + offset_y))

	draw_colored_polygon(egg_pts, shell_color)
	# Decorative spots hinting at the OrbPal inside
	draw_circle(Vector2(-radius * 0.32, offset_y - radius * 0.28), 5.0, spot_color)
	draw_circle(Vector2(radius * 0.34, offset_y + radius * 0.12), 6.2, spot_color)
	draw_circle(Vector2(-radius * 0.12, offset_y + radius * 0.42), 4.2, spot_color)
	# Specular shine
	draw_circle(Vector2(-radius * 0.28, offset_y - radius * 0.56), 4.0, Color(1, 1, 1, 0.45))

	# Glowing outline
	var outline_pts = egg_pts
	outline_pts.append(egg_pts[0])
	draw_polyline(outline_pts, glow_color, 3.0, true)

	# Progressive cracks
	if pct >= 0.5:
		var crack_col = Color("fff59d") if pct >= 0.85 else Color(0.25, 0.2, 0.28, 0.85)
		var lw = 2.8 if pct >= 0.85 else 2.0
		var c1 = PoolVector2Array([
			Vector2(-6, offset_y - 4),
			Vector2(-1, offset_y + 2),
			Vector2(5, offset_y - 3),
			Vector2(9, offset_y + 3)
		])
		draw_polyline(c1, crack_col, lw, true)
	if pct >= 0.85:
		var c2 = PoolVector2Array([
			Vector2(-10, offset_y + 8),
			Vector2(-3, offset_y + 12),
			Vector2(3, offset_y + 7)
		])
		draw_polyline(c2, Color(1.0, 0.95, 0.6, 0.95), 2.5, true)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Subtle incubation progress ring arc at bottom of egg
	var bar_w = radius * 1.6
	var bar_y = radius * 1.28
	draw_line(Vector2(-bar_w * 0.5, bar_y), Vector2(bar_w * 0.5, bar_y), Color(0, 0, 0, 0.35), 4.0)
	draw_line(Vector2(-bar_w * 0.5, bar_y), Vector2(-bar_w * 0.5 + bar_w * pct, bar_y), Color("a5d6a7") if pct < 0.85 else Color("ffe066"), 4.0)

	# Rising hearts / sparkles
	for pt in fx_particles:
		var alpha = clamp(pt["life"] / pt["max_life"], 0.0, 1.0)
		var c = pt["color"]
		c.a = alpha
		var p = pt["pos"]
		if pt["type"] == "heart":
			draw_circle(p + Vector2(-2.2, -1.2), 2.5, c)
			draw_circle(p + Vector2(2.2, -1.2), 2.5, c)
			draw_colored_polygon(PoolVector2Array([p + Vector2(-4.5, -0.4), p + Vector2(4.5, -0.4), p + Vector2(0, 4.8)]), c)
		else:
			draw_line(p + Vector2(-3.5, 0), p + Vector2(3.5, 0), c, 1.8)
			draw_line(p + Vector2(0, -3.5), p + Vector2(0, 3.5), c, 1.8)
