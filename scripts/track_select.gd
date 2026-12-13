extends Control
## Pick a world and one or two players.

var p_buttons: Array[IconButton] = []
var d_buttons: Array[IconButton] = []  # side-view tracks or the 3D road
var cards: Control


func _ready() -> void:
	size = Vector2(1280, 800)
	var back := IconButton.make(Vector2(90, 90), Color("ff8a2a"), "back")
	back.position = Vector2(20, 20)
	Game.back_button = back
	back.pressed.connect(func() -> void: Game.goto("menu"))
	add_child(back)

	for i in 2:
		var b := IconButton.make(Vector2(150, 90), Color("4a7dff"), "p1" if i == 0 else "p2")
		b.position = Vector2(480 + i * 170, 20)
		var n := i + 1
		b.pressed.connect(func() -> void:
			Game.players = n
			_refresh())
		add_child(b)
		p_buttons.append(b)

	for i in 2:
		var b := IconButton.make(Vector2(150, 90), Color("ff8a2a") if i == 1 else Color("5a6a9a"), "", "2D" if i == 0 else "3D")
		b.label_size = 48
		b.position = Vector2(130 + i * 160, 20)
		var is3d := i == 1
		b.pressed.connect(func() -> void:
			Game.mode3d = is3d
			_refresh())
		add_child(b)
		d_buttons.append(b)

	var build := IconButton.make(Vector2(150, 90), Color("7a5ab8"), "build")
	build.position = Vector2(860, 20)
	build.pressed.connect(func() -> void: Game.goto("builder"))
	add_child(build)

	var counter := Game.star_counter()
	counter.position = Vector2(1070, 30)
	add_child(counter)

	_refresh()


## The world cards. In 3D the six 3D-only tracks come first, then every world.
func _build_cards() -> void:
	if cards:
		cards.queue_free()
	cards = Control.new()
	cards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cards)
	var list: Array = []
	if Game.mode3d:
		for i in Track3D.EXTRA.size():
			list.append(200 + i)
	for i in Game.tracks.size():
		list.append(i)
	var small := list.size() > 15
	var card := Vector2(238, 153) if small else Vector2(238, 205)
	for n in list.size():
		var idx: int = list[n]
		var t := _recipe(idx)
		var b := IconButton.make(card, t.sky_bot)
		b.position = Vector2(22 + (n % 5) * 249, 130 + (n / 5) * (card.y + (13 if small else 15)))
		b.draw_fn = func(ci: CanvasItem, r: Rect2) -> void: _draw_card(ci, r, idx)
		b.pressed.connect(func() -> void:
			Game.track_index = idx
			Game.goto("race3d" if Game.mode3d else "race"))
		cards.add_child(b)


func _recipe(idx: int) -> Dictionary:
	return Track3D.EXTRA[idx - 200] if idx >= 200 else Game.tracks[idx]


func _refresh() -> void:
	for i in 2:
		p_buttons[i].selected = Game.players == i + 1
		d_buttons[i].selected = Game.mode3d == (i == 1)
	_build_cards()


func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 800), Color("2a3a6a"))


func _draw_card(ci: CanvasItem, r: Rect2, idx: int) -> void:
	var t := _recipe(idx)
	var inner := r.grow(-10)
	var k := inner.size.y / 185.0  # smaller cards squeeze the picture
	ci.draw_polygon(
		PackedVector2Array([inner.position, inner.position + Vector2(inner.size.x, 0), inner.end, inner.position + Vector2(0, inner.size.y)]),
		PackedColorArray([t.sky_top, t.sky_top, t.sky_bot, t.sky_bot]))
	if t.kind == "sea":
		for i in 6:
			ci.draw_arc(inner.position + Vector2(30 + i * 34, 30 + (i % 3) * 22), 6.0, 0.0, TAU, 10, Color(1, 1, 1, 0.6), 2.0)
	elif t.kind in ["space", "galaxy"]:
		var rng := RandomNumberGenerator.new()
		rng.seed = idx
		for i in 30:
			ci.draw_circle(inner.position + Vector2(rng.randf() * inner.size.x, rng.randf() * 90 * k), rng.randf_range(1, 3), Color.WHITE)
	else:
		ci.draw_circle(inner.position + Vector2(inner.size.x - 48, 42 * k), 22 * k, Color("ffe9a0"))
	var hill := PackedVector2Array()
	var ground := PackedVector2Array()
	for i in 14:
		var x := inner.position.x + inner.size.x * i / 13.0
		hill.append(Vector2(x, inner.position.y + (88 + sin(i * 0.9 + idx) * 18) * k))
		ground.append(Vector2(x, inner.position.y + (122 + sin(i * 0.6 + idx * 2.0) * 12) * k))
	for arr in [hill, ground]:
		arr.append(inner.end)
		arr.append(inner.position + Vector2(0, inner.size.y))
	ci.draw_colored_polygon(hill, t.hill1)
	ci.draw_colored_polygon(ground, t.ground)
	ci.draw_polyline(ground.slice(0, 14), t.top, 10.0)
	var font := ThemeDB.fallback_font
	if idx >= 200:
		# 3D-only tracks wear a gold "3D" badge instead of a number
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("ffd84a")
		sb.set_corner_radius_all(14)
		sb.set_border_width_all(3)
		sb.border_color = Color("26262e")
		ci.draw_style_box(sb, Rect2(inner.position + Vector2(6, 6), Vector2(70, 40)))
		ci.draw_string(font, inner.position + Vector2(6, 37), "3D", HORIZONTAL_ALIGNMENT_CENTER, 70, 28, Color("26262e"))
	else:
		ci.draw_circle(inner.position + Vector2(32, 32), 25, Color("26262e"))
		ci.draw_string(font, inner.position + Vector2(4, 44), str(idx + 1), HORIZONTAL_ALIGNMENT_CENTER, 56, 32, Color.WHITE)
	ci.draw_string_outline(font, Vector2(inner.position.x, inner.end.y - 14), t.name, HORIZONTAL_ALIGNMENT_CENTER, inner.size.x, 25, 8, Color("26262e"))
	ci.draw_string(font, Vector2(inner.position.x, inner.end.y - 14), t.name, HORIZONTAL_ALIGNMENT_CENTER, inner.size.x, 25, Color.WHITE)
