extends Control

signal tab_clicked(tab_id)
signal spawn_food(pos, is_treat)
signal spawn_bottle(pos)
signal spawn_toy(pos)
signal spawn_bubble_wand(pos)
signal spawn_crayon(pos)
signal spawn_spray_bottle(pos)
signal use_mop_tool
signal summon_pet(pet_info)
signal recall_pet(pet_info)
signal recall_all_pets
signal euthanize_pet(pet_info)

onready var food_btn = $Panel/Margin/VBox/ItemRow/FoodBtn
onready var cookie_btn = $Panel/Margin/VBox/ItemRow/CookieBtn
onready var ball_btn = $Panel/Margin/VBox/ItemRow/BallBtn
onready var mop_btn = $Panel/Margin/VBox/ItemRow/MopBtn
onready var recall_all_btn = $Panel/Margin/VBox/PetHeaderRow/RecallAllBtn
onready var exit_btn = $Panel/Margin/VBox/TitleBar/ExitBtn
onready var confirm_dialog = $ConfirmationDialog
onready var tab_ear = $PanelTabEar
onready var roster_vbox = $Panel/Margin/VBox/RosterScroll/RosterVBox

const PetPortraitScript = preload("res://PetPortrait.gd")
const ToolIconScript = preload("res://ToolIcon.gd")

onready var roster_scroll = $Panel/Margin/VBox/RosterScroll

var bottle_btn = null
var chew_btn = null
var stuffie_btn = null
var boombox_btn = null
var spray_btn = null
var bed_btn = null
var bubble_btn = null
var tramp_btn = null
var crayon_btn = null

var is_undocked = false
var is_dragging = false
var drag_offset = Vector2.ZERO
var pending_euthanize_pet = null

var available_pets = []
var roster_filter: String = "all" # "all", "playing", "home"
var filter_row: HBoxContainer = null
var filter_all_btn: Button = null
var filter_playing_btn: Button = null
var filter_home_btn: Button = null
var manage_mode: bool = false
var manage_btn: Button = null
onready var vbox = $Panel/Margin/VBox
var undock_btn = null

func _ready():
	# Do NOT wrap VBox in an outer ScrollContainer — RosterScroll is the sole scroll container!
	if has_node("Panel"):
		$Panel.rect_clip_content = true

	if vbox and vbox.has_node("ItemLabel"):
		vbox.get_node("ItemLabel").visible = false

	if roster_scroll:
		roster_scroll.scroll_horizontal_enabled = false
		roster_scroll.size_flags_horizontal = SIZE_EXPAND_FILL
		roster_scroll.size_flags_vertical = SIZE_EXPAND_FILL
		roster_scroll.rect_min_size = Vector2(0, 80)
		# Upgrade RosterVBox into a 3-column Portrait Tile Grid
		var old_vbox = roster_scroll.get_node_or_null("RosterVBox")
		if old_vbox:
			roster_scroll.remove_child(old_vbox)
			old_vbox.queue_free()
		var grid = GridContainer.new()
		grid.name = "RosterGrid"
		grid.columns = 3
		grid.add_constant_override("hseparation", 8)
		grid.add_constant_override("vseparation", 8)
		grid.size_flags_horizontal = SIZE_EXPAND_FILL
		grid.size_flags_vertical = SIZE_EXPAND_FILL
		roster_scroll.add_child(grid)
		roster_vbox = grid

	_setup_icon_btn(food_btn, "res://assets/food_bowl.png", "Dispense Food Bowl")
	_setup_icon_btn(cookie_btn, "res://assets/food_treat.png", "Dispense Cookie Treat")
	_setup_icon_btn(ball_btn, "res://assets/toy_ball.png", "Dispense Bouncy Ball")
	_setup_icon_btn(mop_btn, "res://assets/mop.png", "Use Mop Tool")

	food_btn.connect("pressed", self, "_on_food_pressed")
	cookie_btn.connect("pressed", self, "_on_cookie_pressed")
	ball_btn.connect("pressed", self, "_on_ball_pressed")
	mop_btn.connect("pressed", self, "_on_mop_pressed")

	if exit_btn:
		exit_btn.connect("pressed", self, "_on_exit_pressed")

	if vbox and vbox.has_node("ItemRow"):
		var item_row = vbox.get_node("ItemRow")
		item_row.add_constant_override("separation", 4)
		bottle_btn = Button.new()
		bottle_btn.name = "BottleBtn"
		_setup_icon_btn(bottle_btn, "res://assets/food_bottle.png", "Dispense Feeding Bottle")
		bottle_btn.connect("pressed", self, "_on_bottle_pressed")
		item_row.add_child(bottle_btn)
		item_row.move_child(bottle_btn, 1)

		spray_btn = Button.new()
		spray_btn.name = "SprayBtn"
		_setup_vector_icon_btn(spray_btn, "spray", "Bath Spray Bottle")
		spray_btn.connect("pressed", self, "_on_spray_pressed")
		item_row.add_child(spray_btn)

		bed_btn = Button.new()
		bed_btn.name = "BedBtn"
		_setup_vector_icon_btn(bed_btn, "bed", "Cozy Pillow Bed")
		bed_btn.connect("pressed", self, "_on_bed_pressed")
		item_row.add_child(bed_btn)

		var item_row2 = HBoxContainer.new()
		item_row2.name = "ItemRow2"
		item_row2.rect_min_size = Vector2(0, 46)
		item_row2.add_constant_override("separation", 4)

		# Move BallBtn to Row 2 (Toys)
		if ball_btn and ball_btn.get_parent() == item_row:
			item_row.remove_child(ball_btn)
			item_row2.add_child(ball_btn)

		chew_btn = Button.new()
		chew_btn.name = "ChewBtn"
		_setup_icon_btn(chew_btn, "res://assets/toy_chew.png", "Dispense Chew Toy")
		chew_btn.connect("pressed", self, "_on_chew_pressed")
		item_row2.add_child(chew_btn)

		stuffie_btn = Button.new()
		stuffie_btn.name = "StuffieBtn"
		_setup_icon_btn(stuffie_btn, "res://assets/toy_bear.png", "Dispense Stuffed Animal")
		stuffie_btn.connect("pressed", self, "_on_stuffie_pressed")
		item_row2.add_child(stuffie_btn)

		boombox_btn = Button.new()
		boombox_btn.name = "BoomboxBtn"
		_setup_icon_btn(boombox_btn, "res://assets/toy_radio.png", "Dispense Music Boombox")
		boombox_btn.connect("pressed", self, "_on_boombox_pressed")
		item_row2.add_child(boombox_btn)

		bubble_btn = Button.new()
		bubble_btn.name = "BubbleBtn"
		_setup_vector_icon_btn(bubble_btn, "bubble_wand", "Bubble Wand")
		bubble_btn.connect("pressed", self, "_on_bubble_pressed")
		item_row2.add_child(bubble_btn)

		tramp_btn = Button.new()
		tramp_btn.name = "TrampBtn"
		_setup_vector_icon_btn(tramp_btn, "trampoline", "Bouncy Trampoline")
		tramp_btn.connect("pressed", self, "_on_tramp_pressed")
		item_row2.add_child(tramp_btn)

		crayon_btn = Button.new()
		crayon_btn.name = "CrayonBtn"
		_setup_vector_icon_btn(crayon_btn, "crayon", "Doodle Crayon")
		crayon_btn.connect("pressed", self, "_on_crayon_pressed")
		item_row2.add_child(crayon_btn)

		vbox.add_child(item_row2)
		vbox.move_child(item_row2, item_row.get_index() + 1)

	if recall_all_btn:
		recall_all_btn.connect("pressed", self, "_on_recall_all_pressed")

	if vbox and vbox.has_node("PetHeaderRow"):
		var header_row = vbox.get_node("PetHeaderRow")
		if not header_row.has_node("ManageBtn"):
			manage_btn = Button.new()
			manage_btn.name = "ManageBtn"
			manage_btn.text = "Manage"
			manage_btn.toggle_mode = true
			manage_btn.pressed = false
			manage_btn.rect_min_size = Vector2(72, 32)
			manage_btn.hint_tooltip = "Show/hide delete buttons"
			manage_btn.connect("toggled", self, "_on_manage_toggled")
			header_row.add_child(manage_btn)
			if recall_all_btn:
				header_row.move_child(manage_btn, recall_all_btn.get_index())

	if vbox and roster_scroll and not vbox.has_node("FilterRow"):
		filter_row = HBoxContainer.new()
		filter_row.name = "FilterRow"
		filter_row.add_constant_override("separation", 6)

		filter_all_btn = _create_filter_btn("All", "all")
		filter_playing_btn = _create_filter_btn("Playing", "playing")
		filter_home_btn = _create_filter_btn("Home", "home")
		filter_row.add_child(filter_all_btn)
		filter_row.add_child(filter_playing_btn)
		filter_row.add_child(filter_home_btn)

		vbox.add_child(filter_row)
		vbox.move_child(filter_row, roster_scroll.get_index())
		_update_filter_btn_styles()

	if confirm_dialog:
		confirm_dialog.connect("confirmed", self, "_on_euthanize_confirmed")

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
		if exit_btn:
			tb.move_child(undock_btn, exit_btn.get_index())

	if tab_ear:
		tab_ear.tab_id = "dispenser"
		tab_ear.icon_text = "DISP"
		tab_ear.connect("tab_clicked", self, "_on_tab_ear_clicked")

func _setup_icon_btn(btn: Button, icon_path: String, tooltip: String):
	if btn:
		btn.rect_min_size = Vector2(40, 46)
		btn.size_flags_horizontal = SIZE_EXPAND_FILL
		btn.text = ""
		btn.icon = null
		btn.hint_tooltip = tooltip
		var tex = _load_texture_robust(icon_path)
		if tex:
			var tr = TextureRect.new()
			tr.name = "CenteredIcon"
			tr.texture = tex
			tr.expand = true
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tr.anchor_right = 1.0
			tr.anchor_bottom = 1.0
			tr.margin_left = 7
			tr.margin_top = 7
			tr.margin_right = -7
			tr.margin_bottom = -7
			btn.add_child(tr)

func _setup_vector_icon_btn(btn: Button, kind: String, tooltip: String):
	if btn:
		btn.rect_min_size = Vector2(40, 46)
		btn.size_flags_horizontal = SIZE_EXPAND_FILL
		btn.text = ""
		btn.hint_tooltip = tooltip
		var ic = ToolIconScript.new()
		ic.name = "ToolIcon"
		ic.setup(kind)
		btn.add_child(ic)

func set_manage_mode(enabled: bool):
	manage_mode = enabled
	if manage_btn and manage_btn.pressed != enabled:
		manage_btn.pressed = enabled
	populate_pet_roster(available_pets)

func _on_manage_toggled(button_pressed: bool):
	if AudioManager: AudioManager.play_button_beep()
	manage_mode = button_pressed
	populate_pet_roster(available_pets)

func _load_texture_robust(path: String) -> Texture:
	if ResourceLoader.exists(path):
		var res = load(path)
		if res is Texture:
			return res
	var img = Image.new()
	var err = img.load(path)
	if err == OK:
		var tex = ImageTexture.new()
		tex.create_from_image(img, 7)
		return tex
	return null

func toggle_undock():
	is_undocked = not is_undocked
	_update_undock_button_ui()
	var main = get_parent()
	if not is_undocked and main and main.has_method("_reposition_all_side_panels"):
		main.call("_reposition_all_side_panels", true)

func _update_undock_button_ui():
	if undock_btn:
		undock_btn.text = "[Unpin]" if is_undocked else "[Pin]"

func _on_tab_ear_clicked(tab_id: String):
	emit_signal("tab_clicked", tab_id)

func _on_mop_pressed():
	emit_signal("use_mop_tool")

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

func _create_filter_btn(label_text: String, mode: String) -> Button:
	var btn = Button.new()
	btn.name = "Filter_" + mode
	btn.text = label_text
	btn.toggle_mode = true
	btn.pressed = (roster_filter == mode)
	btn.size_flags_horizontal = SIZE_EXPAND_FILL
	btn.rect_min_size = Vector2(0, 32)
	btn.connect("pressed", self, "_on_filter_pressed", [mode])
	return btn

func _on_filter_pressed(mode: String):
	if AudioManager: AudioManager.play_button_beep()
	roster_filter = mode
	_update_filter_btn_styles()
	populate_pet_roster(available_pets)

func _update_filter_btn_styles():
	if filter_all_btn:
		filter_all_btn.pressed = (roster_filter == "all")
	if filter_playing_btn:
		filter_playing_btn.pressed = (roster_filter == "playing")
	if filter_home_btn:
		filter_home_btn.pressed = (roster_filter == "home")

func populate_pet_roster(pet_list: Array):
	available_pets = pet_list
	if not roster_vbox:
		roster_vbox = get_node_or_null("Panel/Margin/VBox/RosterScroll/RosterVBox")
	if not roster_vbox:
		return

	for c in roster_vbox.get_children():
		c.queue_free()

	var main = get_parent()
	var active_ids = []
	var active_names = []
	if main and "active_pets" in main:
		for ap in main.active_pets:
			if is_instance_valid(ap):
				if ap.pet_id != "":
					active_ids.append(ap.pet_id)
				if ap.pet_name != "":
					active_names.append(ap.pet_name.to_lower())

	var playing_entries = []
	var home_entries = []
	for pet_info in available_pets:
		var pid = pet_info.get("pet_id", "")
		var pname = pet_info.get("pet_name", pet_info.get("breed_name", "Unknown"))
		var is_active = (pid != "" and active_ids.has(pid)) or (pname != "" and active_names.has(pname.to_lower()))
		if is_active:
			playing_entries.append({"info": pet_info, "active": true})
		else:
			home_entries.append({"info": pet_info, "active": false})

	if filter_all_btn:
		filter_all_btn.text = "All (%d)" % available_pets.size()
	if filter_playing_btn:
		filter_playing_btn.text = "Playing (%d)" % playing_entries.size()
	if filter_home_btn:
		filter_home_btn.text = "Home (%d)" % home_entries.size()

	# Sort Playing pets first, then Home pets
	var ordered = []
	if roster_filter == "all":
		ordered = playing_entries + home_entries
	elif roster_filter == "playing":
		ordered = playing_entries
	else:
		ordered = home_entries

	for entry in ordered:
		var pet_info = entry["info"]
		var is_active = entry["active"]
		var pname = pet_info.get("pet_name", pet_info.get("breed_name", "Unknown"))
		var raw_stage = str(pet_info.get("life_stage", "adult"))
		var stage = "Baby" if (raw_stage == "infant" or raw_stage == "hatchling") else raw_stage.capitalize()

		var traits = []
		if str(pet_info.get("wing_type", "none")) != "none":
			traits.append("Wings")
		if str(pet_info.get("body_emblem", "none")) != "none":
			traits.append(str(pet_info.get("body_emblem")).replace("_", " ").capitalize())
		elif str(pet_info.get("head_feature", "none")) != "none":
			traits.append(str(pet_info.get("head_feature")).replace("_", " ").capitalize())
		var subtitle = stage if traits.empty() else ("%s • %s" % [stage, traits[0]])

		var card = PanelContainer.new()
		card.size_flags_horizontal = SIZE_EXPAND_FILL
		card.rect_min_size = Vector2(0, 128)
		card.mouse_filter = Control.MOUSE_FILTER_PASS
		var card_style = StyleBoxFlat.new()
		card_style.set_corner_radius_all(12)
		card_style.content_margin_left = 6
		card_style.content_margin_right = 6
		card_style.content_margin_top = 8
		card_style.content_margin_bottom = 6
		if is_active:
			card_style.bg_color = Color(0.10, 0.25, 0.16, 0.96)
			card_style.border_width_left = 2
			card_style.border_width_top = 2
			card_style.border_width_right = 2
			card_style.border_width_bottom = 2
			card_style.border_color = Color(0.38, 0.92, 0.52, 0.92)
		else:
			card_style.bg_color = Color(0.13, 0.15, 0.23, 0.92)
			card_style.border_width_left = 1
			card_style.border_width_top = 1
			card_style.border_width_right = 1
			card_style.border_width_bottom = 1
			card_style.border_color = Color(0.34, 0.40, 0.54, 0.65)
		card.add_stylebox_override("panel", card_style)

		var tile_vbox = VBoxContainer.new()
		tile_vbox.add_constant_override("separation", 3)
		tile_vbox.alignment = BoxContainer.ALIGN_CENTER
		tile_vbox.mouse_filter = Control.MOUSE_FILTER_PASS

		# Live procedural portrait thumbnail!
		var portrait = PetPortraitScript.new()
		portrait.name = "PetPortrait"
		portrait.setup(pet_info, 56.0)
		tile_vbox.add_child(portrait)

		var name_lbl = Label.new()
		name_lbl.text = pname
		name_lbl.align = Label.ALIGN_CENTER
		name_lbl.clip_text = true
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		name_lbl.add_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))
		tile_vbox.add_child(name_lbl)

		var stage_lbl = Label.new()
		stage_lbl.text = stage
		stage_lbl.align = Label.ALIGN_CENTER
		stage_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stage_lbl.add_color_override("font_color", Color(0.65, 0.95, 0.72, 0.88) if is_active else Color(0.72, 0.80, 0.95, 0.72))
		tile_vbox.add_child(stage_lbl)

		# Action pill row
		var action_row = HBoxContainer.new()
		action_row.add_constant_override("separation", 4)
		action_row.mouse_filter = Control.MOUSE_FILTER_PASS

		var action_btn = Button.new()
		action_btn.size_flags_horizontal = SIZE_EXPAND_FILL
		action_btn.rect_min_size = Vector2(0, 30)
		action_btn.mouse_filter = Control.MOUSE_FILTER_PASS
		var btn_style = StyleBoxFlat.new()
		btn_style.set_corner_radius_all(8)
		btn_style.content_margin_top = 4
		btn_style.content_margin_bottom = 4
		if is_active:
			btn_style.bg_color = Color(0.32, 0.24, 0.10, 0.92)
			action_btn.text = "Recall"
			action_btn.hint_tooltip = "Send %s back to dispenser" % pname
			action_btn.add_color_override("font_color", Color(1.0, 0.85, 0.45))
			action_btn.connect("pressed", self, "_on_recall_card_pressed", [pet_info])
		else:
			btn_style.bg_color = Color(0.12, 0.30, 0.18, 0.92)
			action_btn.text = "Call Out"
			action_btn.hint_tooltip = "Call %s out into room" % pname
			action_btn.add_color_override("font_color", Color(0.55, 1.0, 0.65))
			action_btn.connect("pressed", self, "_on_summon_card_pressed", [pet_info])
		action_btn.add_stylebox_override("normal", btn_style)
		action_btn.add_stylebox_override("hover", btn_style)
		action_btn.add_stylebox_override("pressed", btn_style)
		action_row.add_child(action_btn)

		if manage_mode:
			var del_btn = Button.new()
			del_btn.name = "DeleteBtn"
			del_btn.text = "X"
			del_btn.rect_min_size = Vector2(28, 30)
			del_btn.mouse_filter = Control.MOUSE_FILTER_PASS
			del_btn.add_color_override("font_color", Color(1.0, 0.35, 0.35))
			del_btn.hint_tooltip = "Permanently delete/euthanize %s" % pname
			del_btn.connect("pressed", self, "_on_euthanize_card_pressed", [pet_info])
			action_row.add_child(del_btn)

		tile_vbox.add_child(action_row)
		card.add_child(tile_vbox)
		roster_vbox.add_child(card)

func _on_summon_card_pressed(pet_info: Dictionary):
	if AudioManager: AudioManager.play_button_beep()
	emit_signal("summon_pet", pet_info)

func _on_recall_card_pressed(pet_info: Dictionary):
	if AudioManager: AudioManager.play_button_beep()
	emit_signal("recall_pet", pet_info)

func _on_euthanize_card_pressed(pet_info: Dictionary):
	if AudioManager: AudioManager.play_button_beep()
	pending_euthanize_pet = pet_info
	var pname = pending_euthanize_pet.get("pet_name", "this pet")
	if confirm_dialog:
		confirm_dialog.dialog_text = "WARNING\n\nAre you sure you want to send '%s' into the void?\nThis will PERMANENTLY DELETE its save file!" % pname
		confirm_dialog.popup_centered()

func _on_food_pressed():
	if AudioManager: AudioManager.play_button_beep()
	emit_signal("spawn_food", get_nozzle_global_position(), false)

func _on_cookie_pressed():
	if AudioManager: AudioManager.play_button_beep()
	emit_signal("spawn_food", get_nozzle_global_position(), true)

func _on_bottle_pressed():
	if AudioManager: AudioManager.play_button_beep()
	emit_signal("spawn_bottle", get_nozzle_global_position())

func _on_ball_pressed():
	if AudioManager: AudioManager.play_button_beep()
	emit_signal("spawn_toy", get_nozzle_global_position(), "ball")

func _on_chew_pressed():
	if AudioManager: AudioManager.play_button_beep()
	emit_signal("spawn_toy", get_nozzle_global_position(), "chew")

func _on_stuffie_pressed():
	if AudioManager: AudioManager.play_button_beep()
	emit_signal("spawn_toy", get_nozzle_global_position(), "stuffed_animal")

func _on_boombox_pressed():
	if AudioManager: AudioManager.play_button_beep()
	emit_signal("spawn_toy", get_nozzle_global_position(), "boombox")

func _on_spray_pressed():
	if AudioManager: AudioManager.play_button_beep()
	emit_signal("spawn_spray_bottle", get_nozzle_global_position())

func _on_bed_pressed():
	if AudioManager: AudioManager.play_button_beep()
	emit_signal("spawn_toy", get_nozzle_global_position(), "bed")

func _on_bubble_pressed():
	if AudioManager: AudioManager.play_button_beep()
	emit_signal("spawn_bubble_wand", get_nozzle_global_position())

func _on_tramp_pressed():
	if AudioManager: AudioManager.play_button_beep()
	emit_signal("spawn_toy", get_nozzle_global_position(), "trampoline")

func _on_crayon_pressed():
	if AudioManager: AudioManager.play_button_beep()
	emit_signal("spawn_crayon", get_nozzle_global_position())

func _on_recall_all_pressed():
	if AudioManager: AudioManager.play_button_beep()
	emit_signal("recall_all_pets")

func _on_euthanize_confirmed():
	if pending_euthanize_pet != null:
		emit_signal("euthanize_pet", pending_euthanize_pet)
		pending_euthanize_pet = null

func _on_exit_pressed():
	get_tree().quit()

func get_nozzle_global_position() -> Vector2:
	var vp = get_viewport_rect().size if get_viewport() else OS.window_size
	var main = get_parent()
	if main and main.has_method("is_touch_layout") and main.call("is_touch_layout"):
		return Vector2(vp.x * 0.5, vp.y * 0.28)

	var r = $Panel.get_global_rect()
	if main and main.has_method("is_tablet_device") and main.call("is_tablet_device") and r.position.x < vp.x - 10.0:
		return Vector2(max(60.0, r.position.x - 56.0), clamp(r.position.y + 80.0, 60.0, vp.y - 120.0))

	if $Panel.visible and r.size.x > 10 and r.position.x >= -50 and r.position.x <= vp.x:
		return r.position + Vector2(r.size.x / 2.0, r.size.y + 10.0)
		
	if is_instance_valid(tab_ear):
		var tab_r = tab_ear.get_tab_rect()
		if tab_r.size.x > 0:
			return tab_r.position + Vector2(tab_r.size.x / 2.0, tab_r.size.y / 2.0)
			
	return Vector2(clamp(r.position.x + 165.0, 40.0, vp.x - 40.0), 100.0)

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
	var vbox_node = margin.get_node_or_null("VBox")
	if vbox_node and not vbox_node.get_parent() is ScrollContainer:
		margin.remove_child(vbox_node)
		var scroll = ScrollContainer.new()
		scroll.name = "ScrollContainer"
		scroll.anchor_right = 1.0
		scroll.anchor_bottom = 1.0
		scroll.size_flags_horizontal = SIZE_EXPAND_FILL
		scroll.size_flags_vertical = SIZE_EXPAND_FILL
		scroll.scroll_horizontal_enabled = false
		margin.add_child(scroll)
		scroll.add_child(vbox_node)
		vbox_node.size_flags_horizontal = SIZE_EXPAND_FILL
		vbox_node.size_flags_vertical = SIZE_EXPAND_FILL
