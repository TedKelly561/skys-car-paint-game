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
var fx_tex: ImageTexture
static var paint_shader: Shader
const PAINT_SHADER := """
shader_type canvas_item;
uniform sampler2D fx : filter_nearest, repeat_disable;
vec3 hsv2rgb(vec3 c) {
	vec4 K = vec4(1.0, 2.0 / 3.0, 1.0 / 3.0, 3.0);
	vec3 p = abs(fract(c.xxx + K.xyz) * 6.0 - K.www);
	return c.z * mix(K.xxx, clamp(p - K.xxx, 0.0, 1.0), c.y);
}
vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + 0.0001)), d / (q.x + 0.0001), q.x);
}
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec4 f = texture(fx, UV);
	if (f.g > 0.5) {
		vec3 h = rgb2hsv(c.rgb);
		h.x = fract(h.x + TIME * 0.22 + UV.x * 0.35);
		h.y = max(h.y, 0.55);
		h.z = max(h.z, 0.65);
		c.rgb = hsv2rgb(h);
	}
	if (f.r > 0.5) {
		float p = 0.5 + 0.5 * sin(TIME * 5.0 + UV.x * 9.0);
		c.rgb = c.rgb * (1.05 + 0.5 * p) + vec3(0.32 * p);
	}
	COLOR = c;
}
"""
var outline: Line2D
var window: Polygon2D
var window_line: Line2D
var face: Face
var wheels: Array[Wheel] = []
var extra_holder: Node2D
var moved_holder: Node2D  # add-ons she has moved sit in front of the body
var seat_holder: Node2D
var extra_nodes := {}  # add-on number -> its node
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
	var r := 21.0
	var t := 0.0
	func _process(delta: float) -> void:
		t += delta
		queue_redraw()
	func _draw() -> void:
		Draw.driver(self, Vector2.ZERO, r, type, sin(t * 9.0))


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
	moved_holder = Node2D.new()
	box.add_child(moved_holder)
	# everyone inside is clipped to the window glass, so no head pokes through the roof
	window = Polygon2D.new()
	window.color = Color("cfefff")
	window.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	box.add_child(window)
	seat_holder = Node2D.new()
	window.add_child(seat_holder)
	face = Face.new()
	window.add_child(face)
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
	paint_sprite.material = null
	_apply_magic()
	rebuild()


## Glow and color-changing paint are drawn by a small shader, only on cars that use them.
func _apply_magic() -> void:
	if not design.magic:
		paint_sprite.material = null
		return
	if paint_sprite.material != null:
		return
	if paint_shader == null:
		paint_shader = Shader.new()
		paint_shader.code = PAINT_SHADER
	fx_tex = ImageTexture.create_from_image(design.fx)
	var m := ShaderMaterial.new()
	m.shader = paint_shader
	m.set_shader_parameter("fx", fx_tex)
	paint_sprite.material = m


func rebuild() -> void:
	var b: Dictionary = Game.bodies[design.body]
	body.polygon = b.poly
	outline.points = b.poly
	window.polygon = b.window
	window_line.points = b.window
	# the driver is sized to the window: smaller in cars with low windows
	var top := INF
	var bottom := -INF
	for q: Vector2 in b.window:
		top = minf(top, q.y)
		bottom = maxf(bottom, q.y)
	var fit := clampf((bottom - top) / 50.0, 0.62, 1.0)
	var seat_y := minf(b.face.y, bottom - 19.0 * fit)
	seat_y = maxf(seat_y, minf(top + 27.0 * fit, bottom - 19.0 * fit))
	face.position = Vector2(b.face.x, seat_y)
	face.type = design.driver
	face.r = 21.0 * fit
	face.queue_redraw()
	for old in seat_holder.get_children():
		old.queue_free()
	var seats: Array = b.get("seats", [])
	for i in seats.size():
		var f := Face.new()
		f.type = design.passenger(i)
		f.r = 21.0 * fit
		f.t = 0.4 + i * 0.7
		f.position = Vector2(seats[i].x, seat_y)
		seat_holder.add_child(f)
	var wx: Array = b.get("wheel_x", WHEEL_X)
	for i in wheels.size():
		var w := wheels[i]
		w.type = design.wheel
		w.radius = b.get("wheel_r", 38.0)
		w.position = Vector2(wx[i], b.get("wheel_y", WHEEL_Y))
		w.queue_redraw()
	for old in extra_holder.get_children() + moved_holder.get_children():
		old.queue_free()
	extra_nodes = {}
	for e: int in design.extras:
		var x := Extra.new()
		x.type = e
		x.position = b[Draw.EXTRA_ANCHOR[e]]
		var at: Variant = design.extra_pos.get(str(e))
		if at != null:
			x.position += Vector2(at[0], at[1])
			x.rotation = at[2] * PI * 0.5
			moved_holder.add_child(x)
		else:
			extra_holder.add_child(x)
		extra_nodes[e] = x


## Seat positions in car units (0..400 by 0..200), for tapping a passenger in the studio.
func seat_spots() -> Array:
	var out: Array = []
	for f in seat_holder.get_children():
		if not f.is_queued_for_deletion():
			out.append(f.position)
	return out


func refresh_paint() -> void:
	paint_tex.update(design.paint)
	_apply_magic()
	if design.magic and fx_tex:
		fx_tex.update(design.fx)


## Converts a screen position into a pixel position on the paint image.
func to_paint(global_pos: Vector2) -> Vector2:
	return box.to_local(global_pos) * 2.0


func spin(angle: float) -> void:
	for w in wheels:
		w.rotation += angle
