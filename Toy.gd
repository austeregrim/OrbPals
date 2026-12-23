extends Node2D

export(float) var radius = 18.0
export(float) var gravity = 350.0
export(float) var bounce = 0.75

# Type tag for reliable detection
var is_food = false
var is_toy = true

# Toy Sub-type: "ball", "chew", "stuffed_animal", "boombox"
export(String) var toy_type: String = "ball"

# Chew Toy degradation
var durability: float = 100.0
var max_durability: float = 100.0

# Stuffed Animal persistent ownership
var owner_pet_id: String = ""
var owner_pet: Node = null
var is_being_guarded: bool = false

# Boombox properties
var current_track: int = 0 # 0 = OFF, 1..5 = Tracks
var recent_smack_times: Array = []
var is_broken: bool = false
var beat_anim_timer: float = 0.0
var repair_tap_count: int = 0

# Juice & gesture timers
var squeak_anim_timer: float = 0.0
var chew_wiggle_timer: float = 0.0
var bounce_flex: float = 0.0
var press_pos: Vector2 = Vector2.ZERO
var press_time: float = 0.0
var was_dragged: bool = false

var track_names = [
	"OFF",
	"1: Orb Bop",
	"2: Chill Lounge",
	"3: Pal Dance",
	"4: Spooky Groove",
	"5: Star Chiptune"
]

var velocity = Vector2.ZERO
var is_dragging = false
var drag_positions = []
var prev_mouse_pos = Vector2.ZERO

# Elemental status ("normal", "fire", "ice", "lightning", "wind")
var elemental_state: String = "normal"
var elemental_timer: float = 0.0

# 3D Depth coordinates
var x_pos: float = 0.0
var z_depth: float = 0.0
var y_height: float = 0.0
var z_vel: float = 0.0

func get_depth_scale(z: float) -> float:
	return lerp(1.0, 0.85, z)

var ContextMenuScene = preload("res://ContextMenu.tscn")

func _ready():
	if toy_type == "ball":
		radius = 18.0
		gravity = 350.0
		bounce = 0.75
		velocity = Vector2(rand_range(-150.0, 150.0), -100.0)
	elif toy_type == "chew":
		radius = 16.0
		gravity = 0.0
		bounce = 0.0
		velocity = Vector2.ZERO
	elif toy_type == "stuffed_animal":
		radius = 18.0
		gravity = 0.0
		bounce = 0.0
		velocity = Vector2.ZERO
	elif toy_type == "boombox":
		radius = 24.0
		gravity = 0.0
		bounce = 0.0
		velocity = Vector2.ZERO
	elif toy_type == "trampoline":
		radius = 28.0
		gravity = 0.0
		bounce = 0.0
		velocity = Vector2.ZERO
	elif toy_type == "bed":
		radius = 30.0
		gravity = 0.0
		bounce = 0.0
		velocity = Vector2.ZERO

func trigger_bounce_flex():
	bounce_flex = 1.0

func apply_element(elem_name: String):
	elemental_state = elem_name
	elemental_timer = 8.0 # 8 seconds of elemental effect
	if elem_name == "fire":
		bounce = 0.95
	elif elem_name == "ice":
		bounce = 0.4
	elif elem_name == "lightning":
		velocity *= 1.8
		velocity = velocity.clamped(1000.0)
	elif elem_name == "wind":
		velocity.y -= 250.0

var drag_history: Array = []
var is_dropping: bool = false
var target_landing_y: float = -1.0
var drop_bounces: int = 0

func start_drop_to(spawn_pos: Vector2, landing_y: float):
	global_position = spawn_pos
	target_landing_y = landing_y
	drop_bounces = 0
	if toy_type == "ball":
		is_dropping = false
		velocity = Vector2(rand_range(-130.0, 130.0), 60.0)
	else:
		is_dropping = true
		velocity = Vector2(rand_range(-20.0, 20.0), 40.0)

func _physics_process(delta):
	if elemental_timer > 0.0:
		elemental_timer -= delta
		if elemental_timer <= 0.0:
			elemental_state = "normal"
			bounce = 0.75
			
	if toy_type == "boombox" and current_track > 0 and not is_broken:
		beat_anim_timer += delta * 6.0
	if squeak_anim_timer > 0.0:
		squeak_anim_timer = max(0.0, squeak_anim_timer - delta)
	if chew_wiggle_timer > 0.0:
		chew_wiggle_timer = max(0.0, chew_wiggle_timer - delta)
	if bounce_flex > 0.0:
		bounce_flex = max(0.0, bounce_flex - delta * 4.5)
		
	scale = Vector2.ONE
	if is_dragging:
		is_dropping = false
		var mouse_pos = prev_mouse_pos if prev_mouse_pos != Vector2.ZERO else get_global_mouse_position()
		var is_mobile = (OS.get_name() == "Android" or OS.has_feature("mobile"))
		var edge_margin = 35.0 if is_mobile else 20.0
		var vp_size = get_viewport().get_visible_rect().size if get_viewport() else OS.window_size
		var main_drag = get_parent()
		var floor_limit = vp_size.y - edge_margin
		if main_drag and main_drag.has_method("get_play_area_bottom"):
			floor_limit = main_drag.call("get_play_area_bottom") - edge_margin
		mouse_pos.x = clamp(mouse_pos.x, edge_margin, vp_size.x - edge_margin)
		mouse_pos.y = clamp(mouse_pos.y, edge_margin, floor_limit)
		global_position = mouse_pos
		velocity = Vector2.ZERO
		
		var now = OS.get_ticks_msec() * 0.001
		drag_history.append({"pos": mouse_pos, "time": now})
		while drag_history.size() > 0 and (now - drag_history[0].time) > 0.14:
			drag_history.remove(0)
			
		prev_mouse_pos = mouse_pos
	else:
		if toy_type == "ball":

			velocity.y += gravity * delta
			global_position += velocity * delta
			
			var play_bounce_sfx = false
			
			# Floor bounce
			var vp_size = OS.window_size
			if get_viewport():
				vp_size = get_viewport().get_visible_rect().size
			var is_mobile = (OS.get_name() == "Android" or OS.has_feature("mobile"))
			var margin_y = 35.0 if is_mobile else radius
			var margin_x = 25.0 if is_mobile else radius
			var main_bounds = get_parent()
			var floor_y = vp_size.y - margin_y
			if main_bounds and main_bounds.has_method("get_play_area_bottom"):
				floor_y = main_bounds.call("get_play_area_bottom") - margin_y
			if global_position.y >= floor_y:
				if abs(velocity.y) > 50.0: play_bounce_sfx = true
				global_position.y = floor_y
				velocity.y = -velocity.y * bounce
				if elemental_state == "ice":
					velocity.x *= 0.998
				else:
					velocity.x *= 0.95
				
			# Ceiling bounce
			var ceiling_y = margin_y
			if global_position.y <= ceiling_y:
				if abs(velocity.y) > 50.0: play_bounce_sfx = true
				global_position.y = ceiling_y
				velocity.y = -velocity.y * bounce

			# Wall bounce
			if global_position.x <= margin_x:
				if abs(velocity.x) > 50.0: play_bounce_sfx = true
				global_position.x = margin_x
				velocity.x = -velocity.x * bounce
			elif global_position.x >= vp_size.x - margin_x:
				if abs(velocity.x) > 50.0: play_bounce_sfx = true
				global_position.x = vp_size.x - margin_x
				velocity.x = -velocity.x * bounce

			# Desktop Window Bounces for Ball
			var main = get_parent()
			if main and "desktop_window_manager" in main and is_instance_valid(main.desktop_window_manager):
				var rects = main.desktop_window_manager.get_window_rects()
				for rect in rects:
					var expanded = rect.grow(radius)
					if expanded.has_point(global_position):
						var dist_left = abs(global_position.x - rect.position.x)
						var dist_right = abs(global_position.x - rect.end.x)
						var dist_top = abs(global_position.y - rect.position.y)
						var dist_bottom = abs(global_position.y - rect.end.y)
						
						var min_dist = min(min(dist_left, dist_right), min(dist_top, dist_bottom))
						if min_dist == dist_top and velocity.y > 0:
							if abs(velocity.y) > 50.0: play_bounce_sfx = true
							global_position.y = rect.position.y - radius
							velocity.y = -velocity.y * bounce
							velocity.x *= 0.95
						elif min_dist == dist_bottom and velocity.y < 0:
							if abs(velocity.y) > 50.0: play_bounce_sfx = true
							global_position.y = rect.end.y + radius
							velocity.y = -velocity.y * bounce
						elif min_dist == dist_left and velocity.x > 0:
							if abs(velocity.x) > 50.0: play_bounce_sfx = true
							global_position.x = rect.position.x - radius
							velocity.x = -velocity.x * bounce
						elif min_dist == dist_right and velocity.x < 0:
							if abs(velocity.x) > 50.0: play_bounce_sfx = true
							global_position.x = rect.end.x + radius
							velocity.x = -velocity.x * bounce

			if play_bounce_sfx and AudioManager:
				AudioManager.play_ball_bounce()

			# Ball collision with pets (wakes sleeping pets & bounces)
			if velocity.length() > 60.0 and main and ("active_pets" in main):
				for pet in main.active_pets:
					if is_instance_valid(pet) and global_position.distance_to(pet.global_position) < radius + pet.base_radius:
						if pet.has_method("wake_up_if_sleeping"):
							pet.call("wake_up_if_sleeping", "ball_hit")
						if AudioManager:
							AudioManager.play_thud()
						velocity = (global_position - pet.global_position).normalized() * velocity.length() * 0.75

		else:
			# Non-ball toys (Chew, Stuffed Animal, Boombox) drop from top to varied landing spot, then stay placed
			var vp_size = get_viewport().get_visible_rect().size if get_viewport() else OS.window_size
			var is_mobile = (OS.get_name() == "Android" or OS.has_feature("mobile"))
			var margin = 35.0 if is_mobile else max(radius, 25.0)
			var main_other = get_parent()
			var floor_limit = vp_size.y - margin
			if main_other and main_other.has_method("get_play_area_bottom"):
				floor_limit = main_other.call("get_play_area_bottom") - margin

			if is_dropping:
				velocity.y += 380.0 * delta
				global_position += velocity * delta
				global_position.x = clamp(global_position.x, margin, vp_size.x - margin)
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
				global_position += velocity * delta
				velocity *= 0.8
				
				if global_position.x < margin:
					global_position.x = margin
					velocity.x = 0.0
				elif global_position.x > vp_size.x - margin:
					global_position.x = vp_size.x - margin
					velocity.x = 0.0
					
				if global_position.y < margin:
					global_position.y = margin
					velocity.y = 0.0
				elif global_position.y > floor_limit:
					global_position.y = floor_limit
					velocity.y = 0.0

	update()


func _input(event):
	if event is InputEventMouseButton and event.device == -1:
		return

	var touch_pos = Vector2.ZERO
	var is_press = false
	var is_release = false
	var is_right_click = false
	var now = OS.get_ticks_msec() * 0.001

	if event is InputEventMouseButton:
		touch_pos = event.global_position
		is_press = event.pressed
		is_release = not event.pressed
		is_right_click = (event.button_index == BUTTON_RIGHT)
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
		drag_positions.append(touch_pos)
		prev_mouse_pos = touch_pos
		if touch_pos.distance_to(press_pos) > 14.0:
			was_dragged = true
		return

	if is_press:
		var is_mobile = (OS.get_name() == "Android" or OS.has_feature("mobile"))
		var touch_bonus = 25.0 if is_mobile else 10.0
		var grab_radius = max(radius * 2.8, 48.0 + touch_bonus)
		var dist = touch_pos.distance_to(global_position)
		if dist <= grab_radius:
			if is_right_click:
				var menu = ContextMenuScene.instance()
				get_parent().add_child(menu)
				menu.call("setup", self)
				get_tree().set_input_as_handled()
			else:
				is_dragging = true
				press_pos = touch_pos
				press_time = now
				was_dragged = false
				drag_positions.clear()
				drag_positions.append(touch_pos)
				prev_mouse_pos = touch_pos
				get_tree().set_input_as_handled()
	elif is_release and is_dragging:
		is_dragging = false
		var main = get_parent()
		if main and main.has_method("is_over_trash_can") and main.call("is_over_trash_can", global_position):
			if toy_type == "boombox" and AudioManager:
				AudioManager.stop_music()
			if main.has_method("remove_item"):
				main.call("remove_item", self)
			get_tree().set_input_as_handled()
			return

		# Boombox tap vs drag: only cycle track on a short tap, never when dragging!
		if toy_type == "boombox" and not was_dragged and (now - press_time) < 0.35:
			smack_boombox()
			drag_history.clear()
			get_tree().set_input_as_handled()
			return
			
		if drag_history.size() >= 2:
			var oldest = drag_history[0]
			var newest = drag_history[drag_history.size() - 1]
			var dt = newest.time - oldest.time
			if dt > 0.005:
				var toss_vel = (newest.pos - oldest.pos) / dt
				velocity = toss_vel * 1.15
				velocity = velocity.clamped(1200.0)
				
				if main and ("active_pets" in main):
					for pet in main.active_pets:
						if is_instance_valid(pet) and pet.has_method("on_toy_thrown"):
							pet.call("on_toy_thrown", self)
		drag_history.clear()
		get_tree().set_input_as_handled()


# Chew Toy mechanics
func chew_toy(amount: float):
	if toy_type != "chew":
		return
	durability -= amount
	chew_wiggle_timer = 0.25
	if AudioManager and randf() < 0.35:
		AudioManager.play_chew()
	if durability <= 0.0:
		break_toy()

func break_toy():
	if AudioManager:
		AudioManager.play_ball_pop()
	var main = get_parent()
	if main and main.has_method("remove_item"):
		main.call("remove_item", self)
	else:
		queue_free()

# Ball Squeak Burst (cozy replacement for permanently popping kid's ball)
func play_squeak_burst():
	if toy_type != "ball":
		return
	squeak_anim_timer = 0.35
	if AudioManager:
		AudioManager.play_ball_bounce(1.35)

func check_ball_pop_chance():
	if toy_type != "ball":
		return
	if randf() < 0.04:
		play_squeak_burst()

func repair_boombox():
	if toy_type != "boombox":
		return
	is_broken = false
	repair_tap_count = 0
	recent_smack_times.clear()
	if AudioManager:
		AudioManager.play_button_beep()

# Boombox Smack mechanics
func smack_boombox():
	if toy_type != "boombox":
		return
	if is_broken:
		repair_tap_count += 1
		if AudioManager:
			AudioManager.play_boombox_hit()
		if repair_tap_count >= 3:
			repair_boombox()
		return
		
	var now = OS.get_ticks_msec() * 0.001
	recent_smack_times.append(now)
	
	# Prune smacks older than 3.0 seconds
	var valid_smacks = []
	for t in recent_smack_times:
		if now - t <= 3.0:
			valid_smacks.append(t)
	recent_smack_times = valid_smacks

	if AudioManager:
		AudioManager.play_boombox_hit()

	if recent_smack_times.size() >= 4:
		is_broken = true
		repair_tap_count = 0
		current_track = 0
		if AudioManager:
			AudioManager.stop_music()
			AudioManager.play_boombox_break()
	else:
		current_track = (current_track + 1) % 6
		if AudioManager:
			AudioManager.play_boombox_track(current_track)


func apply_impulse(impulse: Vector2):
	velocity += impulse
	velocity = velocity.clamped(600.0)

func get_click_polygon() -> PoolVector2Array:
	var poly = PoolVector2Array()
	var padded_r = radius * scale.x
	for i in range(8):
		var angle = i * 2.0 * PI / 8.0
		poly.append(global_position + Vector2(cos(angle), sin(angle)) * padded_r)
	return poly

func _draw():
	if toy_type == "ball":
		_draw_ball()
	elif toy_type == "chew":
		_draw_chew_toy()
	elif toy_type == "stuffed_animal":
		_draw_stuffed_animal()
	elif toy_type == "boombox":
		_draw_boombox()
	elif toy_type == "trampoline":
		_draw_trampoline()
	elif toy_type == "bed":
		_draw_cozy_bed()

func _draw_ball():
	var colors = [Color("e53935"), Color("3949ab"), Color("fdd835"), Color("43a047")]
	if elemental_state == "fire":
		colors = [Color("ff4500"), Color("ff8c00"), Color("ffd700"), Color("ff1493")]
	elif elemental_state == "ice":
		colors = [Color("e0ffff"), Color("00ffff"), Color("1e90ff"), Color("b0c4de")]
	elif elemental_state == "lightning":
		colors = [Color("ffff00"), Color("ffffff"), Color("ffd700"), Color("ff8c00")]

	draw_circle(Vector2.ZERO, radius, Color(0, 0, 0))
	draw_circle(Vector2.ZERO, radius - 2.0, Color(1, 1, 1))
	
	var num_slices = 6
	for i in range(num_slices):
		var angle_start = i * 2.0 * PI / num_slices
		var angle_end = (i + 1) * 2.0 * PI / num_slices
		var color = colors[i % colors.size()]
		var points = PoolVector2Array([
			Vector2.ZERO,
			Vector2(cos(angle_end), sin(angle_end)) * (radius - 2.0),
			Vector2(cos(angle_start), sin(angle_start)) * (radius - 2.0)
		])
		draw_colored_polygon(points, color)
		
	draw_circle(Vector2.ZERO, radius * 0.25, Color(1, 1, 1))
	if squeak_anim_timer > 0.0:
		var prog = 1.0 - (squeak_anim_timer / 0.35)
		var ring_r = radius * (1.1 + prog * 1.1)
		draw_arc(Vector2.ZERO, ring_r, 0, 2 * PI, 20, Color(1.0, 0.95, 0.4, 1.0 - prog), 2.5)

func _draw_chew_toy():
	# Bone / Chew toy shape with degradation display & wiggle when gnawed
	var chew_ratio = clamp(durability / max_durability, 0.0, 1.0)
	var c_col = Color("ff7043").linear_interpolate(Color("8d6e63"), 1.0 - chew_ratio)
	var wiggle = Vector2(sin(chew_wiggle_timer * 60.0) * 3.0, 0.0) if chew_wiggle_timer > 0.0 else Vector2.ZERO
	
	# Draw bone knobs
	var r = radius * (0.8 + 0.2 * chew_ratio)
	draw_circle(wiggle + Vector2(-r * 0.6, -r * 0.4), r * 0.45, c_col)
	draw_circle(wiggle + Vector2(-r * 0.6, r * 0.4), r * 0.45, c_col)
	draw_circle(wiggle + Vector2(r * 0.6, -r * 0.4), r * 0.45, c_col)
	draw_circle(wiggle + Vector2(r * 0.6, r * 0.4), r * 0.45, c_col)
	
	# Central bone bar
	draw_rect(Rect2(wiggle + Vector2(-r * 0.6, -r * 0.35), Vector2(r * 1.2, r * 0.7)), c_col)
	draw_rect(Rect2(wiggle + Vector2(-r * 0.6, -r * 0.35), Vector2(r * 1.2, r * 0.7)), Color.black, false, 1.5)

func _draw_stuffed_animal():
	# Teddy bear stuffed animal shape
	var body_col = Color("ab47bc") # Purple plushie
	if is_being_guarded:
		body_col = Color("ec407a") # Warm guarded tone
		
	# Ears
	draw_circle(Vector2(-12, -14), 7, body_col)
	draw_circle(Vector2(12, -14), 7, body_col)
	draw_circle(Vector2(-12, -14), 4, Color("f48fb1"))
	draw_circle(Vector2(12, -14), 4, Color("f48fb1"))
	
	# Head & Body
	draw_circle(Vector2(0, 4), 14, body_col) # Body
	draw_circle(Vector2(0, -6), 12, body_col) # Head
	draw_circle(Vector2(0, -4), 5, Color("f48fb1")) # Snout
	
	# Eyes
	draw_circle(Vector2(-4, -8), 2, Color.black)
	draw_circle(Vector2(4, -8), 2, Color.black)
	draw_circle(Vector2(0, -5), 1.5, Color.black) # Nose

func _draw_boombox():
	# Retro Boombox
	var width = 42.0
	var height = 26.0
	var rect = Rect2(-width * 0.5, -height * 0.5, width, height)
	
	var main_col = Color("37474f") if not is_broken else Color("212121")
	draw_rect(rect, main_col)
	draw_rect(rect, Color("90a4ae") if not is_broken else Color("424242"), false, 2.0)
	
	# Handle
	draw_rect(Rect2(-width * 0.3, -height * 0.5 - 6.0, width * 0.6, 6.0), main_col, false, 2.0)
	
	# Twin Speakers
	var pulse = 0.0
	if current_track > 0 and not is_broken:
		pulse = sin(beat_anim_timer) * 2.0
		
	var spk_r = 7.0 + pulse
	draw_circle(Vector2(-width * 0.28, 0), spk_r, Color("263238"))
	draw_circle(Vector2(-width * 0.28, 0), spk_r * 0.5, Color("ffb74d") if current_track > 0 else Color("546e7a"))
	
	draw_circle(Vector2(width * 0.28, 0), spk_r, Color("263238"))
	draw_circle(Vector2(width * 0.28, 0), spk_r * 0.5, Color("ffb74d") if current_track > 0 else Color("546e7a"))
	
	# Cassette Door
	draw_rect(Rect2(-6, -6, 12, 12), Color("102027"))
	draw_rect(Rect2(-6, -6, 12, 12), Color("78909c"), false, 1.0)
	
	if is_broken:
		# Broken cracks
		draw_line(Vector2(-10, -8), Vector2(4, 6), Color("e53935"), 2.0)
		draw_line(Vector2(2, -10), Vector2(-6, 8), Color("e53935"), 1.5)

func _draw_trampoline():
	var dip = sin(bounce_flex * PI) * 8.0
	# Legs
	draw_line(Vector2(-24, 4), Vector2(-26, 20), Color("78909c"), 4.5)
	draw_line(Vector2(24, 4), Vector2(26, 20), Color("78909c"), 4.5)
	# Frame rim
	draw_rect(Rect2(Vector2(-28, -2), Vector2(56, 8)), Color("ffca28"))
	draw_rect(Rect2(Vector2(-28, -2), Vector2(56, 8)), Color.white, false, 1.8)
	# Flexing bounce mat
	var mat = PoolVector2Array([
		Vector2(-22, -2),
		Vector2(0, 6 + dip),
		Vector2(22, -2),
		Vector2(22, 4 + dip * 0.4),
		Vector2(-22, 4 + dip * 0.4)
	])
	draw_colored_polygon(mat, Color("00acc1"))
	draw_line(Vector2(-22, -1), Vector2(0, 5 + dip), Color("80deea"), 2.5)
	draw_line(Vector2(0, 5 + dip), Vector2(22, -1), Color("80deea"), 2.5)

func _draw_cozy_bed():
	# Soft oval pillow nest
	var pts = PoolVector2Array()
	for i in range(20):
		var a = i * TAU / 20.0
		pts.append(Vector2(cos(a) * 32.0, sin(a) * 16.0))
	draw_colored_polygon(pts, Color("9575cd"))
	var outline = pts
	outline.append(pts[0])
	draw_polyline(outline, Color("d1c4e9"), 2.5, true)
	# Inner plush cushion
	var inner = PoolVector2Array()
	for i in range(18):
		var a = i * TAU / 18.0
		inner.append(Vector2(cos(a) * 24.0, sin(a) * 11.0 + 1.0))
	draw_colored_polygon(inner, Color("ede7f6"))
	# Cute little folded blanket stripe
	draw_rect(Rect2(Vector2(-18, -3), Vector2(36, 9)), Color("f48fb1"))
	draw_line(Vector2(-18, -3), Vector2(18, -3), Color("fce4ec"), 2.0)

