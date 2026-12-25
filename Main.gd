extends Node2D

var PetScene = preload("res://Pet.tscn")
var DebugPanelScene = preload("res://DebugPanel.tscn")
var FoodScene = preload("res://Food.tscn")
var ToyScene = preload("res://Toy.tscn")
var DispenserDeviceScene = preload("res://DispenserDevice.tscn")
var TrashCanScene = preload("res://TrashCan.tscn")
var SettingsWindowScene = preload("res://SettingsWindow.tscn")
var GeneticBuilderWindowScene = preload("res://GeneticBuilderWindow.tscn")
var InventoryWindowScene = preload("res://InventoryWindow.tscn")
var NeedsPanelScene = preload("res://NeedsPanel.tscn")
var SplashScreenScene = preload("res://SplashScreen.tscn")

var DesktopWindowManagerScene = preload("res://DesktopWindowManager.gd")
var RelationshipManagerScene = preload("res://RelationshipManager.gd")
var TouchDockScene = preload("res://TouchDock.gd")
var EggScript = preload("res://Egg.gd")
var MilestoneManagerScript = preload("res://MilestoneManager.gd")
var DoodleCanvasScript = preload("res://DoodleCanvas.gd")
var BubbleWandScript = preload("res://BubbleWand.gd")
var CrayonScript = preload("res://Crayon.gd")
var SprayBottleScript = preload("res://SprayBottle.gd")

var active_pets = [] # Array of active Pet instances on desktop
var active_eggs = [] # Array of incubating Egg instances
var milestone_manager = null
var doodle_canvas = null
var night_overlay = null
var toast_label_panel = null
var debug_panel = null
var dispenser_device = null
var trash_can = null
var touch_dock = null
var active_items = []
var settings_window = null
var genetic_builder_window = null
var inventory_window = null
var needs_panel = null

var playpen_bg = null
var last_passthrough_polygon = PoolVector2Array()
var desktop_window_manager = null
var relationship_manager = null

# Active open drawer tabs map (tab_id -> bool)
var active_open_tabs = {}

# Ordered list of all tab-capable side panels
var side_panels_order = []

# Materials & DNA inventory
var inventory = {}

# Roster of all available pets (presets + custom saved pets)
var pet_roster = []
var saved_pet_states = {}

var is_pointer_holding: bool = false
var pointer_hold_start_time: float = 0.0
var pointer_hold_pos: Vector2 = Vector2.ZERO
var autosave_timer: float = 0.0
var _startup_complete: bool = false
var _last_child_count: int = -1
var _last_drop_x: float = -1.0

func _ready():
	# Check Android platform
	if is_mobile_platform():
		Settings.play_pen_mode = true

	desktop_window_manager = DesktopWindowManagerScene.new()
	add_child(desktop_window_manager)
	
	relationship_manager = RelationshipManagerScene.new()
	add_child(relationship_manager)

	milestone_manager = MilestoneManagerScript.new()
	milestone_manager.name = "MilestoneManager"
	add_child(milestone_manager)
	milestone_manager.connect("milestone_unlocked", self, "_on_milestone_unlocked")

	doodle_canvas = DoodleCanvasScript.new()
	doodle_canvas.name = "DoodleCanvas"
	add_child(doodle_canvas)

	get_viewport().connect("size_changed", self, "_on_viewport_size_changed")
	apply_window_settings()
	_raise_window_to_foreground_on_start()

func _raise_window_to_foreground_on_start():
	if not is_mobile_platform():
		OS.set_window_always_on_top(true)
		OS.move_window_to_foreground()

	var splash = SplashScreenScene.instance()
	add_child(splash)
	yield(splash, "splash_finished")

	if not is_mobile_platform():
		OS.set_window_always_on_top(false)

	# Instantiate panels after splash completes
	_init_drawer_panels()

	# Load saved inventory (or seed starter kit)
	load_inventory()

	# Initialize Pet Roster (presets + user://pets/)
	load_pet_roster()

	# Restore saved active pets or summon default
	restore_active_pets()
	if active_pets.size() == 0 and pet_roster.size() > 0:
		summon_pet(pet_roster[0])

	# Spawn TrashCan
	trash_can = TrashCanScene.instance()
	add_child(trash_can)
	
	if Settings.has_signal("theme_color_changed"):
		Settings.connect("theme_color_changed", self, "_on_theme_color_changed")

	call_deferred("_reposition_all_side_panels", false)
	_startup_complete = true

func is_mobile_platform() -> bool:
	return OS.get_name() == "Android" or OS.has_feature("mobile")

func is_tablet_device() -> bool:
	if not is_mobile_platform():
		return false
	var dpi = OS.get_screen_dpi()
	if dpi <= 0:
		dpi = 160
	var short_in = min(OS.window_size.x, OS.window_size.y) / float(dpi)
	return short_in >= 4.8

func is_touch_input() -> bool:
	return is_mobile_platform() or is_touch_layout()

func is_touch_layout() -> bool:
	# Bottom dock + slide-up sheet ONLY on phones or narrow portrait desktop Play-Pen
	if is_mobile_platform():
		return not is_tablet_device()
	var vp = get_viewport_rect().size
	if Settings.play_pen_mode and vp.x < vp.y and vp.x < 700.0:
		return true
	return false

func get_ui_scale() -> float:
	if is_touch_layout():
		return 1.0
	if is_tablet_device():
		return 1.22
	var mode = Settings.ui_scale_mode if ("ui_scale_mode" in Settings) else "auto"
	if mode == "auto":
		var dpi = OS.get_screen_dpi()
		if dpi <= 0:
			dpi = 96
		return clamp(float(dpi) / 96.0, 1.0, 2.0)
	var clean = mode.replace("%", "")
	var pct = clean.to_float()
	if pct <= 0.0:
		return 1.0
	return clamp(pct / 100.0, 1.0, 2.0)

func get_safe_bottom_inset() -> float:
	if not is_mobile_platform():
		return 0.0
	var win_size = OS.window_size
	if win_size.y <= 0.0:
		return 0.0
	var safe = OS.get_window_safe_area()
	if safe.size.y <= 0.0:
		return 0.0
	var raw_bottom = max(0.0, win_size.y - (safe.position.y + safe.size.y))
	var vp_size = get_viewport_rect().size
	var scale_y = vp_size.y / win_size.y if win_size.y > 0.0 else 1.0
	return raw_bottom * scale_y

func get_play_area_bottom() -> float:
	var vp = get_viewport_rect().size
	if is_touch_layout() and is_instance_valid(touch_dock):
		return max(160.0, vp.y - touch_dock.get_dock_height() - get_safe_bottom_inset() - 8.0)
	return vp.y

func _notification(what):
	if what == NOTIFICATION_WM_QUIT_REQUEST or what == NOTIFICATION_WM_GO_BACK_REQUEST or what == MainLoop.NOTIFICATION_APP_PAUSED or what == NOTIFICATION_WM_FOCUS_OUT:
		save_active_pets()

func _init_drawer_panels():
	# 1. Dispenser Device (🚰)
	dispenser_device = DispenserDeviceScene.instance()
	add_child(dispenser_device)
	dispenser_device.connect("spawn_food", self, "spawn_food")
	if dispenser_device.has_signal("spawn_bottle"):
		dispenser_device.connect("spawn_bottle", self, "spawn_bottle")
	dispenser_device.connect("spawn_toy", self, "spawn_toy")
	dispenser_device.connect("use_mop_tool", self, "use_mop_tool")
	dispenser_device.connect("summon_pet", self, "summon_pet")
	dispenser_device.connect("recall_pet", self, "recall_pet")
	dispenser_device.connect("recall_all_pets", self, "recall_all_pets")
	dispenser_device.connect("euthanize_pet", self, "euthanize_pet")
	if dispenser_device.has_signal("spawn_bubble_wand"):
		dispenser_device.connect("spawn_bubble_wand", self, "spawn_bubble_wand")
	if dispenser_device.has_signal("spawn_crayon"):
		dispenser_device.connect("spawn_crayon", self, "spawn_crayon")
	if dispenser_device.has_signal("spawn_spray_bottle"):
		dispenser_device.connect("spawn_spray_bottle", self, "spawn_spray_bottle")


	# 2. Needs Panel (🐾)
	needs_panel = NeedsPanelScene.instance()
	add_child(needs_panel)

	# 3. Genetic Builder Window (🥚)
	genetic_builder_window = GeneticBuilderWindowScene.instance()
	add_child(genetic_builder_window)
	genetic_builder_window.connect("pet_hatched", self, "_on_pet_hatched")

	# 4. Inventory Window (📦)
	inventory_window = InventoryWindowScene.instance()
	add_child(inventory_window)

	# 5. Settings Window (⚙️)
	settings_window = SettingsWindowScene.instance()
	add_child(settings_window)
	settings_window.connect("settings_applied", self, "apply_window_settings")
	if settings_window.has_signal("debug_unlocked"):
		settings_window.connect("debug_unlocked", self, "_on_debug_unlocked")

	# 6. Debug Panel (🐛)
	debug_panel = DebugPanelScene.instance()
	add_child(debug_panel)
	debug_panel.connect("drive_changed", self, "_on_debug_drive_changed")
	debug_panel.connect("decay_toggled", self, "_on_debug_decay_toggled")
	if debug_panel.has_signal("decay_multiplier_changed"):
		debug_panel.connect("decay_multiplier_changed", self, "_on_debug_decay_multiplier_changed")

	# Ordered list for vertical tab ear alignment starting 1/20th down
	side_panels_order = [
		{"id": "dispenser", "panel": dispenser_device},
		{"id": "needs", "panel": needs_panel},
		{"id": "genetics", "panel": genetic_builder_window},
		{"id": "inventory", "panel": inventory_window},
		{"id": "settings", "panel": settings_window},
		{"id": "debug", "panel": debug_panel}
	]

	# Connect tab ear signals
	for entry in side_panels_order:
		var p = entry["panel"]
		if is_instance_valid(p) and p.has_signal("tab_clicked"):
			if not p.is_connected("tab_clicked", self, "toggle_drawer_panel"):
				p.connect("tab_clicked", self, "toggle_drawer_panel")

	# Instantiate bottom TouchDock for mobile / portrait touch layout
	touch_dock = TouchDockScene.new()
	touch_dock.name = "TouchDock"
	add_child(touch_dock)
	touch_dock.connect("tab_selected", self, "toggle_drawer_panel")

	_reposition_all_side_panels(false)

func _on_debug_unlocked():
	_reposition_all_side_panels(true)

func is_tab_open(tab_id: String) -> bool:
	return active_open_tabs.get(tab_id, false)

func _reposition_all_side_panels(animated: bool = false):
	var vp = get_viewport_rect().size
	if vp.x <= 0 or vp.y <= 0:
		return

	var pref_sizes = {
		"dispenser": Vector2(370, 500),
		"needs": Vector2(260, 260),
		"genetics": Vector2(460, 540),
		"inventory": Vector2(360, 360),
		"settings": Vector2(340, 440),
		"debug": Vector2(340, 380)
	}

	var touch_mode = is_touch_layout()
	var ui_scale = get_ui_scale()
	var safe_bottom = get_safe_bottom_inset()

	if touch_mode:
		# Show TouchDock, hide side PanelTabEars & undock buttons
		if is_instance_valid(touch_dock):
			touch_dock.visible = true
			touch_dock.set_debug_visible(Settings.debug_unlocked)
			touch_dock.layout_for_viewport(vp, safe_bottom)
			touch_dock.set_active_tabs(active_open_tabs)
			touch_dock.raise()

		var dock_h = touch_dock.get_dock_height() if is_instance_valid(touch_dock) else 76.0
		var available_h = max(180.0, vp.y - dock_h - safe_bottom - 20.0)
		var sheet_w = min(vp.x - 16.0, 460.0)

		for entry in side_panels_order:
			var tab_id = entry["id"]
			var panel = entry["panel"]
			if not is_instance_valid(panel):
				continue

			if "tab_ear" in panel and is_instance_valid(panel.tab_ear):
				panel.tab_ear.visible = false
			if "undock_btn" in panel and is_instance_valid(panel.undock_btn):
				panel.undock_btn.visible = false
			if "is_undocked" in panel and panel.is_undocked:
				panel.is_undocked = false

			if tab_id == "debug" and not Settings.debug_unlocked:
				panel.visible = false
				continue

			var pref = pref_sizes.get(tab_id, Vector2(320, 320))
			var panel_h = min(pref.y * 1.15, available_h * 0.72)
			panel_h = max(panel_h, 200.0)
			panel_h = min(panel_h, available_h)

			panel.rect_min_size = Vector2.ZERO
			panel.rect_size = Vector2(sheet_w, panel_h)

			var is_open = is_tab_open(tab_id)
			var target_x = (vp.x - sheet_w) * 0.5
			var open_y = vp.y - dock_h - safe_bottom - 14.0 - panel_h
			var closed_y = vp.y + 24.0
			var target_pos = Vector2(target_x, open_y if is_open else closed_y)

			if is_open:
				panel.visible = true
				panel.raise()
				if animated:
					var t = create_tween()
					if t:
						t.tween_property(panel, "rect_global_position", target_pos, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
					else:
						panel.rect_global_position = target_pos
				else:
					panel.rect_global_position = target_pos
			else:
				panel.rect_global_position = target_pos
				panel.visible = false

		_ensure_ui_on_top()
		return

	# --- Desktop / Tablet side-tabs mode ---
	if is_instance_valid(touch_dock):
		touch_dock.visible = false

	var tablet_mode = is_tablet_device()
	var total_tabs = side_panels_order.size()
	var top_start_y = 56.0 if tablet_mode else round(30.0 * ui_scale)
	var tab_w = round(50.0 * ui_scale)
	var tab_h = round(44.0 * ui_scale)
	var tab_spacing = round(6.0 * ui_scale)

	var max_allowed_w = max(200.0, vp.x - tab_w - 20.0)
	var right_idx = 0

	for i in range(total_tabs):
		var entry = side_panels_order[i]
		var tab_id = entry["id"]
		var panel = entry["panel"]

		if not is_instance_valid(panel):
			continue

		panel.raise()

		var pref = pref_sizes.get(tab_id, Vector2(300, 300)) * ui_scale
		var panel_w = min(pref.x, max_allowed_w)
		var is_open = is_tab_open(tab_id)

		var tab_y = top_start_y
		var target_x = 0.0

		if tab_id == "debug":
			# LEFT SIDE PANEL
			tab_y = top_start_y
			target_x = 0.0 if is_open else -panel_w
		else:
			# RIGHT SIDE PANELS
			tab_y = top_start_y + right_idx * (tab_h + tab_spacing)
			right_idx += 1
			target_x = vp.x - panel_w if is_open else vp.x

		var target_y = tab_y
		var panel_h = min(pref.y, max(150.0, vp.y - target_y - 10.0))
		if panel_h < pref.y and (target_y + pref.y > vp.y - 10.0):
			target_y = max(10.0, vp.y - pref.y - 10.0)
			panel_h = min(pref.y, max(150.0, vp.y - target_y - 10.0))

		panel.rect_min_size = Vector2.ZERO
		panel.rect_size = Vector2(panel_w, panel_h)
		var target_pos = Vector2(target_x, target_y)

		# Visibility check: Debug panel is only visible if Settings.debug_unlocked is true
		if tab_id == "debug":
			panel.visible = Settings.debug_unlocked
		else:
			panel.visible = true

		# Show & scale tab ear on desktop/tablet, preserving its vertical slot
		# even when a tall panel is shifted upward to fit shorter viewports
		if "tab_ear" in panel and is_instance_valid(panel.tab_ear):
			panel.tab_ear.visible = panel.visible
			panel.tab_ear.rect_min_size = Vector2(tab_w, tab_h)
			var ear_offset_y = clamp(tab_y - target_y, 0.0, max(0.0, panel_h - tab_h))
			panel.tab_ear.anchor_top = 0.0
			panel.tab_ear.anchor_bottom = 0.0
			panel.tab_ear.margin_top = ear_offset_y
			panel.tab_ear.margin_bottom = ear_offset_y + tab_h
			if tab_id == "debug":
				panel.tab_ear.margin_left = panel_w
				panel.tab_ear.margin_right = panel_w + tab_w
			else:
				panel.tab_ear.margin_left = -tab_w
				panel.tab_ear.margin_right = 0.0
			panel.tab_ear.set_active(is_open)

		if "undock_btn" in panel and is_instance_valid(panel.undock_btn):
			panel.undock_btn.visible = not tablet_mode

		# If panel is open and currently undocked, keep its custom undocked position!
		if is_open and ("is_undocked" in panel) and panel.is_undocked:
			var undocked_x = clamp(panel.rect_global_position.x, 10.0, max(10.0, vp.x - panel.rect_size.x - 10.0))
			var undocked_y = clamp(panel.rect_global_position.y, 10.0, max(10.0, vp.y - panel.rect_size.y - 10.0))
			panel.rect_global_position = Vector2(undocked_x, undocked_y)
			continue

		if animated and panel.visible:
			var t = create_tween()
			if t:
				t.tween_property(panel, "rect_global_position", target_pos, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			else:
				panel.rect_global_position = target_pos
		else:
			panel.rect_global_position = target_pos

	# Raise all open panels so active open panels sit in front of world items & closed panels
	_ensure_ui_on_top()

func _ensure_ui_on_top():
	if is_instance_valid(playpen_bg):
		move_child(playpen_bg, 0)
		if is_instance_valid(doodle_canvas):
			move_child(doodle_canvas, 1)
	elif is_instance_valid(doodle_canvas):
		move_child(doodle_canvas, 0)
	for entry in side_panels_order:
		var tid = entry["id"]
		var p = entry["panel"]
		if is_instance_valid(p) and not is_tab_open(tid):
			p.raise()
	for entry in side_panels_order:
		var tid = entry["id"]
		var p = entry["panel"]
		if is_instance_valid(p) and is_tab_open(tid):
			p.raise()
	if is_instance_valid(touch_dock) and touch_dock.visible:
		touch_dock.raise()
	if is_instance_valid(trash_can):
		trash_can.raise()
	if is_instance_valid(toast_label_panel):
		toast_label_panel.raise()

func schedule_tab_auto_close(tab_name: String, delay: float = 4.0):
	yield(get_tree().create_timer(delay), "timeout")
	if is_tab_open(tab_name):
		toggle_drawer_panel(tab_name)

func toggle_drawer_panel(tab_name: String):

	if tab_name == "debug" and not Settings.debug_unlocked:
		return

	var panel = _get_panel_for_tab(tab_name)
	if not panel:
		return

	var currently_open = is_tab_open(tab_name)
	if currently_open:
		# Close panel (if undocked, re-dock back to drawer)
		if ("is_undocked" in panel) and panel.is_undocked:
			panel.is_undocked = false
			if panel.has_method("_update_undock_button_ui"):
				panel.call("_update_undock_button_ui")
		active_open_tabs[tab_name] = false
		if tab_name == "dispenser" and panel.has_method("set_manage_mode"):
			panel.call("set_manage_mode", false)
	else:
		# On phone OR tablet touch layout, keep only a single panel open at a time
		if is_touch_layout() or is_tablet_device():
			for open_id in active_open_tabs.keys():
				if open_id != tab_name and active_open_tabs[open_id]:
					active_open_tabs[open_id] = false
					if open_id == "dispenser" and is_instance_valid(dispenser_device) and dispenser_device.has_method("set_manage_mode"):
						dispenser_device.call("set_manage_mode", false)
		active_open_tabs[tab_name] = true
		panel.visible = true
		panel.raise()
		if tab_name == "inventory" and panel.has_method("refresh"):
			panel.call("refresh")
		elif tab_name == "settings" and panel.has_method("setup_ui"):
			panel.call("setup_ui")
		elif tab_name == "debug" and active_pets.size() > 0 and panel.has_method("setup"):
			panel.call("setup", active_pets[0])
		elif tab_name == "dispenser" and panel.has_method("populate_pet_roster"):
			panel.call("populate_pet_roster", pet_roster)

	_reposition_all_side_panels(true)

func _get_panel_for_tab(tab_name: String) -> Control:
	for entry in side_panels_order:
		if entry["id"] == tab_name:
			return entry["panel"]
	return null

func _ensure_default_preset_files():
	var dir = Directory.new()
	if not dir.dir_exists("user://pets"):
		dir.make_dir_recursive("user://pets")
		
	var default_presets = {
		"grubby": {
			"pet_id": "grubby", "pet_name": "Grubby", "genetic_seed": 1001, "element_type_idx": 0,
			"body_type": "blob", "primary_color": "ab47bc", "glow_color": "d1c4e9",
			"has_fur": true, "fur_length": 6.0, "fur_color": "ce93d8", "has_antennae": false,
			"antenna_length": 18.0, "antenna_color": "ffff00", "foot_shape": "oval",
			"wing_type": "none", "wing_color": "ffffff", "tail_type": "fox_fluff", "tail_color": "8e24aa",
			"head_feature": "none", "horn_color": "ffffaa", "pattern_type": "belly_patch", "pattern_color": "7b1fa2",
			"pupil_shape": "round", "has_cheeks": true, "cheek_color": "f48fb1",
			"num_segments": 4, "base_radius": 22.0, "segment_spacing": 16.0, "has_limbs": true, "num_limbs": 2,
			"voice_version": 0, "voice_pitch": 1,
			"life_stage": "adult", "time_outside_dispenser_seconds": 0.0
		},
		"slinky": {
			"pet_id": "slinky", "pet_name": "Slinky", "genetic_seed": 1002, "element_type_idx": 2,
			"body_type": "slinky", "primary_color": "26c6da", "glow_color": "b2ebf2",
			"has_fur": false, "fur_length": 6.0, "fur_color": "ffffff", "has_antennae": true,
			"antenna_length": 22.0, "antenna_color": "80deea", "foot_shape": "circle",
			"wing_type": "none", "wing_color": "ffffff", "tail_type": "devil_fork", "tail_color": "0097a7",
			"head_feature": "ram_horns", "horn_color": "e0f7fa", "pattern_type": "tiger_stripes", "pattern_color": "006064",
			"pupil_shape": "cat_eye", "has_cheeks": true, "cheek_color": "80deea",
			"num_segments": 6, "base_radius": 20.0, "segment_spacing": 18.0, "has_limbs": true, "num_limbs": 4,
			"voice_version": 1, "voice_pitch": 2,
			"life_stage": "adult", "time_outside_dispenser_seconds": 0.0
		},
		"glub": {
			"pet_id": "glub", "pet_name": "Glub", "genetic_seed": 1003, "element_type_idx": 1,
			"body_type": "aquatic", "primary_color": "66bb6a", "glow_color": "c8e6c9",
			"has_fur": false, "fur_length": 6.0, "fur_color": "ffffff", "has_antennae": false,
			"antenna_length": 18.0, "antenna_color": "ffff00", "foot_shape": "oval",
			"wing_type": "fin", "wing_color": "a5d6a7", "tail_type": "beaver_paddle", "tail_color": "388e3c",
			"head_feature": "dino_frill", "horn_color": "e8f5e9", "pattern_type": "leopard_spots", "pattern_color": "1b5e20",
			"pupil_shape": "lizard_eye", "has_cheeks": true, "cheek_color": "a5d6a7",
			"num_segments": 3, "base_radius": 24.0, "segment_spacing": 14.0, "has_limbs": true, "num_limbs": 2,
			"voice_version": 2, "voice_pitch": 0,
			"life_stage": "adult", "time_outside_dispenser_seconds": 0.0
		},
		"gonzo": {
			"pet_id": "gonzo", "pet_name": "Gonzo", "genetic_seed": 1004, "element_type_idx": 6,
			"body_type": "alien", "primary_color": "ff4081", "glow_color": "ff80ab",
			"has_fur": true, "fur_length": 9.0, "fur_color": "ff80ab", "has_antennae": true,
			"antenna_length": 24.0, "antenna_color": "ffd54f", "foot_shape": "circle",
			"wing_type": "angel", "wing_color": "f8bbd0", "tail_type": "dragon_spikes", "tail_color": "c2185b",
			"head_feature": "unicorn_horn", "horn_color": "fff9c4", "pattern_type": "galaxy_swirl", "pattern_color": "880e4f",
			"pupil_shape": "spider_eye", "has_cheeks": true, "cheek_color": "ff80ab",
			"num_segments": 5, "base_radius": 22.0, "segment_spacing": 16.0, "has_limbs": true, "num_limbs": 2,
			"voice_version": 3, "voice_pitch": 2,
			"life_stage": "adult", "time_outside_dispenser_seconds": 0.0
		}
	}
	
	for pid in default_presets.keys():
		var file_path = "user://pets/" + pid + ".json"
		var f_check = File.new()
		if not f_check.file_exists(file_path):
			var f = File.new()
			if f.open(file_path, File.WRITE) == OK:
				f.store_string(JSON.print(default_presets[pid], "  "))
				f.close()

func load_pet_roster():
	pet_roster.clear()
	_ensure_default_preset_files()
	
	var dir = Directory.new()
	if dir.open("user://pets") == OK:
		dir.list_dir_begin()
		var file_name = dir.get_next()
		while file_name != "":
			if not dir.current_is_dir() and file_name.ends_with(".json"):
				var file_path = "user://pets/" + file_name
				var f = File.new()
				if f.open(file_path, File.READ) == OK:
					var text = f.get_as_text()
					var res = JSON.parse(text)
					if res.error == OK and res.result is Dictionary:
						var pet_dict = res.result
						pet_dict["type"] = "custom"
						pet_roster.append(pet_dict)
					f.close()
			file_name = dir.get_next()
			
	if is_instance_valid(dispenser_device):
		dispenser_device.call("populate_pet_roster", pet_roster)

func save_custom_pet(pet_data: Dictionary):
	var raw_id = pet_data.get("pet_id", "")
	if raw_id == "":
		raw_id = pet_data.get("pet_name", "pet_" + str(OS.get_ticks_msec()))
	var pid = sanitize_filename(raw_id)
	pet_data["pet_id"] = pid

	var dir = Directory.new()
	if not dir.dir_exists("user://pets"):
		dir.make_dir_recursive("user://pets")
	var file_path = "user://pets/" + pid + ".json"
	var f = File.new()
	if f.open(file_path, File.WRITE) == OK:
		f.store_string(JSON.print(pet_data, "  "))
		f.close()
	load_pet_roster()
	save_inventory()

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
		valid_str = "pet_" + str(OS.get_ticks_msec() % 10000)
	return valid_str.to_lower()

func get_custom_pets_count() -> int:
	var count = 0
	for p in pet_roster:
		var pid = p.get("pet_id", "")
		if pid != "grubby" and pid != "slinky" and pid != "glub" and pid != "gonzo":
			count += 1
	return count

func save_inventory():
	var f = File.new()
	if f.open("user://inventory.json", File.WRITE) == OK:
		f.store_string(JSON.print(inventory, "  "))
		f.close()

func add_inventory_item(item_id: String, amount: int = 1):
	var current = int(inventory.get(item_id, 0))
	inventory[item_id] = current + amount
	save_inventory()
	if AudioManager:
		AudioManager.play_material_pickup()
	if is_instance_valid(inventory_window) and inventory_window.has_method("refresh"):
		inventory_window.call("refresh")

func load_inventory():

	inventory.clear()
	var f = File.new()
	if f.file_exists("user://inventory.json"):
		if f.open("user://inventory.json", File.READ) == OK:
			var res = JSON.parse(f.get_as_text())
			f.close()
			if res.error == OK and res.result is Dictionary:
				inventory = res.result
	if inventory.empty():
		inventory = {
			"ancient_fossil": 2,
			"radiant_spore": 2,
			"gene_fragment": 2,
			"adenine": 2,
			"thymine": 2,
			"cytosine": 2,
			"guanine": 2,
			"deoxyribose_sugar": 2,
			"phosphate_group": 2,
			"methyl_group": 2,
			"nucleotide_polymer": 2
		}
		save_inventory()

func summon_pet(pet_info: Dictionary):
	var pid = pet_info.get("pet_id", "")
	var pname = pet_info.get("pet_name", "")
	for existing in active_pets:
		if is_instance_valid(existing) and ((pid != "" and existing.pet_id == pid) or (pname != "" and existing.pet_name.to_lower() == pname.to_lower())):
			return # Already active!

	var new_pet = PetScene.instance()
	add_child(new_pet)
	active_pets.append(new_pet)
	
	new_pet.connect("returned_to_box", self, "_on_pet_returned_to_box", [new_pet])
	new_pet.setup_custom_data(pet_info)
		
	var nozzle_pos = Vector2(OS.window_size.x / 2.0, 150.0)
	if is_instance_valid(dispenser_device):
		nozzle_pos = dispenser_device.get_nozzle_global_position()
		
	new_pet.call("emerge_from_dispenser", nozzle_pos)
	
	if is_instance_valid(debug_panel) and debug_panel.visible:
		debug_panel.call("setup", new_pet)

	call_deferred("refresh_dispenser_roster")

func recall_pet(pet_info: Dictionary):
	var pid = pet_info.get("pet_id", "")
	var pname = pet_info.get("pet_name", "")
	for target_pet in active_pets:
		if is_instance_valid(target_pet) and ((pid != "" and target_pet.pet_id == pid) or (pname != "" and target_pet.pet_name.to_lower() == pname.to_lower())):
			var nozzle_pos = dispenser_device.get_nozzle_global_position() if is_instance_valid(dispenser_device) else Vector2(OS.window_size.x / 2.0, 150.0)
			if target_pet.has_method("return_to_dispenser"):
				target_pet.call("return_to_dispenser", nozzle_pos, target_pet.active_breed)
			break
	call_deferred("refresh_dispenser_roster")

func recall_all_pets():
	var nozzle_pos = dispenser_device.get_nozzle_global_position() if is_instance_valid(dispenser_device) else Vector2(OS.window_size.x / 2.0, 150.0)
	for target_pet in active_pets:
		if is_instance_valid(target_pet):
			if target_pet.has_method("return_to_dispenser"):
				target_pet.call("return_to_dispenser", nozzle_pos, target_pet.active_breed)
	call_deferred("refresh_dispenser_roster")

func refresh_dispenser_roster():
	if is_instance_valid(dispenser_device):
		dispenser_device.call("populate_pet_roster", pet_roster)

func open_genetic_builder():
	toggle_drawer_panel("genetics")

func get_all_existing_pet_names() -> Array:
	var names = []
	for entry in pet_roster:
		var n = String(entry.get("pet_name", ""))
		if n != "":
			names.append(n)
	for p in active_pets:
		if is_instance_valid(p) and p.pet_name != "":
			names.append(p.pet_name)
	for egg in active_eggs:
		if is_instance_valid(egg) and egg.pet_data.has("pet_name"):
			names.append(String(egg.pet_data["pet_name"]))
	return names

func get_varied_drop_plan() -> Dictionary:
	var vp = get_viewport_rect().size
	var play_bottom = get_play_area_bottom()
	var left_limit = 56.0
	var right_limit = vp.x - 56.0
	if not is_touch_layout():
		for entry in side_panels_order:
			var tid = entry["id"]
			var p = entry["panel"]
			if tid != "debug" and is_tab_open(tid) and is_instance_valid(p) and p.visible:
				right_limit = min(right_limit, p.rect_global_position.x - 42.0)
	if right_limit < left_limit + 60.0:
		right_limit = max(left_limit + 60.0, vp.x - 56.0)

	var target_x = rand_range(left_limit, right_limit)
	for _i in range(5):
		if _last_drop_x < 0.0 or abs(target_x - _last_drop_x) >= 65.0:
			break
		target_x = rand_range(left_limit, right_limit)
	_last_drop_x = target_x

	var min_y = max(72.0, play_bottom * 0.16)
	var max_y = max(min_y + 40.0, play_bottom - 55.0)
	var target_y = rand_range(min_y, max_y)
	var spawn_x = clamp(target_x + rand_range(-24.0, 24.0), 40.0, max(40.0, vp.x - 40.0))
	return {
		"spawn_pos": Vector2(spawn_x, -18.0),
		"landing_y": target_y,
		"target_x": target_x
	}

func _is_dispenser_nozzle_pos(pos: Vector2) -> bool:
	if pos == Vector2.ZERO:
		return true
	if is_instance_valid(dispenser_device):
		return pos.distance_to(dispenser_device.get_nozzle_global_position()) < 24.0
	return false

func spawn_egg(pet_data: Dictionary, pos: Vector2 = Vector2.ZERO, start_progress: float = 0.0):
	var egg = EggScript.new()
	egg.setup(pet_data, start_progress)
	if pos == Vector2.ZERO:
		var plan = get_varied_drop_plan()
		pos = plan["spawn_pos"]
		egg.velocity = Vector2(rand_range(-50.0, 50.0), 60.0)
	else:
		egg.velocity = Vector2.ZERO
	egg.global_position = pos
	add_child(egg)
	active_items.append(egg)
	active_eggs.append(egg)
	egg.connect("hatched", self, "_on_egg_hatched")
	save_active_pets()
	return egg

func _on_egg_hatched(egg_node, pet_data: Dictionary, hatch_pos: Vector2):
	if egg_node in active_eggs:
		active_eggs.erase(egg_node)
	if egg_node in active_items:
		active_items.erase(egg_node)
	if is_instance_valid(egg_node):
		egg_node.queue_free()

	# Save newborn pet to persistent roster and hatch RIGHT at the egg's location
	save_custom_pet(pet_data)
	var new_pet = PetScene.instance()
	add_child(new_pet)
	active_pets.append(new_pet)
	new_pet.connect("returned_to_box", self, "_on_pet_returned_to_box", [new_pet])
	new_pet.setup_custom_data(pet_data)
	new_pet.global_position = hatch_pos
	new_pet.transition_scale = 1.0
	if new_pet.has_method("_change_state"):
		new_pet.call("_change_state", 0)
	for pt_i in range(new_pet.point_positions.size()):
		new_pet.point_positions[pt_i] = hatch_pos + (new_pet.target_relative_offsets[pt_i] if pt_i < new_pet.target_relative_offsets.size() else Vector2.ZERO)
	for seg_i in range(new_pet.segment_positions.size()):
		new_pet.segment_positions[seg_i] = hatch_pos + Vector2.LEFT * (seg_i * new_pet.active_breed.segment_spacing)
	if new_pet.has_method("trigger_hop"):
		new_pet.call("trigger_hop", 180.0)
	if new_pet.has_method("spawn_fx_particle"):
		new_pet.call("spawn_fx_particle", "sparkle", 8)
		new_pet.call("spawn_fx_particle", "heart", 4)
	if AudioManager:
		AudioManager.play_pet_emotion(new_pet, "sing")

	call_deferred("refresh_dispenser_roster")
	if is_instance_valid(milestone_manager):
		milestone_manager.record_progress("first_egg", 1)
	save_active_pets()

func _on_milestone_unlocked(_id: String, title: String, desc: String):
	var vp = get_viewport_rect().size
	if is_instance_valid(toast_label_panel):
		toast_label_panel.queue_free()
	var panel = PanelContainer.new()
	panel.name = "MilestoneToast"
	var st = StyleBoxFlat.new()
	st.bg_color = Color(0.18, 0.16, 0.08, 0.96)
	st.border_width_left = 2
	st.border_width_top = 2
	st.border_width_right = 2
	st.border_width_bottom = 2
	st.border_color = Color("ffd54f")
	st.set_corner_radius_all(12)
	st.content_margin_left = 14
	st.content_margin_right = 14
	st.content_margin_top = 8
	st.content_margin_bottom = 8
	panel.add_stylebox_override("panel", st)
	var lbl = Label.new()
	lbl.align = Label.ALIGN_CENTER
	lbl.add_color_override("font_color", Color("fff8e1"))
	lbl.text = "Sticker Unlocked: %s\n%s" % [title, desc]
	panel.add_child(lbl)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	toast_label_panel = panel
	panel.rect_global_position = Vector2(max(12.0, (vp.x - 240.0) * 0.5), 24.0)
	panel.raise()
	var t = create_tween()
	if t:
		t.tween_interval(3.0)
		t.tween_property(panel, "modulate:a", 0.0, 0.5)
		t.tween_callback(panel, "queue_free")

func _on_pet_hatched(pet_data: Dictionary):
	spawn_egg(pet_data)

func open_inventory():
	toggle_drawer_panel("inventory")

func open_settings():
	toggle_drawer_panel("settings")

func toggle_debug_panel():
	toggle_drawer_panel("debug")

func _process(delta):
	# Keep UI drawers, TouchDock, and TrashCan above newly spawned pets/poops/items
	var cur_cc = get_child_count()
	if cur_cc != _last_child_count:
		_last_child_count = cur_cc
		_ensure_ui_on_top()

	# Handle long-press pointer walking (only if no pets/items are currently being dragged)
	if is_pointer_holding and not Input.is_mouse_button_pressed(BUTTON_LEFT):
		is_pointer_holding = false

	if is_pointer_holding:
		var any_dragging = false
		for p in active_pets:
			if is_instance_valid(p) and p.is_dragging:
				any_dragging = true
				break
		if not any_dragging:
			for item in active_items:
				if is_instance_valid(item) and ("is_dragging" in item) and item.is_dragging:
					any_dragging = true
					break
					
		if not any_dragging:
			var hold_dur = (OS.get_ticks_msec() * 0.001) - pointer_hold_start_time
			if hold_dur > 0.35:
				var target_pos = pointer_hold_pos if pointer_hold_pos != Vector2.ZERO else get_global_mouse_position()
				for p in active_pets:
					if is_instance_valid(p) and p.has_method("walk_to_tap_location") and not p.is_dragging:
						p.call("walk_to_tap_location", target_pos, false)

	# Auto-save active pets every 30 seconds
	autosave_timer += delta
	if autosave_timer >= 30.0:
		autosave_timer = 0.0
		save_active_pets()

	if Settings.play_pen_mode or is_mobile_platform():
		return

	var polygons = []
	
	# 1. Active Pets
	for p in active_pets:
		if is_instance_valid(p) and p.has_method("get_click_polygon"):
			var pet_poly = p.call("get_click_polygon")
			if pet_poly.size() > 0:
				polygons.append(pet_poly)

	# 2. Side Panels: Hanging tab ears and active open panel rect
	for entry in side_panels_order:
		var tab_id = entry["id"]
		var panel = entry["panel"]
		if is_instance_valid(panel):
			# Include hanging tab ear rect
			if panel.has_method("get_tab_rect"):
				var tr = panel.call("get_tab_rect")
				if tr.size.x > 0:
					polygons.append(_rect_to_poly(tr))
			
			# If this is an active open panel, include its main panel rect
			if is_tab_open(tab_id) and panel.has_method("get_panel_rect"):
				polygons.append(_rect_to_poly(panel.call("get_panel_rect")))

	# 3. Popups & ContextMenus
	var popup_nodes = get_children()
	if get_viewport():
		popup_nodes += get_viewport().get_children()
	for child in popup_nodes:
		if is_instance_valid(child) and (child is PopupMenu or child.name.begins_with("ContextMenu")) and child.visible:
			var menu_rect = Rect2(child.rect_global_position, child.rect_size)
			polygons.append(_rect_to_poly(menu_rect))
		
	# 4. Active items
	for item in active_items:
		if is_instance_valid(item) and item.has_method("get_click_polygon"):
			var item_poly = item.call("get_click_polygon")
			if item_poly.size() > 0:
				polygons.append(item_poly)
				
	var combined = combine_polygons(polygons)
	if combined != last_passthrough_polygon:
		last_passthrough_polygon = combined
		OS.set_window_mouse_passthrough(combined)

func _rect_to_poly(r: Rect2) -> PoolVector2Array:
	var g = r.grow(8.0)
	return PoolVector2Array([
		g.position,
		Vector2(g.end.x, g.position.y),
		g.end,
		Vector2(g.position.x, g.end.y)
	])

func combine_polygons(polygons_list: Array) -> PoolVector2Array:
	var combined = PoolVector2Array()
	if polygons_list.empty():
		combined.append(Vector2(-10, -10))
		combined.append(Vector2(-9, -10))
		combined.append(Vector2(-9, -9))
		return combined
		
	var valid_polys = []
	for p in polygons_list:
		if p.size() >= 3:
			valid_polys.append(p)
			
	if valid_polys.empty():
		combined.append(Vector2(-10, -10))
		combined.append(Vector2(-9, -10))
		combined.append(Vector2(-9, -9))
		return combined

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

	for i in range(merged.size()):
		var poly = merged[i]
		for pt in poly:
			combined.append(pt)
		combined.append(poly[0])
		if i < merged.size() - 1:
			combined.append(merged[i + 1][0])
			
	return combined

func _apply_screen_stretch():
	if is_tablet_device():
		var win = OS.window_size
		var base_size = Vector2(720, 1152) if win.x < win.y else Vector2(1152, 720)
		get_tree().set_screen_stretch(SceneTree.STRETCH_MODE_2D, SceneTree.STRETCH_ASPECT_EXPAND, base_size)
	elif is_mobile_platform():
		var win = OS.window_size
		var base_size = Vector2(480, 854) if win.x < win.y else Vector2(854, 480)
		get_tree().set_screen_stretch(SceneTree.STRETCH_MODE_2D, SceneTree.STRETCH_ASPECT_EXPAND, base_size)
	else:
		# Desktop keeps 1:1 pixel coordinates so passthrough & window tracking stay accurate at 1080p/1440p/4K
		get_tree().set_screen_stretch(SceneTree.STRETCH_MODE_DISABLED, SceneTree.STRETCH_ASPECT_IGNORE, Vector2(1024, 768))

func apply_window_settings():
	Engine.target_fps = Settings.target_fps
	if Settings.target_fps > 0:
		Engine.iterations_per_second = Settings.target_fps
	else:
		Engine.iterations_per_second = 60

	_apply_screen_stretch()

	if Settings.play_pen_mode or is_mobile_platform():
		OS.window_borderless = false
		get_tree().get_root().set_transparent_background(false)
		OS.set_window_mouse_passthrough(PoolVector2Array())
		last_passthrough_polygon = PoolVector2Array()
		
		if not is_mobile_platform():
			var screen_idx = OS.current_screen
			var screen_pos = OS.get_screen_position(screen_idx)
			var screen_size = OS.get_screen_size(screen_idx)
			OS.window_size = Vector2(1024, 768)
			OS.window_position = screen_pos + (screen_size - Vector2(1024, 768)) / 2.0
	else:
		OS.window_borderless = true
		get_tree().get_root().set_transparent_background(true)
		
		if Settings.screen_index == -1:
			var min_x = 99999.0
			var min_y = 99999.0
			var max_x = -99999.0
			var max_y = -99999.0
			var screen_count = OS.get_screen_count()
			for i in range(screen_count):
				var pos = OS.get_screen_position(i)
				var size = OS.get_screen_size(i)
				min_x = min(min_x, pos.x)
				min_y = min(min_y, pos.y)
				max_x = max(max_x, pos.x + size.x)
				max_y = max(max_y, pos.y + size.y)
			OS.window_position = Vector2(min_x, min_y)
			OS.window_size = Vector2(max_x - min_x, max_y - min_y)
		else:
			var idx = clamp(Settings.screen_index, 0, OS.get_screen_count() - 1)
			OS.window_position = OS.get_screen_position(idx)
			OS.window_size = OS.get_screen_size(idx)
			
	update_playpen_bg()
	call_deferred("_reposition_all_side_panels", false)

func _on_theme_color_changed(_color: Color):
	update_playpen_bg()

func update_playpen_bg():
	if Settings.play_pen_mode or OS.get_name() == "Android":
		OS.set_window_mouse_passthrough(PoolVector2Array())
		last_passthrough_polygon = PoolVector2Array()
		var vp_size = get_viewport_rect().size
		if not playpen_bg:
			playpen_bg = Panel.new()
			playpen_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(playpen_bg)
			move_child(playpen_bg, 0)
			
		var safe_theme = Settings.get_safe_theme_color(Settings.theme_color)
		var bg_col = safe_theme.darkened(0.80)
		bg_col.r = max(bg_col.r, 0.08)
		bg_col.g = max(bg_col.g, 0.08)
		bg_col.b = max(bg_col.b, 0.12)
		
		var border_col = safe_theme
		var border_lum = border_col.r * 0.299 + border_col.g * 0.587 + border_col.b * 0.114
		if border_lum < 0.35:
			border_col = border_col.lightened(0.35)

		var style = StyleBoxFlat.new()
		style.bg_color = bg_col
		style.border_width_left = 6
		style.border_width_top = 6
		style.border_width_right = 6
		style.border_width_bottom = 6
		style.border_color = border_col
		style.corner_radius_top_left = 4
		style.corner_radius_top_right = 4
		style.corner_radius_bottom_right = 4
		style.corner_radius_bottom_left = 4
		playpen_bg.add_stylebox_override("panel", style)

		playpen_bg.rect_position = Vector2.ZERO
		playpen_bg.rect_size = vp_size
		playpen_bg.visible = true

		if not is_instance_valid(night_overlay):
			night_overlay = Control.new()
			night_overlay.name = "NightSkyOverlay"
			night_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
			night_overlay.set_script(GDScript.new())
			night_overlay.get_script().source_code = "extends Control\nfunc _draw():\n\tdraw_rect(Rect2(Vector2.ZERO, rect_size), Color(0.04, 0.05, 0.16, 0.32))\n\tvar rng = RandomNumberGenerator.new()\n\trng.seed = 9001\n\tfor i in range(26):\n\t\tvar sx = rng.randf_range(16.0, max(32.0, rect_size.x - 16.0))\n\t\tvar sy = rng.randf_range(18.0, max(40.0, rect_size.y * 0.42))\n\t\tdraw_circle(Vector2(sx, sy), rng.randf_range(1.2, 2.6), Color(1.0, 0.96, 0.80, rng.randf_range(0.35, 0.80)))\n\tvar mc = Vector2(max(44.0, rect_size.x - 52.0), 54.0)\n\tdraw_circle(mc, 18.0, Color(1.0, 0.95, 0.72, 0.85))\n\tdraw_circle(mc + Vector2(6.0, -4.0), 15.0, Color(0.06, 0.07, 0.18, 0.95))\n"
			night_overlay.get_script().reload()
			playpen_bg.add_child(night_overlay)
		night_overlay.rect_position = Vector2.ZERO
		night_overlay.rect_size = vp_size
		night_overlay.visible = Settings.is_night_mood_active()
		night_overlay.update()
	else:
		if playpen_bg:
			playpen_bg.visible = false
		if is_instance_valid(night_overlay):
			night_overlay.visible = false

var last_click_time: float = 0.0
var last_click_pos: Vector2 = Vector2.ZERO

func _unhandled_input(event):
	# Deduplicate emulated mouse events from touch devices
	if event is InputEventMouseButton and event.device == -1:
		return

	var is_press = false
	var is_release = false
	var pos = Vector2.ZERO

	if event is InputEventMouseButton and event.button_index == BUTTON_LEFT:
		is_press = event.pressed
		is_release = not event.pressed
		pos = event.global_position
	elif event is InputEventScreenTouch:
		is_press = event.pressed
		is_release = not event.pressed
		pos = event.position
	elif event is InputEventScreenDrag:
		pointer_hold_pos = event.position
		return
	elif event is InputEventKey and event.pressed:
		match event.scancode:
			KEY_F:
				spawn_food(get_global_mouse_position())
			KEY_T:
				spawn_toy(get_global_mouse_position())
			KEY_M:
				use_mop_tool(get_global_mouse_position())
			KEY_C:
				cure_pets()
			KEY_D:
				toggle_debug_panel()
		return

	if is_press:
		# In touch layout, tapping outside an open sheet & outside the dock dismisses the sheet
		if is_touch_layout():
			var open_tab_id = ""
			for tid in active_open_tabs.keys():
				if active_open_tabs[tid]:
					open_tab_id = tid
					break
			if open_tab_id != "":
				var open_panel = _get_panel_for_tab(open_tab_id)
				var inside_panel = is_instance_valid(open_panel) and open_panel.get_global_rect().has_point(pos)
				var inside_dock = is_instance_valid(touch_dock) and touch_dock.get_global_rect().has_point(pos)
				if not inside_panel and not inside_dock:
					toggle_drawer_panel(open_tab_id)
					return

		is_pointer_holding = true
		pointer_hold_start_time = OS.get_ticks_msec() * 0.001
		pointer_hold_pos = pos

		var now = OS.get_ticks_msec() * 0.001
		var delta_t = now - last_click_time
		var dist = pos.distance_to(last_click_pos)
		
		if delta_t <= 0.38 and dist <= 40.0:
			# Double click / double tap: walk pet to tap location with dig chance
			last_click_time = 0.0
			for p in active_pets:
				if is_instance_valid(p) and p.has_method("walk_to_tap_location"):
					p.call("walk_to_tap_location", pos, true)
		else:
			# Single click / single tap: Cage glass tap attention!
			last_click_time = now
			last_click_pos = pos
			for p in active_pets:
				if is_instance_valid(p) and p.has_method("on_glass_tapped"):
					p.call("on_glass_tapped", pos)
	elif is_release:
		is_pointer_holding = false

func use_mop_tool(pos: Vector2 = Vector2.ZERO):
	var MopScene = load("res://MopTool.tscn")
	if MopScene:
		var mop = MopScene.instance()
		if _is_dispenser_nozzle_pos(pos) and mop.has_method("start_drop_to"):
			var plan = get_varied_drop_plan()
			mop.call("start_drop_to", plan["spawn_pos"], plan["landing_y"])
		else:
			if pos == Vector2.ZERO:
				pos = get_global_mouse_position()
			mop.global_position = pos
		add_child(mop)
		active_items.append(mop)

func spawn_food(pos: Vector2, is_treat: bool = false):
	var food = FoodScene.instance()
	food.is_treat = is_treat
	if _is_dispenser_nozzle_pos(pos) and food.has_method("start_drop_to"):
		var plan = get_varied_drop_plan()
		food.call("start_drop_to", plan["spawn_pos"], plan["landing_y"])
	else:
		food.global_position = pos
	add_child(food)
	active_items.append(food)
	for p in active_pets:
		if is_instance_valid(p) and p.has_method("on_food_spawned"):
			p.call("on_food_spawned", food)

func spawn_bottle(pos: Vector2):
	var bottle = FoodScene.instance()
	bottle.is_bottle = true
	if _is_dispenser_nozzle_pos(pos) and bottle.has_method("start_drop_to"):
		var plan = get_varied_drop_plan()
		bottle.call("start_drop_to", plan["spawn_pos"], plan["landing_y"])
	else:
		bottle.global_position = pos
	add_child(bottle)
	active_items.append(bottle)
	for p in active_pets:
		if is_instance_valid(p) and p.has_method("on_food_spawned"):
			p.call("on_food_spawned", bottle)


func spawn_toy(pos: Vector2, toy_type_str: String = "ball"):
	var toy = ToyScene.instance()
	toy.toy_type = toy_type_str
	if _is_dispenser_nozzle_pos(pos) and toy.has_method("start_drop_to"):
		var plan = get_varied_drop_plan()
		toy.call("start_drop_to", plan["spawn_pos"], plan["landing_y"])
	else:
		toy.global_position = pos
	add_child(toy)
	active_items.append(toy)
	for p in active_pets:
		if is_instance_valid(p) and p.has_method("on_toy_spawned"):
			p.call("on_toy_spawned", toy)

func spawn_bubble_wand(pos: Vector2 = Vector2.ZERO):
	var wand = BubbleWandScript.new()
	if _is_dispenser_nozzle_pos(pos):
		var plan = get_varied_drop_plan()
		wand.start_drop_to(plan["spawn_pos"], plan["landing_y"])
	else:
		wand.global_position = pos
	add_child(wand)
	active_items.append(wand)

func spawn_crayon(pos: Vector2 = Vector2.ZERO):
	var crayon = CrayonScript.new()
	if _is_dispenser_nozzle_pos(pos):
		var plan = get_varied_drop_plan()
		crayon.start_drop_to(plan["spawn_pos"], plan["landing_y"])
	else:
		crayon.global_position = pos
	add_child(crayon)
	active_items.append(crayon)

func spawn_spray_bottle(pos: Vector2 = Vector2.ZERO):
	var bottle = SprayBottleScript.new()
	if _is_dispenser_nozzle_pos(pos):
		var plan = get_varied_drop_plan()
		bottle.start_drop_to(plan["spawn_pos"], plan["landing_y"])
	else:
		bottle.global_position = pos
	add_child(bottle)
	active_items.append(bottle)


func cure_pets():
	for p in active_pets:
		if is_instance_valid(p) and p.has_method("cure"):
			p.call("cure")

func remove_item(item):
	if item in active_items:
		active_items.erase(item)
		for p in active_pets:
			if is_instance_valid(p) and p.has_method("on_item_removed"):
				p.call("on_item_removed", item)
		if is_instance_valid(item):
			item.queue_free()

func _on_debug_drive_changed(drive_name: String, value: float):
	for p in active_pets:
		if is_instance_valid(p) and p.has_method("set_drive_value"):
			p.call("set_drive_value", drive_name, value)

func _on_debug_decay_toggled(decay_enabled: bool):
	for p in active_pets:
		if is_instance_valid(p) and p.has_method("set_decay_enabled"):
			p.call("set_decay_enabled", decay_enabled)

func _on_debug_decay_multiplier_changed(value: float):
	for p in active_pets:
		if is_instance_valid(p) and p.stats:
			p.stats.decay_multiplier = value

func is_over_trash_can(pos: Vector2) -> bool:
	if is_instance_valid(trash_can) and trash_can.has_method("is_point_inside"):
		return trash_can.call("is_point_inside", pos)
	return false

func _on_pet_returned_to_box(arg1, arg2 = null):
	var target_pet = arg2 if is_instance_valid(arg2) else (arg1 if (arg1 is Node and is_instance_valid(arg1)) else null)
	if target_pet:
		update_pet_persistent_file(target_pet)
		if active_pets.has(target_pet):
			active_pets.erase(target_pet)
		target_pet.queue_free()
	if is_instance_valid(dispenser_device):
		dispenser_device.call("populate_pet_roster", pet_roster)

func update_pet_persistent_file(pet):
	if not is_instance_valid(pet):
		return
	var pid = pet.pet_id
	if pid == "":
		return
	var file_path = "user://pets/" + pid + ".json"
	var f = File.new()
	var pet_dict = {}
	if f.file_exists(file_path):
		if f.open(file_path, File.READ) == OK:
			var res = JSON.parse(f.get_as_text())
			if res.error == OK and res.result is Dictionary:
				pet_dict = res.result
			f.close()
	
	if pet.has_method("get_save_dict"):
		var updated_data = pet.get_save_dict()
		for k in updated_data.keys():
			pet_dict[k] = updated_data[k]
	else:
		pet_dict["life_stage"] = pet.life_stage
		pet_dict["time_outside_dispenser_seconds"] = pet.time_outside_dispenser_seconds
		pet_dict["weight"] = pet.weight

	if f.open(file_path, File.WRITE) == OK:
		f.store_string(JSON.print(pet_dict, "  "))
		f.close()
	
	for i in range(pet_roster.size()):
		if pet_roster[i].get("pet_id", "") == pid:
			for k in pet_dict.keys():
				pet_roster[i][k] = pet_dict[k]
			break

func _on_viewport_size_changed():
	if is_mobile_platform():
		_apply_screen_stretch()
	if Settings.play_pen_mode or is_mobile_platform():
		OS.set_window_mouse_passthrough(PoolVector2Array())
		last_passthrough_polygon = PoolVector2Array()
	update_playpen_bg()
	call_deferred("_reposition_all_side_panels", false)

func euthanize_pet(pet_info: Dictionary):
	var pid = pet_info.get("pet_id", "")
	for target_pet in active_pets:
		if is_instance_valid(target_pet) and target_pet.pet_id == pid:
			target_pet.center_vel = Vector2(0, -2500.0)
			active_pets.erase(target_pet)
			get_tree().create_timer(1.2).connect("timeout", target_pet, "queue_free")
			break
			
	var file_path = "user://pets/" + pid + ".json"
	var dir = Directory.new()
	if dir.file_exists(file_path):
		dir.remove(file_path)
		
	load_pet_roster()

func save_active_pets():
	if not _startup_complete:
		return
	var pet_list = []
	for p in active_pets:
		if is_instance_valid(p):
			update_pet_persistent_file(p)
			var p_dict = {
				"pet_id": p.pet_id,
				"pet_name": p.pet_name,
				"pos_x": p.global_position.x,
				"pos_y": p.global_position.y,
				"hunger": p.stats.hunger if p.stats else 100.0,
				"energy": p.stats.energy if p.stats else 100.0,
				"boredom": p.stats.boredom if p.stats else 100.0,
				"affection": p.stats.affection if p.stats else 100.0,
				"curiosity": p.stats.curiosity if p.stats else 100.0,
				"agitation": p.stats.agitation if p.stats else 0.0,
				"wellness": p.stats.wellness if p.stats else 100.0,
				"toilet": p.stats.toilet if p.stats else 0.0,
				"life_stage": p.life_stage,
				"time_outside": p.time_outside_dispenser_seconds,
				"weight": p.weight,
				"bored_eater": p.bored_eater,
				"decay_modifiers": p.stats.decay_modifiers if p.stats else {}
			}
			pet_list.append(p_dict)
	
	var f = File.new()
	if f.open("user://active_pets.json", File.WRITE) == OK:
		f.store_string(JSON.print(pet_list, "  "))
		f.close()

	# Persist incubating eggs so closing the app never loses an egg
	var egg_list = []
	for egg in active_eggs:
		if is_instance_valid(egg) and egg.has_method("get_save_dict"):
			egg_list.append(egg.call("get_save_dict"))
	var fe = File.new()
	if fe.open("user://active_eggs.json", File.WRITE) == OK:
		fe.store_string(JSON.print(egg_list, "  "))
		fe.close()

func restore_active_pets():
	# Restore incubating eggs first
	var fe = File.new()
	if fe.file_exists("user://active_eggs.json"):
		if fe.open("user://active_eggs.json", File.READ) == OK:
			var etext = fe.get_as_text()
			fe.close()
			var eres = JSON.parse(etext)
			if eres.error == OK and eres.result is Array:
				for e_dict in eres.result:
					if e_dict is Dictionary and e_dict.has("pet_data"):
						var epos = Vector2(float(e_dict.get("pos_x", 300.0)), float(e_dict.get("pos_y", 250.0)))
						var eprog = float(e_dict.get("incubation_progress", 0.0))
						var egg = spawn_egg(e_dict["pet_data"], epos, eprog)
						egg.velocity = Vector2.ZERO

	var f = File.new()
	if not f.file_exists("user://active_pets.json"):
		return
	if f.open("user://active_pets.json", File.READ) == OK:
		var text = f.get_as_text()
		f.close()
		var res = JSON.parse(text)
		if res.error == OK and res.result is Array:
			for p_dict in res.result:
				var pid = p_dict.get("pet_id", "")
				var roster_entry = null
				for entry in pet_roster:
					if entry.get("pet_id", "") == pid:
						roster_entry = entry
						break
				if roster_entry != null:
					summon_pet(roster_entry)
					for p in active_pets:
						if is_instance_valid(p) and p.pet_id == pid:
							if p_dict.has("pos_x") and p_dict.has("pos_y"):
								p.global_position = Vector2(p_dict["pos_x"], p_dict["pos_y"])
							if p.stats:
								p.stats.hunger = p_dict.get("hunger", 100.0)
								p.stats.energy = p_dict.get("energy", 100.0)
								p.stats.boredom = p_dict.get("boredom", 100.0)
								p.stats.affection = p_dict.get("affection", 100.0)
								p.stats.curiosity = p_dict.get("curiosity", 100.0)
								p.stats.agitation = p_dict.get("agitation", 0.0)
								p.stats.wellness = p_dict.get("wellness", 100.0)
								p.stats.toilet = p_dict.get("toilet", 0.0)
								if p_dict.has("decay_modifiers"):
									p.stats.decay_modifiers = p_dict["decay_modifiers"]
							p.life_stage = p_dict.get("life_stage", "adult")
							p.time_outside_dispenser_seconds = p_dict.get("time_outside", 0.0)
							p.weight = p_dict.get("weight", 1.0)
							p.bored_eater = p_dict.get("bored_eater", false)
							p.transition_scale = 1.0
							if p.has_method("_change_state"):
								p.call("_change_state", 0) # State.IDLE

							
							# Reset soft body points and trailing segments to full 1.0 scale
							for pt_i in range(p.point_positions.size()):
								p.point_positions[pt_i] = p.global_position + (p.target_relative_offsets[pt_i] if pt_i < p.target_relative_offsets.size() else Vector2.ZERO)
							for seg_i in range(p.segment_positions.size()):
								p.segment_positions[seg_i] = p.global_position + Vector2.LEFT * (seg_i * p.active_breed.segment_spacing)
