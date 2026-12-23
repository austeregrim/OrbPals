extends Node2D

var is_bubble: bool = true
var is_food: bool = false
var is_toy: bool = false

var radius: float = 16.0
var velocity: Vector2 = Vector2.ZERO
var lifetime: float = 10.0
var phase: float = 0.0
var is_popped: bool = false
var pop_anim: float = 0.0
var tint_color: Color = Color("80deea")

func _ready():
	radius = rand_range(12.0, 20.0)
	phase = rand_range(0.0, TAU)
	var hues = [Color("80deea"), Color("f48fb1"), Color("ce93d8"), Color("fff59d"), Color("a5d6a7")]
	tint_color = hues[randi() % hues.size()]

func pop(_by_pet = null):
	if is_popped:
		return
	is_popped = true
	pop_anim = 0.18
	if AudioManager:
		AudioManager.play_ball_bounce(1.65)
	var main = get_parent()
	if main and "milestone_manager" in main and is_instance_valid(main.milestone_manager):
		main.milestone_manager.record_progress("bubble_popper", 1)
	update()

func _input(event):
	if is_popped:
		return
	if event is InputEventMouseButton and event.device == -1:
		return
	var is_press = false
	var pos = Vector2.ZERO
	if event is InputEventMouseButton and event.button_index == BUTTON_LEFT and event.pressed:
		is_press = true
		pos = event.global_position
	elif event is InputEventScreenTouch and event.pressed:
		is_press = true
		pos = event.position
	if is_press:
		var is_mobile = (OS.get_name() == "Android" or OS.has_feature("mobile"))
		var hit_r = max(radius * 2.1, 36.0) if is_mobile else radius * 1.4
		if pos.distance_to(global_position) <= hit_r:
			pop(null)
			get_tree().set_input_as_handled()

func _physics_process(delta):
	if is_popped:
		pop_anim -= delta
		if pop_anim <= 0.0:
			var main_p = get_parent()
			if main_p and main_p.has_method("remove_item"):
				main_p.call("remove_item", self)
			else:
				queue_free()
		else:
			update()
		return

	lifetime -= delta
	if lifetime <= 0.0:
		pop(null)
		return

	phase += delta * 2.4
	velocity.x = lerp(velocity.x, sin(phase) * 28.0, clamp(delta * 3.0, 0.0, 1.0))
	velocity.y = lerp(velocity.y, -26.0, clamp(delta * 2.5, 0.0, 1.0))
	global_position += velocity * delta

	var vp = get_viewport().get_visible_rect().size if get_viewport() else OS.window_size
	if global_position.x < radius + 4.0:
		global_position.x = radius + 4.0
		velocity.x = abs(velocity.x)
	elif global_position.x > vp.x - radius - 4.0:
		global_position.x = vp.x - radius - 4.0
		velocity.x = -abs(velocity.x)
	if global_position.y < radius + 6.0:
		global_position.y = radius + 6.0
		velocity.y = 12.0

	update()

func get_click_polygon() -> PoolVector2Array:
	var poly = PoolVector2Array()
	for i in range(8):
		var a = i * TAU / 8.0
		poly.append(global_position + Vector2(cos(a), sin(a)) * radius)
	return poly

func _draw():
	if is_popped:
		var t = 1.0 - clamp(pop_anim / 0.18, 0.0, 1.0)
		var ring_r = radius * (1.0 + t * 0.9)
		var c = Color(1.0, 1.0, 1.0, 1.0 - t)
		for i in range(6):
			var a = i * TAU / 6.0
			var d = Vector2(cos(a), sin(a))
			draw_line(d * (ring_r * 0.6), d * ring_r, c, 2.0)
		return

	var fill = tint_color
	fill.a = 0.24
	draw_circle(Vector2.ZERO, radius, fill)
	var rim = tint_color.lightened(0.28)
	rim.a = 0.85
	draw_arc(Vector2.ZERO, radius, 0, TAU, 20, rim, 2.0)
	draw_arc(Vector2.ZERO, radius * 0.72, PI * 1.15, PI * 1.55, 8, Color(1, 1, 1, 0.88), 2.2)
	draw_circle(Vector2(-radius * 0.32, -radius * 0.36), max(1.8, radius * 0.14), Color(1, 1, 1, 0.82))
