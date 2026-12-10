extends Control
## The paint studio: paint the car with a finger, stamp stickers, swap parts.

const CAR_POS := Vector2(640, 570)
const CAR_SCALE := 2.0
const BRUSH_SIZES := [26, 52, 96]
const STAMP_SIZE := 130
const MAX_UNDO := 6

var design: CarDesign
var car: CarVisual
var tool := "brush"  # "brush", "eraser" or "stamp"
var stamp_shape := "star"
var brush_size := 52
var color := Color("ff4d4d")
var base_color := Color("ff4d4d")  # the palette color the shades are made from
const SHADES := [0.75, 0.5, 0.25, 0.0, -0.22, -0.44, -0.66]  # lighter ... darker
var shade_buttons: Array[IconButton] = []
var rainbow := false
var glitter := false
var hue := 0.0
var painting := false
var last := Vector2.ZERO
var undo: Array[Image] = []
var masks := {}
var solids := {}

var color_buttons: Array[IconButton] = []
var size_buttons: Array[IconButton] = []
var stamp_buttons: Array[IconButton] = []
var part_buttons := {}  # part number -> button, for the open tab
var tab := "body"
var tab_buttons := {}
var part_holder: Control
const TAB_ICON := {"body": 0, "wheel": 0, "driver": 0, "extra": 1}
var eraser_button: IconButton
var rainbow_button: IconButton
var glitter_button: IconButton


func _ready() -> void:
	size = Vector2(1280, 800)
	design = Game.car()
	car = CarVisual.new()
	car.setup(design)
	car.position = CAR_POS
	car.scale = Vector2(CAR_SCALE, CAR_SCALE)
	add_child(car)

	var back := _button(Vector2(20, 20), Vector2(90, 90), Color("ff8a2a"), "home")
	Game.back_button = back
	back.pressed.connect(func() -> void: _leave("menu"))
	var counter := Game.star_counter()
	counter.position = Vector2(545, 28)
	add_child(counter)
	var undo_b := _button(Vector2(1040, 20), Vector2(90, 90), Color("9aa0ad"), "undo")
	undo_b.pressed.connect(_undo)
	var go := _button(Vector2(1150, 20), Vector2(110, 90), Color("3fbf5a"), "flag")
	go.pressed.connect(func() -> void: _leave("tracks"))

	# colors, left side
	for i in Game.colors.size():
		var b := _button(Vector2(20 + (i % 2) * 78, 130 + (i / 2) * 78), Vector2(70, 70), Game.colors[i])
		var c: Color = Game.colors[i]
		b.pressed.connect(func() -> void:
			color = c
			base_color = c
			rainbow = false
			if tool == "eraser":
				tool = "brush"
			_refresh())
		color_buttons.append(b)

	# lighter and darker shades of the picked color
	for i in SHADES.size():
		var b := _button(Vector2(180, 130 + i * 60), Vector2(54, 54), Color.WHITE)
		b.pressed.connect(func() -> void:
			color = _shade(i)
			rainbow = false
			if tool == "eraser":
				tool = "brush"
			_refresh())
		shade_buttons.append(b)

	# tools, right side
	var rx := [1112.0, 1190.0]
	for i in 3:
		var b := _button(Vector2(rx[i % 2], 130 + (i / 2) * 78), Vector2(70, 70), Color("5a6a9a"))
		var dot := 8.0 + i * 9.0
		b.draw_fn = func(ci: CanvasItem, r: Rect2) -> void: ci.draw_circle(r.get_center(), dot, Color.WHITE)
		var sz: int = BRUSH_SIZES[i]
		b.pressed.connect(func() -> void:
			brush_size = sz
			if tool == "stamp":
				tool = "brush"
			_refresh())
		size_buttons.append(b)
	var bucket := _button(Vector2(rx[1], 208), Vector2(70, 70), Color("5a6a9a"), "bucket")
	bucket.pressed.connect(_fill)
	eraser_button = _button(Vector2(rx[0], 286), Vector2(70, 70), Color("5a6a9a"), "eraser")
	eraser_button.pressed.connect(func() -> void:
		tool = "eraser"
		_refresh())
	rainbow_button = _button(Vector2(rx[1], 286), Vector2(70, 70), Color("3a3a5a"), "rainbow")
	rainbow_button.pressed.connect(func() -> void:
		rainbow = not rainbow
		if tool == "eraser":
			tool = "brush"
		_refresh())
	glitter_button = _button(Vector2(rx[0], 364), Vector2(70, 70), Color("3a3a5a"), "glitter")
	glitter_button.pressed.connect(func() -> void:
		glitter = not glitter
		if tool == "eraser":
			tool = "brush"
		_refresh())
	for i in Game.stamps.size():
		var b := _button(Vector2(rx[(i + 1) % 2], 364 + ((i + 1) / 2) * 78), Vector2(70, 70), Color("7a5ab8"))
		var shape_name: String = Game.stamps[i]
		var pts := Draw.shape(shape_name)
		b.draw_fn = func(ci: CanvasItem, r: Rect2) -> void:
			ci.draw_colored_polygon(Draw.scaled(pts, r.get_center(), 22.0), Color.WHITE)
		b.pressed.connect(func() -> void:
			tool = "stamp"
			stamp_shape = shape_name
			_refresh())
		stamp_buttons.append(b)

	# parts, bottom row: four tabs (bodies, wheels, drivers, add-ons) and the parts for the open tab
	var kinds := ["body", "wheel", "driver", "extra"]
	for i in kinds.size():
		var b := _button(Vector2(10 + (i % 2) * 58, 692 + (i / 2) * 54), Vector2(54, 50), Color("5a6a9a"))
		var k: String = kinds[i]
		b.draw_fn = func(ci: CanvasItem, r: Rect2) -> void: _draw_part(ci, r.grow(-4), k, TAB_ICON[k])
		b.pressed.connect(func() -> void:
			tab = k
			_build_parts())
		tab_buttons[k] = b
	if Game.dev_tab != "":
		tab = Game.dev_tab
	_build_parts()
	_refresh()
	if Game.dev_gas:
		_dev_demo()


## Developer check: paints a sample design so screenshots can be verified.
func _dev_demo() -> void:
	color = Color("4a7dff")
	_fill()
	rainbow = true
	glitter = true
	_begin(Vector2(40, 250))
	for i in 40:
		_stroke_to(Vector2(40 + i * 19, 250 + sin(i * 0.5) * 40))
	painting = false
	rainbow = false
	tool = "stamp"
	for i in Game.stamps.size():
		color = Game.colors[(i * 2 + 2) % Game.colors.size()]
		stamp_shape = Game.stamps[i]
		_begin(Vector2(120 + i * 115, 150 + (i % 2) * 190))
	_refresh()


func _build_parts() -> void:
	if part_holder:
		part_holder.queue_free()
	part_holder = Control.new()
	part_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(part_holder)
	part_buttons = {}
	var order: Array = []
	match tab:
		"body":
			order = range(Game.bodies.size())
		"wheel":
			order = range(Game.wheels.size())
		"driver":
			order = Game.driver_order
		"extra":
			order = range(Game.extras.size())
	for n in order.size():
		var idx: int = order[n]
		var b := IconButton.make(Vector2(82, 82), Color("f2f2f7"))
		b.position = Vector2(134 + n * 88, 702)
		var k := tab
		b.draw_fn = func(ci: CanvasItem, r: Rect2) -> void: _draw_part(ci, r, k, idx)
		b.pressed.connect(func() -> void: _pick_part(k, idx))
		part_holder.add_child(b)
		part_buttons[idx] = b
	_refresh()


func _button(pos: Vector2, sz: Vector2, col: Color, icon_id := "") -> IconButton:
	var b := IconButton.make(sz, col, icon_id)
	b.position = pos
	add_child(b)
	return b


func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 590), Color("ffe9c8"))
	for i in 9:
		draw_rect(Rect2(i * 160.0, 0, 6, 590), Color("f5d9ae"))
	draw_rect(Rect2(0, 590, 1280, 210), Color("8a8fa3"))
	draw_rect(Rect2(0, 590, 1280, 10), Color("6a6f83"))
	Draw.ellipse(self, CAR_POS + Vector2(0, 6), 430, 26, Color(0, 0, 0, 0.18))
	draw_rect(Rect2(0, 686, 1280, 114), Color("3a3f55"))


func _draw_part(ci: CanvasItem, r: Rect2, kind: String, idx: int) -> void:
	var c := r.get_center()
	var f := r.size.x / 82.0
	match kind:
		"body":
			var pts := PackedVector2Array()
			for p: Vector2 in Game.bodies[idx].poly:
				pts.append(c + (p - Vector2(200, 95)) * 0.17 * f)
			ci.draw_colored_polygon(pts, Color("ff5fa2"))
			pts.append(pts[0])
			ci.draw_polyline(pts, Color("26262e"), 3.0)
		"wheel":
			Draw.wheel(ci, c, (25.0 if idx == 3 else 28.0) * f, idx)
		"driver":
			Draw.driver(ci, c + Vector2(3, 5) * f, 21.0 * f, idx)
		"extra":
			if idx == 0:
				ci.draw_arc(c, 20.0 * f, 0.0, TAU, 24, Color("9aa0ad"), 5.0)
				ci.draw_line(c + Vector2(-14, 14) * f, c + Vector2(14, -14) * f, Color("9aa0ad"), 5.0)
			else:
				var offs := [Vector2.ZERO, Vector2(8, 22), Vector2(0, 14), Vector2(40, 46), Vector2(44, 0), Vector2(-20, 10), Vector2(0, 18), Vector2(44, 46), Vector2(0, 30), Vector2(0, 20), Vector2(6, 24), Vector2(60, 4), Vector2(6, 84)]
				var sc := (0.42 if idx in [10, 11, 12] else 0.62) * f
				ci.draw_set_transform(c, 0.0, Vector2(sc, sc))
				Draw.extra(ci, idx, offs[idx])
				ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _shade(i: int) -> Color:
	var amount: float = SHADES[i]
	return base_color.lightened(amount) if amount >= 0.0 else base_color.darkened(-amount)


func _refresh() -> void:
	for i in shade_buttons.size():
		shade_buttons[i].paint(_shade(i))
		shade_buttons[i].selected = not rainbow and tool != "eraser" and _shade(i).is_equal_approx(color)
	for i in color_buttons.size():
		color_buttons[i].selected = not rainbow and tool != "eraser" and Game.colors[i] == base_color
	for i in size_buttons.size():
		size_buttons[i].selected = tool != "stamp" and BRUSH_SIZES[i] == brush_size
	for i in stamp_buttons.size():
		stamp_buttons[i].selected = tool == "stamp" and Game.stamps[i] == stamp_shape
	eraser_button.selected = tool == "eraser"
	rainbow_button.selected = rainbow
	glitter_button.selected = glitter
	for k in tab_buttons:
		tab_buttons[k].selected = k == tab
	for idx: int in part_buttons:
		var b: IconButton = part_buttons[idx]
		if tab == "extra":
			b.selected = design.extras.has(idx) or (idx == 0 and design.extras.is_empty())
		else:
			b.selected = design.get(tab) == idx
		b.cost = 0 if Game.is_unlocked(tab, idx) else Game.cost_of(tab, idx)


func _pick_part(kind: String, idx: int) -> void:
	if not Game.is_unlocked(kind, idx) and not Game.try_buy(kind, idx):
		return
	if kind == "extra":
		# add-ons switch on and off, so a car can wear several; the first button takes them all off
		if idx == 0:
			design.extras.clear()
		elif design.extras.has(idx):
			design.extras.erase(idx)
		else:
			design.extras.append(idx)
	else:
		design.set(kind, idx)
	car.rebuild()
	_refresh()
	_autosave()


func _leave(target: String) -> void:
	_autosave()
	Game.goto(target)


## Saves the car right away, so nothing is lost if the page is reloaded or closed.
func _autosave() -> void:
	design.save_paint()
	Game.save_game()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_WM_GO_BACK_REQUEST] and design:
		_autosave()


# ---- painting ----

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_begin(car.to_paint(event.position))
		else:
			if painting:
				_autosave()
			painting = false
	elif event is InputEventMouseMotion and painting:
		_stroke_to(car.to_paint(event.position))


func _begin(p: Vector2) -> void:
	if not Rect2(-100, -100, CarDesign.PAINT_W + 200, CarDesign.PAINT_H + 200).has_point(p):
		return
	_push_undo()
	if tool == "stamp":
		_stamp(p, stamp_shape, STAMP_SIZE, _next_color(40.0))
		if glitter:
			_sparkles(p, STAMP_SIZE * 0.4, 10)
		Sfx.play("tap")
		_autosave.call_deferred()
	else:
		painting = true
		last = p
		_dab(p, 0.0)
	car.refresh_paint()


func _stroke_to(p: Vector2) -> void:
	var dist := last.distance_to(p)
	var step := maxf(4.0, brush_size * 0.25)
	if dist < step:
		return
	var n := int(dist / step)
	for i in range(1, n + 1):
		_dab(last.lerp(p, float(i) / n), dist / n)
	last = p
	car.refresh_paint()


func _dab(p: Vector2, moved: float) -> void:
	if tool == "eraser":
		_stamp(p, "dot", brush_size, Color.WHITE)
		return
	_stamp(p, "dot", brush_size, _next_color(moved))
	if glitter and randf() < 0.6:
		_sparkles(p, brush_size * 0.5, 3)


func _next_color(moved: float) -> Color:
	if rainbow:
		design.rainbow = true
		hue = fposmod(hue + moved * 0.0016, 1.0)
		return Color.from_hsv(hue, 0.8, 1.0)
	return color


func _sparkles(p: Vector2, radius: float, count: int) -> void:
	design.glitter = true
	for i in count:
		var q := p + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * radius
		var s := randi_range(3, 6)
		var c: Color = [Color.WHITE, Color("fff4a8"), Color("ffd9ec")].pick_random()
		design.paint.fill_rect(Rect2i(int(q.x), int(q.y), s, s), c)


func _stamp(p: Vector2, shape_name: String, sz: int, col: Color) -> void:
	var mask := _mask(shape_name, sz)
	if not solids.has(sz):
		solids[sz] = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var solid: Image = solids[sz]
	solid.fill(col)
	design.paint.blend_rect_mask(solid, mask, Rect2i(0, 0, sz, sz), Vector2i(p) - Vector2i(sz / 2, sz / 2))


func _mask(shape_name: String, sz: int) -> Image:
	var key := "%s%d" % [shape_name, sz]
	if masks.has(key):
		return masks[key]
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half := sz * 0.5
	if shape_name == "dot":
		for y in sz:
			for x in sz:
				if Vector2(x + 0.5 - half, y + 0.5 - half).length() <= half:
					img.set_pixel(x, y, Color.WHITE)
	else:
		var pts := Draw.scaled(Draw.shape(shape_name), Vector2(half, half), half * 0.96)
		for y in sz:
			for x in sz:
				if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), pts):
					img.set_pixel(x, y, Color.WHITE)
	masks[key] = img
	return img


func _fill() -> void:
	_push_undo()
	if rainbow:
		design.rainbow = true
		var stripes := 40
		var w := CarDesign.PAINT_W / stripes
		for i in stripes:
			design.paint.fill_rect(Rect2i(i * w, 0, w, CarDesign.PAINT_H), Color.from_hsv(float(i) / stripes, 0.8, 1.0))
	else:
		design.paint.fill(color)
	if glitter:
		for i in 60:
			_sparkles(Vector2(randf() * CarDesign.PAINT_W, randf() * CarDesign.PAINT_H), 40.0, 6)
	car.refresh_paint()
	_autosave()


func _push_undo() -> void:
	var copy := Image.new()
	copy.copy_from(design.paint)
	undo.append(copy)
	if undo.size() > MAX_UNDO:
		undo.pop_front()


func _undo() -> void:
	if undo.is_empty():
		return
	design.paint.copy_from(undo.pop_back())
	car.refresh_paint()
	_autosave()
