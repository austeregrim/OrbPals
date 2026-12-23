extends Control

class StickerBadge extends Control:
	var icon_kind: String = "star"
	var unlocked: bool = false

	func setup(kind: String, is_un: bool):
		icon_kind = kind
		unlocked = is_un
		rect_min_size = Vector2(36, 36)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		update()

	func _draw():
		var c = Vector2(rect_size.x * 0.5, rect_size.y * 0.5)
		var r = min(rect_size.x, rect_size.y) * 0.44
		var bg = Color("2e3a59") if not unlocked else Color("fff3c4")
		var rim = Color("4f5d7a") if not unlocked else Color("ffd54f")
		var fg = Color("7b879e") if not unlocked else Color("ff7043")

		draw_circle(c, r, bg)
		draw_arc(c, r, 0, TAU, 20, rim, 2.2)

		match icon_kind:
			"egg":
				draw_circle(c + Vector2(0, 1.5), r * 0.48, Color("8d99ae") if not unlocked else Color("ab47bc"))
				draw_circle(c + Vector2(-2, -1), r * 0.16, Color.white if unlocked else Color("cfd8dc"))
			"music":
				var mc = Color("7b879e") if not unlocked else Color("29b6f6")
				draw_circle(c + Vector2(-3, 4), 3.6, mc)
				draw_line(c + Vector2(0.2, 4), c + Vector2(0.2, -7), mc, 2.2)
				draw_line(c + Vector2(0.2, -7), c + Vector2(6, -5), mc, 2.2)
			"gem":
				var gc = Color("7b879e") if not unlocked else Color("26c6da")
				var pts = PoolVector2Array([c + Vector2(0, -8), c + Vector2(7, -2), c + Vector2(0, 8), c + Vector2(-7, -2)])
				draw_colored_polygon(pts, gc)
			"bubble":
				var bc = Color("7b879e") if not unlocked else Color("80deea")
				draw_arc(c, r * 0.52, 0, TAU, 16, bc, 2.2)
				draw_circle(c + Vector2(-3, -3), 2.0, Color.white if unlocked else bc)
			"star":
				var sc = Color("7b879e") if not unlocked else Color("ffca28")
				var spts = PoolVector2Array()
				for i in range(10):
					var rad = r * (0.62 if i % 2 == 0 else 0.28)
					var a = i * PI / 5.0 - PI * 0.5
					spts.append(c + Vector2(cos(a), sin(a)) * rad)
				draw_colored_polygon(spts, sc)
			"moon":
				var lc = Color("7b879e") if not unlocked else Color("7e57c2")
				draw_arc(c + Vector2(1, 0), r * 0.48, PI * 0.2, PI * 1.6, 12, lc, 3.0)
			"drop":
				var dc = Color("7b879e") if not unlocked else Color("29b6f6")
				draw_circle(c + Vector2(0, 2.5), 4.8, dc)
				draw_colored_polygon(PoolVector2Array([c + Vector2(-4.4, 1.5), c + Vector2(4.4, 1.5), c + Vector2(0, -7)]), dc)
			"eye":
				var ec = Color("7b879e") if not unlocked else Color("66bb6a")
				draw_circle(c, 5.2, Color.white if unlocked else Color("4f5d7a"))
				draw_circle(c, 2.8, ec)
			_:
				draw_circle(c, 5.0, fg)

var header_label: Label = null
var grid: GridContainer = null

func _ready():
	size_flags_horizontal = SIZE_EXPAND_FILL
	size_flags_vertical = SIZE_EXPAND_FILL
	var v = VBoxContainer.new()
	v.anchor_right = 1.0
	v.anchor_bottom = 1.0
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	v.size_flags_vertical = SIZE_EXPAND_FILL
	v.add_constant_override("separation", 6)
	add_child(v)

	header_label = Label.new()
	header_label.align = Label.ALIGN_CENTER
	header_label.add_color_override("font_color", Color("ffe082"))
	header_label.text = "Stickers: 0 / 8"
	v.add_child(header_label)

	grid = GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = SIZE_EXPAND_FILL
	grid.size_flags_vertical = SIZE_EXPAND_FILL
	grid.add_constant_override("hseparation", 6)
	grid.add_constant_override("vseparation", 6)
	v.add_child(grid)

func refresh(mm):
	if not is_instance_valid(grid):
		return
	for ch in grid.get_children():
		ch.queue_free()
	if not is_instance_valid(mm):
		header_label.text = "Stickers: 0 / 8"
		return

	header_label.text = "Stickers: %d / %d" % [mm.get_unlocked_count(), mm.get_total_count()]

	for id in mm.MILESTONE_ORDER:
		var info = mm.MILESTONES[id]
		var is_un = mm.is_unlocked(id)
		var cur = mm.get_progress(id)
		var goal = int(info["goal"])

		var card = PanelContainer.new()
		card.size_flags_horizontal = SIZE_EXPAND_FILL
		var st = StyleBoxFlat.new()
		st.set_corner_radius_all(8)
		st.content_margin_left = 6
		st.content_margin_right = 6
		st.content_margin_top = 5
		st.content_margin_bottom = 5
		if is_un:
			st.bg_color = Color(0.22, 0.20, 0.10, 0.94)
			st.border_width_left = 2
			st.border_width_top = 2
			st.border_width_right = 2
			st.border_width_bottom = 2
			st.border_color = Color("ffd54f")
		else:
			st.bg_color = Color(0.11, 0.13, 0.20, 0.88)
			st.border_width_left = 1
			st.border_width_top = 1
			st.border_width_right = 1
			st.border_width_bottom = 1
			st.border_color = Color(0.30, 0.35, 0.48, 0.55)
		card.add_stylebox_override("panel", st)

		var row = HBoxContainer.new()
		row.add_constant_override("separation", 6)
		var badge = StickerBadge.new()
		badge.setup(String(info["icon"]), is_un)
		row.add_child(badge)

		var txt_box = VBoxContainer.new()
		txt_box.size_flags_horizontal = SIZE_EXPAND_FILL
		txt_box.alignment = BoxContainer.ALIGN_CENTER
		var title_lbl = Label.new()
		title_lbl.text = String(info["title"])
		title_lbl.clip_text = true
		title_lbl.add_color_override("font_color", Color("fff8e1") if is_un else Color(0.72, 0.78, 0.90, 0.85))
		txt_box.add_child(title_lbl)

		var sub_lbl = Label.new()
		sub_lbl.text = "Unlocked!" if is_un else ("%d/%d" % [cur, goal])
		sub_lbl.add_color_override("font_color", Color("a5d6a7") if is_un else Color(0.60, 0.68, 0.82, 0.75))
		txt_box.add_child(sub_lbl)

		row.add_child(txt_box)
		card.add_child(row)
		grid.add_child(card)
