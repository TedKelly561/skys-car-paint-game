extends Control
## Title screen: paint, race, garage.

var car: CarVisual
var t := 0.0


func _ready() -> void:
	size = Vector2(1280, 800)
	var title := Label.new()
	title.text = "Sky's Paint & Race"
	title.add_theme_font_size_override("font_size", 84)
	title.add_theme_color_override("font_color", Color.WHITE)
	title.add_theme_color_override("font_outline_color", Color("26262e"))
	title.add_theme_constant_override("outline_size", 18)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0, 40)
	title.size = Vector2(1280, 120)
	add_child(title)

	var counter := Game.star_counter()
	counter.position = Vector2(1070, 20)
	add_child(counter)

	car = CarVisual.new()
	car.setup(Game.car())
	car.position = Vector2(640, 470)
	car.scale = Vector2(1.15, 1.15)
	add_child(car)

	var defs := [
		["brush", "Paint", Color("ff5fa2"), "studio"],
		["flag", "Race", Color("3fbf5a"), "tracks"],
		["home", "Garage", Color("4a7dff"), "garage"],
	]
	for i in defs.size():
		var b := IconButton.make(Vector2(300, 200), defs[i][2], defs[i][0], defs[i][1])
		b.label_size = 44
		b.position = Vector2(130 + i * 360, 560)
		var target: String = defs[i][3]
		b.pressed.connect(func() -> void: Game.goto(target))
		add_child(b)


func _process(delta: float) -> void:
	t += delta
	car.position.y = 470 + sin(t * 5.0) * 4.0
	car.spin(delta * 6.0)
	queue_redraw()


func _draw() -> void:
	draw_polygon(
		PackedVector2Array([Vector2(0, 0), Vector2(1280, 0), Vector2(1280, 800), Vector2(0, 800)]),
		PackedColorArray([Color("4aa8ff"), Color("4aa8ff"), Color("c8ecff"), Color("c8ecff")]))
	draw_circle(Vector2(150, 150), 70, Color("ffe14a"))
	for i in 4:
		var x := fposmod(i * 380.0 + t * 18.0, 1500.0) - 100.0
		var y := 190.0 + (i % 2) * 70.0
		Draw.ellipse(self, Vector2(x, y), 80, 30, Color(1, 1, 1, 0.85))
		Draw.ellipse(self, Vector2(x + 50, y - 18), 55, 28, Color(1, 1, 1, 0.85))
	Draw.ellipse(self, Vector2(300, 620), 700, 170, Color("8fd68a"))
	Draw.ellipse(self, Vector2(1000, 640), 700, 190, Color("6cc267"))
	draw_rect(Rect2(0, 470, 1280, 330), Color("5fcf5a"))
	# road moving under the car
	draw_rect(Rect2(0, 462, 1280, 46), Color("55555f"))
	for i in 12:
		var x := fposmod(i * 120.0 - t * 300.0, 1440.0) - 80.0
		draw_rect(Rect2(x, 482, 60, 8), Color("ffe14a"))
