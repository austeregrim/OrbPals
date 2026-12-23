extends Control

signal tab_selected(tab_id)

const DOCK_BASE_HEIGHT = 76.0
const BUTTON_MIN_SIZE = Vector2(64, 60)

var tab_order = ["dispenser", "needs", "genetics", "inventory", "settings", "debug"]
var tab_labels = {
	"dispenser": "DISP",
	"needs": "NEED",
	"genetics": "GENE",
	"inventory": "INVT",
	"settings": "SETT",
	"debug": "DBUG"
}
var tab_tooltips = {
	"dispenser": "Care & Pet Dispenser",
	"needs": "Pet Needs & Stats",
	"genetics": "Hatchery & Genetics",
	"inventory": "Inventory & Items",
	"settings": "Settings",
	"debug": "Debug Controls"
}

var bg_panel: Panel = null
var hbox: HBoxContainer = null
var buttons: Dictionary = {}
var icons: Dictionary = {}
var open_tabs_state: Dictionary = {}
var show_debug: bool = false

func _ready():
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()
	if Settings.has_signal("theme_color_changed"):
		if not Settings.is_connected("theme_color_changed", self, "_on_theme_color_changed"):
			Settings.connect("theme_color_changed", self, "_on_theme_color_changed")
	_on_theme_color_changed(Settings.theme_color)
	set_debug_visible(Settings.debug_unlocked)

func _build_ui():
	bg_panel = Panel.new()
	bg_panel.name = "DockBg"
	bg_panel.anchor_right = 1.0
	bg_panel.anchor_bottom = 1.0
	bg_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bg_panel)

	var margin = MarginContainer.new()
	margin.name = "Margin"
	margin.anchor_right = 1.0
	margin.anchor_bottom = 1.0
	margin.add_constant_override("margin_left", 8)
	margin.add_constant_override("margin_right", 8)
	margin.add_constant_override("margin_top", 6)
	margin.add_constant_override("margin_bottom", 6)
	bg_panel.add_child(margin)

	hbox = HBoxContainer.new()
	hbox.name = "ButtonsHBox"
	hbox.alignment = BoxContainer.ALIGN_CENTER
	hbox.size_flags_horizontal = SIZE_EXPAND_FILL
	hbox.size_flags_vertical = SIZE_EXPAND_FILL
	hbox.add_constant_override("separation", 6)
	margin.add_child(hbox)

	for tab_id in tab_order:
		var btn = Button.new()
		btn.name = "DockBtn_" + tab_id
		btn.rect_min_size = BUTTON_MIN_SIZE
		btn.size_flags_horizontal = SIZE_EXPAND_FILL
		btn.size_flags_vertical = SIZE_EXPAND_FILL
		btn.hint_tooltip = tab_tooltips.get(tab_id, tab_id.capitalize())
		btn.focus_mode = Control.FOCUS_NONE
		btn.connect("pressed", self, "_on_tab_pressed", [tab_id])

		var tex_path = "res://assets/%s_icon.png" % tab_id
		if ResourceLoader.exists(tex_path):
			var tex = load(tex_path)
			var icon_rect = TextureRect.new()
			icon_rect.name = "Icon"
			icon_rect.texture = tex
			icon_rect.expand = true
			icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			icon_rect.anchor_right = 1.0
			icon_rect.anchor_bottom = 1.0
			icon_rect.margin_left = 10
			icon_rect.margin_top = 8
			icon_rect.margin_right = -10
			icon_rect.margin_bottom = -8
			btn.add_child(icon_rect)
			btn.text = ""
			icons[tab_id] = icon_rect
		else:
			btn.text = tab_labels.get(tab_id, tab_id.left(4).to_upper())

		hbox.add_child(btn)
		buttons[tab_id] = btn

func _on_tab_pressed(tab_id: String):
	if AudioManager:
		AudioManager.play_button_beep()
	emit_signal("tab_selected", tab_id)

func set_debug_visible(vis: bool):
	show_debug = vis
	if buttons.has("debug") and is_instance_valid(buttons["debug"]):
		buttons["debug"].visible = vis

func set_active_tabs(open_tabs_dict: Dictionary):
	open_tabs_state = open_tabs_dict.duplicate()
	_refresh_button_styles()

func get_dock_height() -> float:
	return DOCK_BASE_HEIGHT

func layout_for_viewport(vp_size: Vector2, safe_bottom: float = 0.0):
	var dock_h = DOCK_BASE_HEIGHT
	var margin_x = 8.0
	var target_w = max(240.0, vp_size.x - margin_x * 2.0)
	rect_size = Vector2(target_w, dock_h)
	rect_global_position = Vector2(margin_x, vp_size.y - dock_h - safe_bottom - 6.0)

func _on_theme_color_changed(_color: Color):
	_refresh_button_styles()

func _refresh_button_styles():
	var safe_color = Settings.theme_color
	if Settings.has_method("get_safe_theme_color"):
		safe_color = Settings.call("get_safe_theme_color", Settings.theme_color)

	var bg_col = safe_color.darkened(0.82)
	bg_col.r = max(bg_col.r, 0.08)
	bg_col.g = max(bg_col.g, 0.08)
	bg_col.b = max(bg_col.b, 0.12)
	bg_col.a = 0.94

	var border_col = safe_color
	var b_lum = border_col.r * 0.299 + border_col.g * 0.587 + border_col.b * 0.114
	if b_lum < 0.30:
		border_col = border_col.lightened(0.35)

	if bg_panel:
		var panel_style = StyleBoxFlat.new()
		panel_style.bg_color = bg_col
		panel_style.set_corner_radius_all(18)
		panel_style.border_width_left = 2
		panel_style.border_width_top = 2
		panel_style.border_width_right = 2
		panel_style.border_width_bottom = 2
		panel_style.border_color = border_col
		panel_style.shadow_color = Color(0, 0, 0, 0.35)
		panel_style.shadow_size = 6
		bg_panel.add_stylebox_override("panel", panel_style)

	var lum = safe_color.r * 0.299 + safe_color.g * 0.587 + safe_color.b * 0.114
	var active_icon_col = Color.white if lum < 0.55 else safe_color.darkened(0.70)
	var inactive_icon_col = Color(0.88, 0.90, 0.96, 0.92)

	for tab_id in buttons.keys():
		var btn = buttons[tab_id]
		if not is_instance_valid(btn):
			continue
		var is_active = open_tabs_state.get(tab_id, false)

		var normal_style = StyleBoxFlat.new()
		normal_style.set_corner_radius_all(12)
		if is_active:
			normal_style.bg_color = safe_color
			normal_style.border_width_left = 2
			normal_style.border_width_top = 2
			normal_style.border_width_right = 2
			normal_style.border_width_bottom = 2
			normal_style.border_color = Color(1.0, 1.0, 1.0, 0.9)
		else:
			normal_style.bg_color = Color(1.0, 1.0, 1.0, 0.08)
			normal_style.border_width_left = 1
			normal_style.border_width_top = 1
			normal_style.border_width_right = 1
			normal_style.border_width_bottom = 1
			normal_style.border_color = Color(1.0, 1.0, 1.0, 0.16)

		var pressed_style = normal_style.duplicate()
		pressed_style.bg_color = safe_color.lightened(0.15) if is_active else Color(1.0, 1.0, 1.0, 0.18)

		btn.add_stylebox_override("normal", normal_style)
		btn.add_stylebox_override("hover", normal_style)
		btn.add_stylebox_override("pressed", pressed_style)
		btn.add_stylebox_override("focus", normal_style)

		if icons.has(tab_id) and is_instance_valid(icons[tab_id]):
			icons[tab_id].modulate = active_icon_col if is_active else inactive_icon_col
		else:
			btn.add_color_override("font_color", active_icon_col if is_active else inactive_icon_col)
