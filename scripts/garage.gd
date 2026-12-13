extends Control
## The garage keeps every car. Tap a car to drive it, or use the small buttons
## under it: paint it, give it to player 2, take a photo, or throw it away.

const PER_PAGE := 8

var page := 0
var holder: Control
var armed_delete := -1
var flash := 0.0


func _ready() -> void:
	size = Vector2(1280, 800)
	var back := IconButton.make(Vector2(90, 90), Color("ff8a2a"), "back")
	back.position = Vector2(20, 20)
	Game.back_button = back
	back.pressed.connect(func() -> void:
		Game.save_game()
		Game.goto("menu"))
	add_child(back)
	var show := IconButton.make(Vector2(150, 90), Color("ff8a2a"), "", "3D")
	show.label_size = 48
	show.position = Vector2(130, 20)
	show.pressed.connect(func() -> void:
		Game.save_game()
		Game.goto("show3d"))
	add_child(show)
	var counter := Game.star_counter()
	counter.position = Vector2(1070, 30)
	add_child(counter)
	Game.car()
	page = Game.current / PER_PAGE
	_rebuild()
	if Game.dev_gas:
		_photo(0)


func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 800), Color("4a5578"))
	for i in 2:
		draw_rect(Rect2(0, 322 + i * 300, 1280, 14), Color("2f3752"))
	if flash > 0.0:
		draw_rect(Rect2(0, 0, 1280, 800), Color(1, 1, 1, flash))


func _process(delta: float) -> void:
	if flash > 0.0:
		flash = maxf(0.0, flash - delta * 2.0)
		queue_redraw()


func _rebuild() -> void:
	if holder:
		holder.queue_free()
	holder = Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)
	var total := Game.cars.size() + 1  # plus the "new car" card
	var pages := int(ceil(total / float(PER_PAGE)))
	page = clampi(page, 0, pages - 1)
	for slot in PER_PAGE:
		var idx := page * PER_PAGE + slot
		if idx >= total:
			break
		var pos := Vector2(40 + (slot % 4) * 305, 130 + (slot / 4) * 300)
		if idx == Game.cars.size():
			var plus := IconButton.make(Vector2(285, 190), Color("3fbf5a"), "plus")
			plus.position = pos
			plus.pressed.connect(func() -> void:
				Game.new_car()
				Game.goto("studio"))
			holder.add_child(plus)
			continue
		var card := IconButton.make(Vector2(285, 190), Color("dfe6f5"))
		card.position = pos
		card.selected = idx == Game.current
		card.pressed.connect(func() -> void:
			Game.current = idx
			_rebuild())
		holder.add_child(card)
		var cv := CarVisual.new()
		cv.setup(Game.cars[idx])
		cv.scale = Vector2(0.62, 0.62)
		cv.position = Vector2(142, 165)
		card.add_child(cv)
		var defs := [["brush", Color("ff5fa2")], ["p2", Color("4a7dff")], ["camera", Color("7a5ab8")], ["trash", Color("9aa0ad")]]
		for j in defs.size():
			var b := IconButton.make(Vector2(64, 64), defs[j][1], defs[j][0])
			b.position = pos + Vector2(4 + j * 71, 200)
			holder.add_child(b)
			match j:
				0:
					b.pressed.connect(func() -> void:
						Game.current = idx
						Game.goto("studio"))
				1:
					b.selected = Game.cars[idx].id == Game.p2_id
					b.pressed.connect(func() -> void:
						Game.p2_id = "" if Game.cars[idx].id == Game.p2_id else Game.cars[idx].id
						_rebuild())
				2:
					b.pressed.connect(func() -> void: _photo(idx))
				3:
					if armed_delete == idx:
						b.paint(Color("ff4d4d"))
						b.icon_name = "check"
					b.pressed.connect(func() -> void: _trash(idx))
	if pages > 1:
		for dir in [-1, 1]:
			var nav := IconButton.make(Vector2(90, 90), Color("ff8a2a"), "back" if dir < 0 else "next")
			nav.position = Vector2(560 + dir * 70 + (0 if dir < 0 else 0), 705)
			nav.disabled = (page + dir) < 0 or (page + dir) >= pages
			nav.pressed.connect(func() -> void:
				page += dir
				armed_delete = -1
				_rebuild())
			holder.add_child(nav)


func _trash(idx: int) -> void:
	if armed_delete != idx:
		armed_delete = idx  # first tap asks "are you sure?", second tap deletes
	else:
		armed_delete = -1
		Game.delete_car(idx)
	_rebuild()


## Renders the car on a backdrop and saves it as a PNG picture.
func _photo(idx: int) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(1200, 800)
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)
	var bg := PhotoBackdrop.new()
	vp.add_child(bg)
	var cv := CarVisual.new()
	cv.setup(Game.cars[idx])
	cv.scale = Vector2(2.2, 2.2)
	cv.position = Vector2(600, 640)
	vp.add_child(cv)
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	vp.queue_free()
	var stamp := Time.get_datetime_string_from_system().replace(":", "-")
	var file := "car_%s.png" % stamp
	DirAccess.make_dir_recursive_absolute("user://photos")
	img.save_png("user://photos/" + file)
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(img.save_png_to_buffer(), file, "image/png")
	else:
		var pics := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
		if pics != "":
			img.save_png(pics.path_join(file))
	Sfx.play("photo")
	flash = 0.9


class PhotoBackdrop extends Node2D:
	func _draw() -> void:
		draw_polygon(
			PackedVector2Array([Vector2(0, 0), Vector2(1200, 0), Vector2(1200, 800), Vector2(0, 800)]),
			PackedColorArray([Color("ff9ac8"), Color("9a7aff"), Color("4ad3e8"), Color("ffe14a")]))
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		for i in 26:
			Draw.star(self, Vector2(rng.randf() * 1200, rng.randf() * 500), rng.randf_range(10, 30), Color(1, 1, 1, 0.8), false)
		Draw.ellipse(self, Vector2(600, 650), 520, 40, Color(0, 0, 0, 0.2))
