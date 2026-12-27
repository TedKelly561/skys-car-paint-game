extends Control
## The paint studio: paint the car with a finger, stamp stickers, swap parts.

const CAR_POS := Vector2(640, 570)
const CAR_SCALE := 2.0
const BRUSH_SIZES := [26, 52, 96]
const STAMP_SIZE := 130
const MAX_UNDO := 6

var design: CarDesign
var car: CarVisual
var tool := "brush"  # "brush", "eraser", "stamp" or "sticker" (one of her own drawings)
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
const TAB_ICON := {"body": 0, "wheel": 0, "driver": 0, "extra": 1, "stamp": 0, "sticker": PEN_SLOT, "pattern": 2}
var pattern := -1  # the pattern paint she picked, or -1 for plain color
var pattern_canvas := {}  # "pattern:picture" -> the pattern tiled over a whole paint picture
var pattern_tex := {}
const PAD := 200  # extra pattern round each paint picture, so blobs at the edges still find pattern
var eraser_button: IconButton
var rainbow_button: IconButton
var glitter_button: IconButton
var glow_button: IconButton
var shift_button: IconButton
var move_button: IconButton
var turn_button: IconButton
var grabbed := -1  # the add-on being moved
var grab_offset := Vector2.ZERO
var ring: Ring
var view3d: Paint3D  # the 3D painting view, made the first time she taps "3D"
var in3d := false
var three_button: IconButton
var lock_button: IconButton  # holds the 3D car still while she paints
var dirty := 0  # paint pictures changed since the car was last redrawn: 1 right, 2 left, 4 band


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
	# 3D: paint the whole car, spinning it round to reach every side
	three_button = _button(Vector2(915, 20), Vector2(110, 90), Color("7a5af0"))
	three_button.label = "3D"
	three_button.label_size = 40
	three_button.pressed.connect(func() -> void: _set_3d(not in3d))
	# the padlock, across from the 3D button: tap to hold the car still, tap again to let it move
	lock_button = _button(Vector2(255, 20), Vector2(110, 90), Color("5a6a9a"))
	lock_button.draw_fn = _draw_lock
	lock_button.visible = false
	lock_button.pressed.connect(func() -> void:
		view3d.set_locked(not view3d.locked)
		lock_button.selected = view3d.locked
		lock_button.paint(Color("e8742a") if view3d.locked else Color("5a6a9a"))
		lock_button.queue_redraw())

	# colors, left side
	for i in Game.colors.size():
		var b := _button(Vector2(20 + (i % 2) * 78, 130 + (i / 2) * 78), Vector2(70, 70), Game.colors[i])
		var c: Color = Game.colors[i]
		b.pressed.connect(func() -> void:
			color = c
			base_color = c
			rainbow = false
			pattern = -1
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
			pattern = -1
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
		pattern = -1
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
		if in3d:
			_set_3d(false)
		tool = "brush" if tool == "move" else "move"
		if tool == "move" and (grabbed < 0 or not design.extras.has(grabbed)):
			grabbed = design.extras.back() if not design.extras.is_empty() else -1
		_refresh())
	turn_button = _button(Vector2(rx[1], 520), Vector2(70, 70), Color("2f8a6a"), "flipf")
	turn_button.pressed.connect(_turn_grabbed)
	ring = Ring.new()
	ring.visible = false
	car.box.add_child(ring)

	# bottom row: six tabs (bodies, wheels, drivers, add-ons, stamps, her own stickers) and the things in the open tab
	var kinds := ["body", "wheel", "driver", "extra", "stamp", "sticker", "pattern"]
	for i in kinds.size():
		var b := _button(Vector2(8 + (i % 4) * 48, 692 + (i / 4) * 54), Vector2(44, 50), Color("5a6a9a"))
		var k: String = kinds[i]
		b.draw_fn = func(ci: CanvasItem, r: Rect2) -> void: _draw_part(ci, r.grow(-4), k, TAB_ICON[k], true)
		b.pressed.connect(func() -> void:
			tab = k
			page = 0
			_build_parts())
		tab_buttons[k] = b
	if Game.dev_tab != "":
		tab = "sticker" if Game.dev_tab == "pad" else Game.dev_tab
	if Game.dev_tab.begins_with("3d"):
		tab = "stamp"
	_build_parts()
	_refresh()
	if Game.dev_gas:
		_dev_demo()
	if Game.dev_tab.begins_with("3d"):
		_dev_3d()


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
		tab = Game.dev_tab if Game.dev_tab != "" and not Game.dev_tab.begins_with("3d") else "body"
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


## Developer check of 3D painting (--tab=3d): paints strokes, stamps and a
## sticker on both sides and the roof by "touching" the 3D car on screen.
func _dev_3d() -> void:
	_set_3d(true)
	for i in 3:
		await get_tree().process_frame
	var v := view3d
	var strokes := [
		[0.75, 0.32, Color("ffe14a"), [Vector2(200, 340), Vector2(640, 300)]],
		[0.75, 0.32, Color("26c281"), [Vector2(300, 250), Vector2(560, 250)]],
		[0.75 + PI, 0.32, Color("ff4d4d"), [Vector2(200, 340), Vector2(640, 300)]],
		[1.57, 1.25, Color("4a7dff"), [Vector2(425, 150), Vector2(425, 480)]],
		[1.57, 1.25, Color("ff7ab8"), [Vector2(250, 300), Vector2(600, 300)]],
	]
	var pats := [2, 5, 7, 8, 10]  # with --tab=3dp the strokes use pattern paints
	var with_pats: bool = Game.dev_tab == "3dp"
	if with_pats:
		pattern = 0
		_fill()
	var n_stroke := 0
	for st: Array in strokes:
		if with_pats:
			pattern = pats[n_stroke]
		n_stroke += 1
		v.yaw = st[0]
		v.pitch = st[1]
		v.turn(Vector2.ZERO)
		color = st[2]
		tool = "brush"
		var pts: Array = st[3]
		# start in the middle of the stroke (on the car), then sweep to each end
		var mid: Vector2 = (pts[0] as Vector2).lerp(pts[1], 0.5)
		v.press(mid)
		for k in 12:
			v.move(mid.lerp(pts[0], (k + 1) / 12.0))
		for k in 24:
			v.move((pts[0] as Vector2).lerp(pts[1], (k + 1) / 24.0))
		v.release()
	# stamps on the roof and on the left side
	tool = "stamp"
	stamp_shape = "star"
	color = Color("ffe14a")
	v.press(Vector2(425, 330))
	v.release()
	v.yaw = 0.75 + PI
	v.pitch = 0.32
	v.turn(Vector2.ZERO)
	stamp_shape = "heart"
	color = Color("b04aff")
	v.press(Vector2(420, 330))
	v.release()
	tool = "brush"
	if Game.dev_tab == "3dg":
		v.yaw = 0.75; v.pitch = 0.32; v.turn(Vector2.ZERO)
		glitter = true
		color = Color("ff5fa2")
		v.press(Vector2(250, 330))
		for k in 30:
			v.move(Vector2(250 + k * 12, 330 - sin(k * 0.3) * 40))
		v.release()
		glitter = false
	var view: String = Game.dev_tab.get_slice("=", 0)
	if with_pats:
		pattern = 4
		tool = "stamp"
		v.press(Vector2(330, 300))
		v.release()
		tool = "brush"
	v.yaw = {"3d": 0.75, "3dl": 0.75 + PI, "3dt": 1.2}.get(view, 0.75)
	v.pitch = {"3dt": 0.9}.get(view, 0.32)
	v.turn(Vector2.ZERO)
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
		"stamp":
			order = range(Game.stamps.size())
		"sticker":
			order = range(Game.STICKER_SLOTS)
			order.append(PEN_SLOT)
		"pattern":
			order = range(Game.PATTERNS.size())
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
	if not in3d:
		Draw.ellipse(self, CAR_POS + Vector2(0, 6), 430, 26, Color(0, 0, 0, 0.18))
	draw_rect(Rect2(0, 686, 1280, 114), Color("3a3f55"))


func _draw_part(ci: CanvasItem, r: Rect2, kind: String, idx: int, on_tab := false) -> void:
	var c := r.get_center()
	var f := r.size.x / 82.0
	match kind:
		"pattern":
			if not pattern_tex.has(idx):
				pattern_tex[idx] = ImageTexture.create_from_image(Game.pattern_image(idx))
			var inner := r.grow(-6 * f) if not on_tab else r.grow(-3)
			ci.draw_texture_rect_region(pattern_tex[idx], inner, Rect2(0, 0, 128, 128))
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
		shade_buttons[i].selected = not rainbow and pattern < 0 and tool != "eraser" and _shade(i).is_equal_approx(color)
	for i in color_buttons.size():
		color_buttons[i].selected = not rainbow and pattern < 0 and tool != "eraser" and Game.colors[i] == base_color
	for i in size_buttons.size():
		size_buttons[i].selected = tool not in ["stamp", "sticker"] and BRUSH_SIZES[i] == brush_size
	eraser_button.selected = tool == "eraser"
	rainbow_button.selected = rainbow
	glitter_button.selected = glitter
	move_button.selected = tool == "move"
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
			"pattern":
				b.selected = pattern == idx and tool != "eraser"
			_:
				b.selected = design.get(tab) == idx
		b.queue_redraw()
		b.cost = 0 if Game.is_unlocked(tab, idx) else Game.cost_of(tab, idx)


## Switches between the flat 2D car and the 3D car she can spin round and paint all over.
func _set_3d(on: bool) -> void:
	in3d = on
	if on:
		if view3d == null:
			view3d = Paint3D.new()
			add_child(view3d)
			move_child(view3d, 0)
			view3d.setup(self)
		else:
			view3d.rebuild()
		if tool == "move":
			tool = "brush"
	if view3d:
		view3d.visible = on and pad == null
	car.visible = not on and pad == null
	three_button.selected = on
	lock_button.visible = on and pad == null
	queue_redraw()
	_refresh()


## A padlock: open while the car can move, shut while it is held still.
func _draw_lock(ci: CanvasItem, r: Rect2) -> void:
	var c := r.get_center()
	var lift := 0.0 if view3d and view3d.locked else -11.0
	ci.draw_arc(c + Vector2(0, -8 + lift), 17.0, PI, TAU, 20, Color.WHITE, 8.0)
	ci.draw_line(c + Vector2(-17, -8 + lift), c + Vector2(-17, 2 + lift), Color.WHITE, 8.0)
	ci.draw_line(c + Vector2(17, -8 + lift), c + Vector2(17, 2), Color.WHITE, 8.0)
	ci.draw_rect(Rect2(c + Vector2(-27, -2), Vector2(54, 36)), Color.WHITE)
	ci.draw_circle(c + Vector2(0, 14), 6.0, Color(0.2, 0.2, 0.3))


func _rebuild_cars() -> void:
	car.rebuild()
	if view3d and in3d:
		view3d.rebuild()


## Redraws the paint pictures that changed, on whichever car is showing.
func show_paint() -> void:
	if dirty == 0:
		return
	if dirty & 1:
		car.refresh_paint()
	if view3d and in3d:
		view3d.refresh_paint(dirty)
	dirty = 0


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
	if view3d:
		view3d.visible = false
	lock_button.visible = false
	if tool in ["sticker", "eraser", "move"]:
		tool = "brush"
	_refresh()


## Called by the pad when she taps the check mark.
func pad_closed(slot: int, has_drawing: bool) -> void:
	pad = null
	car.visible = not in3d
	if view3d:
		view3d.visible = in3d
	lock_button.visible = in3d
	sticker_tex.erase(slot)
	if has_drawing:
		tool = "sticker"
		sticker_sel = slot
	elif tool == "sticker" and sticker_sel == slot:
		tool = "brush"
	tab = "sticker"
	_build_parts()


func _pick_part(kind: String, idx: int) -> void:
	if kind == "pattern":
		if not Game.is_unlocked(kind, idx) and not Game.try_buy(kind, idx):
			return
		pattern = -1 if pattern == idx and tool != "eraser" else idx
		rainbow = false
		if tool in ["eraser", "move", "sticker"]:
			tool = "brush"
		_refresh()
		return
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
	_rebuild_cars()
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
	if pad or in3d:
		return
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
	if not Rect2(-100, -200, CarDesign.PAINT_W + 200, CarDesign.PAINT_H + 300).has_point(p):
		return
	if tool == "move":
		_grab(p * 0.5)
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
	show_paint()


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
	show_paint()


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
	var col := Color.BLACK
	if tool != "eraser":
		if magic == "glow":
			design.magic = true
			col = Color(1, 0, 0, 1)
		elif magic == "shift":
			design.magic = true
			col = Color(0, 1, 0, 1)
		if glitter:
			# the blue of the magic map marks where glitter lies, so the whole painted
			# patch twinkles; plain paint, the eraser or undo writes black and ends it
			design.magic = true
			design.glitter = true
			col.b = 1.0
	return col


func _sparkles(p: Vector2, radius: float, count: int) -> void:
	for t: Array in _flat_targets(p):
		_sparkles_on(t[0], t[1], radius, count)


func _sparkles_on(surf: int, p: Vector2, radius: float, count: int) -> void:
	design.glitter = true
	# the blue of the magic map marks where glitter lies, so only those specks
	# twinkle, and painting over them, the eraser or undo takes the twinkle away
	design.magic = true
	design.fix_skin_fx()
	var pair: Array = design.surfaces()[surf]
	var img: Image = pair[0]
	var mark := _fx_color()
	mark.b = 1.0
	for i in count:
		var q := p + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * radius
		var s := randi_range(3, 6)
		var c: Color = [Color.WHITE, Color("fff4a8"), Color("ffd9ec")].pick_random()
		img.fill_rect(Rect2i(int(q.x), int(q.y), s, s), c)
		(pair[1] as Image).fill_rect(Rect2i(int(q.x), int(q.y), s, s), mark)
	dirty |= 1 << surf


func solid(cache: Dictionary, sz: int, col: Color) -> Image:
	if not cache.has(sz):
		cache[sz] = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var img: Image = cache[sz]
	img.fill(col)
	return img


## What a blob is painted with: plain color, or the piece of pattern that sits
## under it (lined up with the whole picture, so strokes join without seams).
func _paint_source(surf: int, dst: Vector2i, sz: int, col: Color) -> Image:
	if pattern < 0 or tool == "eraser":
		return solid(solids, sz, col)
	var big := _pattern_for(surf)
	var at := (dst + Vector2i(PAD, PAD)).clamp(Vector2i.ZERO, big.get_size() - Vector2i(sz, sz))
	return big.get_region(Rect2i(at, Vector2i(sz, sz)))


## The picked pattern tiled over a whole paint picture (plus a margin).
func _pattern_for(surf: int) -> Image:
	var key := "%d:%d" % [pattern, surf]
	if not pattern_canvas.has(key):
		var target: Image = design.surfaces()[surf][0] if surf < design.surfaces().size() else design.paint
		var tile := Game.pattern_image(pattern)
		var big := Image.create(target.get_width() + PAD * 2, target.get_height() + PAD * 2, false, Image.FORMAT_RGBA8)
		var ts := tile.get_size()
		for y in range(0, big.get_height(), ts.y):
			for x in range(0, big.get_width(), ts.x):
				big.blit_rect(tile, Rect2i(Vector2i.ZERO, ts), Vector2i(x, y))
		pattern_canvas[key] = big
	return pattern_canvas[key]


## Where a stroke on the flat 2D car lands: the right side, and the left side
## too once the car has one of its own (so both sides still match, like before).
## Each target is [picture, pixel, mirrored].
func _flat_targets(p: Vector2) -> Array:
	var out: Array = [[0, p, false]]
	if design.skin3d:
		out.append([1, p, false])
	return out


func _stamp(p: Vector2, shape_name: String, sz: int, col: Color) -> void:
	for t: Array in _flat_targets(p):
		_stamp_on(t[0], t[1], shape_name, sz, col, t[2])


## Stamps a shape onto one paint picture (0 right side, 1 left side, 2 band).
func _stamp_on(surf: int, p: Vector2, shape_name: String, sz: int, col: Color, flip := false) -> void:
	if sz < 2:
		return
	var m := mask(shape_name, sz, flip)
	var rect := Rect2i(0, 0, sz, sz)
	var dst := Vector2i(p) - Vector2i(sz / 2, sz / 2)
	var pair: Array = design.surfaces()[surf]
	(pair[0] as Image).blend_rect_mask(_paint_source(surf, dst, sz, col), m, rect, dst)
	var fx_col := _fx_color()
	if design.magic:
		design.fix_skin_fx()
		pair = design.surfaces()[surf]
		(pair[1] as Image).blend_rect_mask(solid(fx_solids, sz, fx_col), m, rect, dst)
	dirty |= 1 << surf


func _stamp_sticker(p: Vector2) -> void:
	for t: Array in _flat_targets(p):
		_sticker_on(t[0], t[1], t[2])


func _sticker_on(surf: int, p: Vector2, flip := false) -> void:
	var img: Image = Game.stickers[sticker_sel]
	if flip:
		var copy := Image.new()
		copy.copy_from(img)
		copy.flip_x()
		img = copy
	var n := Game.STICKER_SIZE
	var rect := Rect2i(0, 0, n, n)
	var dst := Vector2i(p) - Vector2i(n / 2, n / 2)
	var pair: Array = design.surfaces()[surf]
	(pair[0] as Image).blend_rect(img, rect, dst)
	var fx_col := _fx_color()
	if design.magic:
		pair = design.surfaces()[surf]
		(pair[1] as Image).blend_rect_mask(solid(fx_solids, n, fx_col), img, rect, dst)
	dirty |= 1 << surf


# ---- painting the 3D car ----

## A finger came down on the 3D car at `at` (in the car's own space). Returns
## true when this starts a brush stroke (stamps and stickers are one tap).
func begin_3d(at: Vector3) -> bool:
	if tool == "move":
		return false
	Car3D.ensure_skin(design)
	_push_undo()
	var here: Array = view3d.car.spots(at, 0.02)
	if here.is_empty():
		return false
	var sp: Array = here[0]
	if tool == "stamp":
		_stamp_on(sp[0], sp[1], stamp_shape, STAMP_SIZE, _next_color(40.0), sp[3])
		if glitter:
			_sparkles_on(sp[0], sp[1], STAMP_SIZE * 0.4, 10)
		Sfx.play("tap")
		show_paint()
		_autosave.call_deferred()
		return false
	if tool == "sticker":
		if sticker_sel >= 0 and Game.stickers[sticker_sel] != null:
			_sticker_on(sp[0], sp[1], sp[3])
			Sfx.play("tap")
			show_paint()
			_autosave.call_deferred()
		return false
	dab_3d(at, 0.0)
	show_paint()
	return true


## One blob of paint on the 3D car. It spreads over every picture it touches,
## so a stroke can run from the side right over the roof without a gap.
func dab_3d(at: Vector3, moved: float) -> void:
	var r := brush_size / 4.0 * Car3D.S
	var col := Color.WHITE if tool == "eraser" else _next_color(moved * 1.5)
	var sp: Array = view3d.car.spots(at, r)
	for s: Array in sp:
		_stamp_on(s[0], s[1], "dot", int(s[2] * 2.0), col, false)
	if glitter and tool != "eraser" and randf() < 0.6 and not sp.is_empty():
		_sparkles_on(sp[0][0], sp[0][1], brush_size * 0.5, 3)


func end_stroke() -> void:
	_autosave()


func mask(shape_name: String, sz: int, flip := false) -> Image:
	var key := "%s%d" % [shape_name, sz]
	if flip and shape_name != "dot":
		if not masks.has(key + "f"):
			var m := Image.new()
			m.copy_from(mask(shape_name, sz))
			m.flip_x()
			masks[key + "f"] = m
		return masks[key + "f"]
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


func _fill() -> void:
	if pad:
		pad.fill(color)
		return
	if in3d:
		Car3D.ensure_skin(design)
	_push_undo()
	var surf := design.surfaces()
	for k in surf.size():
		var img: Image = surf[k][0]
		if pattern >= 0 and tool != "eraser":
			img.blit_rect(_pattern_for(k), Rect2i(PAD, PAD, img.get_width(), img.get_height()), Vector2i.ZERO)
		elif rainbow:
			design.rainbow = true
			var w := CarDesign.PAINT_W / 40
			for i in img.get_width() / w:
				img.fill_rect(Rect2i(i * w, 0, w, img.get_height()), Color.from_hsv(fmod(i / 40.0, 1.0), 0.8, 1.0))
		else:
			img.fill(color)
	var was_eraser := tool == "eraser"
	if was_eraser:
		tool = "brush"
	var fx_col := _fx_color()
	if design.magic:
		design.fix_skin_fx()
		for pair: Array in design.surfaces():
			(pair[1] as Image).fill(fx_col)
	design.glitter = false  # a fill covers any glitter that was there
	design.glitter_all = false
	if glitter:
		surf = design.surfaces()
		for k in surf.size():
			var img: Image = surf[k][0]
			for i in 60 * img.get_width() / CarDesign.PAINT_W:
				_sparkles_on(k, Vector2(randf() * img.get_width(), randf() * img.get_height()), 40.0, 6)
	dirty = 7
	show_paint()
	_refresh()
	_autosave()


func _push_undo() -> void:
	var entry: Array = []
	for pair: Array in design.surfaces():
		var copy := Image.new()
		copy.copy_from(pair[0])
		var fx_copy: Image = null
		if design.magic:
			fx_copy = Image.new()
			fx_copy.copy_from(pair[1])
		entry.append([copy, fx_copy])
	undo.append(entry)
	if undo.size() > MAX_UNDO:
		undo.pop_front()


func _undo() -> void:
	if pad:
		pad.undo()
		return
	if undo.is_empty():
		return
	var entry: Array = undo.pop_back()
	var surf := design.surfaces()
	for i in mini(entry.size(), surf.size()):
		(surf[i][0] as Image).copy_from(entry[i][0])
		if entry[i][1] != null:
			(surf[i][1] as Image).copy_from(entry[i][1])
		elif design.magic:
			(surf[i][1] as Image).fill(Color.BLACK)
	dirty = 7
	show_paint()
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
