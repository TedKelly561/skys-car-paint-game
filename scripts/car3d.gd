class_name Car3D
extends Node3D
## A 3D car made from a CarDesign. The side-view body outline is pushed out
## into a chunky toy shape, and her paint job is wrapped onto it: the sides
## show the painting exactly, and it folds over onto the roof, hood and back.
## The car faces -Z, sits on y = 0, and is about 4 m long.

const S := 0.01  # one paint-box unit (the car is 400 x 200 of them) in meters
const HALF_W := 0.95
const FOLD := 95.0  # how far (in paint units) the painting folds onto the roof

const BODY_SHADER := "
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D paint : source_color, filter_linear_mipmap, repeat_disable;
uniform float mud = 0.0;
uniform float glitter = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	vec3 col = texture(paint, UV).rgb;
	float n = noise(UV * vec2(14.0, 7.0)) * 0.7 + noise(UV * vec2(40.0, 20.0)) * 0.3;
	float low = mix(0.6, 1.25, UV.y);
	float m = smoothstep(1.0 - mud * 0.75, 1.04 - mud * 0.75, n * low);
	col = mix(col, vec3(0.42, 0.27, 0.14), m);
	ALBEDO = col;
	ROUGHNESS = mix(0.35, 0.95, m);
	if (glitter > 0.5) {
		vec2 g = floor(UV * vec2(120.0, 60.0));
		float tw = hash(g + floor(TIME * 6.0));
		EMISSION = vec3(1.0, 0.95, 0.7) * step(0.985, tw) * (1.0 - m) * 2.0;
	}
}
"

var design: CarDesign
var body_mat: ShaderMaterial
var paint_tex: ImageTexture
var wheel_nodes: Array[Node3D] = []
var wheel_radius := 0.38
var top_y := 1.7  # roof height in meters
var mud := 0.0:
	set(v):
		mud = v
		if body_mat:
			body_mat.set_shader_parameter("mud", v)


static func make(d: CarDesign) -> Car3D:
	var c := Car3D.new()
	c.design = d
	return c


func _ready() -> void:
	if design:
		build()


static func half_w(py: float) -> float:
	return lerpf(HALF_W, 0.68, clampf((110.0 - py) / 110.0, 0.0, 1.0))


static func to3(p: Vector2, x: float) -> Vector3:
	return Vector3(x, (200.0 - p.y) * S, -(p.x - 200.0) * S)


func build() -> void:
	for ch in get_children():
		ch.queue_free()
	wheel_nodes.clear()
	var b: Dictionary = Game.bodies[clampi(design.body, 0, Game.bodies.size() - 1)]
	var poly: PackedVector2Array = b.poly
	paint_tex = ImageTexture.create_from_image(design.paint)
	var sh := Shader.new()
	sh.code = BODY_SHADER
	body_mat = ShaderMaterial.new()
	body_mat.shader = sh
	body_mat.set_shader_parameter("paint", paint_tex)
	body_mat.set_shader_parameter("glitter", 1.0 if design.glitter else 0.0)
	body_mat.set_shader_parameter("mud", mud)

	var mb := MB3D.new()
	var uvs := Vector2(1.0 / 400.0, 1.0 / 200.0)
	var tris := Geometry2D.triangulate_polygon(poly)
	top_y = 0.0
	for p in poly:
		top_y = maxf(top_y, (200.0 - p.y) * S)
	for sgn in [-1.0, 1.0]:
		for i in range(0, tris.size(), 3):
			var p0 := poly[tris[i]]
			var p1 := poly[tris[i + 1]]
			var p2 := poly[tris[i + 2]]
			mb.tri(to3(p0, sgn * half_w(p0.y)), to3(p1, sgn * half_w(p1.y)), to3(p2, sgn * half_w(p2.y)), Color.WHITE, p0 * uvs, p1 * uvs, p2 * uvs)
	# the band joining the two sides: roof, hood, back and belly
	var cw := Geometry2D.is_polygon_clockwise(poly)
	var count := poly.size()
	var inward: Array[Vector2] = []
	for i in count:
		var prev := poly[(i - 1 + count) % count]
		var next := poly[(i + 1) % count]
		var e1 := (poly[i] - prev).normalized()
		var e2 := (next - poly[i]).normalized()
		var nrm := (Vector2(-e1.y, e1.x) + Vector2(-e2.y, e2.x)).normalized()
		inward.append(nrm if not cw else -nrm)
	# make sure "inward" really points into the shape
	var center := Vector2.ZERO
	for p in poly:
		center += p / count
	var agree := 0
	for i in count:
		agree += 1 if inward[i].dot(center - poly[i]) > 0.0 else -1
	if agree < 0:
		for i in count:
			inward[i] = -inward[i]
	for i in count:
		var j := (i + 1) % count
		var pi := poly[i]
		var pj := poly[j]
		var ci := pi - inward[i] * 7.0  # the middle bulges out a little so the car looks round
		var cj := pj - inward[j] * 7.0
		var ui := (pi * uvs).clamp(Vector2.ZERO, Vector2.ONE)
		var uj := (pj * uvs).clamp(Vector2.ZERO, Vector2.ONE)
		var uci := ((pi + inward[i] * FOLD) * uvs).clamp(Vector2(0.01, 0.01), Vector2(0.99, 0.99))
		var ucj := ((pj + inward[j] * FOLD) * uvs).clamp(Vector2(0.01, 0.01), Vector2(0.99, 0.99))
		for sgn in [-1.0, 1.0]:
			mb.quad(to3(pi, sgn * half_w(pi.y)), to3(ci, 0.0), to3(cj, 0.0), to3(pj, sgn * half_w(pj.y)), Color.WHITE, ui, uci, ucj, uj)
	var body := MeshInstance3D.new()
	body.mesh = mb.mesh()
	body.material_override = body_mat
	add_child(body)

	# windows, lights and other plain-colored bits
	var bits := MB3D.new()
	var win: PackedVector2Array = b.window
	var wt := Geometry2D.triangulate_polygon(win)
	for sgn in [-1.0, 1.0]:
		for i in range(0, wt.size(), 3):
			var p0 := win[wt[i]]
			var p1 := win[wt[i + 1]]
			var p2 := win[wt[i + 2]]
			bits.tri(to3(p0, sgn * (half_w(p0.y) + 0.012)), to3(p1, sgn * (half_w(p1.y) + 0.012)), to3(p2, sgn * (half_w(p2.y) + 0.012)), Color("cfefff"))
	var front: Vector2 = b.front
	var tail: Vector2 = b.tail
	for sgn in [-1.0, 1.0]:
		bits.ball(to3(front + Vector2(-6, -8), sgn * 0.55), Vector3(0.16, 0.16, 0.1), Color("fff2a8"))
		bits.ball(to3(tail + Vector2(4, -10), sgn * 0.6), Vector3(0.14, 0.12, 0.08), Color("ff3a3a"))
	var bits_node := bits.instance()
	(bits_node.material_override as StandardMaterial3D).roughness = 0.3
	add_child(bits_node)

	_build_driver(b)
	_build_wheels(b)
	_build_extras(b)


## A flat picture drawn with the game's 2D art, to stick onto the 3D car.
func _picture(px: Vector2i, node: Node2D) -> ViewportTexture:
	var vp := SubViewport.new()
	vp.size = px
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	vp.add_child(node)
	add_child(vp)
	return vp.get_texture()


func _picture_mat(tex: Texture2D) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	m.roughness = 0.8
	return m


class DriverPic extends Node2D:
	var type := 0
	func _draw() -> void:
		Draw.driver(self, Vector2.ZERO, 21.0, type, 0.0)


class WheelPic extends Node2D:
	var type := 0
	func _draw() -> void:
		Draw.wheel(self, Vector2(64, 64), 54.0 if type == 3 else 62.0, type)


class ExtrasPic extends Node2D:
	var types: Array = []
	var anchors: Array = []
	func _draw() -> void:
		for i in types.size():
			Draw.extra(self, types[i], anchors[i])


func _build_driver(b: Dictionary) -> void:
	var pic := DriverPic.new()
	pic.type = design.driver
	pic.position = Vector2(80, 88)
	pic.scale = Vector2(1.5, 1.5)
	var mat := _picture_mat(_picture(Vector2i(160, 160), pic))
	var face: Vector2 = b.face
	var mb := MB3D.new()
	var r := 53.0
	for sgn in [-1.0, 1.0]:
		var x: float = sgn * (half_w(face.y) + 0.03)
		# the picture's right side always points to the front of the car
		mb.quad(to3(face + Vector2(-r, -r - 5), x), to3(face + Vector2(r, -r - 5), x), to3(face + Vector2(r, r - 5), x), to3(face + Vector2(-r, r - 5), x),
			Color.WHITE, Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))
	var mi := MeshInstance3D.new()
	mi.mesh = mb.mesh()
	mi.material_override = mat
	add_child(mi)


func _build_wheels(b: Dictionary) -> void:
	var pic := WheelPic.new()
	pic.type = design.wheel
	var mat := _picture_mat(_picture(Vector2i(128, 128), pic))
	var r: float = b.get("wheel_r", 38.0) * S * (1.15 if design.wheel == 3 else 1.0)
	wheel_radius = r
	var wx: Array = b.get("wheel_x", CarVisual.WHEEL_X)
	var wy: float = b.get("wheel_y", CarVisual.WHEEL_Y)
	var tire := CylinderMesh.new()
	tire.top_radius = r * 0.97
	tire.bottom_radius = r * 0.97
	tire.height = 0.44
	tire.radial_segments = 16
	tire.rings = 0
	var tire_mat := StandardMaterial3D.new()
	tire_mat.albedo_color = Color("26262e")
	tire_mat.roughness = 0.95
	var cap := QuadMesh.new()
	cap.size = Vector2(r * 2.06, r * 2.06)
	for x: float in wx:
		for sgn in [-1.0, 1.0]:
			var w := Node3D.new()
			w.position = Vector3(sgn * 0.92, (200.0 - wy) * S, -(x - 200.0) * S)
			add_child(w)
			wheel_nodes.append(w)
			var t := MeshInstance3D.new()
			t.mesh = tire
			t.material_override = tire_mat
			t.rotation.z = PI / 2
			w.add_child(t)
			var c := MeshInstance3D.new()
			c.mesh = cap
			c.material_override = mat
			c.position.x = sgn * 0.225
			c.rotation.y = sgn * PI / 2
			w.add_child(c)


## Add-ons: built as real 3D shapes for the ones we know, and as a stack of
## flat cut-outs of the 2D drawing for any newer ones.
func _build_extras(b: Dictionary) -> void:
	var mb := MB3D.new()
	var flat_types: Array = []
	var flat_anchors: Array = []
	for e: int in design.extras:
		if e <= 0 or e >= Draw.EXTRA_ANCHOR.size():
			continue
		var a: Vector2 = b[Draw.EXTRA_ANCHOR[e]]
		if not _extra_3d(mb, e, a):
			flat_types.append(e)
			flat_anchors.append(a)
	if not mb.is_empty():
		add_child(mb.instance())
	if flat_types.is_empty():
		return
	var pic := ExtrasPic.new()
	pic.types = flat_types
	pic.anchors = flat_anchors
	pic.position = Vector2(150, 180)
	var mat := _picture_mat(_picture(Vector2i(700, 420), pic))
	var fb := MB3D.new()
	var tl := Vector2(-150, -180)
	var br := Vector2(550, 240)
	for k in 7:
		var x := (k - 3) * 0.09
		fb.quad(to3(tl, x), to3(Vector2(br.x, tl.y), x), to3(br, x), to3(Vector2(tl.x, br.y), x), Color.WHITE, Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))
	var mi := MeshInstance3D.new()
	mi.mesh = fb.mesh()
	mi.material_override = mat
	add_child(mi)


func _extra_3d(mb: MB3D, e: int, a: Vector2) -> bool:
	var dark := Color("26262e")
	var o := to3(a, 0.0)  # anchor point on the car's middle line
	match e:
		1:  # spoiler
			for sx in [-0.5, 0.5]:
				mb.box(o + Vector3(sx, 0.2, 0.08), Vector3(0.08, 0.45, 0.1), dark)
			mb.box(o + Vector3(0, 0.44, 0.12), Vector3(1.9, 0.1, 0.5), Color("ff4d4d"))
			for sx in [-0.95, 0.95]:
				mb.box(o + Vector3(sx, 0.46, 0.12), Vector3(0.06, 0.26, 0.56), dark)
		2:  # roof lights
			mb.box(o + Vector3(0, 0.06, 0), Vector3(1.2, 0.12, 0.2), dark)
			for i in 4:
				mb.ball(o + Vector3(-0.42 + i * 0.28, 0.2, -0.04), Vector3(0.12, 0.12, 0.1), Color("ffe14a"))
		3:  # flag
			mb.cyl(o + Vector3(0.3, -0.05, 0), 0.03, 0.03, 1.05, dark)
			mb.box(o + Vector3(0.3, 0.82, 0.36), Vector3(0.04, 0.34, 0.7), Color("ff5fa2"))
		4:  # rocket
			mb.cyl(o + Vector3(0, 0.04, 0.2), 0.24, 0.2, 0.7, Color("b8bdc9"), Vector3(-PI / 2, 0, 0), 10)
			mb.cyl(o + Vector3(0, 0.04, -0.14), 0.25, 0.25, 0.1, Color("ff4d4d"), Vector3(-PI / 2, 0, 0), 10)
			mb.cyl(o + Vector3(0, 0.04, 0.5), 0.2, 0.0, 0.6, Color("ff8a2a"), Vector3(PI / 2, 0, 0), 8)
			mb.cyl(o + Vector3(0, 0.04, 0.5), 0.11, 0.0, 0.34, Color("ffe14a"), Vector3(PI / 2, 0, 0), 8)
		5:  # plow
			mb.box(o + Vector3(0, -0.06, -0.24), Vector3(2.1, 0.62, 0.1), Color("ffc02a"), Vector3(0.45, 0, 0))
			for sx in [-0.6, 0.0, 0.6]:
				mb.box(o + Vector3(sx, -0.06, -0.3), Vector3(0.08, 0.6, 0.06), dark, Vector3(0.45, 0, 0))
		6:  # horns
			for sx in [-1.0, 1.0]:
				mb.cyl(o + Vector3(sx * 0.3, -0.05, 0), 0.13, 0.08, 0.34, Color("fff4d6"), Vector3(0, 0, -sx * 1.1))
				mb.cyl(o + Vector3(sx * 0.6, 0.1, 0), 0.08, 0.0, 0.42, Color("fff4d6"), Vector3(0, 0, -sx * 0.25))
		7:  # wings
			for sx in [-1.0, 1.0]:
				for k in 3:
					mb.ball(o + Vector3(sx * (0.75 + k * 0.42), 0.25 + k * 0.2, 0.25 + k * 0.22), Vector3(0.5 - k * 0.07, 0.07, 0.3 - k * 0.04), Color.WHITE if k < 2 else Color("c9d6ea"), 8)
		8:  # crown
			mb.cyl(o + Vector3(0, -0.02, 0), 0.42, 0.46, 0.3, Color("ffd84a"), Vector3.ZERO, 10)
			for k in 5:
				var ang := TAU * k / 5.0
				mb.cyl(o + Vector3(cos(ang) * 0.4, 0.26, sin(ang) * 0.4), 0.12, 0.0, 0.3, Color("ffd84a"), Vector3.ZERO, 5)
				mb.ball(o + Vector3(cos(ang + 0.6) * 0.45, 0.14, sin(ang + 0.6) * 0.45), Vector3.ONE * 0.07, [Color("ff4d4d"), Color("4ad3e8"), Color("ff5fa2")][k % 3], 6)
		9:  # siren
			mb.box(o + Vector3(0, 0.05, 0), Vector3(0.9, 0.12, 0.3), Color("b8bdc9"))
			mb.ball(o + Vector3(-0.22, 0.2, 0), Vector3(0.18, 0.2, 0.18), Color("ff4d4d"))
			mb.ball(o + Vector3(0.22, 0.2, 0), Vector3(0.18, 0.2, 0.18), Color("4a7dff"))
		10:  # surfboard
			for sz in [-0.44, 0.44]:
				mb.box(o + Vector3(0, 0.08, sz + 0.06), Vector3(0.9, 0.16, 0.07), dark)
			mb.ball(o + Vector3(0, 0.24, 0.06), Vector3(0.36, 0.06, 1.2), Color("4ad3e8"), 10)
			mb.box(o + Vector3(0, 0.3, 0.06), Vector3(0.09, 0.02, 1.9), Color("ff5fa2"))
		11:  # dino tail
			for k in 4:
				var f := 1.0 - k * 0.2
				mb.ball(o + Vector3(0, 0.02 - k * 0.07, 0.15 + k * 0.36), Vector3(0.34 * f, 0.26 * f, 0.36), Color("46b877"), 8)
				if k < 3:
					mb.cyl(o + Vector3(0, 0.2 - k * 0.09, 0.2 + k * 0.36), 0.12, 0.0, 0.26, Color("ff8a2a"), Vector3.ZERO, 5)
		12:  # balloons
			var tops := [Vector3(-0.35, 1.3, 0.3), Vector3(0.0, 1.6, 0.05), Vector3(0.35, 1.3, -0.25)]
			var cols := [Color("ff4d4d"), Color("ffe14a"), Color("4a7dff")]
			for k in 3:
				mb.ball(o + tops[k], Vector3(0.24, 0.3, 0.24), cols[k], 10)
				var dir: Vector3 = tops[k]
				var len := dir.length() - 0.28
				var q := Basis(Quaternion(Vector3.UP, dir.normalized()))
				mb.cyl(o, 0.012, 0.012, len, dark, q.get_euler(), 4)
		_:
			return false
	return true


## A made-up painted car for testing.
static func dev_design(body: int) -> CarDesign:
	var d := CarDesign.new()
	d.body = body % Game.bodies.size()
	d.wheel = body % 4
	d.driver = body % 5
	for y in CarDesign.PAINT_H:
		for x in range(0, CarDesign.PAINT_W, 4):
			var col := Color.from_hsv(fposmod(x / 800.0 + y / 900.0, 1.0), 0.75, 1.0)
			if (x / 80 + y / 80) % 2 == 0:
				col = col.lightened(0.45)
			d.paint.fill_rect(Rect2i(x, y, 4, 1), col)
	for i in 5:
		d.paint.fill_rect(Rect2i(120 + i * 130, 150, 60, 60), Color("26262e"))
	d.extras = [1 + body % 12, 1 + (body + 5) % 12]
	return d


func refresh_paint() -> void:
	paint_tex.update(design.paint)


func spin_wheels(angle: float) -> void:
	for w in wheel_nodes:
		w.rotation.x -= angle
