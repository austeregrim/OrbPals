extends Control

var pet_info: Dictionary = {}

func setup(info: Dictionary, size_px: float = 56.0):
	pet_info = info
	rect_min_size = Vector2(size_px, size_px)
	rect_size = Vector2(size_px, size_px)
	size_flags_horizontal = SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	update()

func _parse_color(key: String, default_hex: String) -> Color:
	if pet_info.has(key):
		var v = pet_info[key]
		if v is Color:
			return v
		if typeof(v) == TYPE_STRING and String(v) != "":
			return Color(String(v))
	return Color(default_hex)

func _draw():
	var w = rect_size.x if rect_size.x > 0 else 48.0
	var h = rect_size.y if rect_size.y > 0 else 48.0
	var center = Vector2(w * 0.5, h * 0.5)
	var badge_r = min(w, h) * 0.48

	var p_col = _parse_color("primary_color", "ab47bc")
	var g_col = _parse_color("glow_color", "d1c4e9")
	var pattern_type = String(pet_info.get("pattern_type", "solid"))
	var pattern_col = _parse_color("pattern_color", p_col.darkened(0.35).to_html())
	var wing_type = String(pet_info.get("wing_type", "none"))
	var wing_col = _parse_color("wing_color", "ffffff")
	var head_feature = String(pet_info.get("head_feature", "none"))
	var horn_col = _parse_color("horn_color", "ffffaa")
	var has_antennae = bool(pet_info.get("has_antennae", false))
	var antenna_col = _parse_color("antenna_color", "ffff00")
	var has_fur = bool(pet_info.get("has_fur", false))
	var fur_col = _parse_color("fur_color", p_col.lightened(0.2).to_html())
	var eye_type = String(pet_info.get("eye_type", "normal"))
	var pupil_shape = String(pet_info.get("pupil_shape", "round"))
	var has_cheeks = bool(pet_info.get("has_cheeks", true))
	var cheek_col = _parse_color("cheek_color", "f48fb1")
	var body_emblem = String(pet_info.get("body_emblem", "none"))
	var emblem_col = _parse_color("emblem_color", "ffe066")
	var stage = String(pet_info.get("life_stage", "adult")).to_lower()
	var is_baby = (stage == "infant" or stage == "hatchling")

	# Circular portrait backdrop
	draw_circle(center, badge_r, Color(0.12, 0.14, 0.22, 0.94))
	draw_arc(center, badge_r - 1.0, 0, PI * 2.0, 24, Color(g_col.r, g_col.g, g_col.b, 0.72), 2.0)

	var head_r = badge_r * (0.44 if is_baby else 0.56)
	var hc = center + Vector2(0, 2.0 if is_baby else 1.5)

	# Mini wings behind head
	if wing_type != "none" and wing_type != "":
		var lw = PoolVector2Array([
			hc + Vector2(-head_r * 0.55, -2.0),
			hc + Vector2(-head_r * 1.45, -head_r * 0.75),
			hc + Vector2(-head_r * 1.35, head_r * 0.4)
		])
		var rw = PoolVector2Array([
			hc + Vector2(head_r * 0.55, -2.0),
			hc + Vector2(head_r * 1.45, -head_r * 0.75),
			hc + Vector2(head_r * 1.35, head_r * 0.4)
		])
		draw_colored_polygon(lw, wing_col)
		draw_colored_polygon(rw, wing_col)

	# Mini fur tufts
	if has_fur:
		for i in range(10):
			var a = i * PI * 2.0 / 10.0
			var d = Vector2(cos(a), sin(a))
			draw_line(hc + d * (head_r * 0.9), hc + d * (head_r * 1.24), fur_col, 2.0)

	# Head circle & outline
	draw_circle(hc, head_r + 1.8, g_col)
	draw_circle(hc, head_r, p_col)

	# Pattern preview
	var pat_c = Color(pattern_col.r, pattern_col.g, pattern_col.b, 0.55)
	if pattern_type == "tiger_stripes":
		draw_line(hc + Vector2(-head_r * 0.65, -head_r * 0.35), hc + Vector2(head_r * 0.65, -head_r * 0.25), pat_c, 2.0)
	elif pattern_type == "leopard_spots":
		draw_circle(hc + Vector2(-head_r * 0.4, -head_r * 0.35), 2.2, pat_c)
		draw_circle(hc + Vector2(head_r * 0.4, -head_r * 0.3), 2.0, pat_c)
	elif pattern_type == "galaxy_swirl":
		draw_circle(hc + Vector2(-head_r * 0.4, -head_r * 0.4), 1.3, Color(1, 1, 1, 0.85))
		draw_circle(hc + Vector2(head_r * 0.45, -head_r * 0.25), 1.1, Color(1, 1, 1, 0.8))
	elif pattern_type == "belly_patch":
		draw_circle(hc + Vector2(0, head_r * 0.45), head_r * 0.4, pat_c)

	# Mini highlight
	draw_circle(hc + Vector2(-head_r * 0.3, -head_r * 0.35), head_r * 0.28, Color(1, 1, 1, 0.22))

	# Head feature
	if head_feature == "unicorn_horn":
		var horn = PoolVector2Array([
			hc + Vector2(-3.0, -head_r * 0.82),
			hc + Vector2(3.0, -head_r * 0.82),
			hc + Vector2(0.0, -head_r * 1.48)
		])
		draw_colored_polygon(horn, horn_col)
	elif head_feature == "ram_horns":
		draw_arc(hc + Vector2(-head_r * 0.62, -head_r * 0.65), 4.2, PI * 0.5, PI * 1.8, 7, horn_col, 2.2)
		draw_arc(hc + Vector2(head_r * 0.62, -head_r * 0.65), 4.2, -PI * 0.8, PI * 0.5, 7, horn_col, 2.2)
	elif head_feature == "dino_frill":
		draw_arc(hc + Vector2(0, -head_r * 0.65), head_r * 0.68, PI, PI * 2.0, 8, horn_col, 2.6)
	elif head_feature == "crown_spikes":
		var cr = PoolVector2Array([
			hc + Vector2(-6.0, -head_r * 0.72),
			hc + Vector2(-5.0, -head_r * 1.25),
			hc + Vector2(-2.0, -head_r * 0.92),
			hc + Vector2(0.0, -head_r * 1.38),
			hc + Vector2(2.0, -head_r * 0.92),
			hc + Vector2(5.0, -head_r * 1.25),
			hc + Vector2(6.0, -head_r * 0.72)
		])
		draw_colored_polygon(cr, horn_col)

	# Mini antennae
	if has_antennae:
		var al = hc + Vector2(-head_r * 0.35, -head_r * 0.85)
		var ar = hc + Vector2(head_r * 0.35, -head_r * 0.85)
		var tl = al + Vector2(-3.5, -6.5)
		var tr = ar + Vector2(3.5, -6.5)
		draw_line(al, tl, antenna_col, 1.8)
		draw_line(ar, tr, antenna_col, 1.8)
		draw_circle(tl, 2.2, antenna_col.lightened(0.25))
		draw_circle(tr, 2.2, antenna_col.lightened(0.25))

	# Eyes
	var eye_y = -head_r * 0.08
	if eye_type == "cyclops":
		var ec = hc + Vector2(0, eye_y)
		draw_circle(ec, head_r * 0.28, Color.white)
		_draw_mini_pupil(ec, head_r * 0.16, pupil_shape)
	else:
		var el = hc + Vector2(-head_r * 0.34, eye_y)
		var er = hc + Vector2(head_r * 0.34, eye_y)
		draw_circle(el, head_r * 0.21, Color.white)
		draw_circle(er, head_r * 0.21, Color.white)
		_draw_mini_pupil(el, head_r * 0.11, pupil_shape)
		_draw_mini_pupil(er, head_r * 0.11, pupil_shape)

	# Rosy cheeks
	if has_cheeks:
		var cc = Color(cheek_col.r, cheek_col.g, cheek_col.b, 0.75)
		draw_circle(hc + Vector2(-head_r * 0.48, head_r * 0.25), 2.5, cc)
		draw_circle(hc + Vector2(head_r * 0.48, head_r * 0.25), 2.5, cc)

	# Tiny smile
	draw_arc(hc + Vector2(0, head_r * 0.22), head_r * 0.2, PI * 0.18, PI * 0.82, 6, Color.black, 1.6)

	# Rare emblem indicator pip on bottom-right rim of badge
	if body_emblem != "none" and body_emblem != "":
		var ep = center + Vector2(badge_r * 0.68, badge_r * 0.68)
		draw_circle(ep, 6.2, Color(0.10, 0.12, 0.18, 0.95))
		draw_circle(ep, 4.2, emblem_col)

func _draw_mini_pupil(pos: Vector2, r: float, pupil_shape: String):
	if pupil_shape == "cat_eye":
		draw_line(pos + Vector2(0, -r * 1.1), pos + Vector2(0, r * 1.1), Color.black, 1.8)
	elif pupil_shape == "lizard_eye":
		draw_line(pos + Vector2(-r * 1.1, 0), pos + Vector2(r * 1.1, 0), Color.black, 1.8)
	else:
		draw_circle(pos, max(1.6, r), Color.black)
