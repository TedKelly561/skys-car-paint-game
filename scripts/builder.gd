extends Control
## The track builder. Tap a piece at the bottom to add it to the track, tap a
## piece on the track to take it away. Pick a world and how the cars run
## (normal, floaty or turbo), then press the flag to drive it.

const MAX_PIECES := 12
const CELL := Vector2(98, 170)
const STRIP_POS := Vector2(52, 190)

var data: Dictionary
var holder: Control
var slot_buttons: Array[IconButton] = []
var mode_buttons: Array[IconButton] = []


func _ready() -> void:
	size = Vector2(1280, 800)
	var back := IconButton.make(Vector2(90, 90), Color("ff8a2a"), "back")
	back.position = Vector2(20, 20)
	Game.back_button = back
	back.pressed.connect(func() -> void:
		Game.save_game()
		Game.goto("tracks"))
	add_child(back)

	for i in Game.CUSTOM_SLOTS:
		var b := IconButton.make(Vector2(90, 90), Color("4a7dff"), "", str(i + 1))
		b.label_size = 48
		b.position = Vector2(150 + i * 104, 20)
		b.pressed.connect(func() -> void:
			Game.custom_slot = i
			_load())
		add_child(b)
		slot_buttons.append(b)

	# world picker: tap to change the world
	var world := IconButton.make(Vector2(170, 90), Color("26262e"))
	world.position = Vector2(620, 20)
	world.draw_fn = func(ci: CanvasItem, r: Rect2) -> void:
		var t: Dictionary = Game.tracks[int(data.world)]
		var inner := r.grow(-8)
		ci.draw_polygon(
			PackedVector2Array([inner.position, inner.position + Vector2(inner.size.x, 0), inner.end, inner.position + Vector2(0, inner.size.y)]),
			PackedColorArray([t.sky_top, t.sky_top, t.sky_bot, t.sky_bot]))
		ci.draw_rect(Rect2(inner.position + Vector2(0, 46), Vector2(inner.size.x, inner.size.y - 46)), t.ground)
		ci.draw_rect(Rect2(inner.position + Vector2(0, 42), Vector2(inner.size.x, 8)), t.top)
		Draw.icon(ci, "next", Rect2(inner.end - Vector2(44, 62), Vector2(36, 36)), Color.WHITE)
	world.pressed.connect(func() -> void:
		data.world = (int(data.world) + 1) % Game.tracks.size()
		_refresh())
	add_child(world)

	# how the cars run: normal, floaty, turbo
	var mode_shapes := ["dot", "moon", "bolt"]
	for i in 3:
		var b := IconButton.make(Vector2(90, 90), Color("5a6a9a"))
		b.position = Vector2(820 + i * 100, 20)
		var pts := Draw.shape(mode_shapes[i])
		var s := 14.0 if i == 0 else 28.0
		b.draw_fn = func(ci: CanvasItem, r: Rect2) -> void:
			ci.draw_colored_polygon(Draw.scaled(pts, r.get_center(), s), Color("ffe14a"))
		b.pressed.connect(func() -> void:
			data.mode = i
			_refresh())
		add_child(b)
		mode_buttons.append(b)

	var go := IconButton.make(Vector2(120, 90), Color("3fbf5a"), "flag")
	go.position = Vector2(1140, 20)
	go.pressed.connect(func() -> void:
		if data.pieces.is_empty():
			Sfx.play("no")
			return
		Game.save_game()
		Game.track_index = 100 + Game.custom_slot
		Game.goto("race3d" if Game.mode3d else "race"))
	add_child(go)

	# the pieces she can add
	for i in Track.PIECES.size():
		var kind: String = Track.PIECES[i]
		var b := IconButton.make(Vector2(136, 98), Color("f2f2f7"))
		b.position = Vector2(46 + (i % 8) * 150, 582 + (i / 8) * 108)
		b.draw_fn = func(ci: CanvasItem, r: Rect2) -> void: _draw_piece(ci, r.grow(-9), kind)
		b.pressed.connect(func() -> void:
			if data.pieces.size() >= MAX_PIECES:
				Sfx.play("no")
				return
			data.pieces.append(kind)
			_refresh())
		add_child(b)
	_load()


func _load() -> void:
	data = Game.custom(Game.custom_slot)
	_refresh()


func _refresh() -> void:
	for i in slot_buttons.size():
		slot_buttons[i].selected = i == Game.custom_slot
	for i in mode_buttons.size():
		mode_buttons[i].selected = i == int(data.mode)
	if holder:
		holder.queue_free()
	holder = Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)
	for i in data.pieces.size():
		var kind: String = data.pieces[i]
		var b := Button.new()
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.position = STRIP_POS + Vector2(i * CELL.x, 0)
		b.size = CELL
		b.pressed.connect(func() -> void:
			Sfx.play("tap")
			data.pieces.remove_at(i)
			_refresh())
		holder.add_child(b)
	queue_redraw()


func _draw() -> void:
	var t: Dictionary = Game.tracks[int(data.world)] if not data.is_empty() else Game.tracks[0]
	draw_rect(Rect2(0, 0, 1280, 800), Color("2a3a6a"))
	# the track so far, drawn in the chosen world's colors
	var strip := Rect2(STRIP_POS - Vector2(12, 40), Vector2(CELL.x * MAX_PIECES + 24, CELL.y + 180))
	draw_polygon(
		PackedVector2Array([strip.position, strip.position + Vector2(strip.size.x, 0), strip.end, strip.position + Vector2(0, strip.size.y)]),
		PackedColorArray([t.sky_top, t.sky_top, t.sky_bot, t.sky_bot]))
	draw_rect(Rect2(strip.position.x, STRIP_POS.y + CELL.y, strip.size.x, strip.end.y - STRIP_POS.y - CELL.y), t.ground)
	if data.is_empty():
		return
	for i in MAX_PIECES:
		var r := Rect2(STRIP_POS + Vector2(i * CELL.x, 0), CELL)
		if i < data.pieces.size():
			_draw_piece(self, r, data.pieces[i], t)
		else:
			_draw_piece(self, r, "flat", t)
			draw_rect(r.grow(-6), Color(1, 1, 1, 0.12))
	Draw.icon(self, "flag", Rect2(strip.end.x - 70, STRIP_POS.y + 20, 60, 60), Color("26262e"))
	draw_rect(Rect2(0, 570, 1280, 230), Color("3a3f55"))


## A little picture of one track piece inside rect r.
func _draw_piece(ci: CanvasItem, r: Rect2, kind: String, t: Dictionary = {}) -> void:
	var ground: Color = t.get("ground", Color("8a5a2b"))
	var top: Color = t.get("top", Color("5fcf5a"))
	var base := r.position.y + r.size.y * 0.72
	var scale_y := r.size.y / 420.0
	var line := PackedVector2Array()
	var steps := 24
	for i in steps + 1:
		var u := float(i) / steps
		var is_ramp := kind in Track.RAMP_KINDS
		var pu := clampf((u - 0.12) / 0.7, 0.0, 1.0) if is_ramp else u
		var off := Track.piece_offset(kind, pu) if u <= 0.82 or not is_ramp else 0.0
		if is_ramp and kind == "hoop":
			off *= 0.6
		line.append(Vector2(r.position.x + r.size.x * u, base + off * scale_y))
	for i in steps:
		ci.draw_colored_polygon(PackedVector2Array([line[i], line[i + 1], Vector2(line[i + 1].x, r.end.y), Vector2(line[i].x, r.end.y)]), ground)
	ci.draw_polyline(line, top, 6.0)
	var w := r.size.x
	var left := r.position.x
	match kind:
		"boost":
			ci.draw_line(Vector2(left + w * 0.1, base), Vector2(left + w * 0.9, base), Color("ff8a2a"), 10.0)
			for k in 4:
				var cx := left + w * (0.22 + k * 0.19)
				ci.draw_polyline(PackedVector2Array([Vector2(cx - 5.0, base - 5.0), Vector2(cx + 5.0, base), Vector2(cx - 5.0, base + 5.0)]), Color("fff4a8"), 3.0)
		"tramp":
			for sx in [0.3, 0.7]:
				ci.draw_line(Vector2(left + w * sx, base), Vector2(left + w * sx, base - 12.0), Color("26262e"), 4.0)
			ci.draw_line(Vector2(left + w * 0.24, base - 12.0), Vector2(left + w * 0.76, base - 12.0), Color("ff5fa2"), 8.0)
			ci.draw_polyline(PackedVector2Array([Vector2(left + w * 0.4, base - 24.0), Vector2(left + w * 0.5, base - 44.0), Vector2(left + w * 0.6, base - 24.0)]), Color("ffe14a"), 5.0)
		"pond":
			var water := PackedVector2Array()
			for i in steps + 1:
				if line[i].y > base + 3.0:
					water.append(line[i])
			if water.size() >= 2:
				for i in water.size() - 1:
					ci.draw_colored_polygon(PackedVector2Array([Vector2(water[i].x, base + 3.0), Vector2(water[i + 1].x, base + 3.0), water[i + 1], water[i]]), Color("4ab8ff"))
		"tunnel":
			for k in 4:
				ci.draw_rect(Rect2(left + w * (0.16 + k * 0.19), base - 44.0, w * 0.1, 44.0), Color("6a4a2a"))
			ci.draw_rect(Rect2(left + w * 0.1, base - 56.0, w * 0.8, 14.0), Color("3f9a44"))
		"hoop":
			var hc := Vector2(left + w * 0.78, base - 44.0 * (r.size.y / 80.0))
			ci.draw_arc(hc, 13.0, 0.0, TAU, 20, Color("26262e"), 8.0)
			ci.draw_arc(hc, 13.0, 0.0, TAU, 20, Color("ff8a2a"), 5.0)
		"mud":
			ci.draw_line(Vector2(r.position.x + r.size.x * 0.15, base), Vector2(r.position.x + r.size.x * 0.85, base), Color("6b4423"), 10.0)
			for k in 3:
				ci.draw_circle(Vector2(r.position.x + r.size.x * (0.3 + k * 0.2), base - 8.0), 5.0, Color("6b4423"))
		"wash":
			var cx := r.position.x + r.size.x * 0.5
			var hh := minf(60.0, r.size.y * 0.55)
			for sx in [-0.25, 0.25]:
				ci.draw_rect(Rect2(cx + r.size.x * sx - 3.0, base - hh, 6.0, hh), Color("4a7dff"))
			ci.draw_rect(Rect2(cx - r.size.x * 0.32, base - hh - 8.0, r.size.x * 0.64, 12.0), Color("ff5fa2"))
			for k in 3:
				ci.draw_circle(Vector2(cx - 12.0 + k * 12.0, base - hh * 0.5 + (k % 2) * 10.0), 3.0, Color("8fd8ff"))
