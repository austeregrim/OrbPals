extends Node

const VERSION = "1.2.0"


var play_pen_mode: bool = false
var screen_index: int = -1 # -1 = All Screens
var target_fps: int = 60
var window_detection: bool = true
var theme_color: Color = Color.white

signal theme_color_changed(new_color)

# Pet Aging & Mortality Settings
var pet_aging_enabled: bool = true
var pet_mortality_enabled: bool = false
var pets_can_open_drawers: bool = true
var desktop_quiet_mode: bool = false
var ui_scale_mode: String = "auto" # "auto", "100%", "125%", "150%", "175%", "200%"
var cozy_night_mode: String = "auto" # "auto", "on", "off"
var decay_rate_scale: float = 1.0
var debug_unlocked: bool = false

var master_volume: float = 0.8
var sfx_volume: float = 0.8
var music_volume: float = 0.8

const SAVE_PATH = "user://settings.cfg"

func _ready():
	load_settings()

func load_settings():
	debug_unlocked = false # Always start hidden on application launch
	var config = ConfigFile.new()
	var err = config.load(SAVE_PATH)
	if err == OK:
		play_pen_mode = config.get_value("settings", "play_pen_mode", false)
		screen_index = config.get_value("settings", "screen_index", -1)
		target_fps = config.get_value("settings", "target_fps", 60)
		window_detection = config.get_value("settings", "window_detection", true)
		pet_aging_enabled = config.get_value("settings", "pet_aging_enabled", true)
		pet_mortality_enabled = config.get_value("settings", "pet_mortality_enabled", false)
		pets_can_open_drawers = config.get_value("settings", "pets_can_open_drawers", true)
		desktop_quiet_mode = config.get_value("settings", "desktop_quiet_mode", false)
		ui_scale_mode = config.get_value("settings", "ui_scale_mode", "auto")
		cozy_night_mode = config.get_value("settings", "cozy_night_mode", "auto")
		decay_rate_scale = config.get_value("settings", "decay_rate_scale", 1.0)
		master_volume = config.get_value("settings", "master_volume", 0.8)
		sfx_volume = config.get_value("settings", "sfx_volume", 0.8)
		music_volume = config.get_value("settings", "music_volume", 0.8)
		theme_color = Color(config.get_value("settings", "theme_color", "ffffff"))
	else:
		save_settings()

func save_settings():
	var config = ConfigFile.new()
	config.set_value("settings", "play_pen_mode", play_pen_mode)
	config.set_value("settings", "screen_index", screen_index)
	config.set_value("settings", "target_fps", target_fps)
	config.set_value("settings", "window_detection", window_detection)
	config.set_value("settings", "pet_aging_enabled", pet_aging_enabled)
	config.set_value("settings", "pet_mortality_enabled", pet_mortality_enabled)
	config.set_value("settings", "pets_can_open_drawers", pets_can_open_drawers)
	config.set_value("settings", "desktop_quiet_mode", desktop_quiet_mode)
	config.set_value("settings", "ui_scale_mode", ui_scale_mode)
	config.set_value("settings", "cozy_night_mode", cozy_night_mode)
	config.set_value("settings", "decay_rate_scale", decay_rate_scale)
	config.set_value("settings", "master_volume", master_volume)
	config.set_value("settings", "sfx_volume", sfx_volume)
	config.set_value("settings", "music_volume", music_volume)
	config.set_value("settings", "theme_color", theme_color.to_html(false))
	config.set_value("settings", "debug_unlocked", false)

	var err = config.save(SAVE_PATH)
	if err != OK:
		print("Error saving settings: ", err)

func is_night_mood_active() -> bool:
	if cozy_night_mode == "on":
		return true
	if cozy_night_mode == "off":
		return false
	var h = int(OS.get_datetime().get("hour", 12))
	return (h >= 20 or h < 6)

func get_safe_theme_color(color: Color = theme_color) -> Color:
	var lum = color.r * 0.299 + color.g * 0.587 + color.b * 0.114
	var safe_c = color
	# 1. Too Dark Check (Luminance < 0.18): Boost minimum RGB so UI elements & boundaries remain visible
	if lum < 0.18:
		var boost = (0.18 - lum) / 0.18
		safe_c.r = max(safe_c.r, 0.22 + boost * 0.15)
		safe_c.g = max(safe_c.g, 0.22 + boost * 0.15)
		safe_c.b = max(safe_c.b, 0.28 + boost * 0.15)
	# 2. Too Bright Check (Luminance > 0.92): Cap max RGB slightly so controls don't blow out
	elif lum > 0.92:
		safe_c.r = min(safe_c.r, 0.88)
		safe_c.g = min(safe_c.g, 0.88)
		safe_c.b = min(safe_c.b, 0.88)
	return safe_c

