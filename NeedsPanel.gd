extends Control

signal tab_clicked(tab_id)

onready var prev_pet_btn = $Panel/Margin/VBox/PetSelectorRow/PrevBtn
onready var next_pet_btn = $Panel/Margin/VBox/PetSelectorRow/NextBtn
onready var pet_name_label = $Panel/Margin/VBox/PetSelectorRow/PetNameLabel
onready var state_label = $Panel/Margin/VBox/StateLabel

onready var hunger_bar = $Panel/Margin/VBox/StatusGrid/HungerBar
onready var boredom_bar = $Panel/Margin/VBox/StatusGrid/BoredomBar
onready var energy_bar = $Panel/Margin/VBox/StatusGrid/EnergyBar
onready var affection_bar = $Panel/Margin/VBox/StatusGrid/AffectionBar
onready var toilet_bar = $Panel/Margin/VBox/StatusGrid/ToiletBar
onready var wellness_bar = $Panel/Margin/VBox/WellnessRow/WellnessBar
onready var agitation_label = $Panel/Margin/VBox/AgitationLabel
onready var tab_ear = $PanelTabEar

const StickerGridScript = preload("res://StickerGrid.gd")

var selected_pet_idx: int = 0

var state_names = [
	"IDLE", "WANDER", "CHASE_CURSOR", "CHASE_ITEM", "EATING", 
	"SLEEPING", "AGITATED", "SICK", "RETURNING TO DISPENSER", 
	"EMERGING FROM DISPENSER", "RELIEVING SELF", "SELF DISPENSE",
	"WINDOW SIT", "PLAY WITH PET", "DIGGING", "BEGGING",
	"DANCING", "SEEKING ATTENTION", "CUDDLING BABY", "PEEK-A-BOO"
]

var bond_label: Label = null
var mode_bar: HBoxContainer = null
var needs_mode_btn: Button = null
var stickers_mode_btn: Button = null
var sticker_grid = null
var active_mode: String = "needs" # "needs" or "stickers"

var is_undocked = false
var is_dragging = false
var drag_offset = Vector2.ZERO
onready var vbox = $Panel/Margin/VBox
var undock_btn = null

func _ready():
	_ensure_scroll_container()
	$Panel.mouse_filter = Control.MOUSE_FILTER_PASS
	prev_pet_btn.connect("pressed", self, "_on_prev_pet_pressed")
	next_pet_btn.connect("pressed", self, "_on_next_pet_pressed")
	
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
	
	if tab_ear:
		tab_ear.tab_id = "needs"
		tab_ear.icon_text = "NEED"
		tab_ear.connect("tab_clicked", self, "_on_tab_ear_clicked")
		if tab_ear.has_method("_update_icon_and_text"):
			tab_ear.call("_update_icon_and_text")

	if vbox and not vbox.has_node("BondLabel"):
		bond_label = Label.new()
		bond_label.name = "BondLabel"
		bond_label.align = Label.ALIGN_CENTER
		bond_label.autowrap = true
		bond_label.add_color_override("font_color", Color(1.0, 0.72, 0.88, 1.0))
		bond_label.text = "Bond: Solo Explorer"
		vbox.add_child(bond_label)

	if vbox and not vbox.has_node("ModeBar"):
		mode_bar = HBoxContainer.new()
		mode_bar.name = "ModeBar"
		mode_bar.add_constant_override("separation", 6)
		needs_mode_btn = Button.new()
		needs_mode_btn.text = "Needs"
		needs_mode_btn.toggle_mode = true
		needs_mode_btn.pressed = true
		needs_mode_btn.size_flags_horizontal = SIZE_EXPAND_FILL
		needs_mode_btn.rect_min_size = Vector2(0, 32)
		needs_mode_btn.connect("pressed", self, "_set_mode", ["needs"])
		mode_bar.add_child(needs_mode_btn)

		stickers_mode_btn = Button.new()
		stickers_mode_btn.text = "Stickers (0/8)"
		stickers_mode_btn.toggle_mode = true
		stickers_mode_btn.pressed = false
		stickers_mode_btn.size_flags_horizontal = SIZE_EXPAND_FILL
		stickers_mode_btn.rect_min_size = Vector2(0, 32)
		stickers_mode_btn.connect("pressed", self, "_set_mode", ["stickers"])
		mode_bar.add_child(stickers_mode_btn)

		vbox.add_child(mode_bar)
		vbox.move_child(mode_bar, 0)

	if vbox and not vbox.has_node("StickerGrid"):
		sticker_grid = StickerGridScript.new()
		sticker_grid.name = "StickerGrid"
		sticker_grid.visible = false
		vbox.add_child(sticker_grid)

func _set_mode(mode: String):
	if AudioManager: AudioManager.play_button_beep()
	active_mode = mode
	if needs_mode_btn: needs_mode_btn.pressed = (mode == "needs")
	if stickers_mode_btn: stickers_mode_btn.pressed = (mode == "stickers")
	var show_needs = (mode == "needs")
	for child in vbox.get_children():
		if child == mode_bar:
			child.visible = true
		elif child == sticker_grid:
			child.visible = not show_needs
		else:
			child.visible = show_needs
	if not show_needs and is_instance_valid(sticker_grid):
		var main = get_parent()
		if main and "milestone_manager" in main and is_instance_valid(main.milestone_manager):
			sticker_grid.refresh(main.milestone_manager)

func toggle_undock():
	is_undocked = not is_undocked
	_update_undock_button_ui()
	var main = get_parent()
	if not is_undocked and main and main.has_method("_reposition_all_side_panels"):
		main.call("_reposition_all_side_panels", true)

func _update_undock_button_ui():
	if undock_btn:
		undock_btn.text = "[Unpin]" if is_undocked else "[Pin]"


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

func _on_tab_ear_clicked(tab_id: String):
	emit_signal("tab_clicked", tab_id)


func _on_prev_pet_pressed():
	selected_pet_idx -= 1
	_clamp_selected_idx()

func _on_next_pet_pressed():
	selected_pet_idx += 1
	_clamp_selected_idx()

func _clamp_selected_idx():
	var main = get_parent()
	if not main:
		return
	var active_pets = main.get("active_pets")
	if active_pets != null and active_pets.size() > 0:
		if selected_pet_idx < 0:
			selected_pet_idx = active_pets.size() - 1
		elif selected_pet_idx >= active_pets.size():
			selected_pet_idx = 0
	else:
		selected_pet_idx = 0

func _process(_delta):
	var main = get_parent()
	if not main:
		return

	if stickers_mode_btn and "milestone_manager" in main and is_instance_valid(main.milestone_manager):
		stickers_mode_btn.text = "Stickers (%d/%d)" % [main.milestone_manager.get_unlocked_count(), main.milestone_manager.get_total_count()]
	if active_mode == "stickers":
		return
		
	var active_pets = main.get("active_pets")
	var valid_pets = []
	if active_pets != null:
		for p in active_pets:
			if is_instance_valid(p):
				valid_pets.append(p)

	if valid_pets.size() > 0:
		if selected_pet_idx < 0:
			selected_pet_idx = valid_pets.size() - 1
		elif selected_pet_idx >= valid_pets.size():
			selected_pet_idx = 0

		prev_pet_btn.disabled = (valid_pets.size() <= 1)
		next_pet_btn.disabled = (valid_pets.size() <= 1)

		var selected_pet = valid_pets[selected_pet_idx]
		if is_instance_valid(selected_pet) and selected_pet.stats:
			pet_name_label.text = "%s (%s)" % [selected_pet.pet_name, selected_pet.life_stage.capitalize()]
			
			if selected_pet.current_state >= 0 and selected_pet.current_state < state_names.size():
				state_label.text = "State: " + state_names[selected_pet.current_state]
			else:
				state_label.text = "State: IDLE"
				
			hunger_bar.value = selected_pet.stats.hunger
			boredom_bar.value = selected_pet.stats.boredom
			energy_bar.value = selected_pet.stats.energy
			affection_bar.value = selected_pet.stats.affection
			toilet_bar.value = selected_pet.stats.toilet
			wellness_bar.value = selected_pet.stats.wellness
			agitation_label.text = "Agitation: %.1f%% | Learning: %d%%" % [selected_pet.stats.agitation, int(selected_pet.stats.knows_food_button * 100)]
			_update_bond_label(selected_pet, valid_pets, main)
	else:
		prev_pet_btn.disabled = true
		next_pet_btn.disabled = true
		pet_name_label.text = "No Active Pets"

		state_label.text = "State: DISPENSER RESTING"
		hunger_bar.value = 100
		boredom_bar.value = 100
		energy_bar.value = 100
		affection_bar.value = 100
		toilet_bar.value = 100
		wellness_bar.value = 100
		agitation_label.text = "Agitation: 0.0% | Learning: 0%"
		if bond_label:
			bond_label.text = "Bond: --"

func _update_bond_label(selected_pet, valid_pets: Array, main):
	if not bond_label:
		return
	var rm = main.get("relationship_manager") if main else null
	if not is_instance_valid(rm) or not rm.has_method("get_relationship"):
		bond_label.text = "Bond: Solo Explorer"
		return
	var best_other = null
	var best_score = -1.0
	var best_status = ""
	var roster = main.get("pet_roster") if main else []
	var seen_ids = {}
	for p in valid_pets:
		if is_instance_valid(p) and p != selected_pet and p.pet_id != "":
			seen_ids[p.pet_id] = p.pet_name
	if roster != null:
		for entry in roster:
			var eid = entry.get("pet_id", "")
			if eid != "" and eid != selected_pet.pet_id and not seen_ids.has(eid):
				seen_ids[eid] = entry.get("pet_name", eid)
	for other_id in seen_ids.keys():
		var rel = rm.call("get_relationship", selected_pet.pet_id, other_id)
		var f = float(rel.get("friendship", 50.0))
		var r = float(rel.get("romance", 0.0))
		var score = max(f, r)
		if score > best_score and (f != 50.0 or r > 0.0):
			best_score = score
			best_other = seen_ids[other_id]
			best_status = rm.call("get_status_text", selected_pet.pet_id, other_id)
	if best_other != null:
		bond_label.text = "Bond: %s with %s (%d%%)" % [best_status, best_other, int(best_score)]
	else:
		bond_label.text = "Bond: Solo Explorer"

func get_panel_rect() -> Rect2:
	return $Panel.get_global_rect()

func get_tab_rect() -> Rect2:
	if is_instance_valid(tab_ear):
		return tab_ear.get_tab_rect()
	return Rect2()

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
