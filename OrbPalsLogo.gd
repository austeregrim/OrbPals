extends Node2D

signal animation_finished

export(bool) var icon_only: bool = false
export(float) var total_duration: float = 1.4

var elapsed: float = 0.0
var is_playing: bool = false
var static_mode: bool = false

var _letters: Array = []
var _sparkles: Array = []

func _ready():
	_build_letters()
	_build_sparkles()
	update()

func play():
	if _letters.empty():
		_build_letters()
	if _sparkles.empty():
		_build_sparkles()
	elapsed = 0.0
	is_playing = true
	static_mode = false
	update()

func set_static_pose():
	if _letters.empty():
		_build_letters()
	if _sparkles.empty():
		_build_sparkles()
	elapsed = 0.56
	is_playing = false
	static_mode = true
	update()

func _process(delta):
	if not is_playing:
		return
	# Clamp delta so Android cold-start frame spikes never skip past the animation
	var safe_delta = min(delta, 0.05)
	elapsed += safe_delta
	if elapsed >= total_duration:
		elapsed = total_duration
		is_playing = false
		update()
		emit_signal("animation_finished")
		return
	update()

func _build_letters():
	_letters.clear()

	# Hero "O" (Grubby purple #ab47bc) - plush scalloped pom-pom orb
	var o_puffs = [Vector3(0, -48, 39)]
	for i in range(14):
		var ang = (float(i) / 14.0) * TAU
		o_puffs.append(Vector3(cos(ang) * 34.0, -48.0 + sin(ang) * 34.0, 14.5))

	# "r" (Slinky cyan #26c6da)
	var r_puffs = [
		Vector3(-12, -10, 12.2),
		Vector3(-12, -25, 11.8),
		Vector3(-12, -40, 11.8),
		Vector3(-11, -55, 12.2),
		Vector3(1, -60, 11.8),
		Vector3(14, -55, 11.6),
		Vector3(21, -46, 10.6)
	]

	# "b" (Glub green #66bb6a) with clear open counter hole
	var b_puffs = [
		Vector3(-21, -10, 11.8),
		Vector3(-21, -28, 11.4),
		Vector3(-21, -46, 11.4),
		Vector3(-21, -64, 11.4),
		Vector3(-21, -82, 12.0),
		Vector3(-6, -57, 10.8),
		Vector3(10, -51, 11.0),
		Vector3(18, -34, 11.2),
		Vector3(11, -16, 11.0),
		Vector3(-5, -9, 10.8)
	]

	# "P" (Gonzo hot pink #ff4081) with clear open counter hole
	var p_puffs = [
		Vector3(-21, -10, 12.0),
		Vector3(-21, -28, 11.6),
		Vector3(-21, -48, 11.6),
		Vector3(-21, -68, 11.6),
		Vector3(-21, -86, 12.2),
		Vector3(-3, -88, 11.4),
		Vector3(15, -81, 11.6),
		Vector3(22, -66, 11.8),
		Vector3(14, -52, 11.4),
		Vector3(-3, -48, 10.8)
	]

	# "a" (Sunny yellow #ffca28) single-story rounded bowl with open counter
	var a_puffs = [
		Vector3(17, -9, 11.5),
		Vector3(17, -26, 11.2),
		Vector3(17, -44, 11.2),
		Vector3(13, -57, 10.8),
		Vector3(-2, -60, 11.0),
		Vector3(-16, -51, 11.2),
		Vector3(-21, -34, 11.2),
		Vector3(-14, -15, 11.0),
		Vector3(1, -9, 10.8)
	]

	# "l" (Sky blue #29b6f6) tall stem with friendly curved foot
	var l_puffs = [
		Vector3(-3, -84, 12.0),
		Vector3(-3, -66, 11.5),
		Vector3(-3, -48, 11.5),
		Vector3(-3, -30, 11.5),
		Vector3(-2, -13, 11.8),
		Vector3(11, -9, 10.4)
	]

	# "s" (Coral orange #ff7043) chunky bubbly S-curve
	var s_puffs = [
		Vector3(15, -53, 10.8),
		Vector3(1, -60, 11.2),
		Vector3(-13, -54, 11.0),
		Vector3(-14, -41, 10.6),
		Vector3(-1, -34, 10.6),
		Vector3(14, -28, 10.8),
		Vector3(16, -15, 11.2),
		Vector3(3, -8, 11.2),
		Vector3(-13, -11, 10.8)
	]

	var defs = [
		{"char": "O", "base_color": Color("ab47bc"), "x": -178.0, "rest_y": 0.0, "rest_rot": -0.04, "shadow_rx": 38.0, "puffs": o_puffs, "is_orb_hero": true},
		{"char": "r", "base_color": Color("26c6da"), "x": -100.0, "rest_y": 0.0, "rest_rot": 0.03,  "shadow_rx": 20.0, "puffs": r_puffs, "is_orb_hero": false},
		{"char": "b", "base_color": Color("66bb6a"), "x": -34.0,  "rest_y": 0.0, "rest_rot": -0.02, "shadow_rx": 25.0, "puffs": b_puffs, "is_orb_hero": false},
		{"char": "P", "base_color": Color("ff4081"), "x": 36.0,   "rest_y": 0.0, "rest_rot": 0.025, "shadow_rx": 25.0, "puffs": p_puffs, "is_orb_hero": false},
		{"char": "a", "base_color": Color("ffca28"), "x": 99.0,   "rest_y": 0.0, "rest_rot": -0.03, "shadow_rx": 25.0, "puffs": a_puffs, "is_orb_hero": false},
		{"char": "l", "base_color": Color("29b6f6"), "x": 150.0,  "rest_y": 0.0, "rest_rot": 0.035, "shadow_rx": 15.0, "puffs": l_puffs, "is_orb_hero": false},
		{"char": "s", "base_color": Color("ff7043"), "x": 199.0,  "rest_y": 0.0, "rest_rot": -0.03, "shadow_rx": 23.0, "puffs": s_puffs, "is_orb_hero": false}
	]

	var rng = RandomNumberGenerator.new()
	for i in range(defs.size()):
		var d = defs[i]
		rng.seed = 4200 + i * 137
		var tufts = []
		var puffs = d["puffs"]
		if d["is_orb_hero"]:
			# Dense soft yarn-pom-pom scallops around the outer perimeter of O
			var count = 34
			for k in range(count):
				var ang = (float(k) / float(count)) * TAU + rng.randf_range(-0.04, 0.04)
				var dist = rng.randf_range(44.0, 46.8)
				var r_tuft = rng.randf_range(4.8, 6.6)
				tufts.append({
					"center": Vector2(0.0, -48.0),
					"ang": ang,
					"dist": dist,
					"r": r_tuft,
					"phase": rng.randf_range(0.0, TAU),
					"shade": rng.randf_range(-0.08, 0.16)
				})
		else:
			# Soft plush fuzz bumps hugging each puff outside edge (only placed on outer perimeter!)
			for p_idx in range(puffs.size()):
				var p = puffs[p_idx]
				var pc = Vector2(p.x, p.y)
				var count = 6
				for k in range(count):
					var ang = (float(k) / float(count)) * TAU + rng.randf_range(-0.22, 0.22)
					var dir = Vector2(cos(ang), sin(ang))
					var probe = pc + dir * (p.z + 2.5)
					# Skip bumps that poke into another puff of the same letter (keeps counters crisp!)
					var inside_other = false
					for o_idx in range(puffs.size()):
						if o_idx == p_idx:
							continue
						var op = puffs[o_idx]
						if probe.distance_to(Vector2(op.x, op.y)) < op.z + 1.5:
							inside_other = true
							break
					if inside_other:
						continue
					tufts.append({
						"center": pc,
						"ang": ang,
						"dist": p.z + rng.randf_range(-1.5, 0.8),
						"r": rng.randf_range(3.6, 5.2),
						"phase": rng.randf_range(0.0, TAU),
						"shade": rng.randf_range(-0.08, 0.16)
					})
		d["tufts"] = tufts
		_letters.append(d)

func _build_sparkles():
	_sparkles.clear()
	_sparkles = [
		{"origin": Vector2(-238, -84), "dir": Vector2(-22, -16), "size": 9.5,  "color": Color("ffca28"), "kind": "star", "phase": 0.2},
		{"origin": Vector2(-224, -12), "dir": Vector2(-18, 6),   "size": 5.8,  "color": Color("ff80ab"), "kind": "dot",  "phase": 1.1},
		{"origin": Vector2(-148, -98), "dir": Vector2(-6, -18),  "size": 6.8,  "color": Color("80deea"), "kind": "star", "phase": 2.0},
		{"origin": Vector2(-84, -104), "dir": Vector2(2, -18),   "size": 5.2,  "color": Color("a5d6a7"), "kind": "dot",  "phase": 0.7},
		{"origin": Vector2(-4, -102),  "dir": Vector2(0, -16),   "size": 8.8,  "color": Color("ff4081"), "kind": "star", "phase": 1.8},
		{"origin": Vector2(72, -106),  "dir": Vector2(8, -18),   "size": 5.6,  "color": Color("29b6f6"), "kind": "dot",  "phase": 2.6},
		{"origin": Vector2(138, -102), "dir": Vector2(12, -16),  "size": 8.2,  "color": Color("ffca28"), "kind": "star", "phase": 0.5},
		{"origin": Vector2(190, -96),  "dir": Vector2(16, -14),  "size": 5.5,  "color": Color("ce93d8"), "kind": "dot",  "phase": 1.5},
		{"origin": Vector2(242, -76),  "dir": Vector2(22, -14),  "size": 9.2,  "color": Color("ff7043"), "kind": "star", "phase": 2.4},
		{"origin": Vector2(236, -14),  "dir": Vector2(20, 6),    "size": 6.2,  "color": Color("66bb6a"), "kind": "dot",  "phase": 0.9}
	]

func _draw():
	if _letters.empty():
		_build_letters()

	var t = 0.56 if static_mode else clamp(elapsed / max(0.01, total_duration), 0.0, 1.0)

	if icon_only:
		var o_def = _letters[0]
		_draw_letter(o_def, Vector2(0.0, 48.0), 0.0, Vector2.ONE, 1.0, 0.0, t)
		_draw_icon_sparkles()
		return

	var word_alpha_max = 0.0
	for i in range(_letters.size()):
		var d = _letters[i]
		var state = _compute_letter_state(i, t)
		var pos = Vector2(d["x"], d["rest_y"] + state["y_off"])
		var rot = d["rest_rot"] + state["rot_off"]
		word_alpha_max = max(word_alpha_max, state["alpha"])
		if state["alpha"] > 0.01:
			_draw_letter(d, pos, rot, state["scale"], state["alpha"], state["blink"], t)

	if word_alpha_max > 0.01:
		_draw_sparkles(t, word_alpha_max)

func _compute_letter_state(index: int, t: float) -> Dictionary:
	if static_mode:
		return {
			"y_off": 0.0,
			"rot_off": 0.0,
			"scale": Vector2.ONE,
			"alpha": 1.0,
			"blink": 0.0
		}

	var stagger = float(index) * 0.032
	var y_off: float = 0.0
	var rot_off: float = 0.0
	var sx: float = 1.0
	var sy: float = 1.0
	var alpha: float = 1.0
	var blink: float = 0.0

	if t < 0.44:
		var lt = t - stagger
		if lt <= 0.0:
			return {
				"y_off": -52.0,
				"rot_off": 0.0,
				"scale": Vector2(0.01, 0.01),
				"alpha": 0.0,
				"blink": 0.0
			}
		var u = clamp(lt / 0.24, 0.0, 1.0)
		alpha = clamp(lt / 0.06, 0.0, 1.0)

		var env = exp(-u * 5.2)
		if u < 0.32:
			var d = u / 0.32
			y_off = lerp(-52.0, 0.0, d * d)
			sx = lerp(0.80, 0.84, d)
			sy = lerp(1.25, 1.22, d)
		else:
			var bu = (u - 0.32) / 0.68
			var benv = exp(-bu * 4.5)
			y_off = -abs(sin(bu * PI * 2.0)) * 18.0 * benv
			var squash = cos(bu * PI * 2.6) * 0.26 * benv
			sx = 1.0 + squash
			sy = 1.0 - squash * 0.92
		rot_off = sin(u * PI * 3.0) * 0.14 * env
	elif t < 0.74:
		var st = (t - 0.44) / 0.30
		var wave = sin(st * PI * 2.0 - float(index) * 0.55)
		y_off = wave * 3.5 * sin(st * PI)
		var breath = sin(st * PI * 2.0 - float(index) * 0.45) * 0.035 * sin(st * PI)
		sx = 1.0 + breath
		sy = 1.0 - breath
		rot_off = sin(st * PI * 2.0 + float(index) * 0.7) * 0.035 * sin(st * PI)

		if index == 0:
			if t >= 0.50 and t <= 0.62:
				var bt = (t - 0.50) / 0.12
				blink = sin(bt * PI)
				y_off -= sin(bt * PI) * 6.0
	else:
		var out_stagger = float(index) * 0.014
		var ot = t - 0.74
		if ot < 0.07:
			var au = ot / 0.07
			var sq = sin(au * PI * 0.5)
			sx = lerp(1.0, 1.12, sq)
			sy = lerp(1.0, 0.88, sq)
			y_off = lerp(0.0, 4.0, sq)
		else:
			var pu = clamp((t - (0.81 + out_stagger)) / 0.12, 0.0, 1.0)
			if pu <= 0.0:
				sx = 1.12
				sy = 0.88
				y_off = 4.0
			else:
				var ease_out = 1.0 - pow(1.0 - pu, 3.0)
				var s_pop = lerp(1.0, 1.16, ease_out)
				sx = lerp(1.12, s_pop, pu)
				sy = lerp(0.88, s_pop, pu)
				y_off = lerp(4.0, -22.0, ease_out)
				alpha = clamp(1.0 - pow(pu, 1.4), 0.0, 1.0)
				rot_off = (float(index) - 3.0) * 0.025 * ease_out

	return {
		"y_off": y_off,
		"rot_off": rot_off,
		"scale": Vector2(sx, sy),
		"alpha": alpha,
		"blink": blink
	}

func _smooth_circle(center: Vector2, radius: float, color: Color):
	draw_circle(center, radius, color)
	if radius >= 4.0:
		draw_arc(center, radius - 0.4, 0.0, TAU, 28, color, 1.0, true)

func _draw_letter(d: Dictionary, pivot_pos: Vector2, rot: float, sc: Vector2, alpha: float, blink: float, t: float):
	draw_set_transform(pivot_pos, rot, sc)

	var base_color: Color = d["base_color"]
	var puffs: Array = d["puffs"]
	var tufts: Array = d["tufts"]
	var is_hero: bool = d["is_orb_hero"]

	var shadow_col = Color(0.10, 0.06, 0.22, 0.20 * alpha)
	var cream_rim = Color(1.0, 0.99, 0.97, 0.96 * alpha)
	var inner_outline = base_color.darkened(0.42)
	inner_outline.a = alpha
	var shade_base = base_color.darkened(0.14)
	shade_base.a = alpha
	var main_fill = base_color
	main_fill.a = alpha
	var plush_hi = base_color.lightened(0.24)
	plush_hi.a = alpha
	var soft_gloss = Color(1.0, 1.0, 1.0, 0.34 * alpha)

	# Pass 1: Clean single grounded oval shadow under the letter baseline (no alpha overlap bands!)
	_draw_ellipse(Vector2(0.0, 10.0), Vector2(d["shadow_rx"], 8.5), shadow_col)

	# Pass 2a: Soft warm cream outer plush sticker rim (bodies + tufts unified)
	for p in puffs:
		_smooth_circle(Vector2(p.x, p.y), p.z + 6.8, cream_rim)
	for tuft in tufts:
		var ang = tuft["ang"] + (0.0 if static_mode else sin(t * 14.0 + tuft["phase"]) * 0.07)
		var tc = tuft["center"] + Vector2(cos(ang), sin(ang)) * tuft["dist"]
		_smooth_circle(tc, tuft["r"] + 5.2, cream_rim)

	# Pass 2b: Rich deep colored inner outline (bodies + tufts unified)
	for p in puffs:
		_smooth_circle(Vector2(p.x, p.y), p.z + 3.4, inner_outline)
	for tuft in tufts:
		var ang = tuft["ang"] + (0.0 if static_mode else sin(t * 14.0 + tuft["phase"]) * 0.07)
		var tc = tuft["center"] + Vector2(cos(ang), sin(ang)) * tuft["dist"]
		_smooth_circle(tc, tuft["r"] + 2.4, inner_outline)

	# Pass 3: Unified plush darker base (ALL puffs + tufts drawn together so NO bead seams!)
	for p in puffs:
		_smooth_circle(Vector2(p.x, p.y), p.z + 0.6, shade_base)
	for tuft in tufts:
		var ang = tuft["ang"] + (0.0 if static_mode else sin(t * 14.0 + tuft["phase"]) * 0.07)
		var tc = tuft["center"] + Vector2(cos(ang), sin(ang)) * tuft["dist"]
		var s_val = tuft["shade"]
		var t_col = base_color.lightened(s_val) if s_val >= 0.0 else base_color.darkened(-s_val)
		t_col.a = alpha
		_smooth_circle(tc, tuft["r"], t_col)

	# Pass 4: Unified main fill slightly lifted up-left for soft plush 3D volume
	for p in puffs:
		_smooth_circle(Vector2(p.x - 1.0, p.y - 2.0), p.z * 0.91, main_fill)

	if is_hero:
		# One cohesive fluffy plush center for the hero O mascot
		_smooth_circle(Vector2(0.0, -48.0), 42.0, main_fill)
		_draw_ellipse(Vector2(-11.0, -64.0), Vector2(21.0, 14.0), plush_hi)
		_draw_ellipse(Vector2(-16.0, -70.0), Vector2(10.0, 5.5), soft_gloss)
		# Soft fluffy inner scallop hints around the outer edge for subtle pom-pom texture
		var fleece_col = base_color.lightened(0.18)
		fleece_col.a = 0.45 * alpha
		for k in range(10):
			var fa = (float(k) / 10.0) * TAU + 0.2
			_smooth_circle(Vector2(cos(fa) * 35.0, -48.0 + sin(fa) * 35.0), 6.2, fleece_col)
		_draw_hero_face(alpha, blink)
	else:
		# Soft continuous upper-left plush highlight across the unified letter
		var soft_hi = plush_hi
		soft_hi.a = 0.52 * alpha
		for p in puffs:
			if p.y < -28.0:
				_smooth_circle(Vector2(p.x - 2.0, p.y - 3.6), p.z * 0.58, soft_hi)
		# Subtle yarn-puff highlight flecks only on top peaks
		for p in puffs:
			if p.y <= -54.0:
				_draw_ellipse(Vector2(p.x - 3.2, p.y - 5.2), Vector2(p.z * 0.30, p.z * 0.18), soft_gloss)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_hero_face(alpha: float, blink: float):
	var cheek_col = Color("ff80ab")
	cheek_col.a = 0.78 * alpha
	var eye_col = Color("231233")
	eye_col.a = alpha
	var catch_col = Color(1.0, 1.0, 1.0, alpha)

	# Rosy cheeks
	_draw_ellipse(Vector2(-21.0, -42.5), Vector2(7.6, 5.0), cheek_col)
	_draw_ellipse(Vector2(21.0, -42.5), Vector2(7.6, 5.0), cheek_col)

	# Eyes (glossy ovals at rest, joyful ^ ^ arcs during blink)
	if blink > 0.25:
		for ex in [-12.5, 12.5]:
			draw_arc(Vector2(ex, -49.5), 6.8, PI * 1.12, PI * 1.88, 16, eye_col, 3.8, true)
			draw_circle(Vector2(ex, -49.5) + Vector2(cos(PI * 1.12), sin(PI * 1.12)) * 6.8, 1.9, eye_col)
			draw_circle(Vector2(ex, -49.5) + Vector2(cos(PI * 1.88), sin(PI * 1.88)) * 6.8, 1.9, eye_col)
	else:
		for ex in [-12.5, 12.5]:
			_draw_ellipse(Vector2(ex, -52.5), Vector2(5.9, 7.6), eye_col)
			draw_circle(Vector2(ex - 2.0, -55.4), 2.5, catch_col)
			draw_circle(Vector2(ex + 1.8, -49.6), 1.2, catch_col)

	# Happy curved smile arc
	var smile_center = Vector2(0.0, -44.5)
	var s_a1 = 0.30
	var s_a2 = PI - 0.30
	draw_arc(smile_center, 8.6, s_a1, s_a2, 20, eye_col, 3.4, true)
	draw_circle(smile_center + Vector2(cos(s_a1), sin(s_a1)) * 8.6, 1.7, eye_col)
	draw_circle(smile_center + Vector2(cos(s_a2), sin(s_a2)) * 8.6, 1.7, eye_col)

func _draw_ellipse(center: Vector2, radii: Vector2, color: Color):
	var pts = PoolVector2Array()
	var steps = 24
	for i in range(steps):
		var a = (float(i) / float(steps)) * TAU
		pts.append(center + Vector2(cos(a) * radii.x, sin(a) * radii.y))
	draw_colored_polygon(pts, color)

func _draw_four_point_star(center: Vector2, outer_r: float, color: Color, rot: float = 0.0):
	var inner_r = outer_r * 0.34
	var pts = PoolVector2Array()
	for i in range(8):
		var r = outer_r if (i % 2 == 0) else inner_r
		var a = rot + float(i) * (TAU / 8.0)
		pts.append(center + Vector2(cos(a), sin(a)) * r)
	draw_colored_polygon(pts, color)

func _draw_sparkles(t: float, word_alpha: float):
	var burst = 1.0 if static_mode else clamp((t - 0.26) / 0.26, 0.0, 1.0)
	var ease_burst = 1.0 - pow(1.0 - burst, 3.0)
	if ease_burst <= 0.01:
		return

	var fade_out = 1.0
	if not static_mode and t > 0.78:
		fade_out = clamp(1.0 - (t - 0.78) / 0.22, 0.0, 1.0)

	for sp in _sparkles:
		var pos = sp["origin"] + sp["dir"] * ease_burst
		var twinkle = 1.0 if static_mode else (0.78 + 0.28 * sin(t * 16.0 + sp["phase"]))
		var s = sp["size"] * ease_burst * twinkle
		var a = word_alpha * fade_out * clamp(ease_burst * 1.15, 0.0, 1.0)
		if a <= 0.02 or s <= 0.5:
			continue

		var col: Color = sp["color"]
		var rim_col = Color(1.0, 0.99, 0.97, 0.95 * a)
		col.a = a
		if sp["kind"] == "star":
			_draw_four_point_star(pos, s + 2.4, rim_col, sp["phase"] * 0.3)
			_draw_four_point_star(pos, s, col, sp["phase"] * 0.3)
		else:
			_smooth_circle(pos, s + 2.2, rim_col)
			_smooth_circle(pos, s, col)
			draw_circle(pos + Vector2(-s * 0.26, -s * 0.28), s * 0.32, Color(1.0, 1.0, 1.0, 0.70 * a))

func _draw_icon_sparkles():
	var icon_sparks = [
		{"pos": Vector2(-54, -46), "size": 9.0, "color": Color("ffca28"), "kind": "star", "rot": 0.2},
		{"pos": Vector2(54, -44),  "size": 7.5, "color": Color("26c6da"), "kind": "star", "rot": -0.3},
		{"pos": Vector2(46, 44),   "size": 6.5, "color": Color("ff80ab"), "kind": "dot",  "rot": 0.0},
		{"pos": Vector2(-46, 46),  "size": 5.5, "color": Color("66bb6a"), "kind": "dot",  "rot": 0.0}
	]
	for sp in icon_sparks:
		var rim = Color(1.0, 0.99, 0.97, 0.95)
		if sp["kind"] == "star":
			_draw_four_point_star(sp["pos"], sp["size"] + 2.4, rim, sp["rot"])
			_draw_four_point_star(sp["pos"], sp["size"], sp["color"], sp["rot"])
		else:
			_smooth_circle(sp["pos"], sp["size"] + 2.2, rim)
			_smooth_circle(sp["pos"], sp["size"], sp["color"])
			draw_circle(sp["pos"] + Vector2(-sp["size"] * 0.26, -sp["size"] * 0.28), sp["size"] * 0.32, Color(1, 1, 1, 0.70))
