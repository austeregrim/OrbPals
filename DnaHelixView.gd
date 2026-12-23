extends Control

const MIN_SLOTS = 6
const MAX_SLOTS = 12

const FRAG_COLORS = {
	"adenine": Color("26c6da"),
	"thymine": Color("ffb300"),
	"cytosine": Color("66bb6a"),
	"guanine": Color("ec407a"),
	"deoxyribose_sugar": Color("42a5f5"),
	"phosphate_group": Color("ff7043"),
	"methyl_group": Color("ab47bc"),
	"nucleotide_polymer": Color("ffee58")
}

const FRAG_LABELS = {
	"adenine": "A",
	"thymine": "T",
	"cytosine": "C",
	"guanine": "G",
	"deoxyribose_sugar": "Su",
	"phosphate_group": "P",
	"methyl_group": "Me",
	"nucleotide_polymer": "Po"
}

var strand: Array = []
var anim_time: float = 0.0

func _ready():
	rect_min_size = Vector2(0, 118)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func set_strand(new_strand: Array):
	strand = new_strand.duplicate()
	update()

func _process(delta):
	if is_visible_in_tree():
		anim_time += delta * 2.4
		update()

func _draw():
	var w = rect_size.x if rect_size.x > 0 else 360.0
	var h = rect_size.y if rect_size.y > 0 else 118.0
	var rect = Rect2(Vector2.ZERO, Vector2(w, h))

	# Lab-tube rounded backdrop
	var bg = StyleBoxFlat.new()
	bg.bg_color = Color(0.06, 0.08, 0.14, 0.92)
	bg.border_width_left = 2
	bg.border_width_top = 2
	bg.border_width_right = 2
	bg.border_width_bottom = 2
	var ready = strand.size() >= MIN_SLOTS
	bg.border_color = Color("66bb6a") if ready else Color(0.28, 0.36, 0.52, 0.85)
	bg.set_corner_radius_all(12)
	draw_style_box(bg, rect)

	var num_slots = max(MIN_SLOTS, strand.size())
	var pad_x = 26.0
	var usable_w = max(80.0, w - pad_x * 2.0)
	var step_x = usable_w / max(1.0, float(num_slots - 1)) if num_slots > 1 else usable_w
	var mid_y = h * 0.46
	var amp = h * 0.25

	var backbone_a = PoolVector2Array()
	var backbone_b = PoolVector2Array()
	var samples = 40
	for s in range(samples + 1):
		var t = float(s) / float(samples)
		var x = pad_x + usable_w * t
		var phase = t * PI * 2.0 * 1.15 + anim_time
		backbone_a.append(Vector2(x, mid_y + sin(phase) * amp))
		backbone_b.append(Vector2(x, mid_y - sin(phase) * amp))

	var bb_col_a = Color(0.35, 0.85, 1.0, 0.72 if ready else 0.42)
	var bb_col_b = Color(0.85, 0.48, 1.0, 0.72 if ready else 0.42)

	# Draw rungs first (behind glowing backbone nodes)
	for i in range(num_slots):
		var t = float(i) / max(1.0, float(num_slots - 1)) if num_slots > 1 else 0.5
		var x = pad_x + usable_w * t
		var phase = t * PI * 2.0 * 1.15 + anim_time
		var y_a = mid_y + sin(phase) * amp
		var y_b = mid_y - sin(phase) * amp
		var p_a = Vector2(x, y_a)
		var p_b = Vector2(x, y_b)
		var p_mid = (p_a + p_b) * 0.5

		if i < strand.size():
			var fname = String(strand[i])
			var col = FRAG_COLORS.get(fname, Color("26c6da"))
			var partner_col = col.linear_interpolate(Color.white, 0.35)
			draw_line(p_a, p_mid, col, 6.0)
			draw_line(p_mid, p_b, partner_col, 6.0)
			draw_circle(p_a, 5.5, col.lightened(0.25))
			draw_circle(p_b, 5.5, partner_col)
			# Subtle center sparkle dot
			draw_circle(p_mid, 2.8, Color(1, 1, 1, 0.9))
		else:
			# Empty target slot (dashed dim rung + hollow rings)
			var dim = Color(0.45, 0.52, 0.68, 0.35)
			for d in range(4):
				var f0 = float(d) / 4.0 + 0.05
				var f1 = min(1.0, f0 + 0.12)
				draw_line(p_a.linear_interpolate(p_b, f0), p_a.linear_interpolate(p_b, f1), dim, 2.5)
			draw_arc(p_a, 4.5, 0, PI * 2.0, 10, dim, 1.8)
			draw_arc(p_b, 4.5, 0, PI * 2.0, 10, dim, 1.8)

	# Draw undulating double-helix backbones
	draw_polyline(backbone_a, bb_col_a, 3.0, true)
	draw_polyline(backbone_b, bb_col_b, 3.0, true)

	# Progress label along bottom edge
	var font = get_font("font")
	if font:
		var msg = "%d / %d bases (min %d) — Ready!" % [strand.size(), MAX_SLOTS, MIN_SLOTS] if ready else "%d / %d bases (add %d more)" % [strand.size(), MAX_SLOTS, MIN_SLOTS - strand.size()]
		var txt_col = Color("a5d6a7") if ready else Color(0.75, 0.82, 0.95, 0.88)
		var txt_w = font.get_string_size(msg).x
		draw_string(font, Vector2((w - txt_w) * 0.5, h - 8.0), msg, txt_col)
