class_name Car3D
extends Node3D
## A 3D car made from a CarDesign. The side-view body outline is pushed out
## into a chunky toy shape, and her paint job is wrapped onto it. Three paint
## pictures cover it: the right side (the 2D paint), the left side, and a band
## that runs right round the car over the hood, roof, back and belly. A car
## that was never painted in 3D shows its 2D paint on both sides, folded over
## onto the band, the way it always looked.
## The car faces -Z, sits on y = 0, and is about 4 m long.

const S := 0.01  # one paint-box unit (the car is 400 x 200 of them) in meters
const HALF_W := 0.95
const FOLD := 95.0  # how far (in paint units) the painting folds onto the roof
const BULGE := 7.0  # how far the middle of the roof bulges out (paint units)
const BAKE_W := 600  # size the folded band is worked out at, before it is stretched to full size
const BAKE_H := 100

const BODY_SHADER := "
shader_type spatial;
render_mode cull_disabled;
// UV.y says which picture: 0-1 right side, 2-3 left side, 4-5 the band
uniform sampler2D paint : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D paint_l : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D paint_t : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D fx : filter_nearest, repeat_disable;
uniform sampler2D fx_l : filter_nearest, repeat_disable;
uniform sampler2D fx_t : filter_nearest, repeat_disable;
uniform float magic = 0.0;
uniform float mud = 0.0;
uniform float glitter_all = 0.0;
varying vec3 lp;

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

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() {
	lp = VERTEX;
}
void fragment() {
	float w_l = step(1.5, UV.y) * (1.0 - step(3.5, UV.y));
	float w_t = step(3.5, UV.y);
	float w_r = 1.0 - w_l - w_t;
	vec2 ul = UV - vec2(0.0, 2.0);
	vec2 ut = UV - vec2(0.0, 4.0);
	vec3 col = texture(paint, UV).rgb * w_r + texture(paint_l, ul).rgb * w_l + texture(paint_t, ut).rgb * w_t;
	vec2 su = lp.zy * 2.5 + vec2(lp.x * 1.7, 0.0);  // a spot on the car, for sparkles and mud
	vec3 glow = vec3(0.0);
	float speck = 0.0;  // 1 where glitter paint is
	if (magic > 0.5) {
		vec4 f = texture(fx, UV) * w_r + texture(fx_l, ul) * w_l + texture(fx_t, ut) * w_t;
		speck = step(0.5, f.b);
		if (f.g > 0.5) {  // color-changing paint
			vec3 hh = rgb2hsv(col);
			hh.x = fract(hh.x + TIME * 0.22 - lp.z * 0.09);
			hh.y = max(hh.y, 0.55);
			hh.z = max(hh.z, 0.65);
			col = hsv2rgb(hh);
		}
		if (f.r > 0.5) {  // glow paint
			float pulse = 0.5 + 0.5 * sin(TIME * 5.0 - lp.z * 2.2);
			glow = col * (0.5 + 0.9 * pulse);
		}
	}
	float n = noise(su * vec2(1.4, 3.5)) * 0.7 + noise(su * vec2(4.0, 10.0)) * 0.3;
	float low = mix(1.25, 0.6, clamp(lp.y / 2.0, 0.0, 1.0));
	float m = smoothstep(1.0 - mud * 0.55, 1.04 - mud * 0.55, n * low);
	col = mix(col, vec3(0.42, 0.27, 0.14), m);
	ALBEDO = col;
	ROUGHNESS = mix(0.35, 0.95, m);
	EMISSION = glow * (1.0 - m);
	if (speck > 0.5 || glitter_all > 0.5) {
		vec2 g = floor(su * 12.0);
		float tw = hash(g + floor(TIME * 6.0));
		// glitter paint twinkles a lot where she painted it; an older car twinkles lightly all over
		float rate = speck > 0.5 ? 0.9 : 0.985;
		EMISSION += vec3(1.0, 0.95, 0.7) * step(rate, tw) * (1.0 - m) * 2.2;
	}
}
"

var design: CarDesign
var body_mat: ShaderMaterial
var paint_tex: ImageTexture
var fx_tex: ImageTexture
var left_tex: ImageTexture
var top_tex: ImageTexture
var left_fx_tex: ImageTexture
var top_fx_tex: ImageTexture
var band: Dictionary  # the outline the band runs round: see band_of()
var hit_tris := PackedVector3Array()  # the body's triangles, for finding where a finger touches it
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
	band = band_of(poly)
	var sh := Shader.new()
	sh.code = BODY_SHADER
	body_mat = ShaderMaterial.new()
	body_mat.shader = sh
	body_mat.set_shader_parameter("mud", mud)
	body_mat.set_shader_parameter("glitter_all", 1.0 if design.glitter and design.glitter_all else 0.0)
	_make_textures()

	var mb := MB3D.new()
	hit_tris.clear()
	var uvs := Vector2(1.0 / 400.0, 1.0 / 200.0)
	var tris := Geometry2D.triangulate_polygon(poly)
	top_y = 0.0
	for p in poly:
		top_y = maxf(top_y, (200.0 - p.y) * S)
	for sgn in [-1.0, 1.0]:
		var off := Vector2(0.0, 2.0 if float(sgn) < 0.0 else 0.0)  # the left side has its own picture
		for i in range(0, tris.size(), 3):
			var p0 := poly[tris[i]]
			var p1 := poly[tris[i + 1]]
			var p2 := poly[tris[i + 2]]
			_body_tri(mb, to3(p0, sgn * half_w(p0.y)), to3(p1, sgn * half_w(p1.y)), to3(p2, sgn * half_w(p2.y)), p0 * uvs + off, p1 * uvs + off, p2 * uvs + off)
	# the band joining the two sides: hood, roof, back and belly. Across it, the
	# picture runs from the left side (top of the picture) to the right side (bottom).
	var inward: Array = band.inward
	var arc: PackedFloat32Array = band.arc
	var count := poly.size()
	for i in count:
		var j := (i + 1) % count
		var pi := poly[i]
		var pj := poly[j]
		var ci: Vector2 = pi - inward[i] * BULGE  # the middle bulges out a little so the car looks round
		var cj: Vector2 = pj - inward[j] * BULGE
		var ui: float = arc[i] / band.length
		var uj: float = arc[i + 1] / band.length
		for sgn in [-1.0, 1.0]:
			var edge: float = 4.5 + 0.5 * sgn
			_body_quad(mb, to3(pi, sgn * half_w(pi.y)), to3(ci, 0.0), to3(cj, 0.0), to3(pj, sgn * half_w(pj.y)),
				Vector2(ui, edge), Vector2(ui, 4.5), Vector2(uj, 4.5), Vector2(uj, edge))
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
	var r := 21.0
	func _draw() -> void:
		Draw.driver(self, Vector2.ZERO, r, type, 0.0)


class WheelPic extends Node2D:
	var type := 0
	func _draw() -> void:
		Draw.wheel(self, Vector2(64, 64), 54.0 if type == 3 else 62.0, type)


class ExtraPic extends Node2D:
	var type := 0
	func _draw() -> void:
		Draw.extra(self, type, Vector2.ZERO)


func _build_driver(b: Dictionary) -> void:
	# the driver is sized to the window, the same way the 2D car does it
	var win: PackedVector2Array = b.window
	var top := INF
	var bottom := -INF
	for q in win:
		top = minf(top, q.y)
		bottom = maxf(bottom, q.y)
	var fit := clampf((bottom - top) / 50.0, 0.62, 1.0)
	var face: Vector2 = b.face
	var seat_y := minf(face.y, bottom - 19.0 * fit)
	seat_y = maxf(seat_y, minf(top + 27.0 * fit, bottom - 19.0 * fit))
	var who: Array = [[design.driver, Vector2(face.x, seat_y)]]
	var seats: Array = b.get("seats", [])
	for i in seats.size():
		var animal: int = design.passenger(i) if design.has_method("passenger") else (design.driver + i + 1) % Game.drivers.size()
		who.append([animal, Vector2((seats[i] as Vector2).x, seat_y)])
	var r := 53.0
	for item in who:
		var pic := DriverPic.new()
		pic.type = item[0]
		pic.r = 21.0 * fit
		pic.position = Vector2(80, 88)
		pic.scale = Vector2(1.5, 1.5)
		var mat := _picture_mat(_picture(Vector2i(160, 160), pic))
		var c: Vector2 = item[1]
		# the picture square, cut to the window glass so nobody pokes through the roof
		var square := PackedVector2Array([c + Vector2(-r, -r - 5), c + Vector2(r, -r - 5), c + Vector2(r, r - 5), c + Vector2(-r, r - 5)])
		var mb := MB3D.new()
		for piece: PackedVector2Array in Geometry2D.intersect_polygons(square, win):
			var tri := Geometry2D.triangulate_polygon(piece)
			for sgn in [-1.0, 1.0]:
				for k in range(0, tri.size(), 3):
					var p0 := piece[tri[k]]
					var p1 := piece[tri[k + 1]]
					var p2 := piece[tri[k + 2]]
					var o := square[0]
					mb.tri(to3(p0, sgn * (half_w(p0.y) + 0.03)), to3(p1, sgn * (half_w(p1.y) + 0.03)), to3(p2, sgn * (half_w(p2.y) + 0.03)), Color.WHITE,
						(p0 - o) / (2.0 * r), (p1 - o) / (2.0 * r), (p2 - o) / (2.0 * r))
		if mb.is_empty():
			continue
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


## Add-ons: built as real 3D shapes for the ones we know, and as flat cut-outs
## of the 2D drawing for any newer ones. An add-on she has moved onto the body
## is stuck on both sides of the car like a sticker, so it can always be seen.
func _build_extras(b: Dictionary) -> void:
	var mb := MB3D.new()
	var poly: PackedVector2Array = b.poly
	var moved: Dictionary = design.extra_pos if design.get("extra_pos") is Dictionary else {}
	var flat: Array = []  # [type, position, rotation]
	var stuck: Array = []
	for e: int in design.extras:
		if e <= 0 or e >= Draw.EXTRA_ANCHOR.size():
			continue
		var a: Vector2 = b[Draw.EXTRA_ANCHOR[e]]
		var turns := 0
		var at: Variant = moved.get(str(e))
		if at != null:
			a += Vector2(at[0], at[1])
			turns = int(at[2])
			if Geometry2D.is_point_in_polygon(a, poly):
				stuck.append([e, a, turns * PI * 0.5])
				continue
		# turn the 3D shape around the point where it is fixed to the car
		var o := to3(a, 0.0)
		mb.xf = Transform3D(Basis(Vector3.RIGHT, -turns * PI * 0.5), o) * Transform3D(Basis.IDENTITY, -o)
		if not _extra_3d(mb, e, a):
			flat.append([e, a, turns * PI * 0.5])
		mb.xf = Transform3D.IDENTITY
	if not mb.is_empty():
		add_child(mb.instance())
	var planes := [[flat, [-0.27, -0.18, -0.09, 0.0, 0.09, 0.18, 0.27]], [stuck, [-HALF_W - 0.04, HALF_W + 0.04]]]
	for item in planes:
		var list: Array = item[0]
		if list.is_empty():
			continue
		var holder := Node2D.new()
		holder.position = Vector2(150, 180)
		for x in list:
			var pic := ExtraPic.new()
			pic.type = x[0]
			pic.position = x[1]
			pic.rotation = x[2]
			holder.add_child(pic)
		var mat := _picture_mat(_picture(Vector2i(700, 420), holder))
		var fb := MB3D.new()
		var tl := Vector2(-150, -180)
		var br := Vector2(550, 240)
		for x: float in item[1]:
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
		13:  # propeller hat
			mb.ball(o + Vector3(0, 0.05, 0), Vector3(0.36, 0.26, 0.36), Color("4ad3e8"), 10)
			mb.cyl(o + Vector3(0, 0.26, 0), 0.03, 0.03, 0.22, dark, Vector3.ZERO, 5)
			mb.box(o + Vector3(0, 0.5, 0), Vector3(1.0, 0.04, 0.16), Color("ffe14a"), Vector3(0, 0.5, 0))
			mb.box(o + Vector3(0, 0.5, 0), Vector3(1.0, 0.04, 0.16), Color("ff4d4d"), Vector3(0, 2.07, 0))
		14:  # smoke pipes
			for sx in [-0.55, 0.55]:
				mb.cyl(o + Vector3(sx, -0.2, 0.1), 0.11, 0.11, 1.15, Color("c9ced9"), Vector3.ZERO, 8)
				mb.cyl(o + Vector3(sx, 0.9, 0.1), 0.14, 0.14, 0.14, dark, Vector3.ZERO, 8)
				mb.ball(o + Vector3(sx, 1.25, 0.2), Vector3.ONE * 0.16, Color("e6e9f0"), 6)
				mb.ball(o + Vector3(sx, 1.5, 0.36), Vector3.ONE * 0.22, Color("f2f4f8"), 6)
		15:  # shark fin
			var keep := mb.xf
			mb.xf = keep * Transform3D(Basis.IDENTITY, o)
			mb.tri(Vector3(0.06, 0, -0.5), Vector3(0.06, 0.85, 0.3), Vector3(0.06, 0, 0.55), Color("7f97b8"))
			mb.tri(Vector3(-0.06, 0, -0.5), Vector3(-0.06, 0.85, 0.3), Vector3(-0.06, 0, 0.55), Color("7f97b8"))
			mb.quad(Vector3(0.06, 0, -0.5), Vector3(-0.06, 0, -0.5), Vector3(-0.06, 0.85, 0.3), Vector3(0.06, 0.85, 0.3), Color("6a82a3"))
			mb.quad(Vector3(0.06, 0, 0.55), Vector3(-0.06, 0, 0.55), Vector3(-0.06, 0.85, 0.3), Vector3(0.06, 0.85, 0.3), Color("6a82a3"))
			mb.xf = keep
		16:  # bunny ears
			for sx in [-1.0, 1.0]:
				mb.ball(o + Vector3(sx * 0.28, 0.5, 0), Vector3(0.15, 0.56, 0.1), Color.WHITE, 8)
				mb.ball(o + Vector3(sx * 0.28, 0.5, -0.06), Vector3(0.08, 0.42, 0.06), Color("ffb3d9"), 8)
		17:  # unicorn horn
			mb.cyl(o + Vector3(0, -0.04, -0.1), 0.16, 0.0, 0.95, Color("ffd84a"), Vector3(-0.3, 0, 0), 8)
			for k in 3:
				mb.torus(o + Vector3(0, 0.12 + k * 0.2, -0.14 - k * 0.062), 0.1 - k * 0.03, 0.17 - k * 0.035, Color("ff7ab8"), Vector3(-0.3, 0, 0), Vector3.ONE, 10)
		18:  # monster teeth
			for k in 5:
				mb.cyl(o + Vector3(-0.72 + k * 0.36, 0.12, -0.04), 0.0, 0.15, 0.36, Color.WHITE, Vector3.ZERO, 5)
				if k < 4:
					mb.cyl(o + Vector3(-0.54 + k * 0.36, -0.3, -0.04), 0.13, 0.0, 0.3, Color.WHITE, Vector3.ZERO, 5)
		19:  # rainbow
			var bows := [Color("ff4d4d"), Color("ffa23a"), Color("ffe14a"), Color("5fcf5a"), Color("4aa8ff"), Color("a779e9")]
			for k in 6:
				var rr := 0.95 - k * 0.11
				for seg in 10:
					var a0 := PI * seg / 10.0
					var a1 := PI * (seg + 1) / 10.0
					var p0 := o + Vector3(0, sin(a0) * rr, cos(a0) * rr)
					var p1 := o + Vector3(0, sin(a1) * rr, cos(a1) * rr)
					var q0 := o + Vector3(0, sin(a0) * (rr - 0.11), cos(a0) * (rr - 0.11))
					var q1 := o + Vector3(0, sin(a1) * (rr - 0.11), cos(a1) * (rr - 0.11))
					for sx in [-0.14, 0.14]:
						mb.quad(p0 + Vector3(sx, 0, 0), p1 + Vector3(sx, 0, 0), q1 + Vector3(sx, 0, 0), q0 + Vector3(sx, 0, 0), bows[k])
					if k == 0:
						mb.quad(p0 + Vector3(-0.14, 0, 0), p1 + Vector3(-0.14, 0, 0), p1 + Vector3(0.14, 0, 0), p0 + Vector3(0.14, 0, 0), bows[0])
			for sz in [-0.9, 0.9]:
				mb.ball(o + Vector3(0, 0.05, sz), Vector3(0.3, 0.2, 0.32), Color.WHITE, 6)
		20:  # star antenna
			mb.cyl(o + Vector3(0, -0.05, 0), 0.025, 0.025, 1.2, dark, Vector3(0.12, 0, 0), 4)
			var tip := o + Vector3(0, 1.2, 0.15)
			var sp := Draw.star_pts(Vector2.ZERO, 0.28)
			for k in sp.size():
				var a2 := sp[k]
				var b2 := sp[(k + 1) % sp.size()]
				for sx in [-0.07, 0.07]:
					mb.tri(tip + Vector3(sx, 0, 0), tip + Vector3(0, -a2.y, a2.x), tip + Vector3(0, -b2.y, b2.x), Color("ffd84a"))
		21:  # umbrella
			mb.cyl(o + Vector3(0, -0.05, 0), 0.03, 0.03, 1.15, dark, Vector3.ZERO, 5)
			for k in 8:
				var a0 := TAU * k / 8.0
				var a1 := TAU * (k + 1) / 8.0
				mb.tri(o + Vector3(0, 1.3, 0), o + Vector3(cos(a0) * 0.95, 0.9, sin(a0) * 0.95), o + Vector3(cos(a1) * 0.95, 0.9, sin(a1) * 0.95), Color("ff5fa2") if k % 2 == 0 else Color("ffd9ec"))
			mb.ball(o + Vector3(0, 1.32, 0), Vector3.ONE * 0.07, dark, 5)
		22:  # bow
			for sx in [-1.0, 1.0]:
				mb.ball(o + Vector3(sx * 0.36, 0.26, 0), Vector3(0.36, 0.26, 0.12), Color("ff5fa2"), 8)
				mb.ball(o + Vector3(sx * 0.2, -0.02, 0.08), Vector3(0.1, 0.24, 0.06), Color("ff5fa2"), 6)
			mb.ball(o + Vector3(0, 0.24, 0), Vector3.ONE * 0.15, Color("ff9ec4"), 8)
		23:  # periscope
			mb.cyl(o + Vector3(0, -0.05, 0), 0.09, 0.09, 0.9, Color("5fcf5a"), Vector3.ZERO, 8)
			mb.cyl(o + Vector3(0, 0.8, 0.06), 0.11, 0.11, 0.4, Color("5fcf5a"), Vector3(-PI / 2, 0, 0), 8)
			mb.cyl(o + Vector3(0, 0.8, -0.34), 0.085, 0.085, 0.03, Color("8fd3ff"), Vector3(-PI / 2, 0, 0), 8)
		24:  # little wagon with a teddy
			mb.box(o + Vector3(0, -0.02, 0.35), Vector3(0.06, 0.06, 0.7), dark)
			mb.box(o + Vector3(0, 0.0, 1.05), Vector3(0.9, 0.3, 0.9), Color("ff4d4d"))
			for sx in [-0.5, 0.5]:
				for sz in [0.75, 1.35]:
					mb.cyl(o + Vector3(sx - 0.04, -0.2, sz), 0.17, 0.17, 0.08, dark, Vector3(0, 0, -PI / 2), 8)
					mb.ball(o + Vector3(sx, -0.2, sz), Vector3(0.05, 0.08, 0.08), Color("ffe14a"), 5)
			mb.ball(o + Vector3(0, 0.3, 1.05), Vector3(0.24, 0.26, 0.22), Color("a8703a"), 8)
			mb.ball(o + Vector3(0, 0.66, 1.05), Vector3.ONE * 0.2, Color("a8703a"), 8)
			for sx in [-0.15, 0.15]:
				mb.ball(o + Vector3(sx, 0.84, 1.05), Vector3.ONE * 0.08, Color("a8703a"), 5)
			mb.ball(o + Vector3(0, 0.62, 0.9), Vector3(0.1, 0.08, 0.08), Color("f5e6d0"), 5)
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
	if Game.get("dev_wear") is Array and not Game.dev_wear.is_empty():
		d.extras = Game.dev_wear.duplicate()
		if d.extras.has(14):
			d.extra_pos = {"14": [150.0, 40.0, 1]}  # test a moved, turned add-on
	return d


func _body_tri(mb: MB3D, a: Vector3, b: Vector3, c: Vector3, ua: Vector2, ub: Vector2, uc: Vector2) -> void:
	mb.tri(a, b, c, Color.WHITE, ua, ub, uc)
	hit_tris.append(a)
	hit_tris.append(b)
	hit_tris.append(c)


func _body_quad(mb: MB3D, a: Vector3, b: Vector3, c: Vector3, d: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2) -> void:
	_body_tri(mb, a, b, c, ua, ub, uc)
	_body_tri(mb, a, c, d, ua, uc, ud)


## The outline the paint band runs round: which way is "into the car" at each
## corner, and how far round the outline each corner is (in paint units).
static func band_of(poly: PackedVector2Array) -> Dictionary:
	var cw := Geometry2D.is_polygon_clockwise(poly)
	var count := poly.size()
	var inward: Array = []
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
		agree += 1 if (inward[i] as Vector2).dot(center - poly[i]) > 0.0 else -1
	if agree < 0:
		for i in count:
			inward[i] = -inward[i]
	var arc := PackedFloat32Array([0.0])
	for i in count:
		arc.append(arc[i] + poly[i].distance_to(poly[(i + 1) % count]))
	return {"poly": poly, "inward": inward, "arc": arc, "length": arc[count]}


## The band picture worked out from a side picture, folded over the way the car
## looked before it could be painted in 3D.
static func bake_band(side: Image, bd: Dictionary) -> Image:
	var poly: PackedVector2Array = bd.poly
	var inward: Array = bd.inward
	var arc: PackedFloat32Array = bd.arc
	var count := poly.size()
	var small := Image.create(BAKE_W, BAKE_H, false, Image.FORMAT_RGBA8)
	var seg := 0
	var top := Vector2(CarDesign.PAINT_W - 1, CarDesign.PAINT_H - 1)
	for x in BAKE_W:
		var s: float = (x + 0.5) / BAKE_W * bd.length
		while seg < count - 1 and arc[seg + 1] < s:
			seg += 1
		var t := clampf((s - arc[seg]) / maxf(arc[seg + 1] - arc[seg], 0.001), 0.0, 1.0)
		var p := poly[seg].lerp(poly[(seg + 1) % count], t)
		var n := (inward[seg] as Vector2).lerp(inward[(seg + 1) % count], t).normalized()
		for y in BAKE_H:
			var f := 1.0 - absf(2.0 * (y + 0.5) / BAKE_H - 1.0)
			var q := ((p + n * FOLD * f) * 2.0).clamp(Vector2.ZERO, top)
			small.set_pixel(x, y, side.get_pixel(int(q.x), int(q.y)))
	small.resize(CarDesign.TOP_W, CarDesign.TOP_H, Image.INTERPOLATE_BILINEAR)
	return small


## Gives the car its own 3D left side and band, starting from how it looks now.
## Called the first time she paints it in 3D.
static func ensure_skin(d: CarDesign) -> void:
	if d.skin3d:
		return
	var b: Dictionary = Game.bodies[clampi(d.body, 0, Game.bodies.size() - 1)]
	var bd := band_of(b.poly)
	d.left = Image.new()
	d.left.copy_from(d.paint)
	d.top = bake_band(d.paint, bd)
	d.left_fx = Image.new()
	d.left_fx.copy_from(d.fx)
	d.top_fx = bake_band(d.fx, bd) if d.magic else null
	d.skin3d = true
	d.fix_skin_fx()


func _make_textures() -> void:
	paint_tex = ImageTexture.create_from_image(design.paint)
	if design.skin3d:
		design.fix_skin_fx()
		left_tex = ImageTexture.create_from_image(design.left)
		top_tex = ImageTexture.create_from_image(design.top)
	else:
		left_tex = paint_tex
		top_tex = ImageTexture.create_from_image(bake_band(design.paint, band))
	body_mat.set_shader_parameter("paint", paint_tex)
	body_mat.set_shader_parameter("paint_l", left_tex)
	body_mat.set_shader_parameter("paint_t", top_tex)
	if design.get("magic") == true and design.get("fx") is Image:
		fx_tex = ImageTexture.create_from_image(design.fx)
		if design.skin3d:
			left_fx_tex = ImageTexture.create_from_image(design.left_fx)
			top_fx_tex = ImageTexture.create_from_image(design.top_fx)
		else:
			left_fx_tex = fx_tex
			top_fx_tex = ImageTexture.create_from_image(bake_band(design.fx, band))
		body_mat.set_shader_parameter("fx", fx_tex)
		body_mat.set_shader_parameter("fx_l", left_fx_tex)
		body_mat.set_shader_parameter("fx_t", top_fx_tex)
		body_mat.set_shader_parameter("magic", 1.0)


## Shows new paint. `which` picks the pictures that changed: 1 right side, 2 left side, 4 band.
func refresh_paint(which := 7) -> void:
	if body_mat:
		body_mat.set_shader_parameter("glitter_all", 1.0 if design.glitter and design.glitter_all else 0.0)
	if not design.skin3d or (design.magic and fx_tex == null) or left_tex == paint_tex:
		# the car just started using its own 3D pictures or magic paint
		_make_textures()
		return
	if which & 1:
		paint_tex.update(design.paint)
	if which & 2:
		left_tex.update(design.left)
	if which & 4:
		top_tex.update(design.top)
	if design.magic and fx_tex:
		if which & 1:
			fx_tex.update(design.fx)
		if which & 2:
			left_fx_tex.update(design.left_fx)
		if which & 4:
			top_fx_tex.update(design.top_fx)


## Where a ray (in the car's own space) first touches the body, or null.
func hit(from: Vector3, dir: Vector3) -> Variant:
	var best := INF
	for i in range(0, hit_tris.size(), 3):
		var t: Variant = Geometry3D.ray_intersects_triangle(from, dir, hit_tris[i], hit_tris[i + 1], hit_tris[i + 2])
		if t != null:
			var dd := from.distance_to(t)
			if dd < best:
				best = dd
	if best == INF:
		return null
	return from + dir.normalized() * best


## Where a blob of paint of radius `r` meters, centered on point `at` of the
## body, lands in the three paint pictures. Returns [picture, pixel, radius in
## pixels, mirrored, how far from the surface] for each, nearest surface first.
## Pictures: 0 right side, 1 left side, 2 band.
func spots(at: Vector3, r: float) -> Array:
	var out: Array = []
	var q := Vector2(200.0 - at.z / S, 200.0 - at.y / S)
	for side in 2:
		var sgn := 1.0 if side == 0 else -1.0
		var d := absf(at.x - sgn * half_w(q.y))
		if sgn * at.x > 0.0 and d < r:
			out.append([side, q * 2.0, sqrt(r * r - d * d) / S * 2.0, side == 1, d])
	# the band: find the nearest point of the outline
	var poly: PackedVector2Array = band.poly
	var arc: PackedFloat32Array = band.arc
	var count := poly.size()
	var best := INF
	var best_s := 0.0
	var best_p := Vector2.ZERO
	var best_i := 0
	for i in count:
		var a := poly[i]
		var b := poly[(i + 1) % count]
		var c := Geometry2D.get_closest_point_to_segment(q, a, b)
		var dd := q.distance_to(c)
		if dd < best:
			best = dd
			best_p = c
			best_i = i
			best_s = arc[i] + a.distance_to(c)
	var gap := maxf(best - BULGE * 0.6, 0.0) * S
	if gap < r:
		var hw := half_w(best_p.y)
		var v := clampf(at.x / hw, -1.0, 1.0)
		var px := Vector2(best_s / band.length * CarDesign.TOP_W, (v * 0.5 + 0.5) * CarDesign.TOP_H)
		var rad := sqrt(r * r - gap * gap) / S * 2.0
		# does the picture look mirrored from outside here?
		var tan2 := (poly[(best_i + 1) % count] - poly[best_i]).normalized()
		var tang := Vector3(0.0, -tan2.y, -tan2.x)
		var outn := -(band.inward[best_i] as Vector2)
		var normal := Vector3(0.0, -outn.y, -outn.x)
		var flip := tang.cross(Vector3.RIGHT).dot(normal) > 0.0
		out.append([2, px, rad, flip, gap])
		# near the seam where the band starts, paint the other end too
		if px.x < rad:
			out.append([2, px + Vector2(CarDesign.TOP_W, 0), rad, flip, gap])
		elif px.x > CarDesign.TOP_W - rad:
			out.append([2, px - Vector2(CarDesign.TOP_W, 0), rad, flip, gap])
	out.sort_custom(func(x: Array, y: Array) -> bool: return x[4] < y[4])
	return out


func spin_wheels(angle: float) -> void:
	for w in wheel_nodes:
		w.rotation.x -= angle
