class_name Track
extends Node2D
## A side-scrolling track built from a recipe: rolling hills plus ramps,
## mud puddles and car washes. The ground is a simple height line, so the
## car can never get stuck or fall through.

const DX := 20.0
const BASE_Y := 520.0
const RAMP_LEN := 340.0
const MUD_LEN := 380.0
const PIECE_START := 1300.0
const PIECE_LEN := 700.0
const PIECES := ["flat", "hill", "dip", "bumps", "ramp", "bigramp", "mud", "wash", "boost", "tramp", "waves", "mountain", "table", "pond", "tunnel", "hoop"]
const RAMP_KINDS := ["ramp", "bigramp", "hoop"]
const BOOST_LEN := 340.0
const TRAMP_LEN := 130.0
const TUNNEL_LEN := 400.0
const POND_LEN := 460.0

var theme: Dictionary
var heights := PackedFloat32Array()
var length := 0.0
var finish_x := 0.0
var star_points: Array[Vector2] = []
var ramps: Array[float] = []
var muds: Array[float] = []
var washes: Array[float] = []
var boosts: Array[float] = []
var tramps: Array[float] = []
var ponds: Array[float] = []
var tunnels: Array[float] = []
var hoops: Array[Vector2] = []  # middle of each hoop
var front: Front
var t := 0.0


func build(recipe: Dictionary) -> void:
	theme = recipe
	length = recipe.length
	if recipe.has("pieces"):
		length = PIECE_START + recipe.pieces.size() * PIECE_LEN + 1500.0
	finish_x = length - 500.0
	var rng := RandomNumberGenerator.new()
	rng.seed = recipe.seed
	var n := int(length / DX) + 1
	heights.resize(n)
	var p1 := rng.randf() * TAU
	var p2 := rng.randf() * TAU
	for i in n:
		var x := i * DX
		var fade := smoothstep(500.0, 1100.0, x) * (1.0 - smoothstep(length - 1300.0, length - 700.0, x))
		var y: float = sin(x / recipe.wave + p1) * recipe.amp + sin(x / (recipe.wave * 0.37) + p2) * recipe.amp * 0.3
		heights[i] = BASE_Y - y * fade
	# features: built-in worlds spread them out evenly, built tracks place one piece per slot
	var placed: Array = []
	if recipe.has("pieces"):
		for k in recipe.pieces.size():
			placed.append([recipe.pieces[k], PIECE_START + k * PIECE_LEN + 120.0])
	else:
		var feats: Array = recipe.features
		var spacing := (length - 3000.0) / feats.size()
		for k in feats.size():
			placed.append([feats[k], 1500.0 + k * spacing])
	for item in placed:
		var kind: String = item[0]
		var x0 := snappedf(item[1], DX)
		match kind:
			"ramp", "bigramp", "hoop":
				ramps.append(x0)
			"mud":
				muds.append(x0)
			"wash":
				washes.append(x0 + 170.0)
			"boost":
				boosts.append(x0 + 60.0)
			"tramp":
				tramps.append(x0 + 160.0)
			"pond":
				ponds.append(x0)
			"tunnel":
				tunnels.append(x0 + 30.0)
		var span := RAMP_LEN if kind in RAMP_KINDS else 460.0
		for i in range(roundi(x0 / DX), roundi((x0 + span) / DX) + 1):
			heights[i] += piece_offset(kind, clampf((i * DX - x0) / span, 0.0, 1.0))
	# stars along the ground, and arcs of stars after each ramp
	var x := 700.0
	while x < finish_x - 200.0:
		if not _near(ramps, x, -40.0, RAMP_LEN + 420.0) and not _near(tramps, x, -40.0, 700.0):
			star_points.append(Vector2(x, height(x) - 75.0))
		x += 260.0
	for r in ramps:
		var top := height(r + RAMP_LEN - 5.0)
		for j in 3:
			star_points.append(Vector2(r + RAMP_LEN + 90.0 + j * 120.0, top - 130.0 - sin((j + 0.5) / 3.0 * PI) * 70.0))
	# a hoop hangs in the air after its ramp, with extra stars inside
	for item in placed:
		if item[0] == "hoop":
			var r := snappedf(item[1], DX)
			var mid := Vector2(r + RAMP_LEN + 210.0, height(r + RAMP_LEN - 5.0) - 200.0)
			hoops.append(mid)
			star_points.append(mid + Vector2(0, -44))
			star_points.append(mid + Vector2(0, 44))
	# a trampoline throws the car up through a tall arc of stars
	for tr in tramps:
		var gy := height(tr)
		for j in 4:
			star_points.append(Vector2(tr + 150.0 + j * 130.0, gy - 170.0 - sin((j + 0.5) / 4.0 * PI) * 130.0))
	front = Front.new()
	front.track = self
	front.z_index = 10
	add_child(front)
	for w in washes:
		_add_wash_drops(w)
	queue_redraw()


## How far a piece moves the ground at position u (0..1) along it. Negative is up.
static func piece_offset(kind: String, u: float) -> float:
	match kind:
		"ramp":
			return -120.0 * pow(u, 1.7) if u < 1.0 else -120.0
		"bigramp":
			return -200.0 * pow(u, 1.7) if u < 1.0 else -200.0
		"hill":
			return -130.0 * pow(sin(PI * u), 2)
		"dip":
			return 110.0 * pow(sin(PI * u), 2)
		"bumps":
			return -30.0 * pow(sin(PI * u * 5.0), 2)
		"hoop":
			return -120.0 * pow(u, 1.7) if u < 1.0 else -120.0
		"waves":
			return -72.0 * pow(sin(PI * u * 3.0), 2)
		"mountain":
			return -215.0 * pow(sin(PI * u), 2)
		"table":
			return -105.0 * smoothstep(0.0, 0.28, u) * (1.0 - smoothstep(0.72, 1.0, u))
		"pond":
			return 85.0 * pow(sin(PI * u), 2)
	return 0.0


func _near(list: Array[float], x: float, before: float, after: float) -> bool:
	for v in list:
		if x > v + before and x < v + after:
			return true
	return false


func height(x: float) -> float:
	var f := clampf(x / DX, 0.0, heights.size() - 1.001)
	var i := int(f)
	return lerpf(heights[i], heights[i + 1], f - i)


func in_mud(x: float) -> bool:
	return _near(muds, x, 0.0, MUD_LEN)


func in_wash(x: float) -> bool:
	return _near(washes, x, -60.0, 60.0) or _near(ponds, x, 120.0, POND_LEN - 120.0)


func in_boost(x: float) -> bool:
	return _near(boosts, x, 0.0, BOOST_LEN)


func in_tramp(x: float) -> bool:
	return _near(tramps, x, 0.0, TRAMP_LEN)


func in_pond(x: float) -> bool:
	return _near(ponds, x, 90.0, POND_LEN - 90.0)


func _pond_level(x0: float) -> float:
	return maxf(height(x0 + 20.0), height(x0 + POND_LEN - 20.0)) + 10.0


## Things drawn in front of the cars: the water in ponds and the near wall of tunnels.
class Front extends Node2D:
	var track: Track

	func _draw() -> void:
		for x0 in track.ponds:
			var level := track._pond_level(x0)
			var x := x0
			while x < x0 + Track.POND_LEN:
				var ya := track.height(x)
				var yb := track.height(x + Track.DX)
				if ya > level or yb > level:
					draw_colored_polygon(PackedVector2Array([Vector2(x, level), Vector2(x + Track.DX, level), Vector2(x + Track.DX, maxf(yb, level) + 1.0), Vector2(x, maxf(ya, level) + 1.0)]), Color(0.3, 0.72, 1.0, 0.62))
					draw_line(Vector2(x, level), Vector2(x + Track.DX, level), Color(0.85, 0.96, 1.0, 0.9), 4.0)
				x += Track.DX
		for x0 in track.tunnels:
			var wood: Color = track.theme.hill2.darkened(0.35)
			var x := x0
			var k := 0
			while x < x0 + Track.TUNNEL_LEN - 10.0:
				var gy := track.height(x + 14.0)
				draw_rect(Rect2(x, gy - 205.0, 28.0, 215.0), wood if k % 2 == 0 else wood.lightened(0.12))
				x += 62.0
				k += 1
			var ya := track.height(x0) - 205.0
			var yb := track.height(x0 + Track.TUNNEL_LEN) - 205.0
			var roof := PackedVector2Array([Vector2(x0 - 26.0, ya), Vector2(x0 + Track.TUNNEL_LEN + 26.0, yb), Vector2(x0 + Track.TUNNEL_LEN + 6.0, yb - 46.0), Vector2(x0 - 6.0, ya - 46.0)])
			draw_colored_polygon(roof, track.theme.top.darkened(0.15))
			draw_polyline(PackedVector2Array([roof[0], roof[1]]), wood, 10.0)
			Draw.star(self, Vector2(x0 + Track.TUNNEL_LEN * 0.5, (ya + yb) * 0.5 - 22.0), 15.0)


func _add_wash_drops(x: float) -> void:
	var p := CPUParticles2D.new()
	p.position = Vector2(x, height(x) - 215.0)
	p.amount = 60
	p.lifetime = 0.55
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(70, 4)
	p.direction = Vector2(0, 1)
	p.spread = 4.0
	p.gravity = Vector2(0, 900)
	p.initial_velocity_min = 80.0
	p.initial_velocity_max = 140.0
	p.scale_amount_min = 3.0
	p.scale_amount_max = 6.0
	p.color = Color("8fd8ff")
	add_child(p)


func _process(delta: float) -> void:
	t += delta


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = theme.seed + 1
	# decorations behind the ground line
	var x := 150.0
	var deco: Array = theme.deco
	while x < length - 100.0:
		var kind: String = deco[rng.randi() % deco.size()]
		var s := rng.randf_range(0.8, 1.3)
		if not _near(ramps, x, -60.0, RAMP_LEN + 80.0) and not _near(washes, x, -150.0, 150.0) and not _near(tunnels, x, -60.0, TUNNEL_LEN + 60.0) and not _near(ponds, x, 40.0, POND_LEN - 40.0) and absf(x - finish_x) > 200.0:
			_deco(kind, Vector2(x, height(x) + 6.0), s, rng)
		x += rng.randf_range(170.0, 380.0)
	# ground
	var n := heights.size()
	var chunk := 8
	var i := 0
	while i < n - 1:
		var j := mini(i + chunk, n - 1)
		var pts := PackedVector2Array()
		for k in range(i, j + 1):
			pts.append(Vector2(k * DX, heights[k]))
		pts.append(Vector2(j * DX, BASE_Y + 1400.0))
		pts.append(Vector2(i * DX, BASE_Y + 1400.0))
		draw_colored_polygon(pts, theme.ground)
		i = j
	# keep the ground going past both ends so the camera never sees a gap
	draw_rect(Rect2(-3000.0, heights[0], 3000.0, 2000.0), theme.ground)
	draw_rect(Rect2(length - DX, heights[n - 1], 3000.0, 2000.0), theme.ground)
	draw_line(Vector2(-3000.0, heights[0]), Vector2(0.0, heights[0]), theme.top, 18.0)
	draw_line(Vector2(length - DX, heights[n - 1]), Vector2(length + 3000.0, heights[n - 1]), theme.top, 18.0)
	var dark: Color = theme.ground.darkened(0.18)
	for k in 500:
		var px := rng.randf() * length
		draw_circle(Vector2(px, height(px) + rng.randf_range(40.0, 600.0)), rng.randf_range(5.0, 16.0), dark)
	var top := PackedVector2Array()
	for k in n:
		top.append(Vector2(k * DX, heights[k]))
	draw_polyline(top, theme.top, 18.0)
	draw_polyline(top, theme.top.darkened(0.25), 4.0)
	# mud puddles
	for m in muds:
		var mp := PackedVector2Array()
		var mx := m
		while mx <= m + MUD_LEN:
			mp.append(Vector2(mx, height(mx) + 2.0))
			mx += DX
		draw_polyline(mp, Color("6b4423"), 26.0)
		draw_polyline(mp, Color("8a5a30"), 8.0)
		for b in 6:
			var bx := m + 30.0 + b * 62.0
			Draw.ellipse(self, Vector2(bx, height(bx) - 6.0), 16.0, 7.0, Color("6b4423"))
	# car washes
	for w in washes:
		var gy := height(w)
		for sx in [-80.0, 80.0]:
			draw_rect(Rect2(w + sx - 9.0, gy - 230.0, 18.0, 236.0), Color("4a7dff"))
		draw_rect(Rect2(w - 100.0, gy - 250.0, 200.0, 34.0), Color("ff5fa2"))
		for b in 5:
			draw_circle(Vector2(w - 70.0 + b * 35.0, gy - 233.0), 11.0, Color("d8f3ff"))
	# speed strips: bright arrows on the ground
	for b in boosts:
		var bp := PackedVector2Array()
		var bx := b
		while bx <= b + BOOST_LEN:
			bp.append(Vector2(bx, height(bx) + 1.0))
			bx += DX
		draw_polyline(bp, Color("ff8a2a"), 24.0)
		for k in 7:
			var cx := b + 30.0 + k * 46.0
			var cy := height(cx) + 1.0
			draw_polyline(PackedVector2Array([Vector2(cx - 9.0, cy - 9.0), Vector2(cx + 9.0, cy), Vector2(cx - 9.0, cy + 9.0)]), Color("fff4a8"), 6.0)
	# trampolines
	for tr in tramps:
		var ya := height(tr)
		var yb := height(tr + TRAMP_LEN)
		for sx in [8.0, TRAMP_LEN - 8.0]:
			draw_line(Vector2(tr + sx, height(tr + sx) + 4.0), Vector2(tr + sx, height(tr + sx) - 22.0), Color("26262e"), 8.0)
		draw_line(Vector2(tr - 6.0, ya - 22.0), Vector2(tr + TRAMP_LEN + 6.0, yb - 22.0), Color("26262e"), 16.0)
		draw_line(Vector2(tr, ya - 22.0), Vector2(tr + TRAMP_LEN, yb - 22.0), Color("ff5fa2"), 9.0)
		for k in 3:
			var q := (k + 0.5) / 3.0
			draw_circle(Vector2(tr + TRAMP_LEN * q, lerpf(ya, yb, q) - 22.0), 5.0, Color("ffe14a"))
	# the far wall of each tunnel (the near wall is drawn in front of the cars)
	for x0 in tunnels:
		var back := PackedVector2Array()
		var tx := x0
		while tx <= x0 + TUNNEL_LEN:
			back.append(Vector2(tx, height(tx) + 2.0))
			tx += DX
		back.append(Vector2(x0 + TUNNEL_LEN, height(x0 + TUNNEL_LEN) - 205.0))
		back.append(Vector2(x0, height(x0) - 205.0))
		var shade: Color = theme.hill2.darkened(0.6)
		for k in range(0, back.size() - 3):
			draw_colored_polygon(PackedVector2Array([back[k], back[k + 1], Vector2(back[k + 1].x, back[k + 1].y - 207.0), Vector2(back[k].x, back[k].y - 207.0)]), shade)
	# hoops to jump through
	for h in hoops:
		draw_line(h + Vector2(0, 92), Vector2(h.x, height(h.x)), Color("26262e"), 8.0)
		draw_arc(h, 92.0, 0.0, TAU, 40, Color("26262e"), 20.0)
		draw_arc(h, 92.0, 0.0, TAU, 40, Color("ff8a2a"), 12.0)
		for k in 8:
			draw_arc(h, 92.0, k * TAU / 8.0, k * TAU / 8.0 + 0.3, 6, Color("ffe14a"), 12.0)
	# start and finish
	_checkered(Vector2(260.0, height(260.0)))
	_checkered(Vector2(finish_x, height(finish_x)))
	var fy := height(finish_x)
	draw_rect(Rect2(finish_x - 8.0, fy - 300.0, 16.0, 300.0), Color("26262e"))
	draw_rect(Rect2(finish_x + 8.0, fy - 300.0, 120.0, 80.0), Color.WHITE)
	for iy in 4:
		for ix in 6:
			if (ix + iy) % 2 == 0:
				draw_rect(Rect2(finish_x + 8.0 + ix * 20.0, fy - 300.0 + iy * 20.0, 20.0, 20.0), Color("26262e"))


func _checkered(p: Vector2) -> void:
	for k in 8:
		draw_rect(Rect2(p.x - 20.0 + (k % 2) * 20.0, p.y - 9.0 + (k / 2) * 5.0, 20.0, 5.0), Color.WHITE if (k / 2 + k) % 2 == 0 else Color("26262e"))


func _deco(kind: String, p: Vector2, s: float, rng: RandomNumberGenerator) -> void:
	match kind:
		"tree":
			draw_rect(Rect2(p.x - 9 * s, p.y - 90 * s, 18 * s, 90 * s), Color("7a4a22"))
			for o in [Vector2(-34, -110), Vector2(34, -110), Vector2(0, -150)]:
				draw_circle(p + o * s, 46 * s, Color("3f9a44"))
			draw_circle(p + Vector2(0, -115) * s, 40 * s, Color("55b85a"))
		"flower":
			draw_line(p, p + Vector2(0, -34) * s, Color("2f8a3a"), 4.0)
			var fc: Color = [Color("ff7ab8"), Color("ffe14a"), Color("ffffff"), Color("a779e9")][rng.randi() % 4]
			for a in 5:
				draw_circle(p + Vector2(0, -38) * s + Vector2.from_angle(a * TAU / 5.0) * 9.0 * s, 7.0 * s, fc)
			draw_circle(p + Vector2(0, -38) * s, 5.0 * s, Color("ff8a2a"))
		"rock":
			draw_colored_polygon(PackedVector2Array([p + Vector2(-34, 0) * s, p + Vector2(-22, -26) * s, p + Vector2(6, -36) * s, p + Vector2(32, -18) * s, p + Vector2(38, 0) * s]), theme.hill2.darkened(0.2))
		"reed":
			for k in 3:
				var b := p + Vector2((k - 1) * 14, 0) * s
				var h := (70 + k * 16) * s
				draw_line(b, b + Vector2(0, -h), Color("5a7a2a"), 4.0)
				Draw.ellipse(self, b + Vector2(0, -h), 6 * s, 16 * s, Color("5a3a1a"))
		"swamptree":
			draw_colored_polygon(PackedVector2Array([p + Vector2(-26, 0) * s, p + Vector2(-10, -150) * s, p + Vector2(10, -150) * s, p + Vector2(26, 0) * s]), Color("4a3a2a"))
			for o in [Vector2(-50, -150), Vector2(50, -150), Vector2(0, -185)]:
				Draw.ellipse(self, p + o * s, 62 * s, 36 * s, Color("3a6e3a"))
			for k in 5:
				var v := p + Vector2(-80 + k * 40, -140) * s
				draw_line(v, v + Vector2(0, 50 + (k % 2) * 30) * s, Color("5a8a3a"), 3.0)
		"mushroom":
			draw_rect(Rect2(p.x - 7 * s, p.y - 28 * s, 14 * s, 28 * s), Color("f5ead0"))
			draw_circle(p + Vector2(0, -30) * s, 24 * s, Color("d94a4a"))
			for o in [Vector2(-10, -38), Vector2(8, -42), Vector2(0, -28)]:
				draw_circle(p + o * s, 4 * s, Color.WHITE)
		"palm":
			var top := p + Vector2(18, -150) * s
			draw_polyline(PackedVector2Array([p, p + Vector2(4, -60) * s, top]), Color("8a6a3a"), 14.0 * s)
			for a in 6:
				var d := Vector2.from_angle(-PI * 0.5 + (a - 2.5) * 0.62)
				var side := d.orthogonal() * 11.0 * s
				draw_colored_polygon(PackedVector2Array([top - side, top + d * 95.0 * s + Vector2(0, 24) * s, top + side]), Color("3f9a44"))
		"dino":
			var c: Color = theme.hill2.darkened(0.25)
			Draw.ellipse(self, p + Vector2(0, -60) * s, 60 * s, 36 * s, c)
			draw_colored_polygon(PackedVector2Array([p + Vector2(30, -70) * s, p + Vector2(62, -170) * s, p + Vector2(84, -166) * s, p + Vector2(56, -50) * s]), c)
			Draw.ellipse(self, p + Vector2(86, -172) * s, 26 * s, 15 * s, c)
			draw_colored_polygon(PackedVector2Array([p + Vector2(-40, -80) * s, p + Vector2(-130, -30) * s, p + Vector2(-40, -44) * s]), c)
			for lx in [-28.0, 22.0]:
				draw_rect(Rect2(p.x + lx * s, p.y - 40 * s, 16 * s, 40 * s), c)
		"bone":
			draw_line(p + Vector2(-24, -10) * s, p + Vector2(24, -18) * s, Color("f5ead0"), 8.0 * s)
			for o in [Vector2(-26, -15), Vector2(-24, -5), Vector2(26, -23), Vector2(24, -13)]:
				draw_circle(p + o * s, 7 * s, Color("f5ead0"))
		"crater":
			Draw.ellipse(self, p + Vector2(0, 2), 50 * s, 12 * s, theme.ground.darkened(0.3))
			Draw.ellipse(self, p + Vector2(0, 5), 38 * s, 7 * s, theme.ground.darkened(0.5))
		"flag":
			draw_line(p, p + Vector2(0, -90) * s, Color.WHITE, 4.0)
			draw_colored_polygon(PackedVector2Array([p + Vector2(0, -90) * s, p + Vector2(44, -76) * s, p + Vector2(0, -62) * s]), Color("ff5fa2"))
		"alienplant":
			draw_polyline(PackedVector2Array([p, p + Vector2(-10, -40) * s, p + Vector2(8, -80) * s]), Color("3fd8b8"), 6.0)
			draw_circle(p + Vector2(8, -86) * s, 16 * s, Color("ffe14a"))
			draw_circle(p + Vector2(8, -86) * s, 8 * s, Color("ff5fa2"))
		"pine":
			draw_rect(Rect2(p.x - 8 * s, p.y - 30 * s, 16 * s, 30 * s), Color("6a4a2a"))
			for k in 3:
				var by := p.y - (30 + k * 42) * s
				var w := (60 - k * 14) * s
				draw_colored_polygon(PackedVector2Array([Vector2(p.x - w, by), Vector2(p.x, by - 64 * s), Vector2(p.x + w, by)]), Color("2f7a5a"))
				draw_colored_polygon(PackedVector2Array([Vector2(p.x - w * 0.45, by - 34 * s), Vector2(p.x, by - 64 * s), Vector2(p.x + w * 0.45, by - 34 * s)]), Color.WHITE)
		"snowman":
			draw_circle(p + Vector2(0, -24) * s, 26 * s, Color.WHITE)
			draw_circle(p + Vector2(0, -62) * s, 19 * s, Color.WHITE)
			draw_circle(p + Vector2(-6, -66) * s, 3 * s, Color("26262e"))
			draw_circle(p + Vector2(7, -66) * s, 3 * s, Color("26262e"))
			draw_colored_polygon(PackedVector2Array([p + Vector2(0, -60) * s, p + Vector2(20, -56) * s, p + Vector2(0, -54) * s]), Color("ff8a2a"))
		"lavarock":
			draw_colored_polygon(PackedVector2Array([p + Vector2(-40, 0) * s, p + Vector2(-20, -50) * s, p + Vector2(10, -70) * s, p + Vector2(40, -30) * s, p + Vector2(48, 0) * s]), Color("2a1a1a"))
			draw_polyline(PackedVector2Array([p + Vector2(4, -64) * s, p + Vector2(-4, -36) * s, p + Vector2(10, -16) * s, p + Vector2(2, 0) * s]), Color("ff8a2a"), 5.0)
		"seaweed":
			for k in 3:
				var b := p + Vector2((k - 1) * 16, 0) * s
				var blade := PackedVector2Array()
				for j in 7:
					blade.append(b + Vector2(sin(j * 1.1 + k) * 9.0, -j * (16.0 + k * 4.0)) * s)
				draw_polyline(blade, Color("2fa86a") if k != 1 else Color("5fcf7a"), 8.0 * s)
		"coral":
			var cc2: Color = [Color("ff7ab8"), Color("ff8a2a"), Color("c879ff")][rng.randi() % 3]
			for a in 5:
				var d := Vector2.from_angle(-PI * 0.5 + (a - 2) * 0.42)
				draw_line(p, p + d * 56.0 * s, cc2, 10.0 * s)
				draw_circle(p + d * 60.0 * s, 9.0 * s, cc2)
				draw_line(p + d * 34.0 * s, p + d * 34.0 * s + d.rotated(0.8) * 20.0 * s, cc2, 7.0 * s)
		"crystal":
			var cc: Color = [Color("4ad3e8"), Color("ff7ab8"), Color("ffe14a"), Color("8fff9a")][rng.randi() % 4]
			for k in 3:
				var b := p + Vector2((k - 1) * 22, 0) * s
				var h := (50 + ((k + 1) % 2) * 40) * s
				draw_colored_polygon(PackedVector2Array([b + Vector2(-12 * s, 0), b + Vector2(-6 * s, -h), b + Vector2(8 * s, -h * 0.9), b + Vector2(14 * s, 0)]), cc.darkened(k * 0.12))
