class_name Draw
## Shared drawing helpers. All art in the game is drawn from code.


const EXTRA_ANCHOR := ["roof", "rear", "roof", "rear", "tail", "front", "roof", "rear", "roof", "roof", "roof", "tail", "rear",
	"roof", "rear", "roof", "roof", "roof", "front", "roof", "rear", "roof", "roof", "roof", "tail"]


## Attachments: 1 spoiler, 2 roof lights, 3 flag, 4 rocket, 5 plow, 6 horns,
## 7 wings, 8 crown, 9 siren, 10 surfboard, 11 dino tail, 12 balloons.
static func extra(ci: CanvasItem, type: int, p: Vector2) -> void:
	var dark := Color("26262e")
	match type:
		1:
			for x in [-14.0, 14.0]:
				ci.draw_line(p + Vector2(x, 6), p + Vector2(x - 6, -34), dark, 7.0)
			ci.draw_rect(Rect2(p + Vector2(-46, -50), Vector2(76, 18)), dark)
			ci.draw_rect(Rect2(p + Vector2(-42, -46), Vector2(68, 10)), Color("ff4d4d"))
		2:
			ci.draw_rect(Rect2(p + Vector2(-50, -16), Vector2(100, 20)), dark)
			for i in 4:
				ci.draw_circle(p + Vector2(-36 + i * 24, -18), 11.0, dark)
				ci.draw_circle(p + Vector2(-36 + i * 24, -18), 7.5, Color("ffe14a"))
		3:
			ci.draw_line(p + Vector2(0, 6), p + Vector2(-8, -96), dark, 6.0)
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-8, -98), p + Vector2(-78, -80), p + Vector2(-5, -58)]), dark)
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-13, -91), p + Vector2(-62, -79), p + Vector2(-11, -65)]), Color("ff5fa2"))
		4:
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-40, -22), p + Vector2(-96, -6), p + Vector2(-62, -8), p + Vector2(-110, 6), p + Vector2(-62, 6), p + Vector2(-90, 22), p + Vector2(-40, 12)]), Color("ff8a2a"))
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-40, -12), p + Vector2(-74, -2), p + Vector2(-40, 8)]), Color("ffe14a"))
			ci.draw_rect(Rect2(p + Vector2(-46, -24), Vector2(70, 40)), dark)
			ci.draw_rect(Rect2(p + Vector2(-41, -19), Vector2(60, 30)), Color("b8bdc9"))
			ci.draw_rect(Rect2(p + Vector2(-20, -19), Vector2(10, 30)), Color("ff4d4d"))
		5:
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-14, -40), p + Vector2(22, -44), p + Vector2(56, 22), p + Vector2(-14, 22)]), dark)
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-8, -34), p + Vector2(18, -37), p + Vector2(46, 16), p + Vector2(-8, 16)]), Color("ffc02a"))
			for i in 3:
				ci.draw_line(p + Vector2(-4 + i * 12, -30 + i * 4), p + Vector2(8 + i * 14, 12), dark, 4.0)
		6:
			for sx in [-1.0, 1.0]:
				ci.draw_colored_polygon(PackedVector2Array([p + Vector2(sx * 12, 8), p + Vector2(sx * 52, 4), p + Vector2(sx * 64, -44), p + Vector2(sx * 34, -12)]), dark)
				ci.draw_colored_polygon(PackedVector2Array([p + Vector2(sx * 20, 3), p + Vector2(sx * 48, 0), p + Vector2(sx * 59, -32), p + Vector2(sx * 37, -7)]), Color("fff4d6"))
		7:
			var wing := PackedVector2Array([p + Vector2(14, 4), p + Vector2(-26, -72), p + Vector2(-96, -104), p + Vector2(-66, -56), p + Vector2(-108, -62), p + Vector2(-62, -24), p + Vector2(-88, -14), p + Vector2(-20, 14)])
			ci.draw_colored_polygon(wing, Color.WHITE)
			wing.append(wing[0])
			ci.draw_polyline(wing, dark, 5.0)
			ci.draw_line(p + Vector2(-10, -10), p + Vector2(-60, -66), Color("c9d6ea"), 4.0)
		8:
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-46, 4), p + Vector2(-52, -60), p + Vector2(-24, -34), p + Vector2(0, -70), p + Vector2(24, -34), p + Vector2(52, -60), p + Vector2(46, 4)]), dark)
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-40, -2), p + Vector2(-45, -48), p + Vector2(-24, -26), p + Vector2(0, -60), p + Vector2(24, -26), p + Vector2(45, -48), p + Vector2(40, -2)]), Color("ffd84a"))
			for i in 3:
				ci.draw_circle(p + Vector2(-22 + i * 22, -12), 6.0, [Color("ff4d4d"), Color("4ad3e8"), Color("ff5fa2")][i])
		9:
			ci.draw_rect(Rect2(p + Vector2(-40, -14), Vector2(80, 18)), dark)
			ci.draw_circle(p + Vector2(-16, -22), 20.0, dark)
			ci.draw_circle(p + Vector2(16, -22), 20.0, dark)
			ci.draw_circle(p + Vector2(-16, -22), 15.0, Color("ff4d4d"))
			ci.draw_circle(p + Vector2(16, -22), 15.0, Color("4a7dff"))
			ci.draw_rect(Rect2(p + Vector2(-36, -12), Vector2(72, 12)), Color("b8bdc9"))
		10:
			for x in [-44.0, 44.0]:
				ci.draw_line(p + Vector2(x, 4), p + Vector2(x, -16), dark, 7.0)
			ellipse(ci, p + Vector2(-6, -24), 122.0, 15.0, dark)
			ellipse(ci, p + Vector2(-6, -24), 116.0, 10.0, Color("4ad3e8"))
			ci.draw_rect(Rect2(p + Vector2(-100, -27), Vector2(190, 6)), Color("ff5fa2"))
		11:
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(16, -30), p + Vector2(-64, -22), p + Vector2(-138, 22), p + Vector2(-64, 20), p + Vector2(16, 22)]), dark)
			for i in 3:
				var b := p + Vector2(-26 - i * 30, -22 + i * 5)
				ci.draw_colored_polygon(PackedVector2Array([b + Vector2(-12, 4), b + Vector2(-6, -24), b + Vector2(12, 2)]), Color("ff8a2a"))
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(14, -23), p + Vector2(-62, -15), p + Vector2(-118, 17), p + Vector2(-62, 14), p + Vector2(14, 16)]), Color("46b877"))
		12:
			var tops := [Vector2(-40, -118), Vector2(-6, -150), Vector2(30, -116)]
			var cols := [Color("ff4d4d"), Color("ffe14a"), Color("4a7dff")]
			for i in 3:
				ci.draw_line(p + Vector2(0, 4), p + tops[i], dark, 3.0)
			for i in 3:
				ellipse(ci, p + tops[i] + Vector2(0, -24), 26.0, 31.0, dark)
				ellipse(ci, p + tops[i] + Vector2(0, -24), 21.0, 26.0, cols[i])
				ci.draw_circle(p + tops[i] + Vector2(-7, -33), 5.0, Color(1, 1, 1, 0.7))

		13:  # propeller hat
			ci.draw_line(p + Vector2(0, 6), p + Vector2(0, -44), dark, 7.0)
			for sx in [-1.0, 1.0]:
				ellipse(ci, p + Vector2(sx * 34, -46), 34.0, 11.0, dark)
				ellipse(ci, p + Vector2(sx * 34, -46), 29.0, 7.0, Color("4ad3e8") if sx < 0.0 else Color("ffe14a"))
			ci.draw_circle(p + Vector2(0, -46), 11.0, dark)
			ci.draw_circle(p + Vector2(0, -46), 7.0, Color("ff4d4d"))
		14:  # smoke pipes
			for i in 2:
				var x := -24.0 + i * 26.0
				var h := 62.0 + i * 12.0
				ci.draw_rect(Rect2(p + Vector2(x - 3, -h), Vector2(20, h + 6)), dark)
				ci.draw_rect(Rect2(p + Vector2(x + 1, -h + 4), Vector2(12, h)), Color("c9ced9"))
				ci.draw_rect(Rect2(p + Vector2(x - 6, -h - 8), Vector2(26, 12)), dark)
			for i in 3:
				ci.draw_circle(p + Vector2(-30 - i * 22, -92 - i * 12), 12.0 + i * 4.0, Color(0.85, 0.87, 0.92, 0.8))
		15:  # shark fin
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-52, 6), p + Vector2(-34, -40), p + Vector2(-2, -84), p + Vector2(2, -40), p + Vector2(34, 6)]), dark)
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-42, 4), p + Vector2(-28, -36), p + Vector2(-6, -70), p + Vector2(-4, -36), p + Vector2(24, 4)]), Color("7f97b8"))
		16:  # bunny ears
			for sx in [-1.0, 1.0]:
				ellipse(ci, p + Vector2(sx * 20, -44), 17.0, 52.0, dark)
				ellipse(ci, p + Vector2(sx * 20, -44), 12.0, 47.0, Color.WHITE)
				ellipse(ci, p + Vector2(sx * 20, -44), 6.0, 34.0, Color("ffb3d9"))
		17:  # unicorn horn
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-18, 6), p + Vector2(8, -96), p + Vector2(22, 6)]), dark)
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-12, 4), p + Vector2(8, -82), p + Vector2(17, 4)]), Color("ffd84a"))
			for i in 4:
				var y := -8.0 - i * 18.0
				ci.draw_line(p + Vector2(-9 + i * 4.0, y), p + Vector2(15 - i * 2.0, y - 8), Color("ff7ab8"), 4.0)
		18:  # monster teeth
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-16, -34), p + Vector2(50, -24), p + Vector2(50, -12), p + Vector2(-16, -12)]), dark)
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-16, 4), p + Vector2(46, 4), p + Vector2(46, 18), p + Vector2(-16, 18)]), dark)
			for i in 3:
				var x := 6.0 + i * 15.0
				ci.draw_colored_polygon(PackedVector2Array([p + Vector2(x - 7, -13), p + Vector2(x, 2), p + Vector2(x + 7, -13)]), Color.WHITE)
				ci.draw_colored_polygon(PackedVector2Array([p + Vector2(x - 14, 5), p + Vector2(x - 7, -9), p + Vector2(x, 5)]), Color.WHITE)
		19:  # rainbow
			var cols := [Color("ff4d4d"), Color("ffa23a"), Color("ffe14a"), Color("5fcf5a"), Color("4aa8ff"), Color("a779e9")]
			for i in cols.size():
				ci.draw_arc(p + Vector2(0, 8), 78.0 - i * 8.0, PI, TAU, 24, cols[i], 9.0)
			for sx in [-1.0, 1.0]:
				ci.draw_circle(p + Vector2(sx * 58, 0), 18.0, Color.WHITE)
				ci.draw_circle(p + Vector2(sx * 76, 4), 13.0, Color.WHITE)
				ci.draw_circle(p + Vector2(sx * 42, 4), 13.0, Color.WHITE)
		20:  # star antenna
			ci.draw_line(p + Vector2(0, 6), p + Vector2(-16, -104), dark, 5.0)
			ci.draw_colored_polygon(star_pts(p + Vector2(-17, -112), 24.0), dark)
			ci.draw_colored_polygon(star_pts(p + Vector2(-17, -112), 17.0), Color("ffd84a"))
		21:  # umbrella
			ci.draw_line(p + Vector2(0, 6), p + Vector2(0, -78), dark, 6.0)
			var top := PackedVector2Array()
			var inner := PackedVector2Array()
			for i in 13:
				var a := PI + PI * i / 12.0
				top.append(p + Vector2(0, -52) + Vector2(cos(a) * 82.0, sin(a) * 50.0))
				inner.append(p + Vector2(0, -54) + Vector2(cos(a) * 76.0, sin(a) * 44.0))
			ci.draw_colored_polygon(top, dark)
			ci.draw_colored_polygon(inner, Color("ff5fa2"))
			for sx in [-1.0, 0.0, 1.0]:
				ci.draw_line(p + Vector2(0, -98), p + Vector2(sx * 40, -56), Color("ffd9ec"), 3.0)
		22:  # bow
			for sx in [-1.0, 1.0]:
				ci.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -22), p + Vector2(sx * 58, -56), p + Vector2(sx * 58, 10)]), dark)
				ci.draw_colored_polygon(PackedVector2Array([p + Vector2(sx * 8, -22), p + Vector2(sx * 52, -46), p + Vector2(sx * 52, 2)]), Color("ff5fa2"))
			ci.draw_circle(p + Vector2(0, -22), 17.0, dark)
			ci.draw_circle(p + Vector2(0, -22), 12.0, Color("ff9ec4"))
		23:  # periscope
			ci.draw_rect(Rect2(p + Vector2(-12, -88), Vector2(24, 94)), dark)
			ci.draw_rect(Rect2(p + Vector2(-12, -88), Vector2(52, 28)), dark)
			ci.draw_rect(Rect2(p + Vector2(-7, -83), Vector2(14, 86)), Color("5fcf5a"))
			ci.draw_rect(Rect2(p + Vector2(-7, -83), Vector2(40, 18)), Color("5fcf5a"))
			ci.draw_circle(p + Vector2(38, -74), 13.0, dark)
			ci.draw_circle(p + Vector2(38, -74), 8.0, Color("8fd3ff"))
		24:  # little wagon with a teddy
			ci.draw_line(p + Vector2(6, 16), p + Vector2(-30, 16), dark, 6.0)
			ci.draw_circle(p + Vector2(-78, -22), 20.0, Color("a8703a"))
			ci.draw_circle(p + Vector2(-94, -38), 8.0, Color("a8703a"))
			ci.draw_circle(p + Vector2(-62, -38), 8.0, Color("a8703a"))
			ci.draw_circle(p + Vector2(-84, -25), 3.0, dark)
			ci.draw_circle(p + Vector2(-71, -25), 3.0, dark)
			ci.draw_circle(p + Vector2(-77, -16), 5.0, Color("f5e6d0"))
			ci.draw_rect(Rect2(p + Vector2(-128, -8), Vector2(100, 40)), dark)
			ci.draw_rect(Rect2(p + Vector2(-123, -3), Vector2(90, 30)), Color("ff4d4d"))
			for x in [-106.0, -52.0]:
				ci.draw_circle(p + Vector2(x, 36), 16.0, dark)
				ci.draw_circle(p + Vector2(x, 36), 7.0, Color("ffe14a"))


static func ellipse_pts(c: Vector2, rx: float, ry: float, n := 24) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


static func ellipse(ci: CanvasItem, c: Vector2, rx: float, ry: float, col: Color) -> void:
	ci.draw_colored_polygon(ellipse_pts(c, rx, ry), col)


static func star_pts(c: Vector2, r: float, points := 5, inner := 0.45, rot := -PI / 2) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in points * 2:
		var a := rot + PI * i / points
		var rr := r if i % 2 == 0 else r * inner
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	return pts


static func star(ci: CanvasItem, c: Vector2, r: float, col := Color("ffd84a"), outline := true) -> void:
	if outline:
		ci.draw_colored_polygon(star_pts(c, r * 1.22), Color("b8860b"))
	ci.draw_colored_polygon(star_pts(c, r), col)


## Unit shapes (about -1..1) used for stamps.
static func shape(shape_name: String) -> PackedVector2Array:
	var pts := PackedVector2Array()
	match shape_name:
		"star":
			return star_pts(Vector2.ZERO, 1.0)
		"heart":
			for i in 40:
				var t := TAU * i / 40
				pts.append(Vector2(16.0 * pow(sin(t), 3), -(13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t))) / 17.0)
		"flower":
			for i in 60:
				var t := TAU * i / 60
				var r := 0.62 + 0.38 * cos(5.0 * t)
				pts.append(Vector2(cos(t), sin(t)) * r)
		"bolt":
			pts = PackedVector2Array([Vector2(0.2, -1), Vector2(-0.6, 0.15), Vector2(-0.05, 0.15), Vector2(-0.3, 1), Vector2(0.6, -0.2), Vector2(0.05, -0.2)])
		"moon":
			for i in 25:
				var a := deg_to_rad(60.0 + 240.0 * i / 24.0)
				pts.append(Vector2(cos(a), sin(a)))
			for i in range(1, 24):
				var a := deg_to_rad(266.7 - 173.4 * i / 24.0)
				pts.append(Vector2(0.55, 0) + Vector2(cos(a), sin(a)) * 0.867)
		_:
			return ellipse_pts(Vector2.ZERO, 1.0, 1.0, 32)
	return pts


## A stamp as one or more outlines (some stamps, like the paw, are made of several blobs).
static func shape_parts(shape_name: String) -> Array:
	match shape_name:
		"diamond":
			return [PackedVector2Array([Vector2(0, -1), Vector2(0.72, 0), Vector2(0, 1), Vector2(-0.72, 0)])]
		"paw":
			var out := [ellipse_pts(Vector2(0, 0.38), 0.56, 0.46)]
			for q in [Vector2(-0.66, -0.12), Vector2(-0.25, -0.6), Vector2(0.25, -0.6), Vector2(0.66, -0.12)]:
				out.append(ellipse_pts(q, 0.22, 0.27, 16))
			return out
		"cloud":
			return [ellipse_pts(Vector2(-0.5, 0.15), 0.42, 0.4), ellipse_pts(Vector2(0, -0.15), 0.5, 0.5), ellipse_pts(Vector2(0.5, 0.15), 0.42, 0.4), ellipse_pts(Vector2(0, 0.3), 0.7, 0.26)]
		"crown":
			return [PackedVector2Array([Vector2(-0.85, 0.7), Vector2(-1, -0.5), Vector2(-0.45, 0.05), Vector2(0, -0.8), Vector2(0.45, 0.05), Vector2(1, -0.5), Vector2(0.85, 0.7)])]
		"butterfly":
			return [ellipse_pts(Vector2(-0.5, -0.3), 0.46, 0.5), ellipse_pts(Vector2(0.5, -0.3), 0.46, 0.5), ellipse_pts(Vector2(-0.4, 0.48), 0.33, 0.36), ellipse_pts(Vector2(0.4, 0.48), 0.33, 0.36), ellipse_pts(Vector2(0, 0.05), 0.11, 0.75, 16)]
		"sun":
			return [star_pts(Vector2.ZERO, 1.0, 12, 0.72)]
	return [shape(shape_name)]


static func scaled(pts: PackedVector2Array, c: Vector2, s: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(c + p * s)
	return out


static func wheel(ci: CanvasItem, c: Vector2, r: float, type: int, ang := 0.0) -> void:
	var tire := Color("26262e")
	if type == 3:
		for i in 12:
			var a := ang + TAU * i / 12
			ci.draw_circle(c + Vector2(cos(a), sin(a)) * r, r * 0.2, tire)
	if type == 5:
		for i in 9:
			var a := ang + TAU * i / 9
			var d := Vector2(cos(a), sin(a))
			var side := Vector2(-d.y, d.x)
			ci.draw_colored_polygon(PackedVector2Array([c + d * r * 0.9 - side * r * 0.17, c + d * r * 1.3, c + d * r * 0.9 + side * r * 0.17]), Color("fff2c8"))
	ci.draw_circle(c, r, tire)
	match type:
		4:  # rainbow wheel
			var cols := [Color("ff4d4d"), Color("ffa23a"), Color("ffe14a"), Color("5fcf5a"), Color("4aa8ff"), Color("a779e9")]
			for i in 6:
				var wedge := PackedVector2Array([c])
				for k in 5:
					var a := ang + TAU * (i + k / 4.0) / 6
					wedge.append(c + Vector2(cos(a), sin(a)) * r * 0.68)
				ci.draw_colored_polygon(wedge, cols[i])
			ci.draw_circle(c, r * 0.18, Color.WHITE)
		5:  # dino claw wheel
			ci.draw_circle(c, r * 0.62, Color("46b877"))
			for i in 5:
				var a := ang + TAU * i / 5
				ci.draw_circle(c + Vector2(cos(a), sin(a)) * r * 0.36, r * 0.11, Color("2f8a54"))
			ci.draw_circle(c, r * 0.17, Color("ff8a2a"))
		6:  # googly eye wheel
			ci.draw_circle(c, r * 0.72, Color.WHITE)
			var look := c + Vector2(cos(ang), sin(ang)) * r * 0.26
			ci.draw_circle(look, r * 0.4, Color("4ad3e8"))
			ci.draw_circle(look, r * 0.22, Color("1c1c22"))
			ci.draw_circle(look + Vector2(-0.1, -0.1) * r, r * 0.08, Color.WHITE)
		7:  # donut wheel
			ci.draw_circle(c, r * 0.76, Color("e8b878"))
			ci.draw_circle(c, r * 0.64, Color("ff8ac2"))
			var sprinkle := [Color("ffe14a"), Color("4ad3e8"), Color.WHITE, Color("5fcf5a"), Color("a779e9")]
			for i in 10:
				var a := ang + TAU * i / 10 + 0.3 * (i % 3)
				var q := c + Vector2(cos(a), sin(a)) * r * (0.36 + 0.14 * (i % 2))
				var d := Vector2(cos(a * 2.3), sin(a * 2.3)) * r * 0.07
				ci.draw_line(q - d, q + d, sprinkle[i % 5], maxf(2.0, r * 0.07))
			ci.draw_circle(c, r * 0.2, tire)
		0:
			ci.draw_circle(c, r * 0.6, Color("dfe3ec"))
			for i in 5:
				var a := ang + TAU * i / 5
				ci.draw_line(c, c + Vector2(cos(a), sin(a)) * r * 0.58, Color("8a90a0"), r * 0.14)
			ci.draw_circle(c, r * 0.2, Color("8a90a0"))
		1:
			ci.draw_circle(c, r * 0.66, Color("ffffff"))
			for i in 6:
				var a := ang + TAU * i / 6
				ci.draw_circle(c + Vector2(cos(a), sin(a)) * r * 0.38, r * 0.24, Color("ff7ab8"))
			ci.draw_circle(c, r * 0.2, Color("ffd84a"))
		2:
			ci.draw_circle(c, r * 0.66, Color("4a7dff"))
			ci.draw_colored_polygon(star_pts(c, r * 0.58, 5, 0.45, ang - PI / 2), Color("ffd84a"))
		3:
			ci.draw_circle(c, r * 0.56, Color("ff8a2a"))
			for i in 5:
				var a := ang + TAU * i / 5
				ci.draw_circle(c + Vector2(cos(a), sin(a)) * r * 0.36, r * 0.09, Color("7a3a00"))
			ci.draw_circle(c, r * 0.16, Color("fff2c8"))


static func _eye(ci: CanvasItem, c: Vector2, r: float) -> void:
	ci.draw_circle(c, r, Color.WHITE)
	ci.draw_circle(c + Vector2(r * 0.3, 0), r * 0.5, Color("1c1c22"))


static func _tail(ci: CanvasItem, c: Vector2, r: float, col: Color, wag: float, pointed := false) -> void:
	var root := c + Vector2(-0.75, 0.75) * r
	var mid := root + Vector2.from_angle(-PI * 0.5 - 0.7 + wag * 0.35) * r * 0.9
	var tip := mid + Vector2.from_angle(-PI * 0.5 - 0.2 + wag * 0.75) * r * 0.9
	ci.draw_polyline(PackedVector2Array([root, mid, tip]), col, r * (0.22 if pointed else 0.34))
	ci.draw_circle(mid, r * (0.11 if pointed else 0.17), col)
	if not pointed:
		ci.draw_circle(tip, r * 0.17, col)


## Draws a driver's head. `wag` (-1..1) moves the tail, tongue or antennae.
static func driver(ci: CanvasItem, c: Vector2, r: float, type: int, wag := 0.0) -> void:
	match type:
		4:  # dog
			var fur := Color("c68a4e")
			_tail(ci, c, r, fur, wag)
			ci.draw_circle(c, r, fur)
			for sx in [-1.0, 1.0]:
				ellipse(ci, c + Vector2(sx * 0.95, 0.05) * r, r * 0.32, r * 0.62, Color("7a4a22"))
			ellipse(ci, c + Vector2(0.15, 0.42) * r, r * 0.55, r * 0.42, Color("f5e6d0"))
			_eye(ci, c + Vector2(-0.3, -0.25) * r, r * 0.22)
			_eye(ci, c + Vector2(0.5, -0.25) * r, r * 0.22)
			ci.draw_circle(c + Vector2(0.15, 0.22) * r, r * 0.16, Color("26262e"))
			ellipse(ci, c + Vector2(0.15, 0.72 + 0.06 * wag) * r, r * 0.16, r * 0.24, Color("ff7ab8"))
		0:  # cat
			var fur := Color("f6a23a")
			_tail(ci, c, r, fur, wag)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.9, -0.3) * r, c + Vector2(-0.75, -1.25) * r, c + Vector2(-0.15, -0.8) * r]), fur)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0.9, -0.3) * r, c + Vector2(0.75, -1.25) * r, c + Vector2(0.15, -0.8) * r]), fur)
			ci.draw_circle(c, r, fur)
			_eye(ci, c + Vector2(-0.35, -0.15) * r, r * 0.24)
			_eye(ci, c + Vector2(0.45, -0.15) * r, r * 0.24)
			ci.draw_circle(c + Vector2(0.1, 0.3) * r, r * 0.13, Color("ff7ab8"))
			for s in [-1.0, 1.0]:
				ci.draw_line(c + Vector2(0.1 + 0.25 * s, 0.4) * r, c + Vector2(0.1 + 0.95 * s, 0.3) * r, Color("7a4a10"), 2.0)
				ci.draw_line(c + Vector2(0.1 + 0.25 * s, 0.5) * r, c + Vector2(0.1 + 0.9 * s, 0.6) * r, Color("7a4a10"), 2.0)
		1:  # frog
			var skin := Color("5fcf5a")
			ellipse(ci, c + Vector2(0, 0.15 * r), r * 1.1, r * 0.85, skin)
			ci.draw_circle(c + Vector2(-0.5, -0.65) * r, r * 0.42, skin)
			ci.draw_circle(c + Vector2(0.5, -0.65) * r, r * 0.42, skin)
			_eye(ci, c + Vector2(-0.5, -0.65) * r, r * 0.28)
			_eye(ci, c + Vector2(0.5, -0.65) * r, r * 0.28)
			ci.draw_arc(c + Vector2(0, 0.05 * r), r * 0.6, 0.25, PI - 0.25, 12, Color("1f6b1c"), 3.0)
			if wag > 0.55:  # the frog flicks its tongue
				ci.draw_line(c + Vector2(0.2, 0.6) * r, c + Vector2(0.9, 0.9) * r, Color("ff5fa2"), r * 0.16)
		2:  # dino
			var skin := Color("46b877")
			_tail(ci, c + Vector2(-0.2, -0.1) * r, r, skin, wag, true)
			for i in 4:
				var b := c + Vector2(-0.95 + i * 0.32, -0.55 - 0.18 * sin(i * 1.0)) * r
				ci.draw_colored_polygon(PackedVector2Array([b + Vector2(-0.2, 0.3) * r, b + Vector2(0, -0.4) * r, b + Vector2(0.22, 0.3) * r]), Color("ff8a2a"))
			ci.draw_circle(c + Vector2(-0.15 * r, 0), r * 0.9, skin)
			ellipse(ci, c + Vector2(0.55, 0.3) * r, r * 0.75, r * 0.5, skin)
			_eye(ci, c + Vector2(0.05, -0.3) * r, r * 0.26)
			ci.draw_circle(c + Vector2(1.05, 0.15) * r, r * 0.07, Color("1f6b3c"))
			for i in 3:
				var b := c + Vector2(0.35 + i * 0.28, 0.62) * r
				ci.draw_colored_polygon(PackedVector2Array([b, b + Vector2(0.12, 0.25) * r, b + Vector2(0.24, 0) * r]), Color.WHITE)
		3:  # alien
			var skin := Color("a779e9")
			for s in [-1.0, 1.0]:
				var top := c + Vector2(0.7 * s + wag * 0.3, -1.35) * r
				ci.draw_line(c + Vector2(0.4 * s, -0.7) * r, top, Color("7a4fc0"), 3.0)
				ci.draw_circle(top, r * 0.17, Color("ffd84a"))
			ellipse(ci, c, r * 0.95, r * 1.05, skin)
			_eye(ci, c + Vector2(0.05, -0.2) * r, r * 0.45)
			ci.draw_arc(c + Vector2(0.05, 0.35) * r, r * 0.35, 0.3, PI - 0.3, 10, Color("4a2a80"), 3.0)


## Simple picture icons for buttons. `r` is the box to draw in.
static func icon(ci: CanvasItem, icon_name: String, r: Rect2, col: Color) -> void:
	var c := r.get_center()
	var s := minf(r.size.x, r.size.y) * 0.5
	var dark := Color("26262e")
	match icon_name:
		"play", "next":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.5, -0.7) * s, c + Vector2(0.75, 0) * s, c + Vector2(-0.5, 0.7) * s]), col)
		"flipb", "flipf":
			var dirx := -1.0 if icon_name == "flipb" else 1.0
			if dirx < 0.0:
				ci.draw_arc(c, s * 0.55, -PI * 0.5, PI, 20, col, s * 0.2)
			else:
				ci.draw_arc(c, s * 0.55, 0.0, PI * 1.5, 20, col, s * 0.2)
			var tip := c + Vector2(0, -0.55) * s
			ci.draw_colored_polygon(PackedVector2Array([tip + Vector2(-0.05 * dirx, -0.4) * s, tip + Vector2(0.55 * dirx, 0) * s, tip + Vector2(-0.05 * dirx, 0.4) * s]), col)
		"up":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.7, 0.05) * s, c + Vector2(0, -0.8) * s, c + Vector2(0.7, 0.05) * s]), col)
			ci.draw_rect(Rect2(c + Vector2(-0.25, 0) * s, Vector2(0.5, 0.75) * s), col)
		"back":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0.05, -0.7) * s, c + Vector2(-0.8, 0) * s, c + Vector2(0.05, 0.7) * s]), col)
			ci.draw_rect(Rect2(c + Vector2(0, -0.25) * s, Vector2(0.75, 0.5) * s), col)
		"home":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.85, -0.05) * s, c + Vector2(0, -0.8) * s, c + Vector2(0.85, -0.05) * s]), col)
			ci.draw_rect(Rect2(c + Vector2(-0.6, -0.1) * s, Vector2(1.2, 0.8) * s), col)
			ci.draw_rect(Rect2(c + Vector2(-0.18, 0.2) * s, Vector2(0.36, 0.5) * s), dark)
		"brush":
			ci.draw_line(c + Vector2(0.7, -0.7) * s, c + Vector2(-0.1, 0.1) * s, col, s * 0.26)
			ci.draw_circle(c + Vector2(-0.4, 0.4) * s, s * 0.34, Color("ffe14a"))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.75, 0.8) * s, c + Vector2(-0.7, 0.3) * s, c + Vector2(-0.25, 0.7) * s]), Color("ffe14a"))
		"bucket":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.65, -0.45) * s, c + Vector2(0.65, -0.45) * s, c + Vector2(0.45, 0.7) * s, c + Vector2(-0.45, 0.7) * s]), col)
			ci.draw_arc(c + Vector2(0, -0.45) * s, s * 0.6, PI, TAU, 12, col, s * 0.1)
			ellipse(ci, c + Vector2(0, -0.45) * s, s * 0.6, s * 0.16, Color("ff5fa2"))
		"eraser":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.8, 0.2) * s, c + Vector2(0.1, -0.7) * s, c + Vector2(0.8, 0) * s, c + Vector2(-0.1, 0.9) * s]), Color("ff9ec4"))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.8, 0.2) * s, c + Vector2(-0.45, -0.15) * s, c + Vector2(0.25, 0.55) * s, c + Vector2(-0.1, 0.9) * s]), col)
		"undo", "again":
			ci.draw_arc(c, s * 0.55, -PI * 0.5, PI * 1.0, 20, col, s * 0.2)
			var tip := c + Vector2(0, -0.55) * s
			var dirx := -1.0 if icon_name == "undo" else -1.0
			ci.draw_colored_polygon(PackedVector2Array([tip + Vector2(0.05, -0.4) * s, tip + Vector2(0.55 * dirx, 0) * s, tip + Vector2(0.05, 0.4) * s]), col)
		"check":
			ci.draw_polyline(PackedVector2Array([c + Vector2(-0.7, 0) * s, c + Vector2(-0.2, 0.5) * s, c + Vector2(0.7, -0.5) * s]), col, s * 0.28)
		"trash":
			ci.draw_rect(Rect2(c + Vector2(-0.5, -0.35) * s, Vector2(1.0, 1.1) * s), col)
			ci.draw_rect(Rect2(c + Vector2(-0.7, -0.6) * s, Vector2(1.4, 0.18) * s), col)
			ci.draw_rect(Rect2(c + Vector2(-0.2, -0.8) * s, Vector2(0.4, 0.2) * s), col)
		"plus":
			ci.draw_rect(Rect2(c + Vector2(-0.14, -0.7) * s, Vector2(0.28, 1.4) * s), col)
			ci.draw_rect(Rect2(c + Vector2(-0.7, -0.14) * s, Vector2(1.4, 0.28) * s), col)
		"star":
			star(ci, c, s * 0.8)
		"flag":
			ci.draw_line(c + Vector2(-0.6, -0.8) * s, c + Vector2(-0.6, 0.85) * s, col, s * 0.14)
			for iy in 3:
				for ix in 4:
					var q := Rect2(c + Vector2(-0.52 + ix * 0.3, -0.8 + iy * 0.3) * s, Vector2(0.3, 0.3) * s)
					ci.draw_rect(q, dark if (ix + iy) % 2 == 0 else Color.WHITE)
		"camera":
			ci.draw_rect(Rect2(c + Vector2(-0.8, -0.4) * s, Vector2(1.6, 1.1) * s), col)
			ci.draw_rect(Rect2(c + Vector2(-0.3, -0.65) * s, Vector2(0.6, 0.3) * s), col)
			ci.draw_circle(c + Vector2(0, 0.15) * s, s * 0.36, dark)
			ci.draw_circle(c + Vector2(0, 0.15) * s, s * 0.2, Color("8fd3ff"))
		"p1", "p2":
			var n := 1 if icon_name == "p1" else 2
			for i in n:
				var o := c + Vector2((i - (n - 1) * 0.5) * 0.85, 0) * s
				ci.draw_circle(o + Vector2(0, -0.4) * s, s * 0.3, col)
				ci.draw_colored_polygon(PackedVector2Array([o + Vector2(-0.38, 0.75) * s, o + Vector2(-0.3, 0.05) * s, o + Vector2(0.3, 0.05) * s, o + Vector2(0.38, 0.75) * s]), col)
		"build":
			ci.draw_line(c + Vector2(-0.6, 0.7) * s, c + Vector2(0.2, -0.1) * s, Color("c98a4a"), s * 0.24)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.25, -0.35) * s, c + Vector2(0.3, -0.9) * s, c + Vector2(0.85, -0.35) * s, c + Vector2(0.3, 0.2) * s]), col)
		"rainbow":
			var cols := [Color("ff4d4d"), Color("ffa23a"), Color("ffe14a"), Color("5fcf5a"), Color("4aa8ff"), Color("a779e9")]
			for i in cols.size():
				ci.draw_arc(c + Vector2(0, 0.45) * s, s * (0.95 - i * 0.12), PI, TAU, 20, cols[i], s * 0.13)
		"glow":
			for i in 8:
				var a := TAU * i / 8
				ci.draw_line(c + Vector2(cos(a), sin(a)) * s * 0.62, c + Vector2(cos(a), sin(a)) * s * 0.95, Color("fff4a8"), s * 0.13)
			ci.draw_circle(c, s * 0.5, Color("fff4a8"))
			ci.draw_circle(c, s * 0.3, Color.WHITE)
		"shift":
			var cols := [Color("ff4d4d"), Color("ffe14a"), Color("5fcf5a"), Color("4aa8ff"), Color("a779e9"), Color("ff7ab8")]
			for i in 6:
				var wedge := PackedVector2Array([c])
				for k in 5:
					var a := TAU * (i + k / 4.0) / 6
					wedge.append(c + Vector2(cos(a), sin(a)) * s * 0.9)
				ci.draw_colored_polygon(wedge, cols[i])
			ci.draw_circle(c, s * 0.28, Color.WHITE)
		"pencil":
			ci.draw_line(c + Vector2(0.65, -0.65) * s, c + Vector2(-0.35, 0.35) * s, Color("ffc02a"), s * 0.34)
			ci.draw_line(c + Vector2(0.75, -0.75) * s, c + Vector2(0.55, -0.55) * s, Color("ff7ab8"), s * 0.34)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.52, 0.18) * s, c + Vector2(-0.18, 0.52) * s, c + Vector2(-0.8, 0.8) * s]), Color("f5e6d0"))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.66, 0.5) * s, c + Vector2(-0.5, 0.66) * s, c + Vector2(-0.8, 0.8) * s]), dark)
		"horn":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.75, -0.25) * s, c + Vector2(-0.3, -0.25) * s, c + Vector2(0.4, -0.75) * s, c + Vector2(0.4, 0.75) * s, c + Vector2(-0.3, 0.25) * s, c + Vector2(-0.75, 0.25) * s]), col)
			ci.draw_arc(c + Vector2(0.4, 0) * s, s * 0.35, -0.9, 0.9, 8, col, s * 0.12)
			ci.draw_arc(c + Vector2(0.4, 0) * s, s * 0.6, -0.9, 0.9, 10, col, s * 0.12)
		"move":
			for i in 4:
				var d := Vector2.from_angle(i * PI * 0.5)
				var side := Vector2(-d.y, d.x)
				ci.draw_line(c, c + d * s * 0.6, col, s * 0.2)
				ci.draw_colored_polygon(PackedVector2Array([c + d * s * 0.95, c + d * s * 0.5 + side * s * 0.32, c + d * s * 0.5 - side * s * 0.32]), col)
		"glitter":
			ci.draw_colored_polygon(star_pts(c + Vector2(-0.2, 0.1) * s, s * 0.65, 4, 0.3), Color("ffe14a"))
			ci.draw_colored_polygon(star_pts(c + Vector2(0.5, -0.5) * s, s * 0.35, 4, 0.3), Color.WHITE)
			ci.draw_colored_polygon(star_pts(c + Vector2(0.45, 0.55) * s, s * 0.25, 4, 0.3), Color("ffb3d9"))


## The thumbstick for the left thumb: a round base with a ball that leans where the thumb is.
## lean is -1..1 on each side (x right, y down); pass Vector2.ZERO when nobody is touching it.
static func thumbstick(ci: CanvasItem, c: Vector2, lean: Vector2, held: bool) -> void:
	draw_stick_arrow(ci, c + Vector2(0, -122), Vector2(0, -1))
	draw_stick_arrow(ci, c + Vector2(-122, 0), Vector2(-1, 0))
	draw_stick_arrow(ci, c + Vector2(122, 0), Vector2(1, 0))
	ci.draw_circle(c, 100, Color(0.1, 0.12, 0.2, 0.3))
	ci.draw_arc(c, 100, 0.0, TAU, 48, Color(1, 1, 1, 0.55), 5.0)
	ci.draw_circle(c + lean * 55.0, 52, Color(0.3, 0.5, 1.0, 0.9 if held else 0.55))
	ci.draw_arc(c + lean * 55.0, 52, 0.0, TAU, 32, Color(1, 1, 1, 0.85), 4.0)


static func draw_stick_arrow(ci: CanvasItem, at: Vector2, dir: Vector2) -> void:
	var side := Vector2(-dir.y, dir.x)
	ci.draw_colored_polygon(PackedVector2Array([at + dir * 16, at - dir * 10 + side * 16, at - dir * 10 - side * 16]), Color(1, 1, 1, 0.7))
