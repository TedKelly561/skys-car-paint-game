class_name CarVisual
extends Node2D
## Draws a car from a CarDesign. The origin is the bottom middle of the car
## (where the wheels touch the ground). The car is 400 x 200 units.

const WHEEL_Y := 162.0
const WHEEL_X := [95.0, 305.0]

var design: CarDesign
var box: Node2D
var body: Polygon2D
var paint_sprite: Sprite2D
var paint_tex: ImageTexture
var outline: Line2D
var window: Polygon2D
var window_line: Line2D
var face: Face
var wheels: Array[Wheel] = []
var extra_holder: Node2D
var mud: Mud
var mud_level := 0.0:
	set(v):
		mud_level = v
		if mud:
			mud.level = v
			mud.queue_redraw()


class Wheel extends Node2D:
	var type := 0
	var radius := 38.0
	func _draw() -> void:
		Draw.wheel(self, Vector2.ZERO, radius * (1.15 if type == 3 else 1.0), type)


class Extra extends Node2D:
	var type := 0
	func _draw() -> void:
		Draw.extra(self, type, Vector2.ZERO)


class Face extends Node2D:
	var type := 0
	var t := 0.0
	func _process(delta: float) -> void:
		t += delta
		queue_redraw()
	func _draw() -> void:
		Draw.driver(self, Vector2.ZERO, 21.0, type, sin(t * 9.0))


class Mud extends Node2D:
	var level := 0.0
	func _draw() -> void:
		if level <= 0.01:
			return
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		for i in int(26 * level):
			var p := Vector2(rng.randf_range(0, 400), rng.randf_range(60, 170))
			var r := rng.randf_range(10, 26)
			draw_circle(p, r, Color("6b4423"))
			draw_circle(p + Vector2(r * 0.8, r * 0.5), r * 0.45, Color("6b4423"))


func _init() -> void:
	box = Node2D.new()
	box.position = Vector2(-200, -200)
	add_child(box)
	extra_holder = Node2D.new()
	box.add_child(extra_holder)
	body = Polygon2D.new()
	body.color = Color.WHITE
	body.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	box.add_child(body)
	paint_sprite = Sprite2D.new()
	paint_sprite.centered = false
	paint_sprite.scale = Vector2(0.5, 0.5)
	body.add_child(paint_sprite)
	mud = Mud.new()
	body.add_child(mud)
	outline = _line(7.0)
	box.add_child(outline)
	window = Polygon2D.new()
	window.color = Color("cfefff")
	box.add_child(window)
	face = Face.new()
	box.add_child(face)
	window_line = _line(5.0)
	box.add_child(window_line)
	for i in 2:
		var w := Wheel.new()
		w.position = Vector2(WHEEL_X[i], WHEEL_Y)
		box.add_child(w)
		wheels.append(w)


func _line(w: float) -> Line2D:
	var l := Line2D.new()
	l.width = w
	l.default_color = Color("26262e")
	l.closed = true
	l.joint_mode = Line2D.LINE_JOINT_ROUND
	l.antialiased = true
	return l


func setup(d: CarDesign) -> void:
	design = d
	paint_tex = ImageTexture.create_from_image(d.paint)
	paint_sprite.texture = paint_tex
	rebuild()


func rebuild() -> void:
	var b: Dictionary = Game.bodies[design.body]
	body.polygon = b.poly
	outline.points = b.poly
	window.polygon = b.window
	window_line.points = b.window
	face.position = b.face
	face.type = design.driver
	face.queue_redraw()
	var wx: Array = b.get("wheel_x", WHEEL_X)
	for i in wheels.size():
		var w := wheels[i]
		w.type = design.wheel
		w.radius = b.get("wheel_r", 38.0)
		w.position = Vector2(wx[i], b.get("wheel_y", WHEEL_Y))
		w.queue_redraw()
	for old in extra_holder.get_children():
		old.queue_free()
	for e: int in design.extras:
		var x := Extra.new()
		x.type = e
		x.position = b[Draw.EXTRA_ANCHOR[e]]
		extra_holder.add_child(x)


func refresh_paint() -> void:
	paint_tex.update(design.paint)


## Converts a screen position into a pixel position on the paint image.
func to_paint(global_pos: Vector2) -> Vector2:
	return box.to_local(global_pos) * 2.0


func spin(angle: float) -> void:
	for w in wheels:
		w.rotation += angle
