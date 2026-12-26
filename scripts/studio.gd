extends Control
## The paint studio: paint the car with a finger, stamp stickers, swap parts.

const CAR_POS := Vector2(640, 570)
const CAR_SCALE := 2.0
const BRUSH_SIZES := [26, 52, 96]
const STAMP_SIZE := 130
const MAX_UNDO := 6

var design: CarDesign
var car: CarVisual
var tool := "brush"  # "brush", "eraser", "stamp", "sticker" (one of her own drawings), "move" or "lasso"
var magic := ""  # "", "glow" or "shift" (color-changing): magic paint on top of the color
var sticker_sel := -1
var pad: StickerPad  # the sticker drawing pad, while it is open
var page := 0
const PER_ROW := 12
const PEN_SLOT := 100
var sticker_tex := {}
var fx_solids := {}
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
var undo: Array = []  # each entry: [paint image, magic image]
var masks := {}
var solids := {}

var color_buttons: Array[IconButton] = []
var size_buttons: Array[IconButton] = []
var stamp_buttons: Array[IconButton] = []
var part_buttons := {}  # part number -> button, for the open tab
var tab := "body"
var tab_buttons := {}
var part_holder: Control
const TAB_ICON := {"body": 0, "wheel": 0, "driver": 0, "extra": 1, "stamp": 0, "sticker": PEN_SLOT}
var eraser_button: IconButton
var rainbow_button: IconButton
var glitter_button: IconButton
var glow_button: IconButton
var shift_button: IconButton
var move_button: IconButton
var lasso_button: IconButton
var lasso: LassoLine
var lasso_pts := PackedVector2Array()  # the loop she is drawing, in paint pictures pixels
var turn_button: IconButton
var grabbed := -1  # the add-on being moved
var grab_offset := Vector2.ZERO
var ring: Ring


## The loop she draws with the lasso: a bright line with a dark edge, closed with a dashed line back to the start.
class LassoLine extends Node2D:
	var pts := PackedVector2Array()

	func _draw() -> void:
		if pts.size() < 2:
			return
		draw_polyline(pts, Color(0.15, 0.15, 0.2, 0.7), 9.0, true)
		draw_polyline(pts, Color("ffe14a"), 5.0, true)
		draw_dashed_line(pts[pts.size() - 1], pts[0], Color("ffe14a"), 4.0, 14.0)


## A yellow ring around the add-on she is moving.
class Ring extends Node2D:
	func _draw() -> void:
		draw_arc(Vector2.ZERO, 46.0, 0.0, TAU, 32, Color("ffe14a"), 5.0)
		draw_arc(Vector2.ZERO, 52.0, 0.0, TAU, 32, Color(0.15, 0.15, 0.2, 0.6), 3.0)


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
			if tool in ["eraser", "move"]:
				tool = "brush"
			_refresh())
		color_buttons.append(b)

	# lighter and darker shades of the picked color
	for i in SHADES.size():
		var b := _button(Vector2(180, 130 + i * 60), Vector2(54, 54), Color.WHITE)
		b.pressed.connect(func() -> void:
			color = _shade(i)
			rainbow = false
			if tool in ["eraser", "move"]:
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
			if tool in ["stamp", "sticker", "move"]:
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
		if tool in ["eraser", "move"]:
			tool = "brush"
		_refresh())
	glitter_button = _button(Vector2(rx[0], 364), Vector2(70, 70), Color("3a3a5a"), "glitter")
	glitter_button.pressed.connect(func() -> void:
		glitter = not glitter
		if tool in ["eraser", "move"]:
			tool = "brush"
		_refresh())
	glow_button = _button(Vector2(rx[1], 364), Vector2(70, 70), Color("3a3a5a"), "glow")
	glow_button.pressed.connect(func() -> void: _set_magic("glow"))
	shift_button = _button(Vector2(rx[0], 442), Vector2(70, 70), Color("3a3a5a"), "shift")
	shift_button.pressed.connect(func() -> void: _set_magic("shift"))
	# the hand moves add-ons around the car; the arrow turns the picked add-on a quarter turn
	move_button = _button(Vector2(rx[1], 442), Vector2(70, 70), Color("2f8a6a"), "move")
	move_button.pressed.connect(func() -> void:
		tool = "brush" if tool == "move" else "move"
		if tool == "move" and (grabbed < 0 or not design.extras.has(grabbed)):
			grabbed = design.extras.back() if not design.extras.is_empty() else -1
		_refresh())
	# the lasso: circle an area, and the paint goes only inside the circle
	lasso_button = _button(Vector2(rx[0], 520), Vector2(70, 70), Color("5a6a9a"), "lasso")
	lasso_button.pressed.connect(func() -> void:
		tool = "brush" if tool == "lasso" else "lasso"
		_refresh())
	turn_button = _button(Vector2(rx[1], 520), Vector2(70, 70), Color("2f8a6a"), "flipf")
	turn_button.pressed.connect(_turn_grabbed)
	ring = Ring.new()
	ring.visible = false
	car.box.add_child(ring)
	lasso = LassoLine.new()
	add_child(lasso)

	# bottom row: six tabs (bodies, wheels, drivers, add-ons, stamps, her own stickers) and the things in the open tab
	var kinds := ["body", "wheel", "driver", "extra", "stamp", "sticker"]
	for i in kinds.size():
		var b := _button(Vector2(8 + (i % 3) * 62, 692 + (i / 3) * 54), Vector2(58, 50), Color("5a6a9a"))
		var k: String = kinds[i]
		b.draw_fn = func(ci: CanvasItem, r: Rect2) -> void: _draw_part(ci, r.grow(-4), k, TAB_ICON[k], true)
		b.pressed.connect(func() -> void:
			tab = k
			page = 0
			_build_parts())
		tab_buttons[k] = b
	if Game.dev_tab != "" and Game.dev_tab != "lasso":
		tab = "sticker" if Game.dev_tab == "pad" else Game.dev_tab
	_build_parts()
	_refresh()
	if Game.dev_gas:
		_dev_demo()


## Developer check: paints a sample design so screenshots can be verified.
func _dev_demo() -> void:
	color = Color("4a7dff")
	_fill()
	if Game.dev_tab == "lasso":
		_dev_lasso()
		return
	rainbow = true
	glitter = true
	_begin(Vector2(40, 250))
	for i in 40:
		_stroke_to(Vector2(40 + i * 19, 250 + sin(i * 0.5) * 40))
	painting = false
	rainbow = false
	glitter = false
	# a glowing stripe and a color-changing stripe
	color = Color("ffe14a")
	magic = "glow"
	_begin(Vector2(60, 300))
	_stroke_to(Vector2(760, 300))
	painting = false
	color = Color("ff4d4d")
	magic = "shift"
	_begin(Vector2(60, 235))
	_stroke_to(Vector2(760, 235))
	painting = false
	magic = ""
	tool = "stamp"
	for i in Game.stamps.size():
		color = Game.colors[(i * 2 + 2) % Game.colors.size()]
		stamp_shape = Game.stamps[i]
		_begin(Vector2(90 + (i % 6) * 125, 70 + (i / 6) * 110))
	# draw a sticker on the pad and stamp it
	_open_pad(0)
	color = Color("ff7ab8")
	tool = "brush"
	pad.dab_line(Vector2(30, 80), Vector2(130, 80))
	pad.dab_line(Vector2(80, 30), Vector2(80, 130))
	color = Color("4ad3e8")
	pad.dab_line(Vector2(40, 40), Vector2(120, 120))
	if Game.dev_tab != "pad":
		pad.finish()
		_begin(Vector2(700, 250))
		tab = Game.dev_tab if Game.dev_tab != "" else "body"
		page = Game.dev_page
		for e: int in Game.dev_wear:
			if e >= 100:
				design.wheel = e - 100
			else:
				design.extras.append(e)
		if Game.dev_tab == "move":
			for e: int in design.extras:
				design.extra_pos[str(e)] = [70.0, 90.0, 1]
			tool = "move"
			grabbed = design.extras.back() if not design.extras.is_empty() else -1
			tab = "extra"
		car.rebuild()
		_build_parts()
	_refresh()


## Developer check (`--tab=lasso`): circles a pink oval, a rainbow star and a glowing yellow bow-tie loop that crosses itself.
func _dev_lasso() -> void:
	tool = "lasso"
	var loops := [
		[Color("ff5fa2"), "", false, _oval(Vector2(220, 200), 130, 80)],
		[Color.WHITE, "", true, _star(Vector2(560, 190), 110, 45)],
		[Color("ffe14a"), "glow", false, [Vector2(330, 90), Vector2(480, 320), Vector2(480, 90), Vector2(330, 320)]],
	]
	for l in loops:
		color = l[0]
		rainbow = l[2]
		magic = l[1]
		lasso_pts = PackedVector2Array(l[3])
		_lasso_show()
		_lasso_done()
	rainbow = false
	magic = ""
	car.refresh_paint()
	_refresh()


func _oval(c: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 40:
		out.append(c + Vector2(cos(TAU * i / 40.0) * rx, sin(TAU * i / 40.0) * ry))
	return out


func _star(c: Vector2, ro: float, ri: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 10:
		var r := ro if i % 2 == 0 else ri
		out.append(c + Vector2.from_angle(-PI / 2 + TAU * i / 10.0) * r)
	return out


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
		"stamp":
			order = range(Game.stamps.size())
		"sticker":
			order = range(Game.STICKER_SLOTS)
			order.append(PEN_SLOT)
	# more things than fit in one row: show a page at a time, with an arrow to the next page
	var per := PER_ROW
	var pages := 1
	if order.size() > PER_ROW:
		per = PER_ROW - 1
		pages = ceili(order.size() / float(per))
	page = page % pages
	var shown := order.slice(page * per, page * per + per)
	for n in shown.size():
		var idx: int = shown[n]
		var b := IconButton.make(Vector2(82, 82), Color("f2f2f7"))
		b.position = Vector2(202 + n * 88, 702)
		var k := tab
		b.draw_fn = func(ci: CanvasItem, r: Rect2) -> void: _draw_part(ci, r, k, idx)
		b.pressed.connect(func() -> void: _pick_part(k, idx))
		part_holder.add_child(b)
		part_buttons[idx] = b
	if pages > 1:
		var more := IconButton.make(Vector2(82, 82), Color("ff8a2a"), "next")
		more.position = Vector2(202 + (PER_ROW - 1) * 88, 702)
		more.pressed.connect(func() -> void:
			page += 1
			_build_parts())
		part_holder.add_child(more)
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


func _draw_part(ci: CanvasItem, r: Rect2, kind: String, idx: int, on_tab := false) -> void:
	var c := r.get_center()
	var f := r.size.x / 82.0
	match kind:
		"stamp":
			for pts: PackedVector2Array in Draw.shape_parts(Game.stamps[idx]):
				ci.draw_colored_polygon(Draw.scaled(pts, c, 27.0 * f), Color.WHITE if on_tab else Color("7a5ab8"))
		"sticker":
			if idx == PEN_SLOT:
				Draw.icon(ci, "pencil", r.grow(-14 * f), Color.WHITE)
			elif Game.stickers[idx] != null:
				ci.draw_texture_rect(_sticker_texture(idx), r.grow(-7), false)
			else:
				Draw.icon(ci, "plus", r.grow(-24), Color("b9bfd0"))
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
				var offs := [Vector2.ZERO, Vector2(8, 22), Vector2(0, 14), Vector2(40, 46), Vector2(44, 0), Vector2(-20, 10), Vector2(0, 18), Vector2(44, 46), Vector2(0, 30), Vector2(0, 20), Vector2(6, 24), Vector2(60, 4), Vector2(6, 84),
					Vector2(0, 24), Vector2(22, 50), Vector2(8, 40), Vector2(0, 46), Vector2(-2, 46), Vector2(-16, 8), Vector2(0, 34), Vector2(16, 62), Vector2(0, 48), Vector2(0, 22), Vector2(-10, 42), Vector2(70, -8)]
				var sc := (0.42 if idx in [10, 11, 12, 19, 20, 21, 24] else 0.62) * f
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
		size_buttons[i].selected = tool not in ["stamp", "sticker"] and BRUSH_SIZES[i] == brush_size
	eraser_button.selected = tool == "eraser"
	rainbow_button.selected = rainbow
	glitter_button.selected = glitter
	move_button.selected = tool == "move"
	lasso_button.selected = tool == "lasso"
	turn_button.visible = tool == "move"
	_place_ring()
	glow_button.selected = magic == "glow"
	shift_button.selected = magic == "shift"
	for k in tab_buttons:
		tab_buttons[k].selected = k == tab
	for idx: int in part_buttons:
		var b: IconButton = part_buttons[idx]
		match tab:
			"extra":
				b.selected = design.extras.has(idx) or (idx == 0 and design.extras.is_empty())
			"stamp":
				b.selected = tool == "stamp" and Game.stamps[idx] == stamp_shape
			"sticker":
				b.selected = tool == "sticker" and sticker_sel == idx
			_:
				b.selected = design.get(tab) == idx
		b.queue_redraw()
		b.cost = 0 if Game.is_unlocked(tab, idx) else Game.cost_of(tab, idx)


func _place_ring() -> void:
	ring.visible = tool == "move" and car.extra_nodes.has(grabbed)
	if ring.visible:
		ring.position = car.extra_nodes[grabbed].position


## Where add-on `e` sits, as [dx, dy, quarter turns] from its usual spot.
func _extra_at(e: int) -> Array:
	return design.extra_pos.get(str(e), [0.0, 0.0, 0])


func _turn_grabbed() -> void:
	if not design.extras.has(grabbed):
		return
	var at := _extra_at(grabbed)
	design.extra_pos[str(grabbed)] = [at[0], at[1], (int(at[2]) + 1) % 4]
	car.rebuild()
	_place_ring()
	_autosave()


## Hand tool: pick up the add-on nearest the finger and drag it. `q` is in car units.
func _grab(q: Vector2) -> void:
	var best := -1
	var best_d := 150.0
	for e: int in car.extra_nodes:
		var d: float = car.extra_nodes[e].position.distance_to(q)
		if d < best_d:
			best_d = d
			best = e
	if best < 0:
		return
	grabbed = best
	grab_offset = car.extra_nodes[best].position - q
	painting = true
	_place_ring()


func _drag(q: Vector2) -> void:
	if not car.extra_nodes.has(grabbed):
		return
	var b: Dictionary = Game.bodies[design.body]
	var anchor: Vector2 = b[Draw.EXTRA_ANCHOR[grabbed]]
	var target := (q + grab_offset).clamp(Vector2(-40, -90), Vector2(440, 200))
	var at := _extra_at(grabbed)
	design.extra_pos[str(grabbed)] = [target.x - anchor.x, target.y - anchor.y, at[2]]
	var node: Node2D = car.extra_nodes[grabbed]
	if node.get_parent() != car.moved_holder:
		car.rebuild()
	else:
		node.position = target
	_place_ring()


## Tapping a passenger in the window swaps it for the next animal she owns.
func _tap_passenger(q: Vector2) -> bool:
	var spots := car.seat_spots()
	for i in spots.size():
		if spots[i].distance_to(q) < 26.0:
			while design.passengers.size() < spots.size():
				design.passengers.append(design.passenger(design.passengers.size()))
			var pos: int = Game.driver_order.find(design.passengers[i])
			for step in Game.driver_order.size():
				pos = (pos + 1) % Game.driver_order.size()
				if Game.is_unlocked("driver", Game.driver_order[pos]):
					break
			design.passengers[i] = Game.driver_order[pos]
			car.rebuild()
			Sfx.play("tap")
			_autosave()
			return true
	return false


func _set_magic(kind: String) -> void:
	magic = "" if magic == kind else kind
	if tool in ["eraser", "move"]:
		tool = "brush"
	_refresh()


func _sticker_texture(idx: int) -> ImageTexture:
	if not sticker_tex.has(idx):
		sticker_tex[idx] = ImageTexture.create_from_image(Game.stickers[idx])
	return sticker_tex[idx]


func _open_pad(slot: int) -> void:
	if pad:
		pad.finish()
	pad = StickerPad.new(self, slot)
	add_child(pad)
	car.visible = false
	if tool in ["sticker", "eraser", "move"]:
		tool = "brush"
	_refresh()


## Called by the pad when she taps the check mark.
func pad_closed(slot: int, has_drawing: bool) -> void:
	pad = null
	car.visible = true
	sticker_tex.erase(slot)
	if has_drawing:
		tool = "sticker"
		sticker_sel = slot
	elif tool == "sticker" and sticker_sel == slot:
		tool = "brush"
	tab = "sticker"
	_build_parts()


func _pick_part(kind: String, idx: int) -> void:
	if kind == "stamp":
		tool = "stamp"
		stamp_shape = Game.stamps[idx]
		_refresh()
		return
	if kind == "sticker":
		if idx == PEN_SLOT:
			# the pencil: change the sticker she has picked, or start a new one
			var slot := sticker_sel if tool == "sticker" else Game.stickers.find(null)
			_open_pad(maxi(slot, 0))
		elif Game.stickers[idx] == null:
			_open_pad(idx)
		else:
			if pad:
				pad.finish()
			tool = "sticker"
			sticker_sel = idx
			_refresh()
		return
	if not Game.is_unlocked(kind, idx) and not Game.try_buy(kind, idx):
		return
	if kind == "extra":
		# add-ons switch on and off, so a car can wear several; the first button takes them all off
		if idx == 0:
			design.extras.clear()
			design.extra_pos.clear()
		elif design.extras.has(idx):
			design.extras.erase(idx)
		else:
			design.extras.append(idx)
			grabbed = idx
	else:
		design.set(kind, idx)
	car.rebuild()
	_refresh()
	_autosave()


func _leave(target: String) -> void:
	if pad:
		pad.finish()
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
	if pad:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_begin(car.to_paint(event.position))
		else:
			if lasso_pts.size() > 0:
				_lasso_done()
			elif painting:
				_autosave()
			painting = false
	elif event is InputEventMouseMotion and lasso_pts.size() > 0:
		var q: Vector2 = car.to_paint(event.position)
		if lasso_pts[lasso_pts.size() - 1].distance_to(q) >= 6.0:
			lasso_pts.append(q)
			_lasso_show()
	elif event is InputEventMouseMotion and painting:
		_stroke_to(car.to_paint(event.position))


func _begin(p: Vector2) -> void:
	if not Rect2(-100, -200, CarDesign.PAINT_W + 200, CarDesign.PAINT_H + 300).has_point(p):
		return
	if tool == "move":
		_grab(p * 0.5)
		return
	if tool == "lasso":
		lasso_pts = PackedVector2Array([p])
		_lasso_show()
		return
	if _tap_passenger(p * 0.5):
		return
	_push_undo()
	if tool == "stamp":
		_stamp(p, stamp_shape, STAMP_SIZE, _next_color(40.0))
		if glitter:
			_sparkles(p, STAMP_SIZE * 0.4, 10)
		Sfx.play("tap")
		_autosave.call_deferred()
	elif tool == "sticker" and sticker_sel >= 0 and Game.stickers[sticker_sel] != null:
		_stamp_sticker(p)
		Sfx.play("tap")
		_autosave.call_deferred()
	else:
		painting = true
		last = p
		_dab(p, 0.0)
	car.refresh_paint()


func _stroke_to(p: Vector2) -> void:
	if tool == "move":
		_drag(p * 0.5)
		return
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


## What the stroke writes on the magic map: glow, color-changing, or plain (which paints over magic).
func _fx_color() -> Color:
	if tool != "eraser":
		if magic == "glow":
			design.magic = true
			return Color(1, 0, 0, 1)
		if magic == "shift":
			design.magic = true
			return Color(0, 1, 0, 1)
	return Color.BLACK


func _sparkles(p: Vector2, radius: float, count: int) -> void:
	design.glitter = true
	for i in count:
		var q := p + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * radius
		var s := randi_range(3, 6)
		var c: Color = [Color.WHITE, Color("fff4a8"), Color("ffd9ec")].pick_random()
		design.paint.fill_rect(Rect2i(int(q.x), int(q.y), s, s), c)


func solid(cache: Dictionary, sz: int, col: Color) -> Image:
	if not cache.has(sz):
		cache[sz] = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var img: Image = cache[sz]
	img.fill(col)
	return img


func _stamp(p: Vector2, shape_name: String, sz: int, col: Color) -> void:
	var m := mask(shape_name, sz)
	var rect := Rect2i(0, 0, sz, sz)
	var dst := Vector2i(p) - Vector2i(sz / 2, sz / 2)
	design.paint.blend_rect_mask(solid(solids, sz, col), m, rect, dst)
	var fx_col := _fx_color()
	if design.magic:
		design.fx.blend_rect_mask(solid(fx_solids, sz, fx_col), m, rect, dst)


func _stamp_sticker(p: Vector2) -> void:
	var img: Image = Game.stickers[sticker_sel]
	var n := Game.STICKER_SIZE
	var rect := Rect2i(0, 0, n, n)
	var dst := Vector2i(p) - Vector2i(n / 2, n / 2)
	design.paint.blend_rect(img, rect, dst)
	var fx_col := _fx_color()
	if design.magic:
		design.fx.blend_rect_mask(solid(fx_solids, n, fx_col), img, rect, dst)


func mask(shape_name: String, sz: int) -> Image:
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
		var parts: Array = []
		for pts: PackedVector2Array in Draw.shape_parts(shape_name):
			parts.append(Draw.scaled(pts, Vector2(half, half), half * 0.96))
		for y in sz:
			for x in sz:
				for pts: PackedVector2Array in parts:
					if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), pts):
						img.set_pixel(x, y, Color.WHITE)
						break
	masks[key] = img
	return img


func _lasso_show() -> void:
	var out := PackedVector2Array()
	for q in lasso_pts:
		out.append(car.box.to_global(q * 0.5))
	lasso.pts = out
	lasso.queue_redraw()


## She lifted her finger: close the loop and paint inside it.
func _lasso_done() -> void:
	var pts := lasso_pts
	lasso_pts = PackedVector2Array()
	lasso.pts = PackedVector2Array()
	lasso.queue_redraw()
	if pts.size() < 4:
		return
	_push_undo()
	if not fill_polygon(pts):
		undo.pop_back()
		return
	Sfx.play("tap")
	car.refresh_paint()
	_autosave()


## Paints the current color (rainbow, glitter and magic too) inside a loop, in paint pictures pixels.
## Returns false if the loop is too small to hold anything.
func fill_polygon(pts: PackedVector2Array) -> bool:
	var W := CarDesign.PAINT_W
	var H := CarDesign.PAINT_H
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for q in pts:
		lo = lo.min(q)
		hi = hi.max(q)
	var x0 := clampi(int(floor(lo.x)), 0, W)
	var y0 := clampi(int(floor(lo.y)), 0, H)
	var x1 := clampi(int(ceil(hi.x)), 0, W)
	var y1 := clampi(int(ceil(hi.y)), 0, H)
	if x1 - x0 < 4 or y1 - y0 < 4:
		return false
	var bw := x1 - x0
	var bh := y1 - y0
	# scanline fill, even-odd, so a loop that crosses itself still works
	var m := Image.create(bw, bh, false, Image.FORMAT_RGBA8)
	var n := pts.size()
	var covered := 0
	for y in bh:
		var yy := y0 + y + 0.5
		var xs: Array[float] = []
		for i in n:
			var a := pts[i]
			var b := pts[(i + 1) % n]
			if (a.y <= yy and b.y > yy) or (b.y <= yy and a.y > yy):
				xs.append(a.x + (yy - a.y) / (b.y - a.y) * (b.x - a.x))
		xs.sort()
		for k in range(0, xs.size() - 1, 2):
			var xa := clampi(int(round(xs[k])) - x0, 0, bw)
			var xb := clampi(int(round(xs[k + 1])) - x0, 0, bw)
			if xb > xa:
				m.fill_rect(Rect2i(xa, y, xb - xa, 1), Color.WHITE)
				covered += xb - xa
	if covered < 16:
		return false
	var src := Image.create(bw, bh, false, Image.FORMAT_RGBA8)
	if rainbow:
		design.rainbow = true
		var stripes := 40
		var w := W / stripes
		for i in stripes:
			var sx := i * w - x0
			var sa := maxi(sx, 0)
			var sb := mini(sx + w, bw)
			if sb > sa:
				src.fill_rect(Rect2i(sa, 0, sb - sa, bh), Color.from_hsv(float(i) / stripes, 0.8, 1.0))
	else:
		src.fill(color)
	var rect := Rect2i(0, 0, bw, bh)
	design.paint.blend_rect_mask(src, m, rect, Vector2i(x0, y0))
	var fx_col := _fx_color()
	if design.magic:
		var fx_src := Image.create(bw, bh, false, Image.FORMAT_RGBA8)
		fx_src.fill(fx_col)
		design.fx.blend_rect_mask(fx_src, m, rect, Vector2i(x0, y0))
	if glitter:
		var sparks := int(covered / 900.0) + 2
		for i in sparks * 4:
			var q := Vector2(randi_range(0, bw - 1), randi_range(0, bh - 1))
			if m.get_pixelv(Vector2i(q)).a > 0.5:
				_sparkles(q + Vector2(x0, y0), 14.0, 3)
	return true


func _fill() -> void:
	if pad:
		pad.fill(color)
		return
	_push_undo()
	if rainbow:
		design.rainbow = true
		var stripes := 40
		var w := CarDesign.PAINT_W / stripes
		for i in stripes:
			design.paint.fill_rect(Rect2i(i * w, 0, w, CarDesign.PAINT_H), Color.from_hsv(float(i) / stripes, 0.8, 1.0))
	else:
		design.paint.fill(color)
	var was_eraser := tool == "eraser"
	if was_eraser:
		tool = "brush"
	var fx_col := _fx_color()
	if design.magic:
		design.fx.fill(fx_col)
	if glitter:
		for i in 60:
			_sparkles(Vector2(randf() * CarDesign.PAINT_W, randf() * CarDesign.PAINT_H), 40.0, 6)
	car.refresh_paint()
	_refresh()
	_autosave()


func _push_undo() -> void:
	var copy := Image.new()
	copy.copy_from(design.paint)
	var fx_copy: Image = null
	if design.magic:
		fx_copy = Image.new()
		fx_copy.copy_from(design.fx)
	undo.append([copy, fx_copy])
	if undo.size() > MAX_UNDO:
		undo.pop_front()


func _undo() -> void:
	if pad:
		pad.undo()
		return
	if undo.is_empty():
		return
	var entry: Array = undo.pop_back()
	design.paint.copy_from(entry[0])
	if entry[1] != null:
		design.fx.copy_from(entry[1])
	elif design.magic:
		design.fx.fill(Color.BLACK)
	car.refresh_paint()
	_autosave()


## The sticker pad: a big square where she draws her own sticker with the same colors and brushes.
class StickerPad extends Control:
	const ORIGIN := Vector2(40, 20)
	const ZOOM := 3.0
	var studio: Control
	var slot := 0
	var img: Image
	var tex: ImageTexture
	var drawing := false
	var last := Vector2.ZERO
	var undo_stack: Array[Image] = []
	var small_solids := {}

	func _init(st: Control, slot_index: int) -> void:
		studio = st
		slot = slot_index
		position = Vector2(360, 106)
		size = Vector2(560, 576)
		var n := Game.STICKER_SIZE
		img = Image.create(n, n, false, Image.FORMAT_RGBA8)
		if Game.stickers[slot] != null:
			img.copy_from(Game.stickers[slot])
		tex = ImageTexture.create_from_image(img)
		var trash := IconButton.make(Vector2(120, 56), Color("e85a5a"), "trash")
		trash.position = Vector2(40, 510)
		trash.pressed.connect(func() -> void:
			_snapshot()
			img.fill(Color(0, 0, 0, 0))
			tex.update(img))
		add_child(trash)
		var done := IconButton.make(Vector2(160, 56), Color("3fbf5a"), "check")
		done.position = Vector2(360, 510)
		done.pressed.connect(finish)
		add_child(done)

	func _draw() -> void:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("f2f2f7")
		sb.set_corner_radius_all(28)
		sb.set_border_width_all(6)
		sb.border_color = Color("7a5ab8")
		sb.shadow_color = Color(0, 0, 0, 0.3)
		sb.shadow_size = 12
		draw_style_box(sb, Rect2(Vector2.ZERO, size))
		var side := Game.STICKER_SIZE * ZOOM
		for y in 8:
			for x in 8:
				draw_rect(Rect2(ORIGIN + Vector2(x, y) * side / 8.0, Vector2(side, side) / 8.0), Color("ffffff") if (x + y) % 2 == 0 else Color("e4e6ee"))
		draw_texture_rect(tex, Rect2(ORIGIN, Vector2(side, side)), false)
		draw_rect(Rect2(ORIGIN, Vector2(side, side)), Color("26262e"), false, 4.0)

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				var q: Vector2 = (event.position - ORIGIN) / ZOOM
				if Rect2(-10, -10, Game.STICKER_SIZE + 20, Game.STICKER_SIZE + 20).has_point(q):
					_snapshot()
					if studio.tool == "stamp":
						_put(q, studio.stamp_shape, 76)
					else:
						drawing = true
						last = q
						_put(q, "dot", _brush())
					_changed()
			else:
				drawing = false
		elif event is InputEventMouseMotion and drawing:
			dab_line(last, (event.position - ORIGIN) / ZOOM)

	func _brush() -> int:
		return maxi(6, int(studio.brush_size / ZOOM))

	func dab_line(from: Vector2, to: Vector2) -> void:
		var sz := _brush()
		var n := maxi(1, int(from.distance_to(to) / maxf(2.0, sz * 0.25)))
		for i in range(1, n + 1):
			_put(from.lerp(to, float(i) / n), "dot", sz)
		last = to
		_changed()

	func _put(q: Vector2, shape_name: String, sz: int) -> void:
		var m: Image = studio.mask(shape_name, sz)
		var dst := Vector2i(q) - Vector2i(sz / 2, sz / 2)
		if studio.tool == "eraser":
			for y in sz:
				for x in sz:
					var t := dst + Vector2i(x, y)
					if m.get_pixel(x, y).a > 0.5 and t.x >= 0 and t.y >= 0 and t.x < img.get_width() and t.y < img.get_height():
						img.set_pixelv(t, Color(0, 0, 0, 0))
		else:
			var col: Color = studio._next_color(3.0)
			img.blend_rect_mask(studio.solid(small_solids, sz, col), m, Rect2i(0, 0, sz, sz), dst)

	func fill(col: Color) -> void:
		_snapshot()
		img.fill(col)
		_changed()

	func undo() -> void:
		if undo_stack.is_empty():
			return
		img.copy_from(undo_stack.pop_back())
		_changed()

	func _snapshot() -> void:
		var copy := Image.new()
		copy.copy_from(img)
		undo_stack.append(copy)
		if undo_stack.size() > 6:
			undo_stack.pop_front()

	func _changed() -> void:
		tex.update(img)
		queue_redraw()

	## Saves the sticker (or empties the slot if nothing is drawn) and closes the pad.
	func finish() -> void:
		var has_drawing := not img.is_invisible()
		if has_drawing:
			Game.save_sticker(slot, img)
		else:
			Game.stickers[slot] = null
			if FileAccess.file_exists(Game.sticker_path(slot)):
				DirAccess.remove_absolute(Game.sticker_path(slot))
		queue_free()
		studio.pad_closed(slot, has_drawing)
