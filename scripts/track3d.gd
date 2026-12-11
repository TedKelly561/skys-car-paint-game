class_name Track3D
extends Node3D
## A 3D road built from the same world recipes as the side-view tracks.
## The road winds forward (toward -Z) and can never loop back, so a car is
## always described by how far along it is (`d`) and how far left or right of
## the middle (`off`). The ground is a simple height line along the road, so
## nobody can fall off or get stuck.

const HALF_W := 7.0
const RAMP_LEN := 14.0
const BIG_RAMP_LEN := 20.0
const MUD_LEN := 18.0
const START_D := 24.0

var recipe: Dictionary
var kind := "day"
var far := "hills"  # what lies beside the road: hills, water, lava, cloud or void
var length := 0.0
var finish_d := 0.0
var grav := 1.0
var boost_mul := 1.0
var feats: Array = []  # each {kind, d0, len, h}
var ramps: Array = []
var muds: Array[float] = []
var washes: Array[float] = []
var boosts: Array[Vector2] = []  # x = d, y = off
var star_points: Array[Vector3] = []
var water_y := -50.0
var noise := FastNoiseLite.new()
var rng := RandomNumberGenerator.new()

var _p1 := 0.0
var _p2 := 0.0
var _p3 := 0.0
var _p4 := 0.0
var _amp := 2.0
var _wl := 38.0
var _cur_a := 18.0
var _cur_l := 60.0


func build(r: Dictionary) -> void:
	recipe = r
	kind = r.kind
	grav = maxf(0.45, r.gravity)
	boost_mul = r.get("boost", 1.0)
	rng.seed = int(r.seed) * 7 + 3
	noise.seed = int(r.seed)
	noise.frequency = 0.02
	_p1 = rng.randf() * TAU
	_p2 = rng.randf() * TAU
	_p3 = rng.randf() * TAU
	_p4 = rng.randf() * TAU
	_amp = r.amp * 0.035
	_wl = r.wave * 0.09
	_cur_a = rng.randf_range(15.0, 20.0)
	_cur_l = rng.randf_range(52.0, 68.0)
	match kind:
		"swamp", "sea":
			far = "water"
		"lava":
			far = "lava"
		"galaxy":
			far = "void"
	if r.name == "Cloud City":
		far = "cloud"
	if r.name == "Beach Blast":
		far = "water"

	# where the ramps, mud and other pieces go
	var placed: Array = []
	if r.has("pieces"):
		length = 110.0 + r.pieces.size() * 70.0 + 110.0
		for k in r.pieces.size():
			placed.append([str(r.pieces[k]), 100.0 + k * 70.0])
	else:
		length = r.length * 0.07
		var list: Array = r.features
		var spacing := (length - 60.0 - 150.0) / maxi(1, list.size())
		for k in list.size():
			placed.append([str(list[k]), 100.0 + k * spacing])
	finish_d = length - 60.0
	for item in placed:
		var f := {"kind": item[0], "d0": item[1], "len": 40.0, "h": 0.0}
		match f.kind:
			"ramp":
				f.len = RAMP_LEN
				f.h = 2.2
				ramps.append(f)
			"bigramp":
				f.len = BIG_RAMP_LEN
				f.h = 3.6
				ramps.append(f)
			"mud":
				f.len = MUD_LEN
				muds.append(f.d0)
			"wash":
				f.len = 10.0
				washes.append(f.d0 + 5.0)
			"bumps":
				f.len = 20.0
			"hill", "dip":
				f.len = 40.0
			_:
				f.len = 0.0
		feats.append(f)

	var lo := 1000.0
	var d := -40.0
	while d < length + 60.0:
		lo = minf(lo, base_h(d))
		d += 2.0
	water_y = lo - 0.9

	_place_pickups(placed)
	_build_road()
	_build_ground()
	_build_pieces()
	Scenery3D.decorate(self)


# ---- the shape of the road ----

func _fade(d: float) -> float:
	return smoothstep(45.0, 110.0, d) * (1.0 - smoothstep(finish_d - 75.0, finish_d - 15.0, d))


## Where the middle of the road is (world x) at distance d.
func cx(d: float) -> float:
	return _fade(d) * (_cur_a * sin(d / _cur_l + _p3) + _cur_a * 0.35 * sin(d / (_cur_l * 0.45) + _p4))


## The direction the road points at d: 0 is straight ahead, positive is to the right.
func angle(d: float) -> float:
	return atan((cx(d + 0.5) - cx(d - 0.5)))


## Road height without ramps.
func base_h(d: float) -> float:
	var y := _fade(d) * (sin(d / _wl + _p1) * _amp + sin(d / (_wl * 0.37) + _p2) * _amp * 0.3)
	for f in feats:
		if d <= f.d0 or d >= f.d0 + f.len:
			continue
		var u: float = (d - f.d0) / f.len
		match f.kind:
			"hill":
				y += 3.5 * sin(u * PI) * sin(u * PI)
			"dip":
				y -= 3.0 * sin(u * PI) * sin(u * PI)
			"bumps":
				y += 0.32 * sin(u * PI * 4.0) * sin(u * PI * 4.0)
	return y


## The height a car drives on: the road plus any ramp.
func h(d: float) -> float:
	var y := base_h(d)
	for f in ramps:
		if d > f.d0 and d <= f.d0 + f.len:
			y += f.h * (d - f.d0) / f.len
	return y


func pos(d: float, off: float, up := 0.0) -> Vector3:
	return Vector3(cx(d) + off, h(d) + up, -d)


func in_mud(d: float) -> bool:
	for m in muds:
		if d > m and d < m + MUD_LEN:
			return true
	return false


func in_wash(d: float) -> bool:
	for w in washes:
		if absf(d - w) < 4.0:
			return true
	return false


## Height of the land beside the road at sideways distance `off` from the middle.
func land_h(d: float, off: float) -> float:
	var a := absf(off)
	var near := base_h(d) - 0.12
	var t := clampf((a - (HALF_W + 1.5)) / 24.0, 0.0, 1.0)
	t = t * t * (3.0 - 2.0 * t)
	var nz := noise.get_noise_2d(d, off * 1.0 + cx(d))
	match far:
		"hills":
			var hills := 2.0 + nz * 9.0 + maxf(0.0, a - 55.0) * 0.28
			return lerpf(near, near * 0.4 + hills, t)
		"void":
			return near - t * 60.0
		_:
			var island := water_y - 2.2 + maxf(0.0, nz - 0.05) * 16.0
			return lerpf(near, island, t)


# ---- stars and boost pads ----

func _lane() -> float:
	return [-4.0, 0.0, 4.0][rng.randi() % 3]


func _place_pickups(placed: Array) -> void:
	# a line of stars before each piece, and something special on the piece itself
	var marks: Array = [[START_D + 20.0, ""]]
	for item in placed:
		marks.append([item[1], item[0]])
	marks.append([finish_d - 10.0, ""])
	for k in marks.size() - 1:
		var d0: float = marks[k][0]
		var kind_here: String = marks[k][1]
		var d1: float = marks[k + 1][0]
		var span := 0.0
		for f in feats:
			if is_equal_approx(f.d0, d0):
				span = f.len
		match kind_here:
			"ramp", "bigramp":
				# an arc of stars through the air after the ramp
				var top := h(d0 + span)
				for j in 4:
					var dd := d0 + span + 4.0 + j * 5.0
					star_points.append(Vector3(cx(dd), top + 2.2 + sin((j + 0.5) / 4.0 * PI) * 1.2, -dd))
				span += 26.0
			"hill":
				for j in 3:
					var dd := d0 + 14.0 + j * 6.0
					star_points.append(pos(dd, 0.0, 1.1))
			"mud":
				var lane := _lane()
				for j in 3:
					star_points.append(pos(d0 + 4.0 + j * 5.0, lane, 1.1))
			"wash":
				star_points.append(pos(d0 + 5.0, 0.0, 1.1))
		# stars in a lane along the gap between this piece and the next
		var a := d0 + span + 6.0
		var b := d1 - 6.0
		if b - a > 14.0:
			var lane := _lane()
			var lane2 := _lane()
			var n := mini(6, int((b - a) / 6.0))
			var start := a + (b - a - (n - 1) * 6.0) * 0.5
			for j in n:
				var u := float(j) / maxf(1.0, n - 1.0)
				star_points.append(pos(start + j * 6.0, lerpf(lane, lane2, smoothstep(0.2, 0.8, u)), 1.1))
			if k % 2 == 1 and b - a > 30.0:
				var bl := lane2 + (4.0 if lane2 < 3.0 else -4.0)
				boosts.append(Vector2(a + 4.0, bl))


# ---- building the meshes ----

func _road_colors() -> Array:
	var road: Color = recipe.ground
	road = road.lerp(Color("4a4a58"), 0.55)
	if kind in ["galaxy"]:
		road = Color("5a3aa8")
	return [road, road.lightened(0.5)]


func _build_road() -> void:
	var mb := MB3D.new()
	var cols := _road_colors()
	var road: Color = cols[0]
	var line: Color = cols[1]
	var kerb_a := Color.WHITE
	var kerb_b: Color = recipe.top
	if kerb_b.v > 0.85 and kerb_b.s < 0.3:
		kerb_b = Color("ff5a5a")
	var d := -40.0
	var step := 1.0
	var i := 0
	while d < length + 50.0:
		var d2 := d + step
		var a := Vector3(cx(d), base_h(d), -d)
		var b := Vector3(cx(d2), base_h(d2), -d2)
		var shade := road if i % 8 < 4 else road.darkened(0.06)
		if kind == "galaxy":
			shade = Color.from_hsv(fposmod(d / 120.0, 1.0), 0.55, 0.75 if i % 8 < 4 else 0.68)
		mb.quad(a + Vector3(-HALF_W, 0, 0), a + Vector3(HALF_W, 0, 0), b + Vector3(HALF_W, 0, 0), b + Vector3(-HALF_W, 0, 0), shade)
		# dashed lines between the three lanes
		if i % 6 < 3:
			for lx in [-2.0, 2.0]:
				mb.quad(a + Vector3(lx - 0.12, 0.03, 0), a + Vector3(lx + 0.12, 0.03, 0), b + Vector3(lx + 0.12, 0.03, 0), b + Vector3(lx - 0.12, 0.03, 0), line)
		# bumpy kerbs along both edges
		var kc := kerb_a if (i / 2) % 2 == 0 else kerb_b
		for sgn in [-1.0, 1.0]:
			var e0: float = sgn * HALF_W
			var e1: float = sgn * (HALF_W + 0.9)
			mb.quad(a + Vector3(e0, 0, 0), a + Vector3(e0, 0.35, 0), b + Vector3(e0, 0.35, 0), b + Vector3(e0, 0, 0), kc)
			mb.quad(a + Vector3(e0, 0.35, 0), a + Vector3(e1, 0.35, 0), b + Vector3(e1, 0.35, 0), b + Vector3(e0, 0.35, 0), kc)
			mb.quad(a + Vector3(e1, 0.35, 0), a + Vector3(e1, -1.2, 0), b + Vector3(e1, -1.2, 0), b + Vector3(e1, 0.35, 0), kc.darkened(0.2))
		d = d2
		i += 1
	add_child(mb.instance())


func _build_ground() -> void:
	if far == "void":
		return
	var offs := [-170.0, -120.0, -85.0, -60.0, -44.0, -32.0, -23.0, -16.0, -11.0, -8.0, 8.0, 11.0, 16.0, 23.0, 32.0, 44.0, 60.0, 85.0, 120.0, 170.0]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var near_col: Color = recipe.top
	var c1: Color = recipe.hill1
	var c2: Color = recipe.hill2
	var rows := 0
	var d := -60.0
	while d <= length + 80.0:
		for o: float in offs:
			var y := land_h(d, o)
			var t := clampf((absf(o) - 10.0) / 30.0, 0.0, 1.0)
			var nz := noise.get_noise_2d(d * 2.0 + 500.0, o * 2.0) * 0.5 + 0.5
			var col := near_col.lerp(c1.lerp(c2, nz), t)
			if far != "hills" and y < water_y + 0.3:
				col = col.darkened(0.25)
			st.set_color(col)
			st.add_vertex(Vector3(cx(d) + o, y, -d))
		rows += 1
		d += 4.0
	var w := offs.size()
	for r in rows - 1:
		for k in w - 1:
			if k == w / 2 - 1:
				continue  # the gap under the road
			var i0 := r * w + k
			var i1 := i0 + 1
			var i2 := i0 + w
			var i3 := i2 + 1
			st.add_index(i0); st.add_index(i2); st.add_index(i1)
			st.add_index(i1); st.add_index(i2); st.add_index(i3)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = MB3D.material()
	add_child(mi)

	if far in ["water", "lava", "cloud"] and kind != "sea":
		var plane := PlaneMesh.new()
		plane.size = Vector2(700.0, length + 500.0)
		var pm := StandardMaterial3D.new()
		match far:
			"lava":
				pm.albedo_color = Color("ff7a1a")
				pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			"cloud":
				pm.albedo_color = Color(1, 1, 1, 0.92)
				pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			_:
				var wc: Color = recipe.hill2
				if recipe.name == "Beach Blast":
					wc = Color("2aa8e0")
				pm.albedo_color = Color(wc.r, wc.g, wc.b, 0.86)
				pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				pm.roughness = 0.15
				pm.metallic = 0.2
		var pi := MeshInstance3D.new()
		pi.mesh = plane
		pi.material_override = pm
		pi.position = Vector3(0, water_y, -length * 0.5)
		add_child(pi)


## One row across the road at distance d, lifted by `up`, from x0 to x1 (sideways offsets).
func _strip(mb: MB3D, d0: float, d1: float, x0: float, x1: float, up: float, col: Color, use_ramp := true) -> void:
	var d := d0
	while d < d1 - 0.001:
		var d2 := minf(d + 1.0, d1)
		var ya := (h(d) if use_ramp else base_h(d)) + up
		var yb := (h(d2) if use_ramp else base_h(d2)) + up
		mb.quad(Vector3(cx(d) + x0, ya, -d), Vector3(cx(d) + x1, ya, -d), Vector3(cx(d2) + x1, yb, -d2), Vector3(cx(d2) + x0, yb, -d2), col)
		d = d2


func _build_pieces() -> void:
	var mb := MB3D.new()
	var glow := MB3D.new()
	# ramps: a striped wedge right across the road
	for f in ramps:
		var d0: float = f.d0 + 0.01
		var d1: float = f.d0 + f.len
		var k := 0
		var d := d0
		while d < d1 - 0.01:
			var d2 := minf(d + 2.0, d1)
			_strip(mb, d, d2, -HALF_W, HALF_W, 0.02, Color("ffd84a") if k % 2 == 0 else Color("ff8a2a"))
			k += 1
			d = d2
		# sides and the back wall
		d = d0
		while d < d1 - 0.01:
			var d2 := minf(d + 1.0, d1)
			for sgn in [-1.0, 1.0]:
				var x: float = sgn * HALF_W
				mb.quad(Vector3(cx(d) + x, base_h(d), -d), Vector3(cx(d) + x, h(d), -d), Vector3(cx(d2) + x, h(d2), -d2), Vector3(cx(d2) + x, base_h(d2), -d2), Color("c96a1a"))
			d = d2
		var top := h(d1)
		var bot := base_h(d1)
		mb.quad(Vector3(cx(d1) - HALF_W, top, -d1), Vector3(cx(d1) + HALF_W, top, -d1), Vector3(cx(d1) + HALF_W, bot, -d1), Vector3(cx(d1) - HALF_W, bot, -d1), Color("a8521a"))
	# mud puddles
	for m in muds:
		_strip(mb, m, m + MUD_LEN, -HALF_W + 0.3, HALF_W - 0.3, 0.04, Color("6b4423"))
		for j in 9:
			var dd := m + 1.5 + j * 1.9
			var ox := sin(j * 2.3) * 4.5
			mb.ball(pos(dd, ox, 0.02), Vector3(0.9, 0.12, 0.7), Color("8a5a30"), 6)
	# car washes: an arch with brushes
	for w in washes:
		var base := pos(w, 0.0)
		var ang := angle(w)
		mb.xf = Transform3D(Basis(Vector3.UP, -ang), base)
		for sgn in [-1.0, 1.0]:
			mb.cyl(Vector3(sgn * (HALF_W + 0.4), -0.5, 0), 0.5, 0.5, 6.8, Color("4a7dff"), Vector3.ZERO, 8)
			for j in 4:
				mb.cyl(Vector3(sgn * (HALF_W - 0.5), 0.6 + j * 1.3, 0), 0.75, 0.75, 1.0, [Color("ff5fa2"), Color("ffffff")][j % 2], Vector3.ZERO, 8)
		mb.box(Vector3(0, 6.6, 0), Vector3(HALF_W * 2 + 2.0, 1.0, 1.4), Color("ff5fa2"))
		for j in 7:
			mb.ball(Vector3(-5.4 + j * 1.8, 7.3, 0), Vector3.ONE * 0.55, Color("8fd8ff"), 6)
		mb.xf = Transform3D.IDENTITY
		_strip(mb, w - 4.0, w + 4.0, -HALF_W + 0.2, HALF_W - 0.2, 0.035, Color("7fc8f0"))
		var drops := CPUParticles3D.new()
		drops.amount = 60
		drops.lifetime = 0.8
		drops.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		drops.emission_box_extents = Vector3(HALF_W - 1.0, 0.2, 1.0)
		drops.direction = Vector3.DOWN
		drops.spread = 10.0
		drops.initial_velocity_min = 4.0
		drops.initial_velocity_max = 7.0
		drops.gravity = Vector3(0, -12, 0)
		var dm := SphereMesh.new()
		dm.radius = 0.09
		dm.height = 0.3
		dm.radial_segments = 4
		dm.rings = 2
		var dmat := StandardMaterial3D.new()
		dmat.albedo_color = Color("bfe8ff")
		dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		dm.material = dmat
		drops.mesh = dm
		drops.position = base + Vector3(0, 6.0, 0)
		drops.rotation.y = -ang
		add_child(drops)
	# boost pads
	for b in boosts:
		_strip(glow, b.x, b.x + 5.0, b.y - 1.6, b.y + 1.6, 0.05, Color("3ae0ff"))
		for j in 2:
			var dd := b.x + 0.8 + j * 2.0
			glow.tri(pos(dd, b.y - 1.1, 0.08), pos(dd, b.y + 1.1, 0.08), pos(dd + 1.6, b.y, 0.08), Color("fff06a"))
	# start and finish arches
	for item in [[START_D + 8.0, Color("3fbf5a"), false], [finish_d, Color("26262e"), true]]:
		var dd: float = item[0]
		mb.xf = Transform3D(Basis(Vector3.UP, -angle(dd)), pos(dd, 0.0))
		for sgn in [-1.0, 1.0]:
			mb.cyl(Vector3(sgn * (HALF_W + 0.6), -0.5, 0), 0.45, 0.45, 8.0, item[1] if not item[2] else Color("ff4d4d"), Vector3.ZERO, 8)
			mb.ball(Vector3(sgn * (HALF_W + 0.6), 7.7, 0), Vector3.ONE * 0.8, Color("ffd84a"), 8)
		if item[2]:
			for cxk in 16:
				for cy in 2:
					mb.box(Vector3(-HALF_W - 0.1 + (cxk + 0.5) * 0.95, 6.0 + cy * 0.8, 0), Vector3(0.95, 0.8, 0.3), Color.WHITE if (cxk + cy) % 2 == 0 else Color("26262e"))
		else:
			mb.box(Vector3(0, 6.4, 0), Vector3(HALF_W * 2 + 1.2, 1.4, 0.3), item[1])
		mb.xf = Transform3D.IDENTITY
	# checkered line on the road at the finish
	for cxk in 14:
		for cy in 2:
			_strip(mb, finish_d + cy, finish_d + cy + 1.0, -HALF_W + cxk, -HALF_W + cxk + 1.0, 0.04, Color.WHITE if (cxk + cy) % 2 == 0 else Color("26262e"))
	add_child(mb.instance())
	if not glow.is_empty():
		add_child(glow.instance(true))
