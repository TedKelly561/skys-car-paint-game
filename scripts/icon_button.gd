class_name IconButton
extends Button
## A big, chunky picture button for small fingers.

var icon_name := ""
var icon_col := Color.WHITE
var label := ""
var label_size := 30
var draw_fn := Callable()
var cost := 0:
	set(v):
		cost = v
		queue_redraw()
var selected := false:
	set(v):
		selected = v
		queue_redraw()


static func make(sz: Vector2, col: Color, icon_id := "", text_label := "") -> IconButton:
	var b := IconButton.new()
	b.custom_minimum_size = sz
	b.size = sz
	b.icon_name = icon_id
	b.label = text_label
	b.paint(col)
	return b


func _init() -> void:
	focus_mode = Control.FOCUS_NONE
	pressed.connect(func() -> void: Sfx.play("tap"))


func paint(col: Color) -> void:
	var radius := int(minf(22.0, minf(size.x, size.y) * 0.28))
	for state in ["normal", "hover", "pressed", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = col
		if state == "hover":
			sb.bg_color = col.lightened(0.12)
		elif state == "pressed":
			sb.bg_color = col.darkened(0.18)
		sb.set_corner_radius_all(radius)
		sb.set_border_width_all(4)
		sb.border_color = col.darkened(0.35)
		if state != "pressed":
			sb.shadow_color = Color(0, 0, 0, 0.25)
			sb.shadow_size = 4
			sb.shadow_offset = Vector2(0, 4)
		add_theme_stylebox_override(state, sb)


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var font := ThemeDB.fallback_font
	if draw_fn.is_valid():
		draw_fn.call(self, r)
	var icon_rect := r.grow(-minf(size.x, size.y) * 0.16)
	if label != "" and icon_name != "":
		icon_rect = Rect2(r.position + Vector2(0, 8), Vector2(r.size.x, r.size.y * 0.62)).grow(-8)
		draw_string(font, Vector2(0, r.size.y - 16), label, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, label_size, Color.WHITE)
	elif label != "":
		draw_string(font, Vector2(0, r.size.y * 0.5 + label_size * 0.36), label, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, label_size, Color.WHITE)
	if icon_name != "":
		Draw.icon(self, icon_name, icon_rect, icon_col)
	if selected:
		var sb := StyleBoxFlat.new()
		sb.draw_center = false
		sb.set_corner_radius_all(int(minf(24.0, minf(size.x, size.y) * 0.3)))
		sb.set_border_width_all(7)
		sb.border_color = Color("ffe14a")
		draw_style_box(sb, r.grow(4))
	if cost > 0:
		# locked: fade the picture a little and show the star price on a badge at the bottom
		draw_rect(r.grow(-4), Color(0.1, 0.1, 0.2, 0.3))
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.1, 0.1, 0.2, 0.85)
		sb.set_corner_radius_all(int(size.y * 0.16))
		var badge := Rect2(size.x * 0.1, size.y * 0.62, size.x * 0.8, size.y * 0.32)
		draw_style_box(sb, badge)
		Draw.star(self, badge.position + Vector2(badge.size.y * 0.6, badge.size.y * 0.5), badge.size.y * 0.36)
		draw_string(font, badge.position + Vector2(badge.size.y * 1.1, badge.size.y * 0.82), str(cost), HORIZONTAL_ALIGNMENT_LEFT, -1, int(badge.size.y * 0.85), Color.WHITE)
