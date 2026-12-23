extends Control

signal settings_applied
signal tab_clicked(tab_id)
signal debug_unlocked

onready var play_pen_row = $Panel/Margin/VBox/PlayPenRow
onready var play_pen_check = $Panel/Margin/VBox/PlayPenRow/PlayPenCheck

onready var screen_row = $Panel/Margin/VBox/ScreenRow
onready var screen_dropdown = $Panel/Margin/VBox/ScreenRow/ScreenDropdown

onready var fps_dropdown = $Panel/Margin/VBox/FpsRow/FpsDropdown

onready var window_detection_row = $Panel/Margin/VBox/WindowObstaclesRow
onready var window_detection_check = $Panel/Margin/VBox/WindowObstaclesRow/WindowObstaclesCheck

onready var old_age_death_row = $Panel/Margin/VBox/OldAgeDeathRow
onready var old_age_death_check = $Panel/Margin/VBox/OldAgeDeathRow/OldAgeDeathCheck

onready var theme_color_picker = $Panel/Margin/VBox/ThemeColorRow/ThemeColorPicker

onready var save_btn = $Panel/Margin/VBox/BtnRow/SaveBtn
onready var cancel_btn = $Panel/Margin/VBox/BtnRow/CancelBtn
onready var tab_ear = $PanelTabEar

var fps_values = [30, 60, 90, 120, 0] # 0 represents unlimited

var is_undocked = false
var is_dragging = false
var drag_offset = Vector2.ZERO
var title_tap_count = 0
onready var vbox = $Panel/Margin/VBox
var undock_btn = null

var master_slider: HSlider = null
var sfx_slider: HSlider = null
var music_slider: HSlider = null
var pet_drawers_check: CheckBox = null
var desktop_quiet_check: CheckBox = null
var ui_scale_row: HBoxContainer = null
var ui_scale_dropdown: OptionButton = null
var ui_scale_values = ["auto", "100%", "125%", "150%", "175%", "200%"]
var ui_scale_labels = ["Auto", "100%", "125%", "150%", "175%", "200%"]
var cozy_night_dropdown: OptionButton = null
var cozy_night_values = ["auto", "on", "off"]
var cozy_night_labels = ["Auto (8PM-6AM)", "Always On", "Off"]

func _ready():
	_ensure_scroll_container()
	_setup_drawer_toggle_ui()
	_setup_quiet_and_scale_ui()
	save_btn.connect("pressed", self, "_on_save_pressed")
	cancel_btn.connect("pressed", self, "_on_cancel_pressed")
	
	if theme_color_picker:
		theme_color_picker.connect("color_changed", self, "_on_theme_color_changed")
	
	$Panel.mouse_filter = Control.MOUSE_FILTER_PASS

	_setup_audio_sliders()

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
		tab_ear.tab_id = "settings"
		tab_ear.icon_text = "SETT"
		tab_ear.connect("tab_clicked", self, "_on_tab_ear_clicked")

	setup_ui()

func _setup_audio_sliders():
	if not vbox:
		return
	if vbox.has_node("AudioSection"):
		return
		
	var section = VBoxContainer.new()
	section.name = "AudioSection"
	
	var lbl = Label.new()
	lbl.text = "AUDIO VOLUME"
	section.add_child(lbl)
	
	# Master
	var m_row = HBoxContainer.new()
	var m_lbl = Label.new()
	m_lbl.text = "Master:"
	m_lbl.rect_min_size.x = 60
	m_row.add_child(m_lbl)
	master_slider = HSlider.new()
	master_slider.min_value = 0.0
	master_slider.max_value = 1.0
	master_slider.step = 0.05
	master_slider.size_flags_horizontal = SIZE_EXPAND_FILL
	m_row.add_child(master_slider)
	section.add_child(m_row)

	# SFX
	var s_row = HBoxContainer.new()
	var s_lbl = Label.new()
	s_lbl.text = "SFX:"
	s_lbl.rect_min_size.x = 60
	s_row.add_child(s_lbl)
	sfx_slider = HSlider.new()
	sfx_slider.min_value = 0.0
	sfx_slider.max_value = 1.0
	sfx_slider.step = 0.05
	sfx_slider.size_flags_horizontal = SIZE_EXPAND_FILL
	s_row.add_child(sfx_slider)
	section.add_child(s_row)

	# Music
	var mu_row = HBoxContainer.new()
	var mu_lbl = Label.new()
	mu_lbl.text = "Music:"
	mu_lbl.rect_min_size.x = 60
	mu_row.add_child(mu_lbl)
	music_slider = HSlider.new()
	music_slider.min_value = 0.0
	music_slider.max_value = 1.0
	music_slider.step = 0.05
	music_slider.size_flags_horizontal = SIZE_EXPAND_FILL
	mu_row.add_child(music_slider)
	section.add_child(mu_row)

	vbox.add_child(section)
	if vbox.has_node("BtnRow"):
		vbox.move_child(section, vbox.get_node("BtnRow").get_index())

func _setup_drawer_toggle_ui():
	if not vbox:
		return
	if vbox.has_node("PetDrawersRow"):
		return
	var row = HBoxContainer.new()
	row.name = "PetDrawersRow"
	row.rect_min_size = Vector2(0, 32)
	
	var lbl = Label.new()
	lbl.text = "Pets Can Open Drawers:"
	lbl.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(lbl)
	
	pet_drawers_check = CheckBox.new()
	pet_drawers_check.name = "PetDrawersCheck"
	pet_drawers_check.text = "Enable"
	row.add_child(pet_drawers_check)
	
	vbox.add_child(row)
	if vbox.has_node("BtnRow"):
		vbox.move_child(row, vbox.get_node("BtnRow").get_index())

func _setup_quiet_and_scale_ui():
	if not vbox:
		return
	if not vbox.has_node("DesktopQuietRow"):
		var q_row = HBoxContainer.new()
		q_row.name = "DesktopQuietRow"
		q_row.rect_min_size = Vector2(0, 32)
		var q_lbl = Label.new()
		q_lbl.text = "Desktop Quiet Mode:"
		q_lbl.hint_tooltip = "Mute unsolicited chirps & cursor nudge"
		q_lbl.size_flags_horizontal = SIZE_EXPAND_FILL
		q_row.add_child(q_lbl)
		desktop_quiet_check = CheckBox.new()
		desktop_quiet_check.name = "DesktopQuietCheck"
		desktop_quiet_check.text = "Mute chirps"
		desktop_quiet_check.hint_tooltip = "Mute unsolicited chirps & cursor nudge"
		q_row.add_child(desktop_quiet_check)
		vbox.add_child(q_row)
		if vbox.has_node("BtnRow"):
			vbox.move_child(q_row, vbox.get_node("BtnRow").get_index())

	if not vbox.has_node("UiScaleRow"):
		ui_scale_row = HBoxContainer.new()
		ui_scale_row.name = "UiScaleRow"
		ui_scale_row.rect_min_size = Vector2(0, 32)
		var s_lbl = Label.new()
		s_lbl.text = "UI Scale (Desktop):"
		s_lbl.rect_min_size = Vector2(140, 0)
		ui_scale_row.add_child(s_lbl)
		ui_scale_dropdown = OptionButton.new()
		ui_scale_dropdown.name = "UiScaleDropdown"
		ui_scale_dropdown.size_flags_horizontal = SIZE_EXPAND_FILL
		for label in ui_scale_labels:
			ui_scale_dropdown.add_item(label)
		ui_scale_row.add_child(ui_scale_dropdown)
		vbox.add_child(ui_scale_row)
		if vbox.has_node("BtnRow"):
			vbox.move_child(ui_scale_row, vbox.get_node("BtnRow").get_index())

	if not vbox.has_node("CozyNightRow"):
		var n_row = HBoxContainer.new()
		n_row.name = "CozyNightRow"
		n_row.rect_min_size = Vector2(0, 32)
		var n_lbl = Label.new()
		n_lbl.text = "Cozy Night Mood:"
		n_lbl.rect_min_size = Vector2(140, 0)
		n_row.add_child(n_lbl)
		cozy_night_dropdown = OptionButton.new()
		cozy_night_dropdown.name = "CozyNightDropdown"
		cozy_night_dropdown.size_flags_horizontal = SIZE_EXPAND_FILL
		for label in cozy_night_labels:
			cozy_night_dropdown.add_item(label)
		n_row.add_child(cozy_night_dropdown)
		vbox.add_child(n_row)
		if vbox.has_node("BtnRow"):
			vbox.move_child(n_row, vbox.get_node("BtnRow").get_index())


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

func _on_titlebar_gui_input(event):
	if event is InputEventMouseButton and event.button_index == BUTTON_LEFT:
		if event.pressed:
			title_tap_count += 1
			if title_tap_count >= 5:
				title_tap_count = 0
				Settings.debug_unlocked = true
				Settings.save_settings()
				emit_signal("debug_unlocked")
				var main = get_parent()
				if main and main.has_method("_on_debug_unlocked"):
					main.call("_on_debug_unlocked")
			if is_undocked:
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
	setup_ui()
	visible = true
	var vp_size = get_viewport_rect().size
	$Panel.rect_global_position = (vp_size - $Panel.rect_size) / 2.0
	raise()

func setup_ui():
	var is_mobile = OS.get_name() == "Android" or OS.has_feature("mobile")
	
	# Mobile vs Desktop option filtering
	if play_pen_row:
		play_pen_row.visible = not is_mobile
	if screen_row:
		screen_row.visible = not is_mobile
	if window_detection_row:
		window_detection_row.visible = not is_mobile
	if ui_scale_row:
		ui_scale_row.visible = not is_mobile
		
	# 1. Play Pen Check
	play_pen_check.pressed = Settings.play_pen_mode
	
	# 2. Screen Dropdown
	screen_dropdown.clear()
	screen_dropdown.add_item("All Screens")
	var screen_count = OS.get_screen_count()
	for i in range(screen_count):
		screen_dropdown.add_item("Screen %d" % i)
	
	# Select correct index (Settings.screen_index + 1 because -1 is at index 0)
	screen_dropdown.selected = Settings.screen_index + 1
	
	# 3. FPS Dropdown
	fps_dropdown.clear()
	fps_dropdown.add_item("30 FPS")
	fps_dropdown.add_item("60 FPS")
	fps_dropdown.add_item("90 FPS")
	fps_dropdown.add_item("120 FPS")
	fps_dropdown.add_item("Unlimited")
	
	var fps_idx = fps_values.find(Settings.target_fps)
	if fps_idx != -1:
		fps_dropdown.selected = fps_idx
	else:
		fps_dropdown.selected = 1 # Default to 60 FPS
		
	# 4. Window Obstacles Check
	window_detection_check.pressed = Settings.window_detection
	
	# 5. Old Age Death Check
	if old_age_death_check:
		old_age_death_check.pressed = Settings.pet_mortality_enabled
		
	# 6. Theme Color
	if theme_color_picker:
		theme_color_picker.color = Settings.theme_color
		
	# 7. Audio Sliders
	if master_slider:
		master_slider.value = Settings.master_volume
	if sfx_slider:
		sfx_slider.value = Settings.sfx_volume
	if music_slider:
		music_slider.value = Settings.music_volume
		
	# 8. Pet Drawers Check
	if pet_drawers_check:
		pet_drawers_check.pressed = Settings.pets_can_open_drawers

	# 9. Desktop Quiet Mode
	if desktop_quiet_check:
		desktop_quiet_check.pressed = Settings.desktop_quiet_mode

	# 10. UI Scale (Desktop)
	if ui_scale_dropdown:
		var scale_idx = ui_scale_values.find(Settings.ui_scale_mode)
		ui_scale_dropdown.selected = scale_idx if scale_idx != -1 else 0

	# 11. Cozy Night Mood
	if cozy_night_dropdown:
		var n_idx = cozy_night_values.find(Settings.cozy_night_mode)
		cozy_night_dropdown.selected = n_idx if n_idx != -1 else 0

func _on_theme_color_changed(color: Color):
	Settings.theme_color = color
	Settings.emit_signal("theme_color_changed", color)

func _on_save_pressed():
	if AudioManager:
		AudioManager.play_button_beep()
	# Update Settings values
	Settings.play_pen_mode = play_pen_check.pressed
	Settings.screen_index = screen_dropdown.selected - 1
	
	var fps_idx = fps_dropdown.selected
	if fps_idx >= 0 and fps_idx < fps_values.size():
		Settings.target_fps = fps_values[fps_idx]
		
	Settings.window_detection = window_detection_check.pressed
	if old_age_death_check:
		Settings.pet_mortality_enabled = old_age_death_check.pressed
	if pet_drawers_check:
		Settings.pets_can_open_drawers = pet_drawers_check.pressed
	if desktop_quiet_check:
		Settings.desktop_quiet_mode = desktop_quiet_check.pressed
	if ui_scale_dropdown:
		var s_idx = ui_scale_dropdown.selected
		if s_idx >= 0 and s_idx < ui_scale_values.size():
			Settings.ui_scale_mode = ui_scale_values[s_idx]
	if cozy_night_dropdown:
		var n_idx = cozy_night_dropdown.selected
		if n_idx >= 0 and n_idx < cozy_night_values.size():
			Settings.cozy_night_mode = cozy_night_values[n_idx]
		
	if master_slider:
		Settings.master_volume = master_slider.value
		if AudioManager: AudioManager.set_master_volume(master_slider.value)
	if sfx_slider:
		Settings.sfx_volume = sfx_slider.value
		if AudioManager: AudioManager.set_sfx_volume(sfx_slider.value)
	if music_slider:
		Settings.music_volume = music_slider.value
		if AudioManager: AudioManager.set_music_volume(music_slider.value)
	
	# Save to disk
	Settings.save_settings()
	
	# Apply immediately
	emit_signal("settings_applied")
	_close_panel()

func _on_cancel_pressed():
	_close_panel()

func _close_panel():
	var main = get_parent()
	if main and main.has_method("toggle_drawer_panel"):
		main.call("toggle_drawer_panel", "settings")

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
