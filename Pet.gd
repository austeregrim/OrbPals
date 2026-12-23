extends Node2D

# State definitions
enum State {
	IDLE,
	WANDER,
	CHASE_CURSOR,
	CHASE_ITEM,
	EATING,
	SLEEPING,
	AGITATED,
	SICK,
	RETURNING_TO_DISPENSER,
	EMERGING_FROM_DISPENSER,
	RELIEVING_SELF,
	SELF_DISPENSE,
	WINDOW_SIT,
	PLAY_WITH_PET,
	DIGGING,
	BEGGING,
	DANCING,
	SEEK_ATTENTION,
	CUDDLE_BABY,
	PEEK_A_BOO
}

signal returned_to_box(breed_name)

# Voice Customization (0..3 versions, 0..2 pitches)
var voice_version: int = 0
var voice_pitch: int = 1
var footstep_timer: float = 0.0
var guarded_toy: Node = null


# Pet Identity & Custom Data
var pet_id: String = "grubby"
var pet_name: String = "Grubby"
export(float) var visual_range: float = 0.0 # 480.0 to 1440.0 (25% - 75% of 1920)
var genetic_seed: int = 123456
var life_stage: String = "adult" # hatchling, juvenile, adult, senior, deceased
var age_seconds: float = 0.0
var time_outside_dispenser_seconds: float = 0.0
var will_dig_on_arrival: bool = false
var self_dispense_phase: int = 0

# Procedural Features
var has_fur: bool = false
var fur_length: float = 7.0
var fur_color: Color = Color("ff6f61")
var has_antennae: bool = false
var antenna_length: float = 18.0
var antenna_color: Color = Color("ffff00")
var foot_shape: String = "circle" # "circle" or "oval"
var element_type_idx: int = 0
var ability_cooldown_timer: float = 0.0

# 6 New Procedural Anatomy Features
var wing_type: String = "none" # "none", "angel", "bat", "butterfly", "fin"
var wing_color: Color = Color("ffffff")
var tail_type: String = "none" # "none", "fox_fluff", "devil_fork", "beaver_paddle", "dragon_spikes"
var tail_color: Color = Color("ff7700")
var head_feature: String = "none" # "none", "unicorn_horn", "ram_horns", "dino_frill", "crown_spikes"
var horn_color: Color = Color("ffffaa")
var pattern_type: String = "solid" # "solid", "tiger_stripes", "leopard_spots", "galaxy_swirl", "belly_patch"
var pattern_color: Color = Color("333333")
var pupil_shape: String = "circle" # "circle", "cat_slit", "star", "heart", "plus"
var has_cheeks: bool = true
var cheek_color: Color = Color("ff6688")
var weight: float = 1.0 # 0.7 (lean) to 1.3 (chubby)
var bored_eater: bool = false # genetic trait causing pet to eat when bored

# Expanded Genetic Anatomy (limbs, arms & rare body emblem)
var leg_segments: int = 2 # 1 (stubby), 2 (knee), 3 (tall multi-jointed)
var has_arms: bool = false
var arm_segments: int = 1 # 1 or 2
var arm_style: String = "stubby" # "stubby", "long", "pincer", "flipper"
var body_emblem: String = "none" # "none", "heart", "star", "polka_dots", "lightning", "diamond"
var emblem_color: Color = Color("ffe066")

# Baby cuddling & egg warming
var baby_care_cooldown: float = 0.0
var cuddle_baby_target = null
var baby_cuddle_fx_timer: float = 0.0
var egg_warm_target = null

# Bath/mud, trampoline flip, peek-a-boo & doodle reactions
var dirtiness: float = 0.0
var flip_angle: float = 0.0
var flip_vel: float = 0.0
var trampoline_bounces: int = 0
var peek_cooldown: float = 0.0
var peek_side: int = 1
var peek_target_y: float = 200.0
var wet_shake_timer: float = 0.0
var doodle_react_cooldown: float = 0.0
var bed_sleep_fx_timer: float = 0.0

# Multi-pet social & digging

var partner_pet = null
var social_timer: float = 0.0
var social_cooldown: float = 0.0
var social_emote_timer: float = 0.0
var dig_timer: float = 0.0
var heart_emote_timer: float = 0.0

# Toy re-engagement, dancing & attention timers
var toy_play_cooldown: float = 0.0
var toy_session_timer: float = 0.0
var chew_timer: float = 0.0
var last_toy_played = null
var dance_emote_timer: float = 0.0
var attention_hop_timer: float = 0.0
var attention_chirp_timer: float = 0.0
var ball_giggle_cooldown: float = 0.0

# Tactile gesture tracking (tap-tickle / rub-pet / drag-pickup)
var is_pointer_down: bool = false
var press_start_pos: Vector2 = Vector2.ZERO
var press_start_time: float = 0.0
var rub_accum_dist: float = 0.0
var is_petting_rub: bool = false
var pet_rub_emote_timer: float = 0.0

# Lightweight procedural FX particles & squash/hop juice
var fx_particles: Array = []
var visual_squash: Vector2 = Vector2.ONE
var hop_height: float = 0.0
var hop_vel: float = 0.0
var cuddle_fx_timer: float = 0.0

# Settings
export(Resource) var breed_data = null
export(float) var spring_k = 280.0
export(float) var damping = 14.0
export(float) var bounce_damping = 0.6
export(float) var gravity = 300.0
export(int) var num_points = 16
export(bool) var show_debug_stuffie_spot: bool = false
export(bool) var show_debug_visual_range: bool = false
export(bool) var has_snore_trait: bool = false



var active_breed = null

var base_radius = 20.0
var segment_positions = []

# 3D Depth coordinates
var x_pos: float = 0.0
var z_depth: float = 0.0
var y_height: float = 0.0
var z_vel: float = 0.0

func get_depth_scale(z: float) -> float:
	return lerp(1.0, 0.85, z)

# Stats & AI
const PetStats = preload("res://PetStats.gd")
var stats = null
var current_state = State.IDLE
var state_timer = 0.0
var decay_enabled = true

# Physics variables for outer points
var point_positions = PoolVector2Array()
var point_velocities = PoolVector2Array()
var target_relative_offsets = PoolVector2Array()

# Kinematics for center
var center_vel = Vector2.ZERO
var is_dragging = false
var drag_positions = []
var prev_mouse_pos = Vector2.ZERO
var stuffed_animal_spot: Vector2 = Vector2.ZERO
var drag_history: Array = []
var stuffie_carry_timer: float = 0.0



# Interaction targets
var target_item = null
var target_wander_pos = Vector2.ZERO

# Transition & Toilet variables
var transition_nozzle_pos = Vector2.ZERO
var pending_breed_res = null
var transition_scale = 1.0
var relieve_corner_pos = Vector2.ZERO
var relieve_had_accident: bool = false

# Foot stepping variables
var foot_positions = []
var foot_step_progress = []
var foot_step_start = []
var foot_step_target = []
var facing_dir = 1.0
var is_falling = false

# Eyes and face features (relative to center)
var eye_left_pos = Vector2.ZERO
var eye_right_pos = Vector2.ZERO
var mouth_pos = Vector2.ZERO
var look_dir = Vector2.RIGHT

# Colors
var outline_color = Color("ffffff") # White glow

# Shape drift reset
var shape_reset_timer = 0.0

# Head shake reaction
var head_shake_timer = 0.0
var head_shake_intensity = 0.0

# Ball hit tracking for anger escalation
var ball_hit_times = []   # timestamps of recent ball hits
var ball_hit_window = 10.0  # seconds within which hits are counted

# Toy play tracking — sustained play near toy
var toy_play_time = 0.0

# Poop proximity sickness
var poop_proximity_timer = 0.0

# Sick auto-return timer
var sick_auto_return_timer = 0.0

# State-restore from dispenser (breed switch state save/restore)
var pending_restore_stats = null  # Dictionary or null

# Window interaction
var window_border_targets = []   # Array of Vector2
var window_query_timer = 0.0
var window_sit_duration = 0.0

func _ready():
	# Initialize PetStats if not provided
	if stats == null:
		stats = PetStats.new()
		
	randomize()
	
	# Load default breed if none assigned
	if breed_data == null:
		breed_data = load("res://breeds/grubby.tres")
	active_breed = breed_data
	base_radius = active_breed.head_radius
	
	if visual_range <= 0.0:
		var breed_str = active_breed.breed_name if active_breed else "default"
		var h = abs((pet_id + "_" + pet_name + "_" + breed_str).hash())
		visual_range = lerp(480.0, 1440.0, float(h % 10000) / 10000.0)
	
	# Initialize segment trail positions
	segment_positions.clear()
	for i in range(active_breed.num_segments):
		segment_positions.append(global_position + Vector2.LEFT * (i * active_breed.segment_spacing))
		
	# Initialize foot arrays
	foot_positions.clear()
	foot_step_progress.clear()
	foot_step_start.clear()
	foot_step_target.clear()
	if active_breed.has_limbs:
		for _i in range(active_breed.num_limbs):
			foot_positions.append(global_position)
			foot_step_progress.append(1.0)
			foot_step_start.append(global_position)
			foot_step_target.append(global_position)
	
	# Initialize outer points in circle shape
	for i in range(num_points):
		var angle = i * 2.0 * PI / num_points
		var offset = Vector2(cos(angle), sin(angle)) * base_radius
		point_positions.append(global_position + offset)
		point_velocities.append(Vector2.ZERO)
		target_relative_offsets.append(offset)
		
	x_pos = global_position.x
	y_height = 0.0
	var horizon_y_ready = OS.window_size.y * 0.35
	var floor_max_y_ready = OS.window_size.y - base_radius
	z_depth = clamp((floor_max_y_ready - global_position.y) / max(floor_max_y_ready - horizon_y_ready, 1.0), 0.0, 1.0)

	_change_state(State.IDLE)

func _is_spot_reachable_and_valid(spot: Vector2) -> bool:
	var bounds = _get_viewport_bounds()
	var margin_x = base_radius + 50.0
	var margin_y = base_radius + 25.0
	if spot.x < bounds.position.x + margin_x or spot.x > bounds.end.x - margin_x:
		return false
	if spot.y < bounds.position.y + margin_y or spot.y > bounds.end.y - margin_y:
		return false
		
	var main_ref = get_parent()
	if main_ref and "desktop_window_manager" in main_ref and is_instance_valid(main_ref.desktop_window_manager):
		var rects = main_ref.desktop_window_manager.get_window_rects()
		for r in rects:
			if r.grow(base_radius + 20.0).has_point(spot):
				return false
	return true

func _get_or_create_stuffed_animal_spot() -> Vector2:
	var bounds = _get_viewport_bounds()
	
	if stuffed_animal_spot != Vector2.ZERO and _is_spot_reachable_and_valid(stuffed_animal_spot):
		return stuffed_animal_spot
		
	if is_instance_valid(guarded_toy) and _is_spot_reachable_and_valid(guarded_toy.global_position):
		stuffed_animal_spot = guarded_toy.global_position
		return stuffed_animal_spot
		
	var margin_x = clamp(base_radius + 65.0, 70.0, bounds.size.x * 0.25)
	var margin_y = base_radius + 30.0
	
	var spot_x = bounds.position.x + margin_x
	if int(genetic_seed) % 2 == 1:
		spot_x = bounds.end.x - margin_x
	var spot_y = bounds.end.y - margin_y
	
	var candidate = Vector2(spot_x, spot_y)
	if not _is_spot_reachable_and_valid(candidate):
		candidate = Vector2(bounds.position.x + bounds.size.x * 0.5, bounds.end.y - margin_y)
		
	stuffed_animal_spot = candidate
	return stuffed_animal_spot


func _find_closest_valid_pet_to_item(item: Node2D) -> Node:
	var main_ref = get_parent()
	if not main_ref or not ("active_pets" in main_ref):
		return null
	var closest_p = null
	var min_d = 999999.0
	for p in main_ref.active_pets:
		if is_instance_valid(p) and p.get("current_state") != State.SLEEPING and p.get("current_state") != State.SICK:
			var d = p.global_position.distance_to(item.global_position)
			var vr = p.get("visual_range") if ("visual_range" in p and p.visual_range > 0.0) else 1000.0
			if d <= vr and d < min_d:
				min_d = d
				closest_p = p
	return closest_p


func _process_stuffed_animal_retrieval(delta, bounds) -> bool:
	if current_state == State.RETURNING_TO_DISPENSER or current_state == State.EMERGING_FROM_DISPENSER:
		stuffie_carry_timer = 0.0
		return false
	var main_ref = get_parent()
	if main_ref and ("active_items" in main_ref):
		for item in main_ref.active_items:
			if is_instance_valid(item) and item.get("toy_type") == "stuffed_animal":
				var o_id = item.get("owner_pet_id")
				if o_id == "" or o_id == null:
					var closest_pet = _find_closest_valid_pet_to_item(item)
					if closest_pet:
						item.set("owner_pet_id", closest_pet.pet_id)
						item.set("owner_pet", closest_pet)
						item.set("is_being_guarded", true)
						o_id = closest_pet.pet_id
				if o_id == pet_id:
					guarded_toy = item

	if not is_instance_valid(guarded_toy) or guarded_toy.get("is_dragging"):
		stuffie_carry_timer = 0.0
		return false
		
	var target_spot = _get_or_create_stuffed_animal_spot()
	var dist_from_spot = guarded_toy.global_position.distance_to(target_spot)
	
	# Guard against intruders
	var intruder = _find_closest_other_pet()
	if is_instance_valid(intruder):
		var dist_to_stuffie = intruder.global_position.distance_to(guarded_toy.global_position)
		if dist_to_stuffie < 68.0:
			if AudioManager and randf() < 0.08:
				AudioManager.play_pet_emotion(self, "growl")
			var shove_dir = (intruder.global_position - guarded_toy.global_position).normalized()
			intruder.center_vel += shove_dir * 180.0
			if main_ref and "relationship_manager" in main_ref and is_instance_valid(main_ref.relationship_manager):
				main_ref.relationship_manager.modify_relationship(pet_id, intruder.pet_id, -3.0, -1.0)

	# Never hijack AI when dragging or handling higher-priority needs/states
	if is_dragging:
		stuffie_carry_timer = 0.0
		return false
	if current_state == State.SICK or current_state == State.SLEEPING or current_state == State.RELIEVING_SELF or current_state == State.EATING or current_state == State.DANCING:
		stuffie_carry_timer = 0.0
		return false
	if stats and (stats.hunger < 30.0 or stats.energy < 20.0 or stats.toilet >= 80.0):
		stuffie_carry_timer = 0.0
		return false

	# Check if stuffed animal needs returning
	if dist_from_spot > 40.0:
		var dist_to_toy = global_position.distance_to(guarded_toy.global_position)
		if dist_to_toy > base_radius + 25.0:
			stuffie_carry_timer = 0.0
			var nav_dir = (guarded_toy.global_position - global_position).normalized()
			center_vel = nav_dir * 110.0
		else:
			stuffie_carry_timer += delta
			var side_offset = Vector2((1.0 if center_vel.x >= 0 else -1.0) * (base_radius + 8.0), 0.0)
			guarded_toy.global_position = lerp(guarded_toy.global_position, global_position + side_offset, 0.4)
			
			var nav_dir = (target_spot - global_position).normalized()
			center_vel = nav_dir * 95.0
			
			var dist_to_target = global_position.distance_to(target_spot)
			if dist_to_target < 45.0 or stuffie_carry_timer > 2.5:
				var place_pos = global_position + side_offset
				place_pos.x = clamp(place_pos.x, bounds.position.x + 30.0, bounds.end.x - 30.0)
				place_pos.y = clamp(place_pos.y, bounds.position.y + 30.0, bounds.end.y - 30.0)
				
				guarded_toy.global_position = place_pos
				guarded_toy.velocity = Vector2.ZERO
				stuffed_animal_spot = place_pos
				stuffie_carry_timer = 0.0
				
				if AudioManager and randf() < 0.2:
					AudioManager.play_pet_emotion(self, "giggle")
		return true
	return false

func _physics_process(delta):
	var bounds = _get_viewport_bounds()

	# 1. Decay drives if enabled
	if decay_enabled:
		var is_moving = (center_vel.length() > 10.0 or current_state == State.WANDER or current_state == State.CHASE_ITEM or current_state == State.PLAY_WITH_PET or current_state == State.DIGGING)
		stats.decay(delta, is_moving)

	# 1.1 Cooldowns, hop juice, squash recovery & particles
	toy_play_cooldown = max(0.0, toy_play_cooldown - delta)
	social_cooldown = max(0.0, social_cooldown - delta)
	baby_care_cooldown = max(0.0, baby_care_cooldown - delta)
	peek_cooldown = max(0.0, peek_cooldown - delta)
	wet_shake_timer = max(0.0, wet_shake_timer - delta)
	doodle_react_cooldown = max(0.0, doodle_react_cooldown - delta)
	ball_giggle_cooldown = max(0.0, ball_giggle_cooldown - delta)
	pet_rub_emote_timer = max(0.0, pet_rub_emote_timer - delta)
	if hop_height > 0.0 or hop_vel != 0.0:
		hop_vel -= 520.0 * delta
		hop_height += hop_vel * delta
		if flip_vel != 0.0:
			flip_angle += flip_vel * delta
		if hop_height <= 0.0:
			hop_height = 0.0
			flip_vel = 0.0
			flip_angle = 0.0
			if abs(hop_vel) > 60.0:
				visual_squash = Vector2(1.18, 0.84)
			hop_vel = 0.0
	elif flip_angle != 0.0:
		flip_angle = lerp(flip_angle, 0.0, clamp(delta * 10.0, 0.0, 1.0))
	# Pop nearby floating bubbles on contact!
	var main_bub = get_parent()
	if main_bub and "active_items" in main_bub and current_state != State.RETURNING_TO_DISPENSER and current_state != State.EMERGING_FROM_DISPENSER:
		for it in main_bub.active_items:
			if is_instance_valid(it) and it.get("is_bubble") == true and it.get("is_popped") != true:
				if global_position.distance_to(it.global_position) < base_radius + float(it.get("radius")) + 10.0:
					it.call("pop", self)
					trigger_hop(110.0)
					if stats:
						stats.boredom = clamp(stats.boredom + 5.0, 0.0, 100.0)
						stats.affection = clamp(stats.affection + 3.0, 0.0, 100.0)
					spawn_fx_particle("sparkle", 2)
					break
	visual_squash = visual_squash.linear_interpolate(Vector2.ONE, clamp(delta * 10.0, 0.0, 1.0))
	_update_fx_particles(delta)

	# 1.15 Poop proximity sickness check (runs every physics tick!)
	_update_poop_proximity(delta)

	# 1.18 Stuffed animal cuddling comfort bonus
	if is_instance_valid(guarded_toy) and stats != null and global_position.distance_to(guarded_toy.global_position) < 65.0:
		if current_state == State.SLEEPING or stats.affection < 45.0:
			if current_state == State.SLEEPING:
				stats.energy = clamp(stats.energy + 4.0 * delta, 0.0, 100.0)
			stats.affection = clamp(stats.affection + 6.0 * delta, 0.0, 100.0)
			cuddle_fx_timer += delta
			if cuddle_fx_timer >= 2.0:
				cuddle_fx_timer = 0.0
				spawn_fx_particle("zzz" if current_state == State.SLEEPING else "heart", 1)
		
	# 1.2 Elemental Energy Charge & Discharge (Juvenile/Adult/Senior only)
	if can_use_ability() and stats != null:
		if stats.elemental_energy >= 100.0 and (current_state == State.WANDER or current_state == State.IDLE):
			stats.elemental_energy = 0.0
			_manifest_elemental_power()
		elif stats.agitation > 60.0 and stats.elemental_energy >= 30.0:
			stats.elemental_energy = max(0.0, stats.elemental_energy - 35.0)
			_manifest_elemental_power()
		
	# Check stuffed animal retrieval before general state evaluation
	var is_retrieving_stuffie = _process_stuffed_animal_retrieval(delta, bounds)
	if not is_retrieving_stuffie:
		_evaluate_states(delta)
		_update_state_behavior(delta)

	
	# 3. Calculate target deformation offsets based on current drives & states
	var spring_params = _update_deformed_targets(delta)
	var k = spring_params.k
	var dmp = spring_params.damping

	# 3.5. Update head shake and hit tracking
	if head_shake_timer > 0.0:
		head_shake_timer = max(0.0, head_shake_timer - delta)
		head_shake_intensity = lerp(head_shake_intensity, 0.0, delta * 6.0)
	# Expire old ball hits outside the window
	var now = OS.get_ticks_msec() * 0.001
	var i_clean = 0
	while i_clean < ball_hit_times.size():
		if now - ball_hit_times[i_clean] > ball_hit_window:
			ball_hit_times.remove(i_clean)
		else:
			i_clean += 1

	# 4. Center node movement
	bounds = _get_viewport_bounds()
	if is_dragging:
		wake_up_if_sleeping("dragged")

		var mouse_pos = prev_mouse_pos if prev_mouse_pos != Vector2.ZERO else get_global_mouse_position()
		global_position = mouse_pos
		center_vel = Vector2.ZERO
		
		drag_history.append({"pos": mouse_pos, "time": now})
		while drag_history.size() > 0 and (now - drag_history[0].time) > 0.14:
			drag_history.remove(0)

			
		var dist_moved = mouse_pos.distance_to(prev_mouse_pos) if prev_mouse_pos != Vector2.ZERO else 0.0
		if stats:
			if dist_moved > 45.0:
				# Only penalize violent shaking
				stats.agitation = clamp(stats.agitation + dist_moved * 0.008, 0.0, 100.0)
			else:
				stats.affection = clamp(stats.affection + 0.05, 0.0, 100.0)
				stats.agitation = clamp(stats.agitation - 0.1, 0.0, 100.0)
		prev_mouse_pos = mouse_pos
	else:
		# Check pet-to-pet touch wake up trigger
		var closest_other = _find_closest_other_pet()
		if is_instance_valid(closest_other):
			var touch_dist = base_radius + closest_other.base_radius + 4.0
			if global_position.distance_to(closest_other.global_position) <= touch_dist:
				if current_state == State.SLEEPING:
					wake_up_if_sleeping("touched")
				if closest_other.current_state == State.SLEEPING:
					closest_other.wake_up_if_sleeping("touched")

		# Physics movement
		var apply_grav = is_falling or current_state == State.EMERGING_FROM_DISPENSER

		if apply_grav:
			center_vel.y += gravity * delta

		# Apply friction
		center_vel *= 0.98

		# Apply velocity
		global_position += center_vel * delta
		
		# Track time outside dispenser and progress life stages (respects Settings.pet_aging_enabled)
		if current_state != State.RETURNING_TO_DISPENSER and current_state != State.EMERGING_FROM_DISPENSER:
			time_outside_dispenser_seconds += delta
			var old_stage = life_stage
			if Settings.pet_aging_enabled:
				if life_stage == "infant" or life_stage == "hatchling":
					if time_outside_dispenser_seconds >= 600.0: # 10 minutes real time
						life_stage = "child"
				elif life_stage == "child" or life_stage == "juvenile":
					if time_outside_dispenser_seconds >= 2700.0: # 45 minutes total (35 mins as child)
						life_stage = "adult"
				elif life_stage == "adult":
					if time_outside_dispenser_seconds >= 7200.0: # 2 hours total
						life_stage = "senior"

			if old_stage != life_stage:
				var main = get_parent()
				if main and main.has_method("update_pet_persistent_file"):
					main.call("update_pet_persistent_file", self)
				# Cozy growth celebration!
				trigger_hop(180.0)
				spawn_fx_particle("sparkle", 8)
				spawn_fx_particle("star", 4)
				if AudioManager:
					AudioManager.play_pet_emotion(self, "sing")

			if center_vel.length() > 20.0:
				weight = clamp(weight - delta * 0.00005, 0.7, 1.3)
		
		# Skip floor/wall clamping while smoothly flying back into the dispenser
		if current_state != State.RETURNING_TO_DISPENSER:
			# Calculate floor / platform landing
			var platform_y = bounds.end.y - base_radius
			var main = get_parent()
			if main and "desktop_window_manager" in main and is_instance_valid(main.desktop_window_manager):
				var window_rects = main.desktop_window_manager.get_window_rects()
				for rect in window_rects:
					if global_position.x >= rect.position.x - base_radius and global_position.x <= rect.end.x + base_radius:
						var top_y = rect.position.y - base_radius
						if global_position.y <= rect.position.y + 25 and top_y < platform_y:
							platform_y = top_y
							
			if global_position.y >= platform_y:
				global_position.y = platform_y
				if center_vel.y > 0:
					center_vel.y = -center_vel.y * bounce_damping
					if abs(center_vel.y) < 30.0:
						center_vel.y = 0.0
						is_falling = false
					center_vel.x *= 0.8
					
			# Center bounds collision (horizontal)
			var radius = base_radius
			if global_position.x < bounds.position.x + radius:
				global_position.x = bounds.position.x + radius
				center_vel.x = -center_vel.x * bounce_damping
				stats.agitation += 2.0
			elif global_position.x > bounds.end.x - radius:
				global_position.x = bounds.end.x - radius
				center_vel.x = -center_vel.x * bounce_damping
				stats.agitation += 2.0

			# Center bounds collision (vertical - fixed indentation so ceiling bounce always runs!)
			if global_position.y < bounds.position.y + radius:
				global_position.y = bounds.position.y + radius
				center_vel.y = -center_vel.y * bounce_damping
				stats.agitation += 2.0
			elif global_position.y > bounds.end.y - radius:
				global_position.y = bounds.end.y - radius
				center_vel.y = -center_vel.y * bounce_damping
				# If vertical velocity becomes very small, stop falling
				if abs(center_vel.y) < 30.0:
					center_vel.y = 0.0
					is_falling = false
				# Friction on floor
				center_vel.x *= 0.8
				
			# Pet-to-Pet collision avoidance (skip returning/emerging pets so Recall All never jams!)
			var is_mating = (current_state == State.EATING or current_state == State.SLEEPING) # Placeholder until full mating state is active
			if not is_mating and current_state != State.EMERGING_FROM_DISPENSER and main and ("active_pets" in main):
				for other in main.active_pets:
					if is_instance_valid(other) and other != self and other.current_state != State.RETURNING_TO_DISPENSER and other.current_state != State.EMERGING_FROM_DISPENSER:
						var p_diff = global_position - other.global_position
						var p_dist = p_diff.length()
						var min_p_dist = (base_radius + other.base_radius) * 0.95
						if p_dist < min_p_dist and p_dist > 0.001:
							var push_dir = p_diff / p_dist
							var overlap = min_p_dist - p_dist
							global_position += push_dir * (overlap * 0.5)
							other.global_position -= push_dir * (overlap * 0.5)
							# Soft velocity nudge
							var rel_vel = center_vel - other.center_vel
							if rel_vel.dot(push_dir) < 0:
								center_vel += push_dir * 15.0
								other.center_vel -= push_dir * 15.0

	# 5. Simulate outer points (Spring-Mass System)
	var current_floor_y = bounds.end.y

	for i in range(num_points):
		var p_pos = point_positions[i]
		var p_vel = point_velocities[i]
		
		var target_global = global_position + target_relative_offsets[i]
		
		# Spring force towards target
		var force = -k * (p_pos - target_global)
		# Damping force
		force -= dmp * p_vel
		
		# Update point physics
		p_vel += force * delta
		p_pos += p_vel * delta
		
		# Outer point boundary collisions
		if p_pos.x < bounds.position.x:
			p_pos.x = bounds.position.x
			p_vel.x = -p_vel.x * bounce_damping
		elif p_pos.x > bounds.end.x:
			p_pos.x = bounds.end.x
			p_vel.x = -p_vel.x * bounce_damping
			
		if p_pos.y < bounds.position.y:
			p_pos.y = bounds.position.y
			p_vel.y = -p_vel.y * bounce_damping
		elif p_pos.y > current_floor_y:
			p_pos.y = current_floor_y
			p_vel.y = -p_vel.y * bounce_damping
			# Floor friction for point
			p_vel.x *= 0.8
			
		point_positions[i] = p_pos
		point_velocities[i] = p_vel
		
	# 5.4 Shape drift: soft-reset points toward target each frame + periodic hard-reset timer
	shape_reset_timer += delta
	var do_hard_reset = shape_reset_timer >= 30.0
	if do_hard_reset:
		shape_reset_timer = 0.0
	for ri in range(num_points):
		var ideal = global_position + target_relative_offsets[ri]
		if current_state == State.SLEEPING or do_hard_reset:
			# Hard snap toward clean position when sleeping or on timer
			point_positions[ri] = lerp(point_positions[ri], ideal, 0.12)
			point_velocities[ri] = point_velocities[ri] * 0.5
		else:
			# Soft continuous correction to prevent drift over time
			point_positions[ri] = lerp(point_positions[ri], ideal, 0.003)

	# 5.5 Simulate trailing body segments
	if center_vel.x < -15.0:
		facing_dir = -1.0
	elif center_vel.x > 15.0:
		facing_dir = 1.0

	# Motion footstep SFX timer for smooth movement & non-limbed breeds
	if center_vel.length() > 25.0 and current_state != State.SLEEPING and current_state != State.SICK:
		footstep_timer += delta
		var interval = 0.32 if center_vel.length() < 110.0 else 0.16
		if footstep_timer >= interval:
			footstep_timer = 0.0
			if AudioManager:
				if center_vel.length() < 110.0:
					AudioManager.play_footstep_walk()
				else:
					AudioManager.play_footstep_run()

		
	if segment_positions.size() > 0:


		segment_positions[0] = global_position
		for i in range(1, segment_positions.size()):
			var p_target = segment_positions[i - 1]
			var diff = p_target - segment_positions[i]
			var dist = diff.length()
			
			var spacing = active_breed.segment_spacing
			var max_dist = spacing * 1.25
			var min_dist = spacing * 0.75
			
			# If segment has fallen too far behind (e.g. initial emergence or sharp turn), pull it immediately to spacing
			if dist > max_dist or dist < 0.001:
				var pull_dir = diff.normalized() if dist > 0.001 else Vector2(-facing_dir, 0.0)
				segment_positions[i] = p_target - pull_dir * spacing
			else:
				# Smooth organic trailing towards target segment
				var desired_pos = p_target - diff.normalized() * spacing
				segment_positions[i] = lerp(segment_positions[i], desired_pos, 0.4)
				
				# Strict distance clamping relative to target segment
				var new_diff = p_target - segment_positions[i]
				var new_dist = new_diff.length()
				if new_dist > max_dist and new_dist > 0.001:
					segment_positions[i] = p_target - new_diff.normalized() * max_dist
				elif new_dist < min_dist and new_dist > 0.001:
					segment_positions[i] = p_target - new_diff.normalized() * min_dist

			# Keep within screen bounds
			segment_positions[i].x = clamp(segment_positions[i].x, bounds.position.x + 5.0, bounds.end.x - 5.0)
			segment_positions[i].y = clamp(segment_positions[i].y, bounds.position.y + 5.0, current_floor_y)
				
	# 5.7 Simulate procedural step-locking for limbs
	if active_breed.has_limbs and foot_positions.size() == active_breed.num_limbs:
		for l_idx in range(active_breed.num_limbs):
			var seg_idx = 1 + int(l_idx / 2)
			var is_left = (l_idx % 2 == 0)
			var side_sign = -1.0 if is_left else 1.0
				
			if seg_idx >= segment_positions.size():
				seg_idx = segment_positions.size() - 1
				
			if seg_idx < 0:
				continue
				
			var seg_pos = segment_positions[seg_idx]
			var seg_scale = active_breed.segment_scales[seg_idx] if seg_idx < active_breed.segment_scales.size() else 0.5
			var seg_rad = active_breed.head_radius * seg_scale
			
			# Attachment point
			var attachment = seg_pos + Vector2(side_sign * seg_rad * 0.75, 0.0)
			if active_breed.breed_name == "Glub":
				attachment = seg_pos + Vector2(side_sign * seg_rad * 0.75, -5.0)
				
			# Desired rest foot position
			var desired_foot = attachment
			if active_breed.breed_name == "Glub":
				desired_foot += Vector2(side_sign * 15.0, 5.0)
			else:
				desired_foot += Vector2(side_sign * 12.0, 18.0)
				
			current_floor_y = bounds.end.y - 2.0

			# Clamp desired position within floor boundary
			if desired_foot.y > current_floor_y:
				desired_foot.y = current_floor_y
				
			# Check step trigger
			if foot_step_progress[l_idx] >= 1.0:
				var d = foot_positions[l_idx].distance_to(desired_foot)
				# Trigger a step if foot is too far and body is moving
				if d > 16.0 and center_vel.length() > 15.0:
					var alt_idx = l_idx + 1 if is_left else l_idx - 1
						
					# Alternating foot gating
					if alt_idx >= foot_step_progress.size() or foot_step_progress[alt_idx] >= 0.5:
						foot_step_progress[l_idx] = 0.0
						foot_step_start[l_idx] = foot_positions[l_idx]
						
						# Play footstep audio on step start
						if AudioManager:
							if center_vel.length() > 110.0:
								AudioManager.play_footstep_run()
							else:
								AudioManager.play_footstep_walk()

						# Overshoot target in walking direction
						var overshoot = center_vel.normalized() * 18.0
						foot_step_target[l_idx] = desired_foot + overshoot
						if foot_step_target[l_idx].y > current_floor_y:
							foot_step_target[l_idx].y = current_floor_y
							
			# Process active step
			if foot_step_progress[l_idx] < 1.0:
				foot_step_progress[l_idx] += delta / 0.12 # snappier steps
				var p = clamp(foot_step_progress[l_idx], 0.0, 1.0)
				var current_pos = lerp(foot_step_start[l_idx], foot_step_target[l_idx], p)
				var lift = sin(p * PI) * 8.0
				foot_positions[l_idx] = current_pos + Vector2.UP * lift
			else:
				# Planted foot: remains locked to global floor position or slowly drifts to rest if stopped
				if center_vel.length() < 10.0:
					foot_positions[l_idx] = lerp(foot_positions[l_idx], desired_foot, 0.15)

			
	# 6. Update eye tracking and face positions
	_update_face_logic(delta)
	
	# 6.5 Check item collisions (ball/pet physics, food bounce)
	_check_item_collisions()
	
	# 7. Redraw vector shapes
	update()

func _input(event):
	# Deduplicate synthetic mouse events emulated from touch
	if event is InputEventMouseButton and event.device == -1:
		return

	var touch_pos = Vector2.ZERO
	var is_press = false
	var is_release = false
	var is_motion = false
	var now = OS.get_ticks_msec() * 0.001

	if event is InputEventMouseButton and event.button_index == BUTTON_LEFT:
		touch_pos = event.global_position
		is_press = event.pressed
		is_release = not event.pressed
	elif event is InputEventMouseMotion and is_pointer_down:
		touch_pos = event.global_position
		is_motion = true
	elif event is InputEventScreenTouch:
		touch_pos = event.position
		is_press = event.pressed
		is_release = not event.pressed
	elif event is InputEventScreenDrag and is_pointer_down:
		touch_pos = event.position
		is_motion = true

	if is_motion and is_pointer_down:
		var step_dist = touch_pos.distance_to(prev_mouse_pos) if prev_mouse_pos != Vector2.ZERO else 0.0
		prev_mouse_pos = touch_pos
		var vis_r = base_radius * get_visual_scale()
		if not is_dragging:
			rub_accum_dist += step_dist
			var dist_from_pet = touch_pos.distance_to(global_position)
			if dist_from_pet > vis_r * 1.85:
				# Pulled away from pet -> pick up & drag cleanly
				is_dragging = true
				is_petting_rub = false
				drag_positions.clear()
				drag_positions.append(touch_pos)
			elif rub_accum_dist > 18.0:
				# Rubbing gently over pet -> petting affection!
				is_petting_rub = true
				center_vel = Vector2.ZERO
				look_dir = (touch_pos - global_position).normalized() if dist_from_pet > 2.0 else look_dir
				if stats:
					var dt_est = clamp(step_dist * 0.006, 0.01, 0.08)
					stats.affection = clamp(stats.affection + 25.0 * dt_est, 0.0, 100.0)
					stats.agitation = max(0.0, stats.agitation - 30.0 * dt_est)
					stats.boredom = clamp(stats.boredom + 8.0 * dt_est, 0.0, 100.0)
				if pet_rub_emote_timer <= 0.0:
					pet_rub_emote_timer = 0.75
					spawn_fx_particle("heart", 1)
					visual_squash = Vector2(1.12, 0.90)
					if AudioManager:
						AudioManager.play_pet_emotion(self, "giggle")
		else:
			drag_positions.append(touch_pos)
		return

	if is_press:
		var poly = get_click_polygon()
		var vis_r = base_radius * get_visual_scale()
		var hit_mult = 2.2 if current_state == State.PEEK_A_BOO else 1.45
		var hit_circle = touch_pos.distance_to(global_position) <= vis_r * hit_mult
		if hit_circle or Geometry.is_point_in_polygon(touch_pos, poly):
			if current_state == State.PEEK_A_BOO:
				_pop_out_of_peek_a_boo(true)
				get_tree().set_input_as_handled()
				return
			is_pointer_down = true
			is_dragging = false
			is_petting_rub = false
			press_start_pos = touch_pos
			press_start_time = now
			rub_accum_dist = 0.0
			drag_positions.clear()
			drag_positions.append(touch_pos)
			prev_mouse_pos = touch_pos
			drag_history.clear()
			wake_up_if_sleeping("petted")
			get_tree().set_input_as_handled()
	elif is_release and is_pointer_down:
		var was_dragging = is_dragging
		var was_rubbing = is_petting_rub
		is_pointer_down = false
		is_dragging = false
		is_petting_rub = false
		prev_mouse_pos = Vector2.ZERO

		if not was_dragging and not was_rubbing:
			var tap_dur = now - press_start_time
			var tap_dist = touch_pos.distance_to(press_start_pos)
			if tap_dur < 0.28 and tap_dist < 18.0:
				# Quick Tap / Tickle!
				trigger_hop(150.0)
				visual_squash = Vector2(0.86, 1.18)
				spawn_fx_particle("heart", 1)
				spawn_fx_particle("star", 1)
				if AudioManager:
					AudioManager.play_pet_emotion(self, "giggle")
				if stats:
					stats.affection = clamp(stats.affection + 10.0, 0.0, 100.0)
					stats.boredom = clamp(stats.boredom + 8.0, 0.0, 100.0)
					stats.agitation = max(0.0, stats.agitation - 10.0)
				if current_state == State.SEEK_ATTENTION and stats and stats.affection >= 55.0:
					_change_state(State.IDLE)
		elif was_dragging:
			if drag_history.size() >= 2:
				var oldest = drag_history[0]
				var newest = drag_history[drag_history.size() - 1]
				var dt = newest.time - oldest.time
				if dt > 0.005:
					var toss_vel = (newest.pos - oldest.pos) / dt
					center_vel = toss_vel * 1.15
					center_vel = center_vel.clamped(900.0)
			drag_history.clear()
			is_falling = false
			_change_state(State.WANDER)
		get_tree().set_input_as_handled()

func get_visual_scale() -> float:
	var stage_scale = 0.55 if (life_stage == "infant" or life_stage == "hatchling") else (0.85 if (life_stage == "child" or life_stage == "juvenile") else 1.0)
	var weight_scale = lerp(0.85, 1.25, clamp((weight - 0.7) / 0.6, 0.0, 1.0))
	var dpi_scale = 1.0
	var main = get_parent()
	if main and main.has_method("get_ui_scale"):
		dpi_scale = main.call("get_ui_scale")
	return stage_scale * weight_scale * dpi_scale

func get_click_polygon() -> PoolVector2Array:
	var polygons = []
	var s = get_visual_scale()
	
	var scaled_points = PoolVector2Array()
	for i in range(point_positions.size()):
		var offset = point_positions[i] - global_position
		scaled_points.append(global_position + offset * transition_scale * s)
	polygons.append(scaled_points)
	
	if active_breed and segment_positions.size() > 1:
		for i in range(1, segment_positions.size()):
			var seg_pos = segment_positions[i]
			var scale_idx = i
			var seg_s = active_breed.segment_scales[scale_idx] if scale_idx < active_breed.segment_scales.size() else 0.5
			var seg_rad = active_breed.head_radius * seg_s
			
			var seg_local = seg_pos - global_position
			var octagon = PoolVector2Array()
			for j in range(8):
				var angle = j * 2.0 * PI / 8.0
				var offset = Vector2(cos(angle), sin(angle)) * seg_rad
				octagon.append(global_position + (seg_local + offset) * transition_scale * s)
			polygons.append(octagon)
			
	return combine_polygons_local(polygons)

func combine_polygons_local(polygons_list: Array) -> PoolVector2Array:
	var combined = PoolVector2Array()
	if polygons_list.empty():
		combined.append(Vector2(-10, -10))
		combined.append(Vector2(-9, -10))
		combined.append(Vector2(-9, -9))
		return combined
		
	# Filter out empty polygons
	var valid_polys = []
	for p in polygons_list:
		if p.size() >= 3:
			valid_polys.append(p)
			
	if valid_polys.empty():
		combined.append(Vector2(-10, -10))
		combined.append(Vector2(-9, -10))
		combined.append(Vector2(-9, -9))
		return combined

	# Merge overlapping polygons to avoid even-odd winding holes
	var merged = [valid_polys[0]]
	for i in range(1, valid_polys.size()):
		var to_merge = valid_polys[i]
		var next_merged = []
		for existing in merged:
			var res = Geometry.merge_polygons_2d(existing, to_merge)
			if res.size() == 1:
				to_merge = res[0]
			else:
				next_merged.append(existing)
		next_merged.append(to_merge)
		merged = next_merged

	# Traverse disjoint polygons with zero-width bridge paths
	for i in range(merged.size()):
		var poly = merged[i]
		for pt in poly:
			combined.append(pt)
		combined.append(poly[0]) # Close the loop
		
		# Bridge to the next polygon if one exists
		if i < merged.size() - 1:
			combined.append(merged[i + 1][0])
			
	return combined

func set_drive_value(drive_name: String, value: float):
	if stats:
		stats.set(drive_name, value)

func set_decay_enabled(enabled: bool):
	decay_enabled = enabled

func cure():
	stats.wellness = 100.0
	_change_state(State.WANDER)

func on_food_spawned(food):
	if current_state == State.SLEEPING or current_state == State.SICK or current_state == State.RETURNING_TO_DISPENSER:
		return
	if stats and stats.hunger >= 95.0:
		return # Full (>=95% fullness): ignores food and treats completely!
	_scan_for_food_or_treat()

func on_item_removed(item):
	if target_item == item:
		target_item = null
		if not _scan_for_food_or_treat():
			if current_state == State.CHASE_ITEM:
				_change_state(State.WANDER)

func on_toy_spawned(toy):
	if current_state == State.SLEEPING or current_state == State.SICK or current_state == State.EATING or current_state == State.RETURNING_TO_DISPENSER or current_state == State.EMERGING_FROM_DISPENSER:
		return
	if is_instance_valid(toy):
		if toy.get("toy_type") == "boombox":
			return
		target_item = toy
		toy_session_timer = 0.0
		chew_timer = 0.0
		_change_state(State.CHASE_ITEM)

func on_toy_thrown(toy):
	if current_state == State.SLEEPING or current_state == State.SICK or current_state == State.EATING or current_state == State.RELIEVING_SELF or current_state == State.RETURNING_TO_DISPENSER or current_state == State.EMERGING_FROM_DISPENSER:
		return
	if is_instance_valid(toy):
		if toy.get("toy_type") == "boombox":
			return
		target_item = toy
		toy_session_timer = 0.0
		chew_timer = 0.0
		toy_play_cooldown = 0.0
		_change_state(State.CHASE_ITEM)

func is_baby() -> bool:
	return life_stage == "infant" or life_stage == "hatchling"

func _find_baby_to_cuddle():
	var main = get_parent()
	if not main or not ("active_pets" in main):
		return null
	var needy_baby = null
	var closest_baby = null
	var min_d = 999999.0
	for p in main.active_pets:
		if is_instance_valid(p) and p != self and p.has_method("is_baby") and p.call("is_baby"):
			if p.current_state == State.RETURNING_TO_DISPENSER or p.current_state == State.EMERGING_FROM_DISPENSER or p.current_state == State.SICK:
				continue
			var d = global_position.distance_to(p.global_position)
			if p.stats and (p.stats.affection < 60.0 or p.stats.energy < 40.0):
				needy_baby = p
			if d < min_d:
				min_d = d
				closest_baby = p
	return needy_baby if is_instance_valid(needy_baby) else closest_baby

func _find_incubating_egg() -> Node2D:
	var main = get_parent()
	if not main or not ("active_items" in main):
		return null
	var closest = null
	var min_d = 999999.0
	for item in main.active_items:
		if is_instance_valid(item) and item.get("is_egg") == true:
			var d = global_position.distance_to(item.global_position)
			if d < min_d:
				min_d = d
				closest = item
	return closest

func _find_cozy_bed() -> Node2D:
	var main = get_parent()
	if not main or not ("active_items" in main):
		return null
	var closest = null
	var min_d = 999999.0
	for item in main.active_items:
		if is_instance_valid(item) and item.get("toy_type") == "bed":
			var d = global_position.distance_to(item.global_position)
			if d < min_d:
				min_d = d
				closest = item
	return closest

func _find_closest_bubble() -> Node2D:
	var main = get_parent()
	if not main or not ("active_items" in main):
		return null
	var closest = null
	var min_d = 999999.0
	for item in main.active_items:
		if is_instance_valid(item) and item.get("is_bubble") == true and item.get("is_popped") != true:
			var d = global_position.distance_to(item.global_position)
			if d < min_d:
				min_d = d
				closest = item
	return closest

func _pop_out_of_peek_a_boo(found_by_player: bool):
	center_vel = Vector2(-peek_side * 220.0, 0.0)
	trigger_hop(190.0)
	peek_cooldown = 35.0
	if found_by_player:
		spawn_fx_particle("star", 3)
		spawn_fx_particle("heart", 2)
		if stats:
			stats.affection = clamp(stats.affection + 15.0, 0.0, 100.0)
			stats.boredom = clamp(stats.boredom + 18.0, 0.0, 100.0)
		if AudioManager and not Settings.desktop_quiet_mode:
			AudioManager.play_pet_emotion(self, "giggle")
		var main_p = get_parent()
		if main_p and "milestone_manager" in main_p and is_instance_valid(main_p.milestone_manager):
			main_p.milestone_manager.record_progress("peek_a_boo", 1)
	_change_state(State.IDLE)

func on_sprayed_water():
	if wet_shake_timer > 0.0:
		return
	var was_muddy = (dirtiness >= 25.0)
	dirtiness = 0.0
	wet_shake_timer = 0.9
	head_shake_timer = 0.6
	head_shake_intensity = 7.0
	trigger_hop(130.0)
	spawn_fx_particle("droplet", 6)
	spawn_fx_particle("sparkle", 4)
	if stats:
		stats.affection = clamp(stats.affection + 12.0, 0.0, 100.0)
		stats.wellness = clamp(stats.wellness + 10.0, 0.0, 100.0)
	if AudioManager and not Settings.desktop_quiet_mode:
		AudioManager.play_pet_emotion(self, "giggle")
	if was_muddy:
		var main_m = get_parent()
		if main_m and "milestone_manager" in main_m and is_instance_valid(main_m.milestone_manager):
			main_m.milestone_manager.record_progress("squeaky_clean", 1)

func on_doodle_drawn(pos: Vector2):
	if current_state == State.SLEEPING or current_state == State.SICK or current_state == State.RETURNING_TO_DISPENSER:
		return
	if doodle_react_cooldown <= 0.0 and global_position.distance_to(pos) < 260.0:
		doodle_react_cooldown = 2.0
		look_dir = (pos - global_position).normalized()
		trigger_hop(95.0)
		spawn_fx_particle("star", 1)
		if stats:
			stats.curiosity = clamp(stats.curiosity + 5.0, 0.0, 100.0)
			stats.boredom = clamp(stats.boredom + 4.0, 0.0, 100.0)

func _find_active_boombox() -> Node2D:
	var main = get_parent()
	if not main or not ("active_items" in main):
		return null
	var closest = null
	var min_dist = 999999.0
	for item in main.active_items:
		if is_instance_valid(item) and item.get("toy_type") == "boombox":
			if int(item.get("current_track")) > 0 and item.get("is_broken") != true:
				var d = global_position.distance_to(item.global_position)
				if d < min_dist:
					min_dist = d
					closest = item
	return closest

func _find_closest_item(is_food: bool) -> Node2D:
	var main = get_parent()
	if not main or not ("active_items" in main):
		return null
		
	var closest = null
	var min_dist = 999999.0
	var alt_closest = null
	var alt_min_dist = 999999.0
	for item in main.active_items:
		if is_instance_valid(item):
			var item_is_food = item.get("is_food") == true
			var item_is_toy = item.get("is_toy") == true
			if is_food and item_is_food:
				var d = global_position.distance_to(item.global_position)
				if d <= visual_range and d < min_dist:
					min_dist = d
					closest = item
			elif not is_food and item_is_toy:
				var t_type = item.get("toy_type")
				# Boomboxes are handled by State.DANCING
				if t_type == "boombox":
					continue
				# Don't kick our own stuffed animal or cozy bed
				if t_type == "stuffed_animal" and item.get("owner_pet_id") == pet_id:
					continue
				if t_type == "bed":
					continue
				# Toys are always visible across the room (no blind-spot visual_range cutoff!)
				var d = global_position.distance_to(item.global_position)
				if item == last_toy_played:
					if d < alt_min_dist:
						alt_min_dist = d
						alt_closest = item
				elif d < min_dist:
					min_dist = d
					closest = item
	return closest if closest != null else alt_closest


# State Machine Evaluation
func _evaluate_states(delta):
	state_timer += delta
	
	if current_state == State.RETURNING_TO_DISPENSER or current_state == State.EMERGING_FROM_DISPENSER or current_state == State.SELF_DISPENSE:
		return
		
	# 1. Starving / Hiding & Sad override (< 10% hunger)
	if stats.hunger < 10.0 and current_state != State.EATING and current_state != State.SLEEPING:
		var close_food = _find_closest_food_or_treat()
		if is_instance_valid(close_food):
			target_item = close_food
			_change_state(State.CHASE_ITEM)
		elif current_state != State.SICK:
			_show_learning_emote("[SICK]")
			_change_state(State.SICK)

		return

	# 2. Begging override at panel/dispenser tab (at 30% hunger)
	if stats.hunger < 30.0 and current_state != State.EATING and current_state != State.CHASE_ITEM and current_state != State.BEGGING and current_state != State.SLEEPING:
		if _scan_for_food_or_treat():
			return
		_change_state(State.BEGGING)
		return

	# 3. Active Food searching override (< 50% hunger or bored_eater trait)
	if (stats.hunger < 50.0 or (bored_eater and stats.boredom < 50.0)) and (current_state == State.IDLE or current_state == State.WANDER):
		if _scan_for_food_or_treat():
			return
			
	# Self-Dispense override (steal food if neglected and starving, but ONLY if no food is left out!)
	if stats.hunger < 20.0 and current_state != State.EATING and current_state != State.CHASE_ITEM:
		var food = _find_closest_food_or_treat()
		if is_instance_valid(food):
			target_item = food
			_change_state(State.CHASE_ITEM)
			return
		else:
			_change_state(State.SELF_DISPENSE)
			return

	# Global state overrides
	# Sleep override (slightly earlier during Cozy Night Mood)
	var sleep_thresh = 28.0 if (Settings.has_method("is_night_mood_active") and Settings.is_night_mood_active()) else 15.0
	if stats.energy < sleep_thresh and current_state != State.SLEEPING:
		_change_state(State.SLEEPING)
		return
		
	if current_state == State.SLEEPING:
		if stats.energy >= 100.0:
			_change_state(State.IDLE)
		return
		
	# Sickness override: only get sick if wellness is low (caused by moldy food or poop proximity)
	var is_sick_trigger = stats.wellness < 40.0
	if is_sick_trigger and current_state != State.SICK:
		_change_state(State.SICK)
		return
		
	if current_state == State.SICK:
		# Sick auto-return timer: returns to box if sick for > 30 seconds and not dragged
		if not is_dragging:
			sick_auto_return_timer += delta
			if sick_auto_return_timer > 30.0:
				# Triggers auto-return behavior
				var main = get_parent()
				var nozzle_pos = Vector2(OS.window_size.x / 2.0, 150.0)
				if main and "dispenser_device" in main and is_instance_valid(main.dispenser_device):
					nozzle_pos = main.dispenser_device.get_nozzle_global_position()
				return_to_dispenser(nozzle_pos, active_breed)
				# Mark to fully heal when it finishes returning
				pending_restore_stats = { "heal_on_arrive": true }
				return
		else:
			sick_auto_return_timer = 0.0

		if stats.wellness >= 70.0 and stats.hunger >= 10.0:
			sick_auto_return_timer = 0.0
			_change_state(State.IDLE)
		return


	# Agitation override
	if stats.agitation > 50.0 and current_state != State.AGITATED:
		_change_state(State.AGITATED)
		return
		
	if current_state == State.AGITATED:
		if stats.agitation < 10.0:
			_change_state(State.IDLE)
		return

	# Toilet override: pet searches for corner starting at 80%
	if stats.toilet >= 80.0 and current_state != State.RELIEVING_SELF:
		_change_state(State.RELIEVING_SELF)
		return
		
	if current_state == State.RELIEVING_SELF:
		return

	# Boombox Dance Party override!
	var active_boombox = _find_active_boombox()
	if is_instance_valid(active_boombox) and current_state != State.DANCING and current_state != State.EATING and not is_dragging and stats.hunger >= 25.0 and stats.energy >= 20.0:
		target_item = active_boombox
		_change_state(State.DANCING)
		return

	var is_infant_stage = (life_stage == "infant" or life_stage == "hatchling")
	var is_adult_stage = (life_stage == "adult")
	var main_eval = get_parent()
	var touch_mode = main_eval != null and main_eval.has_method("is_touch_layout") and main_eval.call("is_touch_layout")

	# State specific transitions
	match current_state:
		State.IDLE:
			if _scan_for_food_or_treat():
				return
			var toy = _find_closest_item(false)
			if toy_play_cooldown <= 0.0 and (stats.boredom < 78.0 or randf() < 0.015) and is_instance_valid(toy):
				target_item = toy
				toy_session_timer = 0.0
				chew_timer = 0.0
				_change_state(State.CHASE_ITEM)
			elif not is_infant_stage and (stats.affection < 50.0 or (stats.boredom < 42.0 and not is_instance_valid(toy)) or stats.hunger < 40.0):
				if touch_mode or Settings.desktop_quiet_mode:
					_change_state(State.SEEK_ATTENTION)
				else:
					_change_state(State.CHASE_CURSOR)
			elif stats.curiosity < 30.0 or (randf() < 0.02 and stats.curiosity < 70.0):
				# Try to sit on a window border!
				var spots = _query_window_borders()
				if spots.size() > 0 and not is_infant_stage:
					target_wander_pos = spots[randi() % spots.size()]
					_change_state(State.WINDOW_SIT)
				elif not is_infant_stage:
					_find_curiosity_boundary_target()
					_change_state(State.WANDER)
			elif is_infant_stage and state_timer > rand_range(8.0, 16.0):
				if randf() < 0.3:
					_change_state(State.WANDER)
			elif is_adult_stage and state_timer > rand_range(6.0, 12.0):
				if randf() < 0.4:
					_change_state(State.WANDER)
			elif not is_infant_stage and not is_adult_stage and state_timer > rand_range(2.0, 4.0):
				_change_state(State.WANDER)
			if current_state == State.IDLE:
				var bub_i = _find_closest_bubble()
				if is_instance_valid(bub_i):
					target_item = bub_i
					toy_session_timer = 0.0
					_change_state(State.CHASE_ITEM)
				elif not is_infant_stage and peek_cooldown <= 0.0 and stats.energy >= 35.0 and stats.hunger >= 35.0 and randf() < 0.004:
					peek_side = -1 if randf() < 0.5 else 1
					var pb = _get_viewport_bounds()
					peek_target_y = rand_range(max(80.0, pb.position.y + 80.0), max(120.0, pb.end.y - 90.0))
					_change_state(State.PEEK_A_BOO)
			if not is_infant_stage and baby_care_cooldown <= 0.0 and stats.hunger >= 35.0 and stats.energy >= 25.0 and stats.toilet < 75.0 and current_state == State.IDLE:
				var baby_i = _find_baby_to_cuddle()
				if is_instance_valid(baby_i) and (randf() < 0.02 or (baby_i.stats and (baby_i.stats.affection < 60.0 or baby_i.stats.energy < 40.0))):
					cuddle_baby_target = baby_i
					egg_warm_target = null
					_change_state(State.CUDDLE_BABY)
				else:
					var egg_i = _find_incubating_egg()
					if is_instance_valid(egg_i) and randf() < 0.012:
						egg_warm_target = egg_i
						cuddle_baby_target = null
						_change_state(State.CUDDLE_BABY)
				
		State.WANDER:
			if _scan_for_food_or_treat():
				return
			var toy = _find_closest_item(false)
			var other_pet = _find_closest_other_pet()
			if toy_play_cooldown <= 0.0 and (stats.boredom < 78.0 or randf() < 0.015) and is_instance_valid(toy):
				target_item = toy
				toy_session_timer = 0.0
				chew_timer = 0.0
				_change_state(State.CHASE_ITEM)
			elif social_cooldown <= 0.0 and is_instance_valid(other_pet) and global_position.distance_to(other_pet.global_position) < base_radius * 4.5 and other_pet.current_state != State.SLEEPING and other_pet.current_state != State.SICK:
				partner_pet = other_pet
				_change_state(State.PLAY_WITH_PET)
				if other_pet.current_state == State.IDLE or other_pet.current_state == State.WANDER:
					other_pet.partner_pet = self
					other_pet._change_state(State.PLAY_WITH_PET)
			elif not is_baby() and baby_care_cooldown <= 0.0 and stats.hunger >= 35.0 and stats.energy >= 25.0 and stats.toilet < 75.0:
				var baby_w = _find_baby_to_cuddle()
				if is_instance_valid(baby_w) and (randf() < 0.025 or (baby_w.stats and (baby_w.stats.affection < 60.0 or baby_w.stats.energy < 40.0))):
					cuddle_baby_target = baby_w
					egg_warm_target = null
					_change_state(State.CUDDLE_BABY)
				else:
					var egg_w = _find_incubating_egg()
					if is_instance_valid(egg_w) and randf() < 0.015:
						egg_warm_target = egg_w
						cuddle_baby_target = null
						_change_state(State.CUDDLE_BABY)
			elif stats.curiosity < 45.0 and randf() < 0.0015 and not is_infant_stage:
				_change_state(State.DIGGING)
			elif not is_infant_stage and (stats.affection < 50.0 or (stats.boredom < 42.0 and not is_instance_valid(toy))):
				if touch_mode or Settings.desktop_quiet_mode:
					_change_state(State.SEEK_ATTENTION)
				else:
					_change_state(State.CHASE_CURSOR)
			elif is_infant_stage and state_timer > rand_range(2.0, 4.0):
				_change_state(State.IDLE)
			elif state_timer > rand_range(4.0, 8.0):
				_change_state(State.IDLE)

		State.BEGGING:
			if _scan_for_food_or_treat():
				return
			if stats.hunger >= 50.0:
				_change_state(State.IDLE)

		State.SEEK_ATTENTION:
			if _scan_for_food_or_treat():
				return
			var attn_toy = _find_closest_item(false)
			if is_instance_valid(attn_toy) and stats.boredom < 45.0 and toy_play_cooldown <= 0.0:
				target_item = attn_toy
				toy_session_timer = 0.0
				_change_state(State.CHASE_ITEM)
			elif (stats.affection >= 65.0 and stats.boredom >= 50.0 and stats.hunger >= 45.0) or state_timer > 18.0:
				_change_state(State.IDLE)

		State.PEEK_A_BOO:
			if state_timer > 10.0:
				_pop_out_of_peek_a_boo(false)

		State.CUDDLE_BABY:
			if (not is_instance_valid(cuddle_baby_target) and not is_instance_valid(egg_warm_target)) or state_timer > 9.0:
				baby_care_cooldown = rand_range(18.0, 28.0)
				cuddle_baby_target = null
				egg_warm_target = null
				_change_state(State.IDLE)

		State.PLAY_WITH_PET:
			if not is_instance_valid(partner_pet) or state_timer > 7.0:
				social_cooldown = rand_range(16.0, 24.0)
				partner_pet = null
				_change_state(State.IDLE)
			else:
				stats.boredom = clamp(stats.boredom + delta * 18.0, 0.0, 100.0)
				stats.affection = clamp(stats.affection + delta * 15.0, 0.0, 100.0)
				if main_eval and "relationship_manager" in main_eval and is_instance_valid(main_eval.relationship_manager):
					main_eval.relationship_manager.modify_relationship(pet_id, partner_pet.pet_id, delta * 3.5, delta * 0.8)

		State.DIGGING:
			if state_timer < 0.05 and AudioManager:
				AudioManager.play_digging()
			if state_timer > 2.5:
				_on_digging_complete()
				_change_state(State.IDLE)

		State.DANCING:
			if not is_instance_valid(active_boombox):
				target_item = null
				_change_state(State.IDLE)
			else:
				target_item = active_boombox
				stats.boredom = clamp(stats.boredom + delta * 18.0, 0.0, 100.0)
				stats.affection = clamp(stats.affection + delta * 10.0, 0.0, 100.0)
				if main_eval and "active_pets" in main_eval and "relationship_manager" in main_eval and is_instance_valid(main_eval.relationship_manager):
					var dancers = 1
					for other_p in main_eval.active_pets:
						if is_instance_valid(other_p) and other_p != self and other_p.current_state == State.DANCING:
							dancers += 1
							main_eval.relationship_manager.modify_relationship(pet_id, other_p.pet_id, delta * 2.0, delta * 0.4)
					if dancers >= 2 and "milestone_manager" in main_eval and is_instance_valid(main_eval.milestone_manager):
						main_eval.milestone_manager.record_progress("dance_party", 1)

				
		State.WINDOW_SIT:
			# Let it sit for a random duration between 8 and 20 seconds, or until dragged/disturbed
			if state_timer > window_sit_duration:
				stats.curiosity = 100.0 # satisfied
				_change_state(State.WANDER)

				
		State.CHASE_CURSOR:
			# Petting mechanics
			var dist = global_position.distance_to(get_global_mouse_position())
			if dist < base_radius + 20.0:
				# Petting restores affection
				stats.affection = clamp(stats.affection + delta * 25.0, 0.0, 100.0)
				if stats.affection >= 95.0:
					_change_state(State.IDLE)
			elif stats.affection >= 80.0 or state_timer > 8.0:
				_change_state(State.IDLE)
				
		State.CHASE_ITEM:
			if not is_instance_valid(target_item):
				_change_state(State.IDLE)
				
		State.EATING:
			if state_timer > 2.0: # Eat sequence duration
				if is_instance_valid(target_item):
					stats.hunger = 100.0
					
					# Handle spoiling/sickness
					if target_item.get("is_spoiled") == true:
						stats.wellness = 15.0 # drops wellness below 40%, triggers sickness
						
					# Handle treats vs regular food
					if target_item.get("is_treat") == true:
						stats.affection = clamp(stats.affection + 45.0, 0.0, 100.0)
						stats.energy = clamp(stats.energy + 25.0, 0.0, 100.0)
						stats.toilet = clamp(stats.toilet + 40.0, 0.0, 100.0)
					else:
						stats.toilet = clamp(stats.toilet + 25.0, 0.0, 100.0)
						
					var main = get_parent()
					if main and main.has_method("remove_item"):
						main.call("remove_item", target_item)
				target_item = null
				if not _scan_for_food_or_treat():
					_change_state(State.IDLE)

func wake_up_if_sleeping(reason: String = ""):
	if current_state == State.SLEEPING:
		_change_state(State.IDLE)
		if AudioManager:
			AudioManager.play_pet_emotion(self, "question_huh")
		_show_learning_emote("[AWAKE]")

func _change_state(new_state: int):

	current_state = new_state
	state_timer = 0.0
	if new_state != State.EMERGING_FROM_DISPENSER and new_state != State.RETURNING_TO_DISPENSER:
		transition_scale = 1.0
	
	# State initialization actions
	match new_state:
		State.IDLE:
			center_vel = Vector2.ZERO
			if AudioManager and randf() < 0.2:
				AudioManager.play_pet_emotion(self, "sigh")
		State.WANDER:
			_pick_random_wander_target()
		State.CHASE_CURSOR:
			if AudioManager and randf() < 0.3:
				AudioManager.play_pet_emotion(self, "giggle")
		State.CHASE_ITEM:
			if AudioManager:
				AudioManager.play_pet_emotion(self, "question_huh")
		State.SLEEPING:
			center_vel = Vector2.ZERO
			if AudioManager:
				AudioManager.play_pet_emotion(self, "yawn")
		State.EATING:
			center_vel = Vector2.ZERO
		State.SICK:
			center_vel = Vector2.ZERO
			if AudioManager:
				AudioManager.play_pet_emotion(self, "cry")
			var bounds = _get_viewport_bounds()
			var hide_x = bounds.position.x + 60.0
			if randf() < 0.5:
				hide_x = bounds.end.x - 60.0
			var hide_y = bounds.end.y - base_radius - 10.0
			
			var main = get_parent()
			if main and "dispenser_device" in main and is_instance_valid(main.dispenser_device):
				var disp_rect = main.dispenser_device.get_panel_rect()
				hide_x = disp_rect.position.x + disp_rect.size.x / 2.0
				hide_y = disp_rect.end.y + 40.0
				
			target_wander_pos = Vector2(hide_x, hide_y)
		State.AGITATED:
			if AudioManager:
				AudioManager.play_pet_emotion(self, "bark_roar")
		State.DANCING:
			if AudioManager:
				AudioManager.play_pet_emotion(self, "sing")

		State.RETURNING_TO_DISPENSER:
			pass
		State.EMERGING_FROM_DISPENSER:
			global_position = transition_nozzle_pos
			center_vel = Vector2(0, 150.0)
			transition_scale = 0.1
		State.RELIEVING_SELF:
			relieve_had_accident = false
			var bounds = _get_viewport_bounds()
			var floor_y = bounds.end.y - base_radius
			if randf() < 0.5:
				relieve_corner_pos = Vector2(bounds.position.x + base_radius + 20.0, floor_y)
			else:
				relieve_corner_pos = Vector2(bounds.end.x - base_radius - 20.0, floor_y)
		State.SELF_DISPENSE:
			center_vel = Vector2.ZERO
		State.WINDOW_SIT:
			center_vel = Vector2.ZERO
			window_sit_duration = rand_range(8.0, 20.0)
		State.BEGGING:
			center_vel = Vector2.ZERO
			_show_learning_emote("[HUNGRY]")



func _update_state_behavior(delta):
	match current_state:
		State.WANDER:
			# Walk towards wander target
			var dir = (target_wander_pos - global_position).normalized()
			var speed = 80.0
			var is_infant = (life_stage == "infant" or life_stage == "hatchling")
			if is_infant:
				speed = 22.0 # Crawling speed for infants!
				var perp = Vector2(-dir.y, dir.x)
				var crawl_wobble = perp * sin(state_timer * 8.0) * 10.0
				center_vel = dir * speed + crawl_wobble
			elif stats.wellness < 40.0:
				speed = 30.0 # move slow when sick
				center_vel = dir * speed
			else:
				center_vel = dir * speed

			
			# Check if reached target
			if global_position.distance_to(target_wander_pos) < 20.0 or state_timer > 6.0:
				if will_dig_on_arrival:
					will_dig_on_arrival = false
					_change_state(State.DIGGING)
					return
				var bounds = _get_viewport_bounds()
				if Settings.pets_can_open_drawers and global_position.x >= bounds.end.x - 70.0 and stats and stats.knows_food_button < 1.0:
					# Pet curiosity tab interaction across all panel tabs!
					var main = get_parent()
					if main:
						var available_tabs = ["dispenser", "needs", "genetics", "inventory", "settings"]
						var chosen_tab = available_tabs[randi() % available_tabs.size()]
						if main.has_method("toggle_drawer_panel"):
							main.call("toggle_drawer_panel", chosen_tab)
							if main.has_method("schedule_tab_auto_close"):
								main.call("schedule_tab_auto_close", chosen_tab, 4.0)

						
						if chosen_tab == "dispenser" and (randf() < 0.5):
							var nozzle_pos = Vector2(OS.window_size.x / 2.0, 150.0)
							if "dispenser_device" in main and is_instance_valid(main.dispenser_device):
								nozzle_pos = main.dispenser_device.get_nozzle_global_position()
							if main.has_method("spawn_food"):
								main.call("spawn_food", nozzle_pos, false)
							stats.knows_food_button = clamp(stats.knows_food_button + 0.35, 0.0, 1.0)
							stats.knows_dispenser = clamp(stats.knows_dispenser + 0.35, 0.0, 1.0)
							_show_learning_emote("[IDEA]")
							_scan_for_food_or_treat()
							_change_state(State.IDLE)
							return
						else:
							_show_learning_emote("[%s]" % chosen_tab.to_upper())
							_change_state(State.IDLE)
							return
				if stats.curiosity < 30.0:
					stats.curiosity = 100.0
				_change_state(State.IDLE)
				
		State.CHASE_CURSOR:
			# Float/Chase cursor
			var mouse_pos = get_global_mouse_position()
			var dir = (mouse_pos - global_position).normalized()
			var speed = 180.0
			# Track mouse
			center_vel = lerp(center_vel, dir * speed, 0.1)
			
			# Hungry cursor begging: nudge cursor towards dispenser (only when NOT in quiet mode or touch layout)
			var main_node = get_parent()
			var is_touch = main_node != null and main_node.has_method("is_touch_layout") and main_node.call("is_touch_layout")
			if not Settings.desktop_quiet_mode and not is_touch and stats.hunger < 35.0 and global_position.distance_to(mouse_pos) < 60.0:
				var nozzle_pos = Vector2(OS.window_size.x / 2.0, 150.0)
				if main_node and "dispenser_device" in main_node and is_instance_valid(main_node.dispenser_device):
					nozzle_pos = main_node.dispenser_device.get_nozzle_global_position()
				var to_nozzle = (nozzle_pos - mouse_pos).normalized()
				Input.warp_mouse_position(get_viewport().get_mouse_position() + to_nozzle * 2.0)

		State.SEEK_ATTENTION:
			var bounds_a = _get_viewport_bounds()
			var main_a = get_parent()
			var is_touch_a = main_a != null and main_a.has_method("is_touch_layout") and main_a.call("is_touch_layout")
			var goal_pos = Vector2(bounds_a.position.x + bounds_a.size.x * 0.5, bounds_a.end.y - base_radius * 2.5)
			if not is_touch_a:
				var mp = get_global_mouse_position()
				if bounds_a.has_point(mp):
					goal_pos = mp
			var dist_a = global_position.distance_to(goal_pos)
			if dist_a > 75.0:
				center_vel = lerp(center_vel, (goal_pos - global_position).normalized() * 115.0, 0.12)
			else:
				center_vel = lerp(center_vel, Vector2.ZERO, 0.2)
				look_dir = (goal_pos - global_position).normalized() if dist_a > 4.0 else look_dir
				attention_hop_timer += delta
				if attention_hop_timer >= 2.5:
					attention_hop_timer = 0.0
					trigger_hop(135.0)
			attention_chirp_timer += delta
			if not Settings.desktop_quiet_mode and attention_chirp_timer >= 7.0:
				attention_chirp_timer = 0.0
				if AudioManager:
					AudioManager.play_pet_emotion(self, "whistle" if randf() < 0.5 else "question_huh")

		State.PEEK_A_BOO:
			var pb = _get_viewport_bounds()
			var hide_x = (pb.position.x + 6.0) if peek_side < 0 else (pb.end.x - 6.0)
			var goal = Vector2(hide_x, peek_target_y)
			global_position = global_position.move_toward(goal, 190.0 * delta)
			center_vel = Vector2.ZERO
			look_dir = Vector2(-peek_side, 0.0)
			visual_squash = Vector2(1.0 + sin(state_timer * 4.0) * 0.04, 1.0 - sin(state_timer * 4.0) * 0.04)

		State.CUDDLE_BABY:
			if is_instance_valid(cuddle_baby_target):
				var to_baby = cuddle_baby_target.global_position - global_position
				var dist_b = to_baby.length()
				var cuddle_dist = base_radius + cuddle_baby_target.base_radius + 20.0
				if dist_b > cuddle_dist:
					var spd = 85.0 if dist_b > 90.0 else 42.0
					center_vel = lerp(center_vel, to_baby.normalized() * spd, 0.14)
					look_dir = to_baby.normalized() if dist_b > 1.0 else look_dir
				else:
					center_vel = lerp(center_vel, Vector2.ZERO, 0.25)
					look_dir = to_baby.normalized() if dist_b > 1.0 else look_dir
					visual_squash = Vector2(1.0 + sin(state_timer * 4.0) * 0.06, 1.0 - sin(state_timer * 4.0) * 0.06)
					if stats:
						stats.affection = clamp(stats.affection + 12.0 * delta, 0.0, 100.0)
						stats.boredom = clamp(stats.boredom + 10.0 * delta, 0.0, 100.0)
					if cuddle_baby_target.stats:
						cuddle_baby_target.stats.affection = clamp(cuddle_baby_target.stats.affection + 16.0 * delta, 0.0, 100.0)
						cuddle_baby_target.stats.boredom = clamp(cuddle_baby_target.stats.boredom + 12.0 * delta, 0.0, 100.0)
						cuddle_baby_target.stats.agitation = max(0.0, cuddle_baby_target.stats.agitation - 25.0 * delta)
					cuddle_baby_target.look_dir = (-to_baby).normalized() if dist_b > 1.0 else cuddle_baby_target.look_dir
					var main_cb = get_parent()
					if main_cb and "relationship_manager" in main_cb and is_instance_valid(main_cb.relationship_manager):
						main_cb.relationship_manager.modify_relationship(pet_id, cuddle_baby_target.pet_id, delta * 4.0, 0.0)
					baby_cuddle_fx_timer += delta
					if baby_cuddle_fx_timer >= 1.6:
						baby_cuddle_fx_timer = 0.0
						trigger_hop(85.0)
						spawn_fx_particle("heart", 1)
						cuddle_baby_target.spawn_fx_particle("heart", 1)
						cuddle_baby_target.visual_squash = Vector2(1.12, 0.90)
						if not Settings.desktop_quiet_mode and AudioManager:
							AudioManager.play_pet_emotion(self, "sing" if randf() < 0.4 else "giggle")
			elif is_instance_valid(egg_warm_target):
				var to_egg = egg_warm_target.global_position - global_position
				var dist_e = to_egg.length()
				if dist_e > base_radius + 36.0:
					center_vel = lerp(center_vel, to_egg.normalized() * 80.0, 0.14)
					look_dir = to_egg.normalized() if dist_e > 1.0 else look_dir
				else:
					center_vel = lerp(center_vel, Vector2.ZERO, 0.25)
					look_dir = to_egg.normalized() if dist_e > 1.0 else look_dir
					visual_squash = Vector2(1.0 + sin(state_timer * 3.5) * 0.05, 1.0 - sin(state_timer * 3.5) * 0.05)
					if egg_warm_target.has_method("apply_warmth"):
						egg_warm_target.call("apply_warmth", delta * 3.0)
					baby_cuddle_fx_timer += delta
					if baby_cuddle_fx_timer >= 2.0:
						baby_cuddle_fx_timer = 0.0
						spawn_fx_particle("heart" if randf() < 0.6 else "sparkle", 1)

		State.PLAY_WITH_PET:
			if is_instance_valid(partner_pet):
				var midpoint = (global_position + partner_pet.global_position) * 0.5
				var to_partner = partner_pet.global_position - global_position
				var dist_p = to_partner.length()
				var tangent = Vector2(-to_partner.y, to_partner.x).normalized()
				if int(genetic_seed) % 2 == 0:
					tangent = -tangent
				var desired = Vector2.ZERO
				if dist_p > base_radius * 4.0:
					desired = to_partner.normalized() * 135.0
				elif dist_p < base_radius * 2.1:
					desired = (-to_partner.normalized() * 75.0) + tangent * 100.0
				else:
					desired = tangent * 120.0 + (midpoint - global_position).normalized() * 35.0
				center_vel = lerp(center_vel, desired, 0.14)
				look_dir = to_partner.normalized() if dist_p > 1.0 else look_dir

				social_emote_timer += delta
				if social_emote_timer >= 1.25:
					social_emote_timer = 0.0
					trigger_hop(120.0)
					spawn_fx_particle("heart" if randf() < 0.6 else "star", 1)
					if not Settings.desktop_quiet_mode and AudioManager and randf() < 0.5:
						AudioManager.play_pet_emotion(self, "giggle" if randf() < 0.6 else "whistle")

		State.DANCING:
			if is_instance_valid(target_item):
				var d_bb = global_position.distance_to(target_item.global_position)
				if d_bb > 110.0:
					var dir_bb = (target_item.global_position - global_position).normalized()
					center_vel = lerp(center_vel, dir_bb * 130.0, 0.12)
				else:
					var beat_t = float(target_item.get("beat_anim_timer")) if ("beat_anim_timer" in target_item) else state_timer * 6.0
					var sway = Vector2(cos(beat_t * 0.5) * 38.0, 0.0)
					center_vel = lerp(center_vel, sway, 0.25)
					hop_height = max(hop_height, abs(sin(beat_t)) * 12.0)
					visual_squash = Vector2(1.0 + sin(beat_t * 2.0) * 0.08, 1.0 - sin(beat_t * 2.0) * 0.08)
					dance_emote_timer += delta
					if dance_emote_timer >= 1.1:
						dance_emote_timer = 0.0
						spawn_fx_particle("note", 1)
						if not Settings.desktop_quiet_mode and AudioManager and randf() < 0.25:
							AudioManager.play_pet_emotion(self, "sing" if randf() < 0.5 else "giggle")
			
		State.BEGGING:
			var main = get_parent()
			var bounds = _get_viewport_bounds()
			var target_pos = Vector2(bounds.end.x - 40.0, bounds.position.y + bounds.size.y * 0.1)
			if main and "dispenser_device" in main and is_instance_valid(main.dispenser_device):
				target_pos = main.dispenser_device.get_nozzle_global_position()
			
			var dir = (target_pos - global_position).normalized()
			var dist = global_position.distance_to(target_pos)
			if dist > 35.0:
				center_vel = dir * 120.0
			else:
				center_vel = Vector2.ZERO
				head_shake_timer = 0.2
				head_shake_intensity = 3.0
				if fmod(state_timer, 2.5) < delta:
					_show_learning_emote("[FOOD]" if randf() < 0.5 else "[HUNGRY]")


			if _scan_for_food_or_treat():
				return

		State.CHASE_ITEM:
			if is_instance_valid(target_item):
				var target_pos = target_item.global_position
				var dir = (target_pos - global_position).normalized()
				var speed = 200.0

				var is_infant = (life_stage == "infant" or life_stage == "hatchling")
				var is_sick = (current_state == State.SICK or (stats and stats.wellness < 40.0))

				if is_infant:
					speed = 25.0 # Infants NEVER run, crawling speed ONLY!
				elif is_sick:
					speed = 30.0 # Sick pets NEVER run, slow movement ONLY!
				else:
					# Competition check: if another adult pet is targeting the exact same treat/food, HURRY!
					var main_node = get_parent()
					if main_node and ("active_pets" in main_node):
						for other_p in main_node.active_pets:
							if is_instance_valid(other_p) and other_p != self and other_p.target_item == target_item:
								speed = 330.0 # Race / hurry speed boost!
								break

				center_vel = lerp(center_vel, dir * speed, 0.1)
				
				# Check arrival at item
				var dist_to_item = global_position.distance_to(target_item.global_position)
					
				if target_item.get("is_bubble") == true:
					if dist_to_item < base_radius + 20.0:
						target_item.call("pop", self)
						trigger_hop(110.0)
						stats.boredom = clamp(stats.boredom + 6.0, 0.0, 100.0)
						stats.affection = clamp(stats.affection + 3.0, 0.0, 100.0)
						target_item = null
						_change_state(State.IDLE)
					return

				if target_item.get("is_toy") == true:
					toy_session_timer += delta
					var t_type = target_item.get("toy_type")
					if t_type == "trampoline":
						# --- TRAMPOLINE: BOUNCE HIGHER & FLIP! ---
						if dist_to_item < base_radius + 28.0:
							center_vel = lerp(center_vel, Vector2.ZERO, 0.3)
							if hop_height <= 1.0 and hop_vel <= 0.0:
								trampoline_bounces += 1
								trigger_hop(240.0 + min(trampoline_bounces, 3) * 32.0)
								if trampoline_bounces >= 2:
									flip_vel = 11.0 * (1.0 if randf() < 0.5 else -1.0)
								if target_item.has_method("trigger_bounce_flex"):
									target_item.call("trigger_bounce_flex")
								if AudioManager:
									AudioManager.play_ball_bounce(1.15)
								spawn_fx_particle("star", 2)
								stats.boredom = clamp(stats.boredom + 10.0, 0.0, 100.0)
								stats.affection = clamp(stats.affection + 4.0, 0.0, 100.0)
								var main_tr = get_parent()
								if main_tr and "milestone_manager" in main_tr and is_instance_valid(main_tr.milestone_manager):
									main_tr.milestone_manager.record_progress("high_flier", 1)
								if trampoline_bounces >= 4:
									trampoline_bounces = 0
									last_toy_played = target_item
									toy_play_cooldown = rand_range(12.0, 20.0)
									target_item = null
									_change_state(State.IDLE)
						return
					if t_type == "chew":
						# --- CHEW TOY: GNAW & SHAKE ---
						if dist_to_item < base_radius + 24.0:
							center_vel = Vector2.ZERO
							chew_timer += delta
							head_shake_timer = 0.15
							head_shake_intensity = 4.5
							stats.boredom = clamp(stats.boredom + 12.0 * delta, 0.0, 100.0)
							stats.agitation = max(0.0, stats.agitation - 25.0 * delta)
							if fmod(chew_timer, 0.35) < delta:
								target_item.call("chew_toy", 4.8)
								spawn_fx_particle("sparkle", 1)
							if chew_timer >= 3.0:
								trigger_hop(120.0)
								last_toy_played = target_item
								toy_play_cooldown = rand_range(12.0, 22.0)
								chew_timer = 0.0
								toy_session_timer = 0.0
								target_item = null
								_change_state(State.IDLE)
						return
					else:
						# --- BALL / TOY PLAY: CHASE, KICK & FETCH ---
						if dist_to_item < base_radius + 24.0:
							var bounds_t = _get_viewport_bounds()
							var main_t = get_parent()
							var is_touch_t = main_t != null and main_t.has_method("is_touch_layout") and main_t.call("is_touch_layout")
							var kick_dir = dir.rotated(rand_range(-0.6, 0.6))
							# 35% of the time pass/fetch the ball back toward the player!
							if t_type == "ball" and randf() < 0.35:
								var fetch_target = Vector2(bounds_t.position.x + bounds_t.size.x * 0.5, bounds_t.end.y - 90.0)
								if not is_touch_t:
									var cur = get_global_mouse_position()
									if bounds_t.has_point(cur):
										fetch_target = cur
								kick_dir = (fetch_target - target_item.global_position).normalized()
							target_item.call("apply_impulse", kick_dir * rand_range(220.0, 390.0))
							if t_type == "ball" and randf() < 0.06 and target_item.has_method("play_squeak_burst"):
								target_item.call("play_squeak_burst")
							stats.boredom = clamp(stats.boredom + 6.0, 0.0, 100.0)
							stats.affection = clamp(stats.affection + 2.0, 0.0, 100.0)
							visual_squash = Vector2(1.16, 0.86)
							spawn_fx_particle("star", 1)
							if ball_giggle_cooldown <= 0.0 and AudioManager and not Settings.desktop_quiet_mode:
								ball_giggle_cooldown = 2.5
								AudioManager.play_pet_emotion(self, "giggle")
							center_vel = -dir * 95.0
						elif dist_to_item < 95.0:
							toy_play_time += delta
							stats.boredom = clamp(stats.boredom + 2.0 * delta, 0.0, 100.0)
						
						if (stats.boredom >= 98.0 and toy_session_timer >= 4.0) or toy_session_timer > 14.0:
							last_toy_played = target_item
							toy_play_cooldown = rand_range(12.0, 22.0)
							toy_play_time = 0.0
							toy_session_timer = 0.0
							target_item = null
							if not _scan_for_food_or_treat():
								_change_state(State.IDLE)
				elif dist_to_item < base_radius + 15.0:
					# --- FOOD ---
					_check_food_competition_and_eat()
			else:
				toy_play_time = 0.0
				if not _scan_for_food_or_treat():
					_change_state(State.IDLE)
				
		State.SLEEPING:
			# Cozy bed gives 2x faster energy recovery & group nap milestone!
			var near_bed = false
			var bed = _find_cozy_bed()
			if is_instance_valid(bed):
				var bd = global_position.distance_to(bed.global_position)
				if bd <= 62.0:
					near_bed = true
					center_vel = Vector2.ZERO
				elif stats.energy < 95.0:
					center_vel = lerp(center_vel, (bed.global_position - global_position).normalized() * 65.0, 0.12)
			if near_bed:
				stats.energy = clamp(stats.energy + delta * 15.0, 0.0, 100.0)
				stats.affection = clamp(stats.affection + delta * 5.0, 0.0, 100.0)
				bed_sleep_fx_timer += delta
				if bed_sleep_fx_timer >= 2.2:
					bed_sleep_fx_timer = 0.0
					spawn_fx_particle("zzz" if randf() < 0.6 else "heart", 1)
				var main_sl = get_parent()
				if main_sl and "active_pets" in main_sl and "milestone_manager" in main_sl and is_instance_valid(main_sl.milestone_manager):
					var bed_sleepers = 0
					for op in main_sl.active_pets:
						if is_instance_valid(op) and op.current_state == State.SLEEPING and op.global_position.distance_to(bed.global_position) <= 68.0:
							bed_sleepers += 1
					if bed_sleepers >= 2:
						main_sl.milestone_manager.record_progress("group_nap", 1)
			else:
				stats.energy = clamp(stats.energy + delta * 7.5, 0.0, 100.0)
			
			# Trigger 1: Wake up automatically when energy is fully recovered!
			if stats.energy >= 100.0:
				wake_up_if_sleeping("energy_full")
				return
				
			# Snoring sound for pets with snoring trait!
			if has_snore_trait and fmod(state_timer, 2.6) < delta:
				if AudioManager:
					AudioManager.play_snore(self)
				_show_learning_emote("[ZzZ...]")

		State.EATING:

			# Eat animation vibration
			var shake = Vector2(rand_range(-2, 2), rand_range(-2, 2))
			global_position += shake
			
			# Continuous food guarding check while eating
			var other_pet = _find_closest_other_pet()
			if is_instance_valid(other_pet):
				var dist_to_other = global_position.distance_to(other_pet.global_position)
				if dist_to_other < base_radius * 4.5:
					var push_dir = (other_pet.global_position - global_position).normalized()
					look_dir = push_dir
					head_shake_timer = 0.6
					head_shake_intensity = 8.0
					if fmod(state_timer, 1.0) < delta:
						_show_learning_emote("[GROWL!]")
					other_pet.target_item = null
					other_pet._show_learning_emote("[SCARED]")
					other_pet.center_vel += push_dir * 320.0
					other_pet._change_state(State.WANDER)

			
		State.SICK:
			# Walk slowly to hiding spot
			var dir = (target_wander_pos - global_position).normalized()
			var dist = global_position.distance_to(target_wander_pos)
			if dist > 20.0:
				center_vel = dir * 40.0
			else:
				center_vel = lerp(center_vel, Vector2.ZERO, 0.2)
			
		State.RETURNING_TO_DISPENSER:
			var dist = global_position.distance_to(transition_nozzle_pos)
			center_vel = Vector2.ZERO
			global_position = global_position.move_toward(transition_nozzle_pos, 260.0 * delta)
			dist = global_position.distance_to(transition_nozzle_pos)
			
			# Squeeze scale
			transition_scale = clamp(dist / 140.0, 0.05, 1.0)
			
			# Arrived at nozzle (or safety timeout guarantees no pet ever gets stuck tiny!)
			if dist < 18.0 or state_timer > 4.5:
				var old_breed_name = ""
				if active_breed:
					old_breed_name = active_breed.breed_name
				emit_signal("returned_to_box", old_breed_name)
				
				change_breed(pending_breed_res)
				
				# Re-setup debug panel if visible
				var main = get_parent()
				if main and "debug_panel" in main and is_instance_valid(main.debug_panel) and main.debug_panel.visible:
					main.debug_panel.call("setup", self)
					
				_change_state(State.EMERGING_FROM_DISPENSER)

				
		State.EMERGING_FROM_DISPENSER:
			# Drop down from nozzle
			center_vel.y += gravity * delta
			# Scale up smoothly
			transition_scale = lerp(transition_scale, 1.0, 0.12)
			
			# Floor bounce/landing
			var bounds = _get_viewport_bounds()
			var floor_y = bounds.end.y - base_radius
			if global_position.y >= floor_y or state_timer > 1.5:
				if global_position.y >= floor_y:
					global_position.y = floor_y
				center_vel = Vector2.ZERO
				transition_scale = 1.0
				_change_state(State.IDLE)
				
		State.RELIEVING_SELF:
			# Emergency / Accident: If toilet drive reaches 99%, pet goes right where it is (unhappy!)
			if stats.toilet >= 99.0:
				center_vel = Vector2.ZERO
				var vibe = Vector2(sin(OS.get_ticks_msec() * 0.1) * 2.0, cos(OS.get_ticks_msec() * 0.06) * 1.5)
				global_position += vibe
				
				if not relieve_had_accident:
					relieve_had_accident = true
					_show_learning_emote("[SICK]")
					stats.agitation = clamp(stats.agitation + 30.0, 0.0, 100.0)
					stats.affection = max(0.0, stats.affection - 15.0)
					stats.wellness = max(0.0, stats.wellness - 10.0)
				
				if state_timer > 2.0:
					_spawn_poop()
					stats.toilet = 0.0
					_change_state(State.WANDER)
				return
				
			# Normal corner search (between 80% and 99%)
			var dir = (relieve_corner_pos - global_position).normalized()
			var dist = global_position.distance_to(relieve_corner_pos)
			center_vel = dir * 100.0
			
			# Check if arrived at corner or close to edge
			var arrived = dist < 35.0 or (abs(global_position.x - relieve_corner_pos.x) < 30.0 and abs(global_position.y - relieve_corner_pos.y) < 35.0) or state_timer > 6.0
			if arrived:
				center_vel = Vector2.ZERO
				var vibe = Vector2(sin(OS.get_ticks_msec() * 0.08) * 1.5, cos(OS.get_ticks_msec() * 0.04) * 1.0)
				global_position += vibe
				
				if state_timer > 2.5:
					_spawn_poop()
					stats.toilet = 0.0
					_change_state(State.WANDER)
					
		State.SELF_DISPENSE:
			var main = get_parent()
			var bounds = _get_viewport_bounds()
			var tab_pos = Vector2(bounds.end.x - 30.0, bounds.position.y + bounds.size.y * 0.08)
			var nozzle_pos = Vector2(bounds.size.x / 2.0, 150.0)
			
			if main and "dispenser_device" in main and is_instance_valid(main.dispenser_device):
				nozzle_pos = main.dispenser_device.get_nozzle_global_position()
				
			if not Settings.pets_can_open_drawers:
				self_dispense_phase = 0
				_change_state(State.IDLE)
				return
				
			if self_dispense_phase == 0:
				# Step 1: Walk to side tab ear on right edge
				var dir = (tab_pos - global_position).normalized()
				var dist = global_position.distance_to(tab_pos)
				center_vel = dir * 130.0
				
				if dist < 35.0:
					# Arrived at tab ear: Touch tab ear (50% dispenser, 50% other tabs)
					var available_tabs = ["dispenser", "needs", "genetics", "inventory", "settings"]
					var chosen_tab = available_tabs[randi() % available_tabs.size()]
					if main and main.has_method("toggle_drawer_panel"):
						main.call("toggle_drawer_panel", chosen_tab)
					
					_show_learning_emote("[%s]" % chosen_tab.to_upper())
					if chosen_tab == "dispenser" and (randf() < 0.5):
						self_dispense_phase = 1
						state_timer = 0.0
					else:
						self_dispense_phase = 0
						_change_state(State.IDLE)
			else:
				# Step 2: Walk to Food Button, take EXACTLY 1 food, and immediately finish!
				var button_pos = nozzle_pos + Vector2(-40.0, 20.0)
				if main and "dispenser_device" in main and is_instance_valid(main.dispenser_device):
					var disp_rect = main.dispenser_device.get_panel_rect()
					button_pos = disp_rect.position + Vector2(50.0, 50.0)
					
				var dir = (button_pos - global_position).normalized()
				var dist = global_position.distance_to(button_pos)
				center_vel = dir * 130.0
				
				if dist < 30.0 or state_timer > 3.0:
					# Dispense EXACTLY 1 food item!
					if main and main.has_method("spawn_food"):
						main.call("spawn_food", nozzle_pos, false)
						
					if stats:
						stats.knows_food_button = clamp(stats.knows_food_button + 0.35, 0.0, 1.0)
						stats.knows_dispenser = clamp(stats.knows_dispenser + 0.35, 0.0, 1.0)
					_show_learning_emote("[IDEA]")

					self_dispense_phase = 0
					
					if not _scan_for_food_or_treat():
						_change_state(State.IDLE)
		State.WINDOW_SIT:
			var dist = global_position.distance_to(target_wander_pos)
			if dist > 15.0:
				# Walk towards the window border perch point
				var dir = (target_wander_pos - global_position).normalized()
				var speed = 75.0
				center_vel = dir * speed
				is_falling = false
			else:
				# Arrived: Perch comfortably and look around
				center_vel = Vector2.ZERO
				is_falling = false


func _pick_random_wander_target():
	var bounds = _get_viewport_bounds()
	if Settings.pets_can_open_drawers and stats and stats.knows_food_button < 1.0 and (stats.hunger < 75.0 or stats.curiosity < 75.0) and randf() < 0.5:
		var x = bounds.end.x - 30.0
		var y = rand_range(bounds.position.y + 60.0, bounds.end.y - 60.0)
		target_wander_pos = Vector2(x, y)
	else:
		var x = rand_range(bounds.position.x + 100.0, bounds.end.x - 100.0)
		var y = rand_range(bounds.position.y + 100.0, bounds.end.y - 100.0)
		target_wander_pos = Vector2(x, y)

func _find_curiosity_boundary_target():
	var bounds = _get_viewport_bounds()
	var edge = randi() % 4
	var x = 0.0
	var y = 0.0
	
	var horizon_y = bounds.position.y + 100.0
	var floor_max_y = bounds.end.y - 100.0

	match edge:
		0: # Left
			x = bounds.position.x + 50.0
			y = rand_range(horizon_y, floor_max_y)
		1: # Right
			x = bounds.end.x - 50.0
			y = rand_range(horizon_y, floor_max_y)
		2: # Top (horizon)
			x = rand_range(bounds.position.x + 100.0, bounds.end.x - 100.0)
			y = horizon_y
		3: # Bottom (foreground)
			x = rand_range(bounds.position.x + 100.0, bounds.end.x - 100.0)
			y = floor_max_y
	target_wander_pos = Vector2(x, y)

func _query_window_borders() -> Array:
	var targets = []
	var main = get_parent()
	if not main or not ("desktop_window_manager" in main) or not is_instance_valid(main.desktop_window_manager):
		return targets
	var rects = main.desktop_window_manager.get_window_rects()
	for r in rects:
		if r.size.x > 60.0 and r.position.y > base_radius * 2.0:
			var sit_x = r.position.x + rand_range(24.0, r.size.x - 24.0)
			var sit_y = r.position.y - base_radius + 4.0
			targets.append(Vector2(sit_x, sit_y))
	return targets


func _update_deformed_targets(_delta) -> Dictionary:
	var current_radius = base_radius
	var current_k = spring_k
	var current_damping = damping
	
	# 1. Wellness effects: lower wellness -> damp spring stiffness
	if stats.wellness < 40.0:
		var wellness_pct = stats.wellness / 40.0
		current_k = lerp(90.0, spring_k, wellness_pct)
		current_damping = lerp(5.0, damping, wellness_pct)

	# 2. Hunger effects: lower hunger -> deflate
	if stats.hunger < 30.0:
		var hunger_pct = stats.hunger / 30.0
		current_radius = lerp(base_radius * 0.7, base_radius, hunger_pct)
		current_k = lerp(current_k * 0.5, current_k, hunger_pct)

	# Base circle target calculations
	var temp_targets = []
	for i in range(num_points):
		var angle = i * 2.0 * PI / num_points
		var offset = Vector2(cos(angle), sin(angle)) * current_radius
		temp_targets.append(offset)
		
	# Apply deformations:
	
	# A. Wellness sagging (sag left/right asymmetrically)
	if stats.wellness < 40.0:
		var sag_factor = (1.0 - stats.wellness / 40.0) * 25.0
		for i in range(num_points):
			if temp_targets[i].x < 0:
				temp_targets[i].y += sag_factor

	# B. Hunger drooping
	if stats.hunger < 30.0:
		var droop_factor = (1.0 - stats.hunger / 30.0) * 18.0
		for i in range(num_points):
			temp_targets[i].y += droop_factor
			if temp_targets[i].y > 0:
				temp_targets[i].y -= droop_factor * 0.25

	# C. Curiosity periscope shape (tall, thin)
	if current_state == State.WANDER and stats.curiosity < 30.0:
		var cur_factor = (1.0 - stats.curiosity / 30.0)
		var scale_x = lerp(1.0, 0.65, cur_factor)
		var scale_y = lerp(1.0, 1.5, cur_factor)
		for i in range(num_points):
			temp_targets[i].x *= scale_x
			temp_targets[i].y *= scale_y
			
	# D. Affection elongation (stretch towards cursor)
	if current_state == State.CHASE_CURSOR or stats.affection < 50.0:
		var aff_factor = 1.0
		if current_state != State.CHASE_CURSOR:
			aff_factor = (1.0 - stats.affection / 50.0)
		var scale_x = lerp(1.0, 0.75, aff_factor)
		var scale_y = lerp(1.0, 1.4, aff_factor)
		for i in range(num_points):
			temp_targets[i].x *= scale_x
			if temp_targets[i].y < 0:
				temp_targets[i].y *= scale_y

	# E. Boredom vibration and stretching
	if current_state == State.WANDER and stats.boredom < 40.0:
		var bored_factor = (1.0 - stats.boredom / 40.0)
		var vibration = sin(OS.get_ticks_msec() * 0.04) * 6.0 * bored_factor
		var stretch_angle = OS.get_ticks_msec() * 0.003
		var stretch_dir = Vector2(cos(stretch_angle), sin(stretch_angle))
		for i in range(num_points):
			var dot = temp_targets[i].dot(stretch_dir)
			temp_targets[i] += stretch_dir * dot * 0.35 * bored_factor
			temp_targets[i] += Vector2(randf() - 0.5, randf() - 0.5) * vibration

	# F. Agitation jagged edges (sawtooth)
	if stats.agitation > 10.0:
		var agi_factor = stats.agitation / 100.0
		for i in range(num_points):
			var mag = 20.0 * agi_factor
			if i % 2 == 0:
				temp_targets[i] += temp_targets[i].normalized() * mag
			else:
				temp_targets[i] -= temp_targets[i].normalized() * mag
				
	# G. Energy Sleep State (collapses into perfect sphere)
	if current_state == State.SLEEPING or stats.energy < 15.0:
		var sleep_pct = 1.0
		if current_state != State.SLEEPING:
			sleep_pct = (1.0 - stats.energy / 15.0)
		for i in range(num_points):
			var angle = i * 2.0 * PI / num_points
			var perfect_circle_offset = Vector2(cos(angle), sin(angle)) * base_radius
			temp_targets[i] = lerp(temp_targets[i], perfect_circle_offset, sleep_pct)
			
	# Apply targets
	for i in range(num_points):
		target_relative_offsets[i] = temp_targets[i]
		
	return {
		"k": current_k,
		"damping": current_damping
	}

func _update_face_logic(_delta):
	# Determine looking direction
	var target_look = Vector2.RIGHT
	if current_state == State.CHASE_CURSOR:
		target_look = (get_global_mouse_position() - global_position).normalized()
	elif current_state == State.CHASE_ITEM and is_instance_valid(target_item):
		target_look = (target_item.global_position - global_position).normalized()
	elif center_vel.length() > 10.0:
		target_look = center_vel.normalized()
	else:
		target_look = look_dir # keep looking same way
		
	look_dir = lerp(look_dir, target_look, 0.15).normalized()
	
	# Calculate face element offsets
	# Base eye separation
	var eye_sep = base_radius * 0.35
	var face_center = look_dir * base_radius * 0.3
	
	# Adjust face center if drooping or deflated
	if stats.hunger < 30.0:
		face_center.y += 10.0
		
	var right_angle = look_dir.angle() + PI / 2.0
	var perp = Vector2(cos(right_angle), sin(right_angle))
	
	eye_left_pos = face_center - perp * eye_sep
	eye_right_pos = face_center + perp * eye_sep
	# Mouth: offset slightly below face center along look direction, clamped to stay inside head
	var raw_mouth = face_center + look_dir * (base_radius * 0.25) + Vector2.DOWN * 8.0
	var mouth_dist = raw_mouth.length()
	var mouth_max = base_radius * 0.65
	if mouth_dist > mouth_max:
		mouth_pos = raw_mouth.normalized() * mouth_max
	else:
		mouth_pos = raw_mouth


func _calculate_limbs(speed_factor: float) -> Array:
	var limbs_data = []
	if not active_breed or not active_breed.has_limbs or active_breed.num_limbs == 0:
		return limbs_data
		
	var walk_time = OS.get_ticks_msec() * 0.001 * active_breed.wobble_speed
	var num_l = active_breed.num_limbs
	
	for l_idx in range(num_l):
		# Determine attachment segment and side (supports 2, 4, or 6 legs!)
		var seg_idx = 1 + int(l_idx / 2)
		var is_left = (l_idx % 2 == 0)
		var side_sign = -1.0 if is_left else 1.0
			
		if seg_idx >= segment_positions.size():
			seg_idx = segment_positions.size() - 1
			
		if seg_idx < 0:
			continue
			
		var seg_pos = segment_positions[seg_idx]
		var seg_scale = active_breed.segment_scales[seg_idx] if seg_idx < active_breed.segment_scales.size() else 0.5
		var seg_rad = active_breed.head_radius * seg_scale
		
		# Attachment point offset
		var attachment = seg_pos + Vector2(side_sign * seg_rad * 0.75, 0.0)
		if active_breed.breed_name == "Glub":
			attachment = seg_pos + Vector2(side_sign * seg_rad * 0.75, -5.0)
			
		# Target position of foot/hand (read from active IK foot_positions)
		var target_foot = attachment
		if l_idx < foot_positions.size():
			target_foot = foot_positions[l_idx]
		else:
			var phase = 0.0 if is_left else PI
			var step_x = cos(walk_time + phase) * active_breed.wobble_amplitude * 0.95
			var step_y = sin(walk_time * 2.0 + phase) * active_breed.wobble_amplitude * 0.45
			if active_breed.breed_name == "Glub":
				target_foot += Vector2(side_sign * 15.0, 5.0) + Vector2(step_x, step_y) * speed_factor
			else:
				target_foot += Vector2(side_sign * 12.0, 18.0) + Vector2(step_x, step_y) * speed_factor
				
		# Ground clamp
		var bounds = _get_viewport_bounds()
		if target_foot.y > bounds.end.y - 2.0:
			target_foot.y = bounds.end.y - 2.0
			
		# Knee bend joint math
		var L1 = active_breed.limb_lengths[0]
		var L2 = active_breed.limb_lengths[1]
		var total_len = L1 + L2
		var V = target_foot - attachment
		var dist = V.length()
		
		var knee = Vector2.ZERO
		if dist >= total_len:
			knee = attachment + V.normalized() * L1
		else:
			var perp = Vector2(-V.y, V.x).normalized() * side_sign
			var midpoint = (attachment + target_foot) / 2.0
			var bend = sqrt(max(0.0, total_len * total_len * 0.25 - dist * dist * 0.25))
			knee = midpoint + perp * bend * 0.85
			
		limbs_data.append({
			"attachment": attachment,
			"knee": knee,
			"foot": target_foot,
			"side": side_sign
		})
		
	return limbs_data

func _draw():
	if active_breed == null:
		return
		
	var s = get_visual_scale()
	var final_scale = Vector2(transition_scale * s * visual_squash.x, transition_scale * s * visual_squash.y)
	var hop_offset = Vector2(0, -hop_height)
	draw_set_transform(hop_offset, flip_angle, final_scale)


		
	# Generate colors based on state
	var p_col = active_breed.primary_color
	var s_col = active_breed.secondary_color
	if current_state == State.SLEEPING:
		p_col = Color("90a4ae") # Blue grey
		s_col = Color("546e7a")
	elif current_state == State.SICK:
		p_col = Color("8d6e63") # Sickness brown
		s_col = Color("4e342e")
	elif stats.agitation > 50.0:
		p_col = Color("e53935") # Aggressive red
		s_col = Color("b71c1c")
	elif stats.hunger < 30.0:
		p_col = Color("f57c00") # Hunger orange
		s_col = Color("e65100")
	elif current_state == State.CHASE_CURSOR:
		p_col = Color("ba68c8") # Affectionate pinkish-purple
		s_col = Color("7b1fa2")
		
	var speed_factor = clamp(center_vel.length() / 80.0, 0.1, 1.5)
	if current_state == State.SLEEPING:
		speed_factor = 0.0
		
	# Calculate limbs data
	var limbs = _calculate_limbs(speed_factor)
	
	# Calculate shadow scaling
	var sh_scale = lerp(1.0, 0.4, clamp(y_height / 300.0, 0.0, 1.0))
	var sh_opacity = lerp(1.0, 0.15, clamp(y_height / 300.0, 0.0, 1.0))
	var shadow_y_offset = 0.0

	# 0.5. Draw limbs first (so they go in the back)
	for limb in limbs:
		var attach_local = limb.attachment - global_position
		var knee_local = limb.knee - global_position
		var foot_local = limb.foot - global_position

		# Shadow under foot (ground shadow)
		draw_circle(foot_local + Vector2(2, shadow_y_offset + 4), 4.0 * sh_scale, Color(0, 0, 0, 0.18 * sh_opacity))

		# Draw leg based on genetic leg_segments (1 = stubby, 2 = classic knee, 3 = tall multi-jointed)
		if leg_segments <= 1:
			draw_line(attach_local, foot_local, outline_color, 10.5)
			draw_line(attach_local, foot_local, p_col, 7.5)
		elif leg_segments >= 3:
			var j1 = attach_local.linear_interpolate(knee_local, 0.72)
			var j2 = knee_local.linear_interpolate(foot_local, 0.52) + Vector2(-limb.side * 4.0, 0.0)
			draw_line(attach_local, j1, outline_color, 10.5)
			draw_line(attach_local, j1, s_col, 7.5)
			draw_circle(j1, 4.0, outline_color)
			draw_circle(j1, 3.0, s_col)
			draw_line(j1, j2, outline_color, 9.5)
			draw_line(j1, j2, p_col, 6.5)
			draw_circle(j2, 3.6, outline_color)
			draw_circle(j2, 2.6, p_col)
			draw_line(j2, foot_local, outline_color, 8.5)
			draw_line(j2, foot_local, p_col, 5.5)
		else:
			# --- Upper limb segment (attachment -> knee) ---
			var upper_dir = (knee_local - attach_local)
			var upper_len = upper_dir.length()
			if upper_len > 0.001:
				draw_line(attach_local, knee_local, outline_color, 11.0)
				draw_line(attach_local, knee_local, s_col, 8.0)
				draw_circle(knee_local, 4.5, outline_color)
				draw_circle(knee_local, 3.5, s_col)

			# --- Lower limb segment (knee -> foot) ---
			var lower_dir = (foot_local - knee_local)
			var lower_len = lower_dir.length()
			if lower_len > 0.001:
				draw_line(knee_local, foot_local, outline_color, 9.0)
				draw_line(knee_local, foot_local, p_col, 6.0)

		# Foot ball
		draw_circle(foot_local, 5.0, outline_color)
		draw_circle(foot_local, 4.0, p_col)
		draw_circle(foot_local + Vector2(-1, -1), 1.5, Color(p_col.r + 0.3, p_col.g + 0.3, p_col.b + 0.3, 0.7))

	# 1. Draw body segments tail-to-head (so tail is in the background)
	if segment_positions.size() > 1:
		# Ground shadow under body
		for i in range(segment_positions.size() - 1, 0, -1):
			var seg_pos = segment_positions[i]
			var local_pos = seg_pos - global_position
			var scale_idx = i
			var scale = active_breed.segment_scales[scale_idx] if scale_idx < active_breed.segment_scales.size() else 0.5
			var r = active_breed.head_radius * scale
			draw_circle(local_pos + Vector2(3, shadow_y_offset + 5), r * 0.7 * sh_scale, Color(0, 0, 0, 0.12 * sh_opacity))

		# Draw connecting body capsules between adjacent segments first
		for i in range(segment_positions.size() - 1, 0, -1):
			var pos_a = segment_positions[i] - global_position
			var pos_b = segment_positions[i - 1] - global_position
			var scale_a = active_breed.segment_scales[i] if i < active_breed.segment_scales.size() else 0.5
			var scale_b = active_breed.segment_scales[i - 1] if i - 1 < active_breed.segment_scales.size() else 0.5
			var r_avg = active_breed.head_radius * (scale_a + scale_b) * 0.5
			
			var t = float(i) / float(active_breed.num_segments)
			var seg_col = p_col.linear_interpolate(s_col, t)
			
			draw_line(pos_a, pos_b, outline_color, (r_avg + 2.5) * 2.0)
			draw_line(pos_a, pos_b, seg_col, r_avg * 2.0)

		for i in range(segment_positions.size() - 1, 0, -1):
			var seg_pos = segment_positions[i]
			var local_pos = seg_pos - global_position
			
			var scale_idx = i
			var scale = active_breed.segment_scales[scale_idx] if scale_idx < active_breed.segment_scales.size() else 0.5
			var r = active_breed.head_radius * scale
			
			var t = float(i) / float(active_breed.num_segments)
			var seg_col = p_col.linear_interpolate(s_col, t)
			
			# Draw segment outline (slightly larger white circle)
			draw_circle(local_pos, r + 2.5, outline_color)
			# Draw segment color fill
			draw_circle(local_pos, r, seg_col)
			# Procedural pattern on segments
			_draw_pattern_on_circle(local_pos, r, i)
			# Rare body emblem on torso segment 1
			if i == 1 and body_emblem != "none" and body_emblem != "":
				_draw_body_emblem(local_pos, r)
			# Highlight (top-left lighter spot for 3D look)
			draw_circle(local_pos + Vector2(-r * 0.28, -r * 0.28), r * 0.38,
				Color(seg_col.r + 0.22, seg_col.g + 0.22, seg_col.b + 0.22, 0.55))

	# 1.5 Draw Wings & Tail if present
	if wing_type != "none":
		_draw_wings()
	if tail_type != "none":
		_draw_tail()

	# 2. Draw head polygon (with head shake offset)
	var shake_offset = Vector2.ZERO
	if head_shake_timer > 0.0:
		shake_offset = Vector2(sin(head_shake_timer * 40.0) * head_shake_intensity, 0.0)

	var local_poly = PoolVector2Array()
	for i in range(num_points):
		local_poly.append(point_positions[i] - global_position + shake_offset)

	# Head shadow
	var shadow_poly = PoolVector2Array()
	for pt in local_poly:
		shadow_poly.append(pt + Vector2(4, shadow_y_offset + 6))
	draw_colored_polygon(shadow_poly, Color(0, 0, 0, 0.12 * sh_opacity))

	# Draw head outline glow
	draw_polyline(local_poly, outline_color, 4.0, true)
	# Draw head color fill
	draw_colored_polygon(local_poly, p_col)
	# Procedural pattern on head
	_draw_pattern_on_circle(shake_offset, base_radius * 0.85, 0)
	# Rare body emblem fallback on head for 1-segment orb pets
	if segment_positions.size() <= 1 and body_emblem != "none" and body_emblem != "":
		_draw_body_emblem(shake_offset + Vector2(0, base_radius * 0.32), base_radius * 0.58)
	# Dedicated arms
	if has_arms:
		_draw_arms(shake_offset, p_col, s_col)
	
	# 2.1 Draw Head Feature / Horns if present
	if head_feature != "none":
		_draw_head_feature(shake_offset)

	# 2.2 Draw Procedural Fur / Spikes if enabled
	if has_fur:
		_draw_fur(local_poly)
		
	# 2.4 Draw Expressive Antennae if enabled
	if has_antennae:
		_draw_antennae(shake_offset)

	# Head highlight (top-left crescent for 3D depth)
	var hl_poly = PoolVector2Array()
	var hl_count = num_points / 3
	for i in range(hl_count):
		var angle = (i * 2.0 * PI / num_points) + PI * 1.2
		hl_poly.append(shake_offset + Vector2(cos(angle), sin(angle)) * base_radius * 0.6)
	hl_poly.append(shake_offset)
	if hl_poly.size() >= 3:
		draw_colored_polygon(hl_poly, Color(p_col.r + 0.2, p_col.g + 0.2, p_col.b + 0.2, 0.35))
	
	# Draw face elements on the head (offset by shake)
	draw_set_transform(hop_offset + shake_offset, flip_angle, final_scale)
	_draw_eyes()
	_draw_mouth()
	if has_cheeks or is_petting_rub:
		_draw_cheeks()
	if dirtiness >= 35.0:
		# Cute mud smudges inviting a bath with the spray bottle!
		var mud_col = Color(0.36, 0.24, 0.14, 0.72)
		draw_circle(shake_offset + Vector2(-base_radius * 0.35, -base_radius * 0.28), 4.5, mud_col)
		draw_circle(shake_offset + Vector2(base_radius * 0.3, base_radius * 0.2), 3.8, mud_col)
		draw_circle(shake_offset + Vector2(0.0, -base_radius * 0.42), 3.0, mud_col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(transition_scale * s, transition_scale * s))
	_draw_fx_particles()
	_draw_thought_bubble()
	_draw_debug_stuffie_spot()
	_draw_debug_visual_range()

func _draw_pattern_on_circle(center: Vector2, r: float, seg_idx: int):
	if pattern_type == "solid" or pattern_type == "":
		return
	var p_col = pattern_color
	p_col.a = 0.55
	match pattern_type:
		"tiger_stripes":
			draw_line(center + Vector2(-r * 0.6, -r * 0.35), center + Vector2(r * 0.6, -r * 0.2), p_col, 2.5)
			draw_line(center + Vector2(-r * 0.55, r * 0.1), center + Vector2(r * 0.55, r * 0.25), p_col, 2.5)
		"leopard_spots":
			draw_circle(center + Vector2(-r * 0.35, -r * 0.25), max(2.0, r * 0.18), p_col)
			draw_circle(center + Vector2(r * 0.3, r * 0.2), max(2.0, r * 0.16), p_col)
			if seg_idx > 0:
				draw_circle(center + Vector2(0.0, -r * 0.3), max(2.0, r * 0.14), p_col)
		"galaxy_swirl":
			draw_arc(center, r * 0.55, seg_idx * 0.7, seg_idx * 0.7 + PI * 1.1, 10, p_col, 2.0)
			draw_circle(center + Vector2(-r * 0.3, -r * 0.2), 1.6, Color(1, 1, 1, 0.85))
			draw_circle(center + Vector2(r * 0.35, r * 0.15), 1.4, Color(1, 1, 1, 0.8))
		"belly_patch":
			if seg_idx > 0:
				draw_circle(center + Vector2(0.0, r * 0.22), r * 0.52, p_col)

func trigger_hop(vel: float = 140.0):
	if hop_height <= 1.0:
		hop_vel = vel
		visual_squash = Vector2(0.86, 1.16)

func spawn_fx_particle(ptype: String, count: int = 1):
	for _i in range(count):
		var col = Color("ff6b9d")
		if ptype == "star" or ptype == "sparkle":
			col = Color("ffe066")
		elif ptype == "note":
			col = Color("74c0fc")
		elif ptype == "zzz":
			col = Color("b197fc")
		elif ptype == "crumb":
			col = Color("d7a86e")
		elif ptype == "droplet":
			col = Color("4fc3f7")
		fx_particles.append({
			"type": ptype,
			"pos": Vector2(rand_range(-14.0, 14.0), -base_radius * 0.9),
			"vel": Vector2(rand_range(-24.0, 24.0), rand_range(-48.0, -26.0)),
			"life": 1.1,
			"max_life": 1.1,
			"color": col
		})

func _update_fx_particles(delta: float):
	var i = fx_particles.size() - 1
	while i >= 0:
		var pt = fx_particles[i]
		pt["life"] -= delta
		if pt["life"] <= 0.0:
			fx_particles.remove(i)
		else:
			pt["pos"] += pt["vel"] * delta
			pt["vel"] *= 0.96
		i -= 1

func _draw_fx_particles():
	for pt in fx_particles:
		var alpha = clamp(pt["life"] / pt["max_life"], 0.0, 1.0)
		var c = pt["color"]
		c.a = alpha
		var p = pt["pos"]
		match pt["type"]:
			"heart":
				draw_circle(p + Vector2(-2.5, -1.5), 3.0, c)
				draw_circle(p + Vector2(2.5, -1.5), 3.0, c)
				var tri = PoolVector2Array([p + Vector2(-5.2, -0.5), p + Vector2(5.2, -0.5), p + Vector2(0, 5.5)])
				draw_colored_polygon(tri, c)
			"note":
				draw_circle(p, 3.0, c)
				draw_line(p + Vector2(2.8, 0), p + Vector2(2.8, -9), c, 1.8)
				draw_line(p + Vector2(2.8, -9), p + Vector2(7.0, -7), c, 1.8)
			"zzz":
				draw_line(p + Vector2(-3, -3), p + Vector2(3, -3), c, 1.8)
				draw_line(p + Vector2(3, -3), p + Vector2(-3, 3), c, 1.8)
				draw_line(p + Vector2(-3, 3), p + Vector2(3, 3), c, 1.8)
			"droplet":
				draw_circle(p + Vector2(0, 1.5), 2.8, c)
				draw_colored_polygon(PoolVector2Array([p + Vector2(-2.5, 1), p + Vector2(2.5, 1), p + Vector2(0, -4.5)]), c)
			"star", "sparkle", _:
				draw_line(p + Vector2(-4, 0), p + Vector2(4, 0), c, 1.8)
				draw_line(p + Vector2(0, -4), p + Vector2(0, 4), c, 1.8)
				draw_circle(p, 1.5, c)

func _get_thought_bubble_need() -> String:
	if stats == null:
		return ""
	if current_state == State.SICK or stats.wellness < 40.0:
		return "sick"
	if current_state == State.SLEEPING:
		return "sleep"
	if stats.toilet >= 75.0:
		return "potty"
	if stats.hunger < 40.0:
		return "food"
	if stats.affection < 48.0:
		return "love"
	if stats.boredom < 42.0:
		return "play"
	if stats.energy < 25.0:
		return "sleep"
	return ""

func _draw_thought_bubble():
	var need = _get_thought_bubble_need()
	if need == "":
		return
	var bob = sin(OS.get_ticks_msec() * 0.005) * 3.0
	var b_pos = Vector2(0, -base_radius * 2.15 + bob - hop_height * 0.4)
	var b_r = 13.0
	# Thought tail dots
	draw_circle(b_pos + Vector2(-4, b_r + 5.0), 2.5, Color(1, 1, 1, 0.92))
	draw_circle(b_pos + Vector2(-2, b_r + 1.5), 3.5, Color(1, 1, 1, 0.95))
	# Bubble body + border
	draw_circle(b_pos, b_r + 1.8, Color(0.2, 0.25, 0.35, 0.75))
	draw_circle(b_pos, b_r, Color(1, 1, 1, 0.96))
	match need:
		"food":
			# Bowl icon
			draw_arc(b_pos + Vector2(0, 0), 6.0, 0, PI, 10, Color("e53935"), 3.0)
			draw_circle(b_pos + Vector2(0, -2), 3.0, Color("8d6e63"))
		"play":
			# Bouncy ball icon
			draw_circle(b_pos, 6.0, Color("3949ab"))
			draw_line(b_pos + Vector2(-5.5, 0), b_pos + Vector2(5.5, 0), Color("fdd835"), 2.2)
			draw_circle(b_pos, 2.0, Color("e53935"))
		"love":
			var pulse = 1.0 + sin(OS.get_ticks_msec() * 0.01) * 0.12
			var hc = Color("ec407a")
			draw_circle(b_pos + Vector2(-2.8 * pulse, -1.5 * pulse), 3.3 * pulse, hc)
			draw_circle(b_pos + Vector2(2.8 * pulse, -1.5 * pulse), 3.3 * pulse, hc)
			var tri = PoolVector2Array([
				b_pos + Vector2(-5.8 * pulse, -0.2 * pulse),
				b_pos + Vector2(5.8 * pulse, -0.2 * pulse),
				b_pos + Vector2(0, 6.2 * pulse)
			])
			draw_colored_polygon(tri, hc)
		"sleep":
			draw_arc(b_pos + Vector2(0, 1), 5.5, PI * 0.2, PI * 1.6, 10, Color("fbc02d"), 3.0)
		"potty":
			var dc = Color("29b6f6")
			draw_circle(b_pos + Vector2(0, 2), 4.8, dc)
			var tip = PoolVector2Array([b_pos + Vector2(-4.2, 1), b_pos + Vector2(4.2, 1), b_pos + Vector2(0, -6.5)])
			draw_colored_polygon(tip, dc)
		"sick":
			draw_line(b_pos + Vector2(-5, 0), b_pos + Vector2(5, 0), Color("e53935"), 3.2)
			draw_line(b_pos + Vector2(0, -5), b_pos + Vector2(0, 5), Color("e53935"), 3.2)

func _draw_debug_visual_range():
	if not show_debug_visual_range or visual_range <= 0.0:
		return
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var ring_col = Color(0.0, 0.85, 1.0, 0.6)
	var fill_col = Color(0.0, 0.85, 1.0, 0.06)
	draw_circle(Vector2.ZERO, visual_range, fill_col)
	draw_arc(Vector2.ZERO, visual_range, 0, 2 * PI, 64, ring_col, 2.0)
	var top_pt = Vector2(0, -visual_range)
	draw_circle(top_pt, 4.0, ring_col)

func _draw_debug_stuffie_spot():
	if not show_debug_stuffie_spot or not is_instance_valid(guarded_toy) or stuffed_animal_spot == Vector2.ZERO:
		return
		
	# Reset transform to 1:1 local pixel offset relative to pet global position
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	
	var local_spot = to_local(stuffed_animal_spot)
	var local_toy = to_local(guarded_toy.global_position)
	
	# Connecting lines
	draw_line(Vector2.ZERO, local_toy, Color(1.0, 0.0, 0.8, 0.45), 1.5)
	draw_line(local_toy, local_spot, Color(0.9, 0.9, 0.1, 0.75), 2.0)
	
	# Target Crosshairs
	var cross_col = Color("00e5ff") # Bright Cyan
	var ring_col = Color("ff007f") # Bright Magenta
	
	draw_arc(local_spot, 16.0, 0, 2 * PI, 24, ring_col, 2.0)
	draw_circle(local_spot, 4.0, cross_col)
	
	draw_line(local_spot + Vector2(-22, 0), local_spot + Vector2(-6, 0), cross_col, 2.0)
	draw_line(local_spot + Vector2(6, 0), local_spot + Vector2(22, 0), cross_col, 2.0)
	draw_line(local_spot + Vector2(0, -22), local_spot + Vector2(0, -6), cross_col, 2.0)
	draw_line(local_spot + Vector2(0, 6), local_spot + Vector2(0, 22), cross_col, 2.0)


func can_use_ability() -> bool:
	return life_stage != "hatchling"

func _draw_fur(head_poly: PoolVector2Array):
	var f_col = fur_color
	for i in range(head_poly.size()):
		var pt = head_poly[i]
		var next_pt = head_poly[(i + 1) % head_poly.size()]
		var mid = (pt + next_pt) / 2.0
		var out_dir = (mid).normalized()
		var tip = mid + out_dir * fur_length
		draw_line(mid, tip, f_col, 2.5)

func _draw_antennae(shake: Vector2):
	var time = OS.get_ticks_msec() * 0.005
	var wiggle_left = sin(time * 3.0) * 4.0
	var wiggle_right = cos(time * 3.0) * 4.0
	var base_l = shake + Vector2(-base_radius * 0.4, -base_radius * 0.8)
	var base_r = shake + Vector2(base_radius * 0.4, -base_radius * 0.8)
	var tip_l = base_l + Vector2(-6 + wiggle_left, -antenna_length)
	var tip_r = base_r + Vector2(6 + wiggle_right, -antenna_length)
	draw_line(base_l, tip_l, antenna_color, 2.5)
	draw_line(base_r, tip_r, antenna_color, 2.5)
	draw_circle(tip_l, 4.0, antenna_color.lightened(0.3))
	draw_circle(tip_r, 4.0, antenna_color.lightened(0.3))

func _draw_wings():
	if wing_type == "none":
		return
		
	var time = OS.get_ticks_msec() * 0.006
	var flap = sin(time * 4.0) * 12.0
	var w_col = wing_color
	
	match wing_type:
		"angel":
			var l_wing = PoolVector2Array([
				Vector2(-base_radius * 0.6, -4.0),
				Vector2(-base_radius * 1.3, -16.0 + flap),
				Vector2(-base_radius * 1.9, -10.0 + flap),
				Vector2(-base_radius * 1.5, 4.0 + flap * 0.5),
				Vector2(-base_radius * 1.0, 8.0)
			])
			var r_wing = PoolVector2Array([
				Vector2(base_radius * 0.6, -4.0),
				Vector2(base_radius * 1.3, -16.0 + flap),
				Vector2(base_radius * 1.9, -10.0 + flap),
				Vector2(base_radius * 1.5, 4.0 + flap * 0.5),
				Vector2(base_radius * 1.0, 8.0)
			])
			draw_colored_polygon(l_wing, w_col)
			draw_polyline(l_wing, outline_color, 2.0, true)
			draw_colored_polygon(r_wing, w_col)
			draw_polyline(r_wing, outline_color, 2.0, true)

		"bat":
			var l_wing = PoolVector2Array([
				Vector2(-base_radius * 0.6, -2.0),
				Vector2(-base_radius * 1.7, -18.0 + flap),
				Vector2(-base_radius * 1.5, -4.0 + flap),
				Vector2(-base_radius * 1.2, 8.0 + flap * 0.5),
				Vector2(-base_radius * 0.8, 4.0)
			])
			var r_wing = PoolVector2Array([
				Vector2(base_radius * 0.6, -2.0),
				Vector2(base_radius * 1.7, -18.0 + flap),
				Vector2(base_radius * 1.5, -4.0 + flap),
				Vector2(base_radius * 1.2, 8.0 + flap * 0.5),
				Vector2(base_radius * 0.8, 4.0)
			])
			draw_colored_polygon(l_wing, w_col)
			draw_polyline(l_wing, outline_color, 2.0, true)
			draw_colored_polygon(r_wing, w_col)
			draw_polyline(r_wing, outline_color, 2.0, true)

		"butterfly":
			var l_wing = PoolVector2Array([
				Vector2(-base_radius * 0.5, -6.0),
				Vector2(-base_radius * 1.6, -20.0 + flap),
				Vector2(-base_radius * 1.8, -4.0 + flap),
				Vector2(-base_radius * 1.4, 12.0 + flap * 0.7),
				Vector2(-base_radius * 0.7, 4.0)
			])
			var r_wing = PoolVector2Array([
				Vector2(base_radius * 0.5, -6.0),
				Vector2(base_radius * 1.6, -20.0 + flap),
				Vector2(base_radius * 1.8, -4.0 + flap),
				Vector2(base_radius * 1.4, 12.0 + flap * 0.7),
				Vector2(base_radius * 0.7, 4.0)
			])
			draw_colored_polygon(l_wing, w_col)
			draw_polyline(l_wing, outline_color, 2.0, true)
			draw_colored_polygon(r_wing, w_col)
			draw_polyline(r_wing, outline_color, 2.0, true)

		"fin", _:
			var l_wing = PoolVector2Array([
				Vector2(-base_radius * 0.7, 0),
				Vector2(-base_radius * 1.3, 10.0 + flap * 0.5),
				Vector2(-base_radius * 1.7, -10.0 + flap * 0.5)
			])
			var r_wing = PoolVector2Array([
				Vector2(base_radius * 0.7, 0),
				Vector2(base_radius * 1.3, 10.0 + flap * 0.5),
				Vector2(base_radius * 1.7, -10.0 + flap * 0.5)
			])
			draw_colored_polygon(l_wing, w_col)
			draw_polyline(l_wing, outline_color, 2.0, true)
			draw_colored_polygon(r_wing, w_col)
			draw_polyline(r_wing, outline_color, 2.0, true)


func _draw_tail():
	if segment_positions.size() < 1:
		return
	var tail_pos = segment_positions[segment_positions.size() - 1] - global_position
	var t_col = tail_color
	
	match tail_type:
		"fox_fluff":
			draw_circle(tail_pos + Vector2(-8, -4), 10.0, t_col)
			draw_circle(tail_pos + Vector2(-8, -4), 11.5, outline_color)
			draw_circle(tail_pos + Vector2(-8, -4), 10.0, t_col)
		"devil_fork":
			draw_line(tail_pos, tail_pos + Vector2(-15, -10), t_col, 3.0)
			draw_circle(tail_pos + Vector2(-15, -10), 4.0, t_col)
		"beaver_paddle":
			draw_rect(Rect2(tail_pos + Vector2(-16, -6), Vector2(14, 12)), t_col)
		"dragon_spikes":
			draw_line(tail_pos, tail_pos + Vector2(-12, -8), t_col, 4.0)

func _draw_head_feature(shake: Vector2):
	var h_col = horn_color
	match head_feature:
		"unicorn_horn":
			var pts = PoolVector2Array([
				shake + Vector2(-4, -base_radius * 0.8),
				shake + Vector2(4, -base_radius * 0.8),
				shake + Vector2(0, -base_radius * 1.7)
			])
			draw_colored_polygon(pts, h_col)
			draw_polyline(pts, outline_color, 2.0, true)
		"ram_horns":
			draw_arc(shake + Vector2(-base_radius * 0.6, -base_radius * 0.7), 8.0, PI*0.5, PI*1.8, 8, h_col, 3.5)
			draw_arc(shake + Vector2(base_radius * 0.6, -base_radius * 0.7), 8.0, -PI*0.8, PI*0.5, 8, h_col, 3.5)
		"dino_frill":
			draw_arc(shake + Vector2(0, -base_radius * 0.7), base_radius * 0.7, PI, 2*PI, 10, h_col, 4.0)
		"crown_spikes":
			var cr = PoolVector2Array([
				shake + Vector2(-11.0, -base_radius * 0.76),
				shake + Vector2(-9.0, -base_radius * 1.38),
				shake + Vector2(-4.0, -base_radius * 0.96),
				shake + Vector2(0.0, -base_radius * 1.52),
				shake + Vector2(4.0, -base_radius * 0.96),
				shake + Vector2(9.0, -base_radius * 1.38),
				shake + Vector2(11.0, -base_radius * 0.76)
			])
			draw_colored_polygon(cr, h_col)
			draw_polyline(cr, outline_color, 2.0, true)

func _draw_arms(shake: Vector2, p_col: Color, s_col: Color):
	var t = OS.get_ticks_msec() * 0.005
	var wave = sin(t * 2.2) * (9.0 if (current_state == State.DANCING or current_state == State.SEEK_ATTENTION or current_state == State.CUDDLE_BABY) else 3.0)
	var base_y = 2.0
	var reach = 14.0 if arm_style == "long" else 10.0
	for side_sign in [-1.0, 1.0]:
		var shoulder = shake + Vector2(side_sign * base_radius * 0.85, base_y)
		var elbow = shoulder + Vector2(side_sign * reach * 0.65, -wave * 0.45 + 3.0)
		var hand = elbow + Vector2(side_sign * reach * 0.65, -wave)
		if arm_segments <= 1:
			hand = shoulder + Vector2(side_sign * reach, -wave)
			draw_line(shoulder, hand, outline_color, 7.5)
			draw_line(shoulder, hand, p_col, 4.8)
		else:
			draw_line(shoulder, elbow, outline_color, 7.5)
			draw_line(shoulder, elbow, s_col, 4.8)
			draw_line(elbow, hand, outline_color, 6.8)
			draw_line(elbow, hand, p_col, 4.2)
		match arm_style:
			"pincer":
				draw_line(hand, hand + Vector2(side_sign * 5.0, -4.5), outline_color, 3.0)
				draw_line(hand, hand + Vector2(side_sign * 5.0, 4.5), outline_color, 3.0)
			"flipper":
				draw_circle(hand + Vector2(side_sign * 2.0, 0), 5.2, outline_color)
				draw_circle(hand + Vector2(side_sign * 2.0, 0), 4.0, s_col)
			_:
				draw_circle(hand, 4.2, outline_color)
				draw_circle(hand, 3.2, p_col)

func _draw_body_emblem(center: Vector2, r: float):
	var ec = emblem_color
	var sz = clamp(r * 0.48, 5.0, 11.0)
	match body_emblem:
		"heart":
			draw_circle(center + Vector2(-sz * 0.38, -sz * 0.2), sz * 0.42, ec)
			draw_circle(center + Vector2(sz * 0.38, -sz * 0.2), sz * 0.42, ec)
			var tri = PoolVector2Array([
				center + Vector2(-sz * 0.78, -sz * 0.05),
				center + Vector2(sz * 0.78, -sz * 0.05),
				center + Vector2(0, sz * 0.85)
			])
			draw_colored_polygon(tri, ec)
		"star":
			var pts = PoolVector2Array()
			for i in range(10):
				var rad = sz if (i % 2 == 0) else sz * 0.45
				var a = i * PI / 5.0 - PI * 0.5
				pts.append(center + Vector2(cos(a), sin(a)) * rad)
			draw_colored_polygon(pts, ec)
		"polka_dots":
			draw_circle(center + Vector2(-sz * 0.55, -sz * 0.35), max(2.2, sz * 0.26), ec)
			draw_circle(center + Vector2(sz * 0.5, -sz * 0.25), max(2.0, sz * 0.22), ec)
			draw_circle(center + Vector2(0.0, sz * 0.45), max(2.4, sz * 0.28), ec)
		"lightning":
			var bolt = PoolVector2Array([
				center + Vector2(sz * 0.15, -sz * 0.9),
				center + Vector2(-sz * 0.55, sz * 0.05),
				center + Vector2(sz * 0.05, sz * 0.05),
				center + Vector2(-sz * 0.2, sz * 0.9),
				center + Vector2(sz * 0.55, -sz * 0.1),
				center + Vector2(-sz * 0.05, -sz * 0.1)
			])
			draw_colored_polygon(bolt, ec)
		"diamond":
			var dm = PoolVector2Array([
				center + Vector2(0, -sz * 0.9),
				center + Vector2(sz * 0.7, 0),
				center + Vector2(0, sz * 0.9),
				center + Vector2(-sz * 0.7, 0)
			])
			draw_colored_polygon(dm, ec)
			draw_polyline(dm, Color.white, 1.5, true)

func _draw_cheeks():
	var c_col = cheek_color
	c_col.a = 0.75
	draw_circle(eye_left_pos + Vector2(-4, 8), 3.5, c_col)
	draw_circle(eye_right_pos + Vector2(4, 8), 3.5, c_col)

func _manifest_elemental_power():
	var main = get_parent()
	if not main:
		return
		
	var ElementalEffectScene = load("res://ElementalEffect.tscn")
	var elem_names = ["fire", "water", "lightning", "wind", "ice", "nature", "shadow", "light", "plasma", "earth"]
	var elem = elem_names[clamp(element_type_idx, 0, 9)]
	
	match elem:
		"fire":
			if ElementalEffectScene:
				var effect = ElementalEffectScene.instance()
				effect.effect_type = "scorch_mark"
				effect.global_position = global_position + Vector2(rand_range(-10, 10), base_radius)
				main.add_child(effect)
				if "active_items" in main:
					main.active_items.append(effect)
		"water":
			if ElementalEffectScene:
				var effect = ElementalEffectScene.instance()
				effect.effect_type = "water_puddle"
				effect.global_position = global_position + Vector2(rand_range(-15, 15), base_radius)
				main.add_child(effect)
				if "active_items" in main:
					main.active_items.append(effect)
		"ice":
			if ElementalEffectScene:
				var effect = ElementalEffectScene.instance()
				effect.effect_type = "ice_cube"
				effect.global_position = global_position + Vector2(rand_range(-20, 20), base_radius - 5.0)
				main.add_child(effect)
				if "active_items" in main:
					main.active_items.append(effect)
		"wind":
			if ElementalEffectScene:
				var effect = ElementalEffectScene.instance()
				effect.effect_type = "tornado_streak"
				effect.global_position = global_position
				effect.velocity = Vector2(rand_range(-250, 250), -50.0)
				main.add_child(effect)
				if "active_items" in main:
					main.active_items.append(effect)
		"lightning":
			# Lightning bolt strikes from ceiling to pet, supercharging toys and leaving scorch mark!
			if ElementalEffectScene:
				var effect = ElementalEffectScene.instance()
				effect.effect_type = "scorch_mark"
				effect.global_position = global_position + Vector2(rand_range(-10, 10), base_radius)
				main.add_child(effect)
				if "active_items" in main:
					main.active_items.append(effect)
			if "active_items" in main:
				for item in main.active_items:
					if is_instance_valid(item) and item.has_method("apply_element"):
						item.call("apply_element", "lightning")
		"nature":
			if ElementalEffectScene:
				var effect = ElementalEffectScene.instance()
				effect.effect_type = "weed_patch" if (randf() < 0.6) else "flower_patch"
				effect.global_position = global_position + Vector2(rand_range(-15, 15), base_radius)
				main.add_child(effect)
				if "active_items" in main:
					main.active_items.append(effect)
		"shadow":
			# Leaves void rift / time crack at origin, teleports, and leaves void rift at target!
			var origin_pos = global_position
			var bounds = _get_viewport_bounds()
			global_position.x = clamp(global_position.x + rand_range(-120, 120), bounds.position.x + base_radius, bounds.end.x - base_radius)
			if ElementalEffectScene:
				var rift1 = ElementalEffectScene.instance()
				rift1.effect_type = "void_rift"
				rift1.global_position = origin_pos
				main.add_child(rift1)
				var rift2 = ElementalEffectScene.instance()
				rift2.effect_type = "void_rift"
				rift2.global_position = global_position
				main.add_child(rift2)
				if "active_items" in main:
					main.active_items.append(rift1)
					main.active_items.append(rift2)
		"light":
			if stats:
				stats.agitation = 0.0
				stats.affection = clamp(stats.affection + 20.0, 0.0, 100.0)
		"plasma":
			# Psychic telekinetic pulse pulling nearby toys/food toward pet
			if "active_items" in main:
				for item in main.active_items:
					if is_instance_valid(item) and ("velocity" in item):
						var dir = (global_position - item.global_position).normalized()
						item.velocity += dir * 250.0
		"earth":
			if ElementalEffectScene:
				var effect = ElementalEffectScene.instance()
				effect.effect_type = "crystal_geode"
				effect.global_position = global_position + Vector2(rand_range(-15, 15), base_radius)
				main.add_child(effect)
				if "active_items" in main:
					main.active_items.append(effect)

func _draw_pupil_shape(center_pos: Vector2, rad: float, p_color: Color):
	match pupil_shape:
		"cat_eye":
			draw_line(center_pos - Vector2(0, rad * 1.1), center_pos + Vector2(0, rad * 1.1), p_color, 2.5)
		"lizard_eye":
			draw_line(center_pos - Vector2(rad * 1.1, 0), center_pos + Vector2(rad * 1.1, 0), p_color, 2.5)
		"spider_eye":
			draw_circle(center_pos, rad * 0.5, p_color)
			draw_circle(center_pos + Vector2(-3, -2), rad * 0.3, p_color)
			draw_circle(center_pos + Vector2(3, -2), rad * 0.3, p_color)
		"star":
			var sr = rad * 0.75
			draw_line(center_pos + Vector2(-sr, 0), center_pos + Vector2(sr, 0), p_color, 2.0)
			draw_line(center_pos + Vector2(0, -sr), center_pos + Vector2(0, sr), p_color, 2.0)
		"heart":
			var hr = max(1.6, rad * 0.36)
			draw_circle(center_pos + Vector2(-hr * 0.65, -hr * 0.3), hr, Color("ec407a"))
			draw_circle(center_pos + Vector2(hr * 0.65, -hr * 0.3), hr, Color("ec407a"))
		_: # "round"
			draw_circle(center_pos, rad * 0.55, p_color)

func _draw_eyes():
	var eye_color = Color("ffffff")
	var pupil_color = Color("000000")
	var radius = base_radius * 0.12
	
	if current_state == State.SLEEPING:
		if active_breed.eye_type == "cyclops":
			var eye_center = (eye_left_pos + eye_right_pos) / 2.0
			draw_line(eye_center - Vector2(8, 0), eye_center + Vector2(8, 0), pupil_color, 3.0)
		else:
			draw_line(eye_left_pos - Vector2(6, 0), eye_left_pos + Vector2(6, 0), pupil_color, 3.0)
			draw_line(eye_right_pos - Vector2(6, 0), eye_right_pos + Vector2(6, 0), pupil_color, 3.0)
	elif stats.agitation > 50.0:
		if active_breed.eye_type == "cyclops":
			var eye_center = (eye_left_pos + eye_right_pos) / 2.0
			draw_line(eye_center - Vector2(8, -4), eye_center + Vector2(8, 4), eye_color, 4.0)
		else:
			draw_line(eye_left_pos - Vector2(6, -3), eye_left_pos + Vector2(6, 3), eye_color, 3.0)
			draw_line(eye_right_pos - Vector2(-6, -3), eye_right_pos + Vector2(-6, 3), eye_color, 3.0)
	elif current_state == State.SICK:
		if active_breed.eye_type == "cyclops":
			var eye_center = (eye_left_pos + eye_right_pos) / 2.0
			draw_circle(eye_center, radius * 1.3, eye_color)
			draw_rect(Rect2(eye_center - Vector2(radius*1.3+2, radius*1.3+2), Vector2((radius*1.3+2)*2, radius*1.3 + 2)), Color(0, 0, 0, 0.4))
		else:
			draw_circle(eye_left_pos, radius, eye_color)
			draw_circle(eye_right_pos, radius, eye_color)
			draw_rect(Rect2(eye_left_pos - Vector2(radius+2, radius+2), Vector2((radius+2)*2, radius + 2)), Color(0, 0, 0, 0.4))
			draw_rect(Rect2(eye_right_pos - Vector2(radius+2, radius+2), Vector2((radius+2)*2, radius + 2)), Color(0, 0, 0, 0.4))
	else:
		if active_breed.eye_type == "cyclops":
			var eye_center = (eye_left_pos + eye_right_pos) / 2.0
			var big_rad = radius * 1.5
			draw_circle(eye_center, big_rad, eye_color)
			var pupil_offset = look_dir * 3.0
			_draw_pupil_shape(eye_center + pupil_offset, big_rad, pupil_color)
		elif active_breed.eye_type == "slanted":
			draw_circle(eye_left_pos, radius * 0.9, eye_color)
			draw_circle(eye_right_pos, radius * 0.9, eye_color)
			var pupil_offset = look_dir * 2.0
			_draw_pupil_shape(eye_left_pos + pupil_offset, radius * 0.9, pupil_color)
			_draw_pupil_shape(eye_right_pos + pupil_offset, radius * 0.9, pupil_color)
		else:
			draw_circle(eye_left_pos, radius, eye_color)
			draw_circle(eye_right_pos, radius, eye_color)
			var pupil_offset = look_dir * 3.0
			_draw_pupil_shape(eye_left_pos + pupil_offset, radius, pupil_color)
			_draw_pupil_shape(eye_right_pos + pupil_offset, radius, pupil_color)
			
	# Draw tears if hungry/stealing food
	if active_breed and (stats.hunger < 35.0 or current_state == State.SELF_DISPENSE):
		var tear_offset = Vector2(0, radius + 4.0)
		if active_breed.eye_type == "cyclops":
			var eye_center = (eye_left_pos + eye_right_pos) / 2.0
			draw_circle(eye_center + tear_offset, 3.0, Color("4fc3f7"))
		else:
			draw_circle(eye_left_pos + tear_offset, 2.5, Color("4fc3f7"))
			draw_circle(eye_right_pos + tear_offset, 2.5, Color("4fc3f7"))

func return_to_dispenser(nozzle_pos: Vector2, breed_res):
	if current_state == State.RETURNING_TO_DISPENSER or current_state == State.EMERGING_FROM_DISPENSER:
		return
	transition_nozzle_pos = nozzle_pos
	pending_breed_res = breed_res
	_change_state(State.RETURNING_TO_DISPENSER)

func emerge_from_dispenser(nozzle_pos: Vector2):
	transition_nozzle_pos = nozzle_pos
	global_position = nozzle_pos
	for i in range(point_positions.size()):
		point_positions[i] = nozzle_pos + (target_relative_offsets[i] if i < target_relative_offsets.size() else Vector2.ZERO) * 0.2
	for i in range(segment_positions.size()):
		segment_positions[i] = nozzle_pos
	for i in range(foot_positions.size()):
		foot_positions[i] = nozzle_pos
		if i < foot_step_start.size(): foot_step_start[i] = nozzle_pos
		if i < foot_step_target.size(): foot_step_target[i] = nozzle_pos
	center_vel = Vector2(rand_range(-60, 60), 280.0)
	transition_scale = 0.2
	_change_state(State.EMERGING_FROM_DISPENSER)

func change_breed(new_breed):
	breed_data = new_breed
	active_breed = new_breed
	base_radius = active_breed.head_radius

func setup_custom_data(pet_dict: Dictionary):
	pet_id = pet_dict.get("pet_id", pet_id)
	pet_name = pet_dict.get("pet_name", pet_name)
	genetic_seed = pet_dict.get("genetic_seed", 123456)
	if pet_dict.has("visual_range"):
		visual_range = float(pet_dict.get("visual_range"))
	element_type_idx = pet_dict.get("element_type_idx", 0)
	life_stage = pet_dict.get("life_stage", "adult")
	time_outside_dispenser_seconds = pet_dict.get("time_outside_dispenser_seconds", 0.0)
	
	voice_version = pet_dict.get("voice_version", randi() % 4)
	voice_pitch = pet_dict.get("voice_pitch", randi() % 3)
	if stats:
		stats.voice_version = voice_version
		stats.voice_pitch = voice_pitch

	has_fur = pet_dict.get("has_fur", false)
	fur_length = pet_dict.get("fur_length", 7.0)
	if pet_dict.has("fur_color"):
		fur_color = Color(pet_dict.get("fur_color"))
		
	has_antennae = pet_dict.get("has_antennae", false)
	antenna_length = pet_dict.get("antenna_length", 18.0)
	if pet_dict.has("antenna_color"):
		antenna_color = Color(pet_dict.get("antenna_color"))
		
	foot_shape = pet_dict.get("foot_shape", "circle")
	wing_type = pet_dict.get("wing_type", "none")
	if pet_dict.has("wing_color"):
		wing_color = Color(pet_dict.get("wing_color"))
		
	tail_type = pet_dict.get("tail_type", "none")
	if pet_dict.has("tail_color"):
		tail_color = Color(pet_dict.get("tail_color"))
		
	head_feature = pet_dict.get("head_feature", "none")
	if pet_dict.has("horn_color"):
		horn_color = Color(pet_dict.get("horn_color"))
		
	pattern_type = pet_dict.get("pattern_type", "solid")
	if pet_dict.has("pattern_color"):
		pattern_color = Color(pet_dict.get("pattern_color"))

	leg_segments = int(clamp(int(pet_dict.get("leg_segments", 2)), 1, 3))
	has_arms = bool(pet_dict.get("has_arms", false))
	arm_segments = int(clamp(int(pet_dict.get("arm_segments", 1)), 1, 2))
	arm_style = String(pet_dict.get("arm_style", "stubby"))
	body_emblem = String(pet_dict.get("body_emblem", "none"))
	if pet_dict.has("emblem_color"):
		emblem_color = Color(pet_dict.get("emblem_color"))
	dirtiness = clamp(float(pet_dict.get("dirtiness", 0.0)), 0.0, 100.0)
		
	pupil_shape = pet_dict.get("pupil_shape", "round")
	has_cheeks = pet_dict.get("has_cheeks", true)
	if pet_dict.has("cheek_color"):
		cheek_color = Color(pet_dict.get("cheek_color"))
		
	if pet_dict.has("glow_color"):
		outline_color = Color(pet_dict.get("glow_color"))
		
	var bd = BreedData.new()
	bd.breed_name = pet_name
	bd.head_radius = pet_dict.get("head_radius", 22.0)
	bd.num_segments = pet_dict.get("num_segments", 4)
	bd.segment_spacing = pet_dict.get("segment_spacing", 18.0)
	bd.has_limbs = pet_dict.get("has_limbs", true)
	bd.num_limbs = pet_dict.get("num_limbs", 2)
	bd.eye_type = pet_dict.get("eye_type", "normal")
	
	if pet_dict.has("primary_color"):
		bd.primary_color = Color(pet_dict.get("primary_color"))
	else:
		bd.primary_color = Color("ab47bc")
	bd.secondary_color = bd.primary_color.darkened(0.2)
	
	var scales = []
	for i in range(bd.num_segments):
		scales.append(max(0.4, 1.0 - i * 0.15))
	bd.segment_scales = scales
	
	change_breed(bd)
	
	segment_positions.clear()
	for i in range(active_breed.num_segments):
		segment_positions.append(global_position + Vector2.LEFT * (i * active_breed.segment_spacing))
		
	# Reinitialize foot arrays
	foot_positions.clear()
	foot_step_progress.clear()
	foot_step_start.clear()
	foot_step_target.clear()
	if active_breed.has_limbs:
		for _i in range(active_breed.num_limbs):
			foot_positions.append(global_position)
			foot_step_progress.append(1.0)
			foot_step_start.append(global_position)
			foot_step_target.append(global_position)
			
	point_positions.clear()
	point_velocities.clear()
	target_relative_offsets.clear()
	for i in range(num_points):
		var angle = i * 2.0 * PI / num_points
		var offset = Vector2(cos(angle), sin(angle)) * base_radius
		point_positions.append(global_position + offset)
		point_velocities.append(Vector2.ZERO)
		target_relative_offsets.append(offset)
		
	# Re-apply stats if we have a restore pending
	if pending_restore_stats != null:
		if stats:
			stats.hunger = pending_restore_stats.get("hunger", 100.0)
			stats.boredom = pending_restore_stats.get("boredom", 100.0)
			stats.energy = pending_restore_stats.get("energy", 100.0)
			stats.affection = pending_restore_stats.get("affection", 100.0)
			stats.curiosity = pending_restore_stats.get("curiosity", 100.0)
			stats.agitation = pending_restore_stats.get("agitation", 0.0)
			stats.wellness = pending_restore_stats.get("wellness", 100.0)
			stats.toilet = pending_restore_stats.get("toilet", 0.0)
		pending_restore_stats = null
		
	update()

func _get_viewport_bounds() -> Rect2:
	var vp = get_viewport().get_visible_rect().size if get_viewport() else OS.window_size
	var bottom = vp.y
	var main = get_parent()
	if main and main.has_method("get_play_area_bottom"):
		bottom = main.call("get_play_area_bottom")
	return Rect2(Vector2.ZERO, Vector2(vp.x, bottom))


func _draw_mouth():
	var m_color = Color("000000")
	var base_angle = look_dir.angle()
	var perp = look_dir.tangent()
	
	if current_state == State.SLEEPING:
		# Sleeping: Draw a small sleeping arc
		draw_arc(mouth_pos, 4.0, base_angle + PI * 0.1, base_angle + PI * 0.9, 8, m_color, 2.0)
	elif current_state == State.EATING:
		# Eating: Large open circle animation
		var eat_rad = lerp(4.0, 12.0, sin(OS.get_ticks_msec() * 0.03) * 0.5 + 0.5)
		draw_circle(mouth_pos, eat_rad, m_color)
	elif stats.agitation > 50.0:
		# Angry line aligned perpendicular to looking direction
		draw_line(mouth_pos - perp * 10.0, mouth_pos + perp * 10.0, m_color, 3.0)
	elif stats.hunger < 30.0:
		# Sad droopy mouth arc facing away from looking direction
		draw_arc(mouth_pos, 8.0, base_angle - PI * 0.8, base_angle - PI * 0.2, 12, m_color, 3.0)
	elif current_state == State.CHASE_CURSOR:
		# Happy smile arc facing looking direction
		draw_arc(mouth_pos, 8.0, base_angle + PI * 0.2, base_angle + PI * 0.8, 12, m_color, 3.0)
	else:
		# Normal mouth line aligned perpendicular to looking direction
		draw_line(mouth_pos - perp * 6.0, mouth_pos + perp * 6.0, m_color, 2.0)


func _check_item_collisions():
	if current_state == State.RETURNING_TO_DISPENSER or current_state == State.EMERGING_FROM_DISPENSER:
		return
	var main = get_parent()
	if not main or not ("active_items" in main):
		return

	for item in main.active_items:
		if not is_instance_valid(item):
			continue

		var item_radius = item.get("radius")
		if item_radius == null:
			continue

		var item_vel = item.get("velocity")
		if item_vel == null:
			continue  # Not a physics object

		var dist = global_position.distance_to(item.global_position)
		var min_dist = base_radius + item_radius
		var is_colliding = (dist < min_dist and dist > 0.001)

		if is_colliding:
			var normal = (item.global_position - global_position).normalized()

			# --- Ball vs Pet collision ---
			if item.get("is_toy") == true:
				var overlap = min_dist - dist
				item.global_position += normal * overlap * 0.6
				global_position -= normal * overlap * 0.4

				# Reflect ball velocity off pet surface
				var speed_in = item_vel.dot(normal)
				if speed_in < 0:  # approaching
					var reflect = item_vel - 2.0 * speed_in * normal
					item.velocity = reflect * 0.65
					item.velocity = item.velocity.clamped(600.0)

				# Was the ball moving fast enough to count as a hit?
				if item_vel.length() > 100.0:
					# Only register hit if ball arrived from outside (not kicked by us)
					var ball_came_from_outside = item_vel.dot(normal) < -60.0
					if ball_came_from_outside:
						var now = OS.get_ticks_msec() * 0.001
						ball_hit_times.append(now)

						# Head shake reaction
						head_shake_timer = 0.5
						head_shake_intensity = 7.0

						# Count recent hits and escalate agitation
						if ball_hit_times.size() >= 3:
							stats.agitation = clamp(stats.agitation + 25.0, 0.0, 100.0)
						else:
							stats.agitation = clamp(stats.agitation + 5.0, 0.0, 100.0)

			# --- Ball vs Food collision ---
			elif item.get("is_food") == true and item.get("is_toy") != true:
				# Check if a toy is also nearby and colliding with this food
				for toy_item in main.active_items:
					if not is_instance_valid(toy_item) or toy_item.get("is_toy") != true:
						continue
					var toy_food_dist = toy_item.global_position.distance_to(item.global_position)
					var toy_food_min = toy_item.get("radius") + item_radius if toy_item.get("radius") != null else 0.0
					if toy_food_dist < toy_food_min and toy_food_dist > 0.001:
						var fn = (item.global_position - toy_item.global_position).normalized()
						var toy_vel = toy_item.get("velocity")
						if toy_vel != null:
							var s_in = toy_vel.dot(fn)
							if s_in < 0:
								var r = toy_vel - 2.0 * s_in * fn
								toy_item.velocity = r * 0.5
								toy_item.velocity = toy_item.velocity.clamped(600.0)
						item.velocity = fn * 120.0

func _find_closest_other_pet():
	var main = get_parent()
	if not main or not ("active_pets" in main):
		return null
	var closest = null
	var min_d = 99999.0
	for p in main.active_pets:
		if is_instance_valid(p) and p != self:
			var d = global_position.distance_to(p.global_position)
			if d <= visual_range and d < min_d:
				min_d = d
				closest = p
	return closest

func _on_digging_complete():
	var main = get_parent()
	if not main:
		return
		
	# 1. Spawn DigHole
	dirtiness = clamp(dirtiness + 35.0, 0.0, 100.0)
	var DigHoleScene = load("res://DigHole.tscn")
	if DigHoleScene:
		var hole = DigHoleScene.instance()
		hole.global_position = global_position + Vector2(0, 10.0)
		main.add_child(hole)
		
	# 2. Spawn DigItem 25% of the time (75% of the time just leaves a dirt hole)
	if randf() < 0.25:
		var possible_materials = [
			"ancient_fossil", "starlight_crystal", "bio_slime", 
			"glowing_amber", "meteor_shard", "radiant_spore", "elastic_rubber", "gene_fragment"
		]
		var mat = possible_materials[randi() % possible_materials.size()]
		
		var DigItemScene = load("res://DigItem.tscn")
		if DigItemScene:
			var dig_item = DigItemScene.instance()
			dig_item.global_position = global_position + Vector2(rand_range(-25, 25), rand_range(-5, 5))
			dig_item.setup_item(mat)
			main.add_child(dig_item)
			if "active_items" in main:
				main.active_items.append(dig_item)
			if "milestone_manager" in main and is_instance_valid(main.milestone_manager):
				main.milestone_manager.record_progress("treasure_hunter", 1)
				
			# 3. Check pet learning for auto-collecting into inventory
			if stats and stats.knows_inventory >= 1.0:
				dig_item.collect_item()
				_show_learning_emote("[BAG]")
			elif stats and randf() < stats.knows_inventory:
				stats.knows_inventory = clamp(stats.knows_inventory + 0.25, 0.0, 1.0)
				dig_item.collect_item()
				_show_learning_emote("[BAG]")

func _scan_for_food_or_treat() -> bool:
	var item = _find_closest_food_or_treat()
	if is_instance_valid(item) and current_state != State.SLEEPING and current_state != State.SICK:
		target_item = item
		_change_state(State.CHASE_ITEM)
		return true
	return false

func _find_closest_food_or_treat() -> Node2D:
	var main = get_parent()
	if not main or not ("active_items" in main):
		return null
	if stats and stats.hunger >= 95.0:
		return null # >= 95% full -> ignores treats and food completely!

	var is_infant = (life_stage == "infant" or life_stage == "hatchling")
	var closest = null
	var min_d = 99999.0
	var allow_regular_food = (stats == null or stats.hunger < 50.0 or (bored_eater and stats.boredom < 50.0))

	for item in main.active_items:
		if is_instance_valid(item):
			var is_bottle = (item.get("is_bottle") == true)
			var is_treat = (item.get("is_treat") == true)
			var is_food = (item.get("is_food") == true or item.filename.find("Food") != -1)

			var matches = false
			if is_infant:
				# Infants ONLY want baby feeding bottles!
				if is_bottle and stats.hunger < 99.0:
					matches = true
			else:
				# Non-infants (adults, children) NEVER want baby bottles!
				if is_bottle:
					matches = false
				elif is_treat:
					matches = true # Below 95% hunger -> pursues treats!
				elif is_food and allow_regular_food:
					matches = true # Below 50% hunger or bored eater -> pursues regular food!

			if matches:
				var d = global_position.distance_to(item.global_position)
				if d <= visual_range and d < min_d:
					min_d = d
					closest = item
	return closest


func _update_poop_proximity(delta: float):
	var main = get_parent()
	if not main or not ("active_items" in main) or stats == null:
		return
	var poop_nearby = false
	for item in main.active_items:
		if is_instance_valid(item) and not item.get("is_food") and not item.get("is_toy") and item.filename.match("*Poop*"):
			if global_position.distance_to(item.global_position) < 90.0:
				poop_nearby = true
				break
	if poop_nearby:
		dirtiness = clamp(dirtiness + 8.0 * delta, 0.0, 100.0)
		poop_proximity_timer += delta
		if poop_proximity_timer >= 20.0:
			# Cozy mild wellness drain when sitting near poop
			stats.wellness = clamp(stats.wellness - 0.5 * delta, 0.0, 100.0)
	else:
		poop_proximity_timer = max(0.0, poop_proximity_timer - delta * 2.0)

func on_mess_cleaned():
	trigger_hop(150.0)
	spawn_fx_particle("sparkle", 3)
	spawn_fx_particle("heart", 1)
	if stats:
		stats.affection = clamp(stats.affection + 5.0, 0.0, 100.0)
		stats.wellness = clamp(stats.wellness + 5.0, 0.0, 100.0)
	if AudioManager and not Settings.desktop_quiet_mode:
		AudioManager.play_pet_emotion(self, "giggle")

func _show_learning_emote(icon_text: String):
	var main = get_parent()
	if not main:
		return
	var lbl = Label.new()
	lbl.text = icon_text
	lbl.rect_global_position = global_position + Vector2(-15, -35)
	main.add_child(lbl)
	
	var t = main.create_tween()
	if t:
		t.tween_property(lbl, "rect_global_position:y", lbl.rect_global_position.y - 30.0, 1.2)
		t.parallel().tween_property(lbl, "modulate:a", 0.0, 1.2)
		t.tween_callback(lbl, "queue_free")

func on_glass_tapped(tap_pos: Vector2):
	if current_state == State.SLEEPING or current_state == State.SICK or current_state == State.RETURNING_TO_DISPENSER:
		return
	look_dir = (tap_pos - global_position).normalized()
	head_shake_timer = 0.35
	head_shake_intensity = 5.0
	if stats:
		stats.affection = clamp(stats.affection + 4.0, 0.0, 100.0)
	_show_learning_emote("[LOOK]")

func walk_to_tap_location(tap_pos: Vector2, try_dig: bool = true):
	if current_state == State.SLEEPING or current_state == State.SICK or current_state == State.RETURNING_TO_DISPENSER or current_state == State.EMERGING_FROM_DISPENSER:
		return
	target_wander_pos = tap_pos
	if try_dig:
		will_dig_on_arrival = (randf() < 0.50)
	if current_state != State.WANDER:
		_change_state(State.WANDER)

func eat_food(food_item) -> bool:
	if not is_instance_valid(food_item):
		return false
		
	var is_infant = (life_stage == "infant" or life_stage == "hatchling")
	var is_bottle = (food_item.get("is_bottle") == true)
	var is_treat = (food_item.get("is_treat") == true)
	
	if is_bottle:
		if is_infant:
			return feed_bottle(food_item)
		else:
			head_shake_timer = 0.4
			head_shake_intensity = 5.0
			_show_learning_emote("[FOR INFANTS]")
			return false
		
	if is_infant:
		# Infant refuses regular food or treats!
		head_shake_timer = 0.4
		head_shake_intensity = 5.0
		_show_learning_emote("[NO NO]")
		return false
		
	if is_treat:
		if stats and stats.hunger >= 95.0:
			_show_learning_emote("[FULL]")
			return false
		target_item = food_item
		weight = clamp(weight + 0.04, 0.7, 1.3)
		_check_food_competition_and_eat()
		return true
		
	# Regular food: Check hunger or bored_eater
	var is_hungry_or_bored = (stats == null or stats.hunger < 50.0 or (bored_eater and stats.boredom < 50.0))
	if not is_hungry_or_bored:
		head_shake_timer = 0.3
		head_shake_intensity = 4.0
		_show_learning_emote("[NOT HUNGRY]")
		return false
		
	target_item = food_item
	weight = clamp(weight + 0.04, 0.7, 1.3)
	_check_food_competition_and_eat()
	return true


func feed_bottle(bottle_item) -> bool:
	var is_infant_stage = (life_stage == "infant" or life_stage == "hatchling")
	if is_infant_stage or current_state == State.SICK or stats.hunger < 99.0:
		stats.hunger = clamp(stats.hunger + 40.0, 0.0, 100.0)
		stats.wellness = clamp(stats.wellness + 35.0, 0.0, 100.0)
		stats.affection = clamp(stats.affection + 15.0, 0.0, 100.0)
		weight = clamp(weight + 0.05, 0.7, 1.3)
		
		head_shake_timer = 0.5
		head_shake_intensity = 3.0
		
		# Animate bottle item leaning near mouth
		if is_instance_valid(bottle_item):
			bottle_item.global_position = mouth_pos + look_dir * 12.0
			bottle_item.rotation = -PI * 0.25
			
		if current_state == State.SICK:
			sick_auto_return_timer = 0.0
			if stats.wellness >= 70.0:
				_change_state(State.IDLE)
		else:
			_change_state(State.EATING)
			
		_show_learning_emote("[BOTTLE]")
		return true
	return false



func _check_food_competition_and_eat():

	var other_pet = _find_closest_other_pet()
	if is_instance_valid(other_pet):
		var dist_to_other = global_position.distance_to(other_pet.global_position)
		if dist_to_other < base_radius * 4.5:
			# GROWLING & FOOD GUARDING!
			var away_dir = (global_position - other_pet.global_position).normalized()
			look_dir = away_dir
			head_shake_timer = 0.5
			head_shake_intensity = 6.0
			
			if stats:
				stats.agitation = clamp(stats.agitation + 20.0, 0.0, 100.0)
			
			_show_learning_emote("[GROWL!]")
			var main_fg = get_parent()
			if main_fg and "relationship_manager" in main_fg and is_instance_valid(main_fg.relationship_manager):
				main_fg.relationship_manager.modify_relationship(pet_id, other_pet.pet_id, -3.0, -1.0)
			
			# If rival pet is also targeting or chasing this food, rival pet backs off!
			if is_instance_valid(target_item) and other_pet.target_item == target_item:
				other_pet.target_item = null
				other_pet._show_learning_emote("[SCARED]")
				other_pet.center_vel = -away_dir * 120.0
				other_pet._change_state(State.WANDER)
	_change_state(State.EATING)


func _spawn_poop():
	var PoopScene = preload("res://Poop.tscn")
	var poop = PoopScene.instance()
	poop.global_position = global_position + Vector2.DOWN * 8.0
	get_parent().add_child(poop)
	
	var main = get_parent()
	if main and "active_items" in main:
		main.active_items.append(poop)

func get_save_dict() -> Dictionary:
	var d = {
		"pet_id": pet_id,
		"pet_name": pet_name,
		"genetic_seed": genetic_seed,
		"visual_range": visual_range,
		"element_type_idx": element_type_idx,
		"life_stage": life_stage,
		"time_outside_dispenser_seconds": time_outside_dispenser_seconds,
		"weight": weight,
		"voice_version": voice_version,
		"voice_pitch": voice_pitch,
		"has_fur": has_fur,
		"fur_length": fur_length,
		"fur_color": fur_color.to_html() if (fur_color is Color) else "ffffff",
		"has_antennae": has_antennae,
		"antenna_length": antenna_length,
		"antenna_color": antenna_color.to_html() if (antenna_color is Color) else "ffff00",
		"foot_shape": foot_shape,
		"wing_type": wing_type,
		"wing_color": wing_color.to_html() if (wing_color is Color) else "ffffff",
		"tail_type": tail_type,
		"tail_color": tail_color.to_html() if (tail_color is Color) else "8e24aa",
		"head_feature": head_feature,
		"horn_color": horn_color.to_html() if (horn_color is Color) else "ffffaa",
		"pattern_type": pattern_type,
		"pattern_color": pattern_color.to_html() if (pattern_color is Color) else "7b1fa2",
		"leg_segments": leg_segments,
		"has_arms": has_arms,
		"arm_segments": arm_segments,
		"arm_style": arm_style,
		"body_emblem": body_emblem,
		"emblem_color": emblem_color.to_html() if (emblem_color is Color) else "ffe066",
		"dirtiness": dirtiness,
		"pupil_shape": pupil_shape,
		"has_cheeks": has_cheeks,
		"cheek_color": cheek_color.to_html() if (cheek_color is Color) else "f48fb1",
		"glow_color": outline_color.to_html() if (outline_color is Color) else "ffffff"
	}
	if active_breed:
		d["head_radius"] = active_breed.head_radius
		d["num_segments"] = active_breed.num_segments
		d["segment_spacing"] = active_breed.segment_spacing
		d["has_limbs"] = active_breed.has_limbs
		d["num_limbs"] = active_breed.num_limbs
		d["eye_type"] = active_breed.eye_type
		d["primary_color"] = active_breed.primary_color.to_html() if (active_breed.primary_color is Color) else "ab47bc"
	if stats:
		d["hunger"] = stats.hunger
		d["energy"] = stats.energy
		d["boredom"] = stats.boredom
		d["affection"] = stats.affection
		d["curiosity"] = stats.curiosity
		d["agitation"] = stats.agitation
		d["wellness"] = stats.wellness
		d["toilet"] = stats.toilet
		if stats.decay_modifiers:
			d["decay_modifiers"] = stats.decay_modifiers
	return d




