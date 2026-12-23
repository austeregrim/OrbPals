extends CanvasLayer

signal splash_finished

onready var logo = $Logo

func _ready():
	_update_layout()
	if get_viewport():
		get_viewport().connect("size_changed", self, "_update_layout")

	# Wait 2 frames so Android launcher splash clears and STRETCH_MODE_2D settles
	yield(get_tree(), "idle_frame")
	yield(get_tree(), "idle_frame")
	_update_layout()

	if AudioManager and AudioManager.has_method("play_splash_jingle"):
		AudioManager.play_splash_jingle()

	if is_instance_valid(logo):
		logo.connect("animation_finished", self, "_on_logo_animation_finished")
		logo.play()
	else:
		emit_signal("splash_finished")
		queue_free()

func _update_layout():
	if not is_instance_valid(logo):
		return
	var vp = get_viewport()
	if not vp:
		return
	# Use get_visible_rect().size (logical stretched coords), NOT vp.size (raw physical pixels!)
	var vp_size = vp.get_visible_rect().size
	if vp_size.x <= 0 or vp_size.y <= 0:
		return

	var center_vp = vp_size * 0.5
	var target_screen_vp_w = vp_size.x

	if not (Settings.play_pen_mode or OS.get_name() == "Android"):
		var screen_idx = OS.current_screen
		if Settings.screen_index != -1:
			screen_idx = int(clamp(Settings.screen_index, 0, max(0, OS.get_screen_count() - 1)))
		var screen_pos = OS.get_screen_position(screen_idx)
		var screen_size = OS.get_screen_size(screen_idx)
		var win_size = OS.window_size
		if win_size.x > 0 and win_size.y > 0:
			var ratio = Vector2(vp_size.x / win_size.x, vp_size.y / win_size.y)
			var local_px = (screen_pos + screen_size * 0.5) - OS.window_position
			center_vp = Vector2(local_px.x * ratio.x, local_px.y * ratio.y)
			target_screen_vp_w = screen_size.x * ratio.x

	var desired_width = min(target_screen_vp_w * 0.84, 720.0)
	var logo_scale = clamp(desired_width / 500.0, 0.45, 1.25)
	logo.scale = Vector2(logo_scale, logo_scale)
	# Baseline is y = 0 and letter centers sit around y = -48
	logo.position = center_vp + Vector2(0.0, 48.0 * logo_scale)

func _on_logo_animation_finished():
	emit_signal("splash_finished")
	queue_free()
