extends Control

const NameGenerator = preload("res://NameGenerator.gd")
const DnaHelixViewScript = preload("res://DnaHelixView.gd")

const MIN_STRAND_LENGTH = 6
const MAX_STRAND_LENGTH = 12

signal pet_hatched(pet_data)
signal tab_clicked(tab_id)

onready var frag_grid = $Panel/Margin/VBox/FragGrid
onready var remove_frag_btn = $Panel/Margin/VBox/ActionRow/RemoveBtn
onready var clear_strand_btn = $Panel/Margin/VBox/ActionRow/ClearBtn
onready var tab_ear = $PanelTabEar

onready var strand_list = $Panel/Margin/VBox/StrandList
onready var seed_label = $Panel/Margin/VBox/SeedInfo/SeedLabel
onready var status_label = $Panel/Margin/VBox/SeedInfo/StatusLabel
onready var name_input = $Panel/Margin/VBox/NameRow/NameInput
onready var hatch_btn = $Panel/Margin/VBox/HatchBtn

var is_undocked = false
var is_dragging = false
var drag_offset = Vector2.ZERO

var fragment_types = [
	"adenine", "thymine", "cytosine", "guanine",
	"deoxyribose_sugar", "phosphate_group", "methyl_group", "nucleotide_polymer"
]

var body_strains = ["blob", "slinky", "aquatic", "alien"]
var dna_strand = [] # Array of fragment_type strings
var frag_buttons = {}
var dna_helix_view = null
var reroll_name_btn: Button = null
var name_reroll_salt: int = 0
onready var vbox = $Panel/Margin/VBox
var undock_btn = null

func _ready():
	_ensure_scroll_container()
	remove_frag_btn.connect("pressed", self, "_on_remove_frag_pressed")
	clear_strand_btn.connect("pressed", self, "_on_clear_strand_pressed")
	hatch_btn.connect("pressed", self, "_on_hatch_pressed")

	if vbox and strand_list and not vbox.has_node("DnaHelixView"):
		dna_helix_view = DnaHelixViewScript.new()
		dna_helix_view.name = "DnaHelixView"
		dna_helix_view.rect_min_size = Vector2(0, 118)
		vbox.add_child(dna_helix_view)
		vbox.move_child(dna_helix_view, strand_list.get_index())
		strand_list.visible = false

	if vbox and vbox.has_node("NameRow"):
		var name_row = vbox.get_node("NameRow")
		if not name_row.has_node("RerollNameBtn"):
			reroll_name_btn = Button.new()
			reroll_name_btn.name = "RerollNameBtn"
			reroll_name_btn.text = "New"
			reroll_name_btn.rect_min_size = Vector2(54, 32)
			reroll_name_btn.hint_tooltip = "Generate another unique name"
			reroll_name_btn.connect("pressed", self, "_on_reroll_name_pressed")
			name_row.add_child(reroll_name_btn)
	
	$Panel.mouse_filter = Control.MOUSE_FILTER_PASS
	
	if vbox and vbox.has_node("TitleBar"):
		var tb = vbox.get_node("TitleBar")
		tb.connect("gui_input", self, "_on_titlebar_gui_input")
		if not undock_btn:
			undock_btn = Button.new()
			undock_btn.name = "UndockBtn"
			undock_btn.text = "[Pin]"
			undock_btn.flat = true
			undock_btn.hint_tooltip = "Undock / Dock Panel"
			undock_btn.connect("pressed", self, "toggle_undock")
			tb.add_child(undock_btn)
	
	_build_fragment_grid_buttons()
		
	if tab_ear:
		tab_ear.tab_id = "genetics"
		tab_ear.icon_text = "GENE"
		tab_ear.connect("tab_clicked", self, "_on_tab_ear_clicked")

	call_deferred("refresh_strand_ui")


func toggle_undock():

	is_undocked = not is_undocked
	_update_undock_button_ui()
	var main = get_parent()
	if not is_undocked and main and main.has_method("_reposition_all_side_panels"):
		main.call("_reposition_all_side_panels", true)

func _update_undock_button_ui():
	if undock_btn:
		undock_btn.text = "[Unpin]" if is_undocked else "[Pin]"


func _build_fragment_grid_buttons():
	if not frag_grid:
		return
	for c in frag_grid.get_children():
		c.queue_free()
	frag_buttons.clear()

	for f_name in fragment_types:
		var btn = Button.new()
		btn.name = "FragBtn_" + f_name
		btn.rect_min_size = Vector2(130, 32)
		btn.text = "[DNA] " + f_name.replace("_", " ").capitalize()
		btn.connect("pressed", self, "_on_frag_btn_pressed", [f_name])
		frag_grid.add_child(btn)
		frag_buttons[f_name] = btn

func _on_tab_ear_clicked(tab_id: String):

	emit_signal("tab_clicked", tab_id)

func _on_titlebar_gui_input(event):
	if not is_undocked:
		return
	if event is InputEventMouseButton and event.button_index == BUTTON_LEFT:
		if event.pressed:
			is_dragging = true
			drag_offset = event.global_position - rect_global_position
		else:
			is_dragging = false
	elif event is InputEventMouseMotion and is_dragging and is_undocked:
		var new_pos = event.global_position - drag_offset
		var vp_size = get_viewport_rect().size
		new_pos.x = clamp(new_pos.x, 0, max(0, vp_size.x - rect_size.x))
		new_pos.y = clamp(new_pos.y, 0, max(0, vp_size.y - rect_size.y))
		rect_global_position = new_pos


func open():
	visible = true
	var vp_size = get_viewport_rect().size
	$Panel.rect_global_position = (vp_size - $Panel.rect_size) / 2.0
	raise()
	refresh_strand_ui()

func _on_frag_btn_pressed(f_name: String):
	if AudioManager:
		AudioManager.play_button_beep()
	if dna_strand.size() >= MAX_STRAND_LENGTH:
		status_label.text = "DNA strand is full (%d/%d)! Synthesize your egg or undo a base." % [dna_strand.size(), MAX_STRAND_LENGTH]
		return
	var main = get_parent()

	var inv = main.inventory if (main and "inventory" in main) else {}

	var available_count = inv.get(f_name, 0)
	if available_count < 1:
		status_label.text = "[WARNING] No %s fragments in inventory! Dig up items & deconstruct." % f_name.replace("_", " ").capitalize()
		return

	# Deduct from inventory
	inv[f_name] = available_count - 1
	if main and main.has_method("save_inventory"):
		main.save_inventory()

	dna_strand.append(f_name)
	name_reroll_salt = 0
	refresh_strand_ui()

func _on_reroll_name_pressed():
	if AudioManager:
		AudioManager.play_button_beep()
	name_reroll_salt += 1
	name_input.text = _preview_generated_name()

func _get_existing_names() -> Array:
	var main = get_parent()
	if main and main.has_method("get_all_existing_pet_names"):
		return main.call("get_all_existing_pet_names")
	return []

func _preview_generated_name() -> String:
	return NameGenerator.generate_unique_name(_generate_strand_seed(), _get_existing_names(), name_reroll_salt)

func _on_remove_frag_pressed():
	if dna_strand.size() > 0:
		var removed = dna_strand.pop_back()
		var main = get_parent()
		if main and ("inventory" in main):
			main.inventory[removed] = main.inventory.get(removed, 0) + 1
			if main.has_method("save_inventory"):
				main.save_inventory()
		refresh_strand_ui()

func _on_clear_strand_pressed():
	var main = get_parent()
	for f in dna_strand:
		if main and ("inventory" in main):
			main.inventory[f] = main.inventory.get(f, 0) + 1
	dna_strand.clear()
	if main and main.has_method("save_inventory"):
		main.save_inventory()
	refresh_strand_ui()

func _generate_strand_seed() -> int:
	if dna_strand.size() == 0:
		return 12345678
	var seq_str = PoolStringArray(dna_strand).join(":")
	return int(abs(seq_str.hash()))

func refresh_strand_ui():
	var main = get_parent()
	var inv = main.inventory if (main and "inventory" in main) else {}

	# Refresh interactive DNA fragment buttons with live inventory stock
	for f_name in fragment_types:
		if frag_buttons.has(f_name):
			var btn = frag_buttons[f_name]
			var count = inv.get(f_name, 0)
			var nice_name = f_name.replace("_", " ").capitalize()
			btn.text = "[DNA] %s (%d)" % [nice_name, count]
			btn.disabled = (count <= 0 or dna_strand.size() >= MAX_STRAND_LENGTH)

	if dna_helix_view:
		dna_helix_view.set_strand(dna_strand)

	strand_list.clear()
	for i in range(dna_strand.size()):
		var f = dna_strand[i]
		strand_list.add_item("Base %d: [DNA] %s" % [i + 1, f.replace("_", " ").capitalize()])

	var seed_val = _generate_strand_seed()
	seed_label.text = "Strand Length: %d/%d Bases | Seed: #%08X" % [dna_strand.size(), MAX_STRAND_LENGTH, seed_val]
	if dna_strand.size() < MIN_STRAND_LENGTH:
		var rem = MIN_STRAND_LENGTH - dna_strand.size()
		hatch_btn.disabled = true
		hatch_btn.text = "Add %d More Fragment%s..." % [rem, "s" if rem > 1 else ""]
		status_label.text = "Fill at least %d rungs on the DNA helix to build an egg!" % MIN_STRAND_LENGTH
	else:
		hatch_btn.disabled = false
		hatch_btn.text = "Synthesize Egg!"
		status_label.text = "DNA helix complete! Egg takes 2 min to hatch (tap or let pets warm it!)."
		name_input.placeholder_text = "Auto: " + _preview_generated_name()

func _pick_palette_color(rng: RandomNumberGenerator, palette_idx: int, base_hue: float) -> Color:
	match palette_idx:
		0: return Color.from_hsv(base_hue, rng.randf_range(0.68, 0.90), rng.randf_range(0.88, 0.98)) # Vibrant
		1: return Color.from_hsv(base_hue, rng.randf_range(0.32, 0.52), rng.randf_range(0.92, 1.00)) # Pastel
		2: return Color.from_hsv(fmod(0.82 + base_hue * 0.25, 1.0), rng.randf_range(0.58, 0.85), rng.randf_range(0.75, 0.95)) # Berry
		3: return Color.from_hsv(fmod(0.45 + base_hue * 0.28, 1.0), rng.randf_range(0.52, 0.85), rng.randf_range(0.78, 0.96)) # Ocean
		4: return Color.from_hsv(fmod(0.95 + base_hue * 0.22, 1.0), rng.randf_range(0.68, 0.92), rng.randf_range(0.88, 1.00)) # Sunset
		_: return Color.from_hsv(base_hue, rng.randf_range(0.85, 1.00), rng.randf_range(0.95, 1.00)) # Neon

func _build_pet_data_from_strand(strand_arr: Array, override_name: String = "", existing_names: Array = [], salt: int = 0) -> Dictionary:
	var seq_str = PoolStringArray(strand_arr).join(":")
	var seed_val = int(abs(seq_str.hash()))
	var rng = RandomNumberGenerator.new()
	rng.seed = seed_val

	# Count fragment affinities
	var counts = {}
	for fname in fragment_types:
		counts[fname] = 0
	for fname in strand_arr:
		counts[fname] = int(counts.get(fname, 0)) + 1

	var pet_name = override_name.strip_edges()
	if pet_name == "":
		pet_name = NameGenerator.generate_unique_name(seed_val, existing_names, salt)

	var strain = body_strains[rng.randi() % body_strains.size()]
	var base_hue = rng.randf()
	var palette_idx = rng.randi() % 6
	var primary_col = _pick_palette_color(rng, palette_idx, base_hue)
	var glow_col = Color.from_hsv(fmod(primary_col.h + rng.randf_range(0.28, 0.62), 1.0), 0.58, 1.0)
	var fur_col = Color.from_hsv(fmod(primary_col.h + rng.randf_range(0.08, 0.35), 1.0), 0.72, 0.92)
	var antenna_col = Color.from_hsv(fmod(primary_col.h + rng.randf_range(0.45, 0.85), 1.0), 0.88, 1.0)

	# Silhouette variety (segments boosted by nucleotide_polymer)
	var seg_roll = rng.randf()
	var num_segs = 1
	if counts["nucleotide_polymer"] >= 2:
		num_segs = 3 + (rng.randi() % 4) # 3..6
	elif seg_roll < 0.20:
		num_segs = 1 # pure bouncy orb!
	elif seg_roll < 0.65:
		num_segs = 2 + (rng.randi() % 2) # 2..3
	else:
		num_segs = 4 + (rng.randi() % 3) # 4..6
	var head_radius = rng.randf_range(17.0, 26.0)
	var seg_spacing = rng.randf_range(12.0, 20.0)
	var pet_weight = rng.randf_range(0.82, 1.18)

	# Leg counts & leg segments
	var leg_roll = rng.randf()
	var num_limbs = 0
	if counts["nucleotide_polymer"] >= 2 and num_segs >= 3 and rng.randf() < 0.45:
		num_limbs = 6
	elif leg_roll < 0.22:
		num_limbs = 0
	elif leg_roll < 0.62:
		num_limbs = 2
	elif leg_roll < 0.88:
		num_limbs = 4
	else:
		num_limbs = 6 if num_segs >= 3 else 4
	var has_limbs = (num_limbs > 0)

	var leg_seg_roll = rng.randf()
	var leg_segments = 2
	if leg_seg_roll < 0.30:
		leg_segments = 1
	elif leg_seg_roll >= 0.80:
		leg_segments = 3

	# Dedicated Arms variety!
	var has_arms = (rng.randf() < 0.42)
	var arm_segments = 1 if rng.randf() < 0.55 else 2
	var arm_styles = ["stubby", "long", "pincer", "flipper"]
	var arm_style = arm_styles[rng.randi() % arm_styles.size()]
	if counts["cytosine"] >= 2 and rng.randf() < 0.5:
		arm_style = "flipper"

	# Rarer, balanced Wings (~20%, up to ~30% with methyl_group)
	var wing_chance = 0.20 + (0.10 if counts["methyl_group"] >= 1 else 0.0)
	var wing_type = "none"
	if rng.randf() < wing_chance:
		var wing_styles = ["angel", "bat", "butterfly", "fin"]
		wing_type = wing_styles[rng.randi() % wing_styles.size()]

	# Balanced Fur, Antennae, Tail, Head Feature
	var has_fur = (rng.randf() < 0.28)
	var antenna_chance = 0.30 + (0.14 if counts["phosphate_group"] >= 1 else 0.0)
	var has_antennae = (rng.randf() < antenna_chance)
	var elem_idx = rng.randi() % 10

	var tail_type = "none"
	if rng.randf() < 0.55:
		var tail_opts = ["fox_fluff", "devil_fork", "beaver_paddle", "dragon_spikes"]
		tail_type = tail_opts[rng.randi() % tail_opts.size()]

	var head_feature = "none"
	if rng.randf() < 0.38:
		var horn_opts = ["unicorn_horn", "ram_horns", "dino_frill", "crown_spikes"]
		head_feature = horn_opts[rng.randi() % horn_opts.size()]

	# Eye types & pupils
	var eye_roll = rng.randf()
	var eye_type = "normal"
	if eye_roll < 0.15:
		eye_type = "cyclops"
	elif eye_roll < 0.40:
		eye_type = "slanted"
	var pupil_options = ["round", "cat_eye", "lizard_eye", "spider_eye", "star", "heart"]
	var pupil_shape = pupil_options[rng.randi() % pupil_options.size()]

	# Patterns
	var pattern_type = "solid"
	if rng.randf() >= 0.35:
		var pat_opts = ["tiger_stripes", "leopard_spots", "galaxy_swirl", "belly_patch"]
		pattern_type = pat_opts[rng.randi() % pat_opts.size()]

	# Rare Body Segment Emblem Trait (~20%, boosted to ~32% with methyl_group or deoxyribose_sugar)
	var emblem_chance = 0.20 + (0.12 if (counts["methyl_group"] >= 1 or counts["deoxyribose_sugar"] >= 2) else 0.0)
	var body_emblem = "none"
	if rng.randf() < emblem_chance:
		var emb_opts = ["heart", "star", "polka_dots", "lightning", "diamond"]
		body_emblem = emb_opts[rng.randi() % emb_opts.size()]
	var emblem_col = Color.from_hsv(fmod(primary_col.h + 0.5, 1.0), 0.85, 1.0)
	if body_emblem == "heart":
		emblem_col = Color("ff6b9d")
	elif body_emblem == "star" or body_emblem == "lightning":
		emblem_col = Color("ffe066")

	var decay_mods = {
		"hunger": rng.randf_range(0.95, 1.05),
		"boredom": rng.randf_range(0.95, 1.05),
		"energy": rng.randf_range(0.95, 1.05),
		"affection": rng.randf_range(0.95, 1.05),
		"curiosity": rng.randf_range(0.95, 1.05),
		"wellness": rng.randf_range(0.95, 1.05)
	}
	var bored_eater = (rng.randf() < 0.35)
	var pet_id_safe = sanitize_filename(pet_name)

	return {
		"pet_id": pet_id_safe,
		"pet_name": pet_name,
		"genetic_seed": seed_val,
		"element_type_idx": elem_idx,
		"body_type": strain,
		"primary_color": primary_col.to_html(),
		"glow_color": glow_col.to_html(),
		"has_fur": has_fur,
		"fur_length": rng.randf_range(4.0, 10.0),
		"fur_color": fur_col.to_html(),
		"has_antennae": has_antennae,
		"antenna_length": rng.randf_range(14.0, 24.0),
		"antenna_color": antenna_col.to_html(),
		"foot_shape": "oval" if rng.randf() < 0.5 else "circle",
		"wing_type": wing_type,
		"wing_color": Color.from_hsv(fmod(primary_col.h + 0.12, 1.0), 0.72, 0.94).to_html(),
		"tail_type": tail_type,
		"tail_color": Color.from_hsv(fmod(primary_col.h + 0.25, 1.0), 0.80, 0.95).to_html(),
		"head_feature": head_feature,
		"horn_color": Color.from_hsv(fmod(primary_col.h + 0.55, 1.0), 0.85, 1.0).to_html(),
		"pattern_type": pattern_type,
		"pattern_color": primary_col.darkened(0.35).to_html(),
		"body_emblem": body_emblem,
		"emblem_color": emblem_col.to_html(),
		"pupil_shape": pupil_shape,
		"has_cheeks": (rng.randf() < 0.72),
		"cheek_color": Color.from_hsv(fmod(primary_col.h + 0.85, 1.0), 0.65, 0.95).to_html(),
		"num_segments": num_segs,
		"base_radius": head_radius,
		"spring_k": 280.0,
		"damping": 14.0,
		"head_radius": head_radius,
		"segment_radius_decay": 0.85,
		"segment_spacing": seg_spacing,
		"has_limbs": has_limbs,
		"num_limbs": num_limbs,
		"leg_segments": leg_segments,
		"has_arms": has_arms,
		"arm_segments": arm_segments,
		"arm_style": arm_style,
		"limb_length": rng.randf_range(12.0, 18.0),
		"limb_width": 4.0,
		"limb_color": primary_col.darkened(0.2).to_html(),
		"eye_type": eye_type,
		"eye_color": primary_col.inverted().to_html(),
		"eye_size": 4.0,
		"eye_spacing": 10.0,
		"life_stage": "infant",
		"time_outside_dispenser_seconds": 0.0,
		"decay_modifiers": decay_mods,
		"bored_eater": bored_eater,
		"voice_version": (rng.randi() % 4),
		"voice_pitch": (rng.randi() % 3),
		"weight": pet_weight
	}

func _on_hatch_pressed():
	if dna_strand.size() < MIN_STRAND_LENGTH:
		status_label.text = "[WARNING] Add at least %d genetic fragments to build an egg!" % MIN_STRAND_LENGTH
		return

	var pet_data = _build_pet_data_from_strand(dna_strand, name_input.text, _get_existing_names(), name_reroll_salt)
	emit_signal("pet_hatched", pet_data)
	dna_strand.clear()
	name_input.text = ""
	name_reroll_salt = 0
	refresh_strand_ui()
	_close_panel()


func _close_panel():
	var main = get_parent()
	if main and main.has_method("toggle_drawer_panel"):
		main.call("toggle_drawer_panel", "genetics")

func get_panel_rect() -> Rect2:
	return $Panel.get_global_rect()

func get_tab_rect() -> Rect2:
	if is_instance_valid(tab_ear):
		return tab_ear.get_tab_rect()
	return Rect2()

func sanitize_filename(input_name: String) -> String:
	var clean = input_name.strip_edges()
	var valid_str = ""
	for i in range(clean.length()):
		var c = clean[i]
		if (c >= 'a' and c <= 'z') or (c >= 'A' and c <= 'Z') or (c >= '0' and c <= '9') or c == '_' or c == '-':
			valid_str += c
		else:
			valid_str += '_'
	while valid_str.find("__") != -1:
		valid_str = valid_str.replace("__", "_")
	valid_str = valid_str.strip_edges("_")
	if valid_str == "":
		valid_str = "orbpal_" + str(OS.get_ticks_msec() % 10000)
	return valid_str.to_lower()

func _ensure_scroll_container():
	var margin = get_node_or_null("Panel/Margin")
	if not margin:
		return
	var vbox = margin.get_node_or_null("VBox")
	if vbox and not vbox.get_parent() is ScrollContainer:
		margin.remove_child(vbox)
		var scroll = ScrollContainer.new()
		scroll.name = "ScrollContainer"
		scroll.anchor_right = 1.0
		scroll.anchor_bottom = 1.0
		scroll.size_flags_horizontal = SIZE_EXPAND_FILL
		scroll.size_flags_vertical = SIZE_EXPAND_FILL
		scroll.scroll_horizontal_enabled = false
		margin.add_child(scroll)
		scroll.add_child(vbox)
		vbox.size_flags_horizontal = SIZE_EXPAND_FILL
		vbox.size_flags_vertical = SIZE_EXPAND_FILL
