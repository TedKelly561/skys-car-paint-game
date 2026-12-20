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
const PIPE_H := 4.5  # how high the sides of a half-pipe curl up
const BOOST_LEN := 9.0
const TRAMP_LEN := 5.0
const POND_LEN := 30.0

## Tracks that only exist in 3D. They use pieces the side-view tracks cannot have:
## half-pipes to swoosh up the sides of, long tunnels, and roads that run downhill.
const EXTRA := [
	{
		"name": "Dino Mountain", "kind": "dino", "seed": 211, "length": 21000.0, "gravity": 1.0, "amp": 60.0, "wave": 500.0, "drop": 90.0, "curve": 1.25,
		"sky_top": Color("ff8a4a"), "sky_bot": Color("ffe9b0"), "hill1": Color("c98a5a"), "hill2": Color("a86a44"),
		"ground": Color("7a4a2a"), "top": Color("9ab83a"), "deco": ["palm", "dino", "bone", "rock", "palm", "dino"],
		"features": ["tunnel", "bigramp", "pipe", "mud", "wash", "hoop", "mountain", "longtunnel", "tramp", "boost", "bigramp", "pipe", "ramp", "pond", "hoop", "boost", "tunnel"],
	},
	{
		"name": "Swamp Slide", "kind": "swamp", "seed": 223, "length": 20000.0, "gravity": 1.0, "amp": 40.0, "wave": 520.0, "curve": 1.2,
		"sky_top": Color("3f6b57"), "sky_bot": Color("b9d6a0"), "hill1": Color("4f8a5c"), "hill2": Color("3a6e4a"),
		"ground": Color("4a3a26"), "top": Color("6f9a3a"), "deco": ["reed", "swamptree", "mushroom", "mushroom", "swamptree"],
		"features": ["pipe", "pond", "tramp", "pipe", "mud", "wash", "longtunnel", "hoop", "pipe", "waves", "pond", "tramp", "boost", "pipe", "mud", "pond"],
	},
	{
		"name": "Star Tunnel", "kind": "space", "seed": 227, "length": 22000.0, "gravity": 0.5, "amp": 70.0, "wave": 400.0,
		"sky_top": Color("0b0b2a"), "sky_bot": Color("2a1f5a"), "hill1": Color("5a5a78"), "hill2": Color("44445e"),
		"ground": Color("6e6e84"), "top": Color("c4c4d6"), "deco": ["crater", "rock", "flag", "crater", "alienplant", "alienplant"],
		"features": ["longtunnel", "boost", "hoop", "tunnel", "tramp", "pipe", "bigramp", "longtunnel", "boost", "hoop", "table", "tunnel", "tramp", "bigramp", "pipe", "boost", "longtunnel"],
	},
	{
		"name": "Volcano Run", "kind": "lava", "seed": 229, "length": 22000.0, "gravity": 1.0, "amp": 80.0, "wave": 420.0, "drop": 110.0, "curve": 1.2, "far": "hills",
		"sky_top": Color("2a0a14"), "sky_bot": Color("c8421f"), "hill1": Color("5a1f1f"), "hill2": Color("3a1414"),
		"ground": Color("3a2a2a"), "top": Color("ff8a2a"), "deco": ["lavarock", "bone", "lavarock", "dino", "lavarock"],
		"features": ["bigramp", "boost", "mountain", "tunnel", "hoop", "pipe", "bigramp", "waves", "boost", "longtunnel", "tramp", "bigramp", "pipe", "hoop", "boost", "bigramp"],
	},
	{
		"name": "Ice Slide", "kind": "snow", "seed": 233, "length": 22000.0, "gravity": 1.0, "amp": 50.0, "wave": 560.0, "drop": 100.0, "curve": 1.3,
		"sky_top": Color("6a9eea"), "sky_bot": Color("eaf6ff"), "hill1": Color("d6e6f5"), "hill2": Color("b4cde6"),
		"ground": Color("8fb4d9"), "top": Color("ffffff"), "deco": ["pine", "pine", "snowman", "rock", "pine"],
		"features": ["pipe", "pipe", "hoop", "tunnel", "pipe", "boost", "waves", "pipe", "tramp", "longtunnel", "pipe", "bigramp", "pipe", "boost", "hoop", "pipe"],
	},
	{
		"name": "Comet Coaster", "kind": "galaxy", "seed": 239, "length": 24000.0, "gravity": 0.6, "amp": 110.0, "wave": 440.0, "curve": 1.4,
		"sky_top": Color("14083a"), "sky_bot": Color("7a2a9a"), "hill1": Color("4a2a8a"), "hill2": Color("38206e"),
		"ground": Color("3a2a7a"), "top": Color("ff7ab8"), "deco": ["crystal", "alienplant", "crystal", "crater"],
		"features": ["waves", "hoop", "pipe", "mountain", "tramp", "boost", "bigramp", "longtunnel", "pipe", "hoop", "waves", "tramp", "boost", "bigramp", "pipe", "tunnel", "hoop", "mountain"],
	},
]

## Worlds with picture textures on the ground and road: [picture, meters wide, strength].
## A fourth number (0 to 1) shows that much of the picture's own colors instead of the world's.
## The pictures are in res://textures. Worlds not listed keep their plain colors.
const SURFACES := {
	"Sunny Hills": {"ground": ["grass", 8.0, 2.6], "road": ["road", 6.0, 2.2]},
	"Beach Blast": {"ground": ["sand", 8.0, 2.0], "road": ["road", 6.0, 2.2]},
	"Frosty Peaks": {"ground": ["snow", 8.0, 2.0], "road": ["road", 6.0, 2.2]},
	"Ice Slide": {"ground": ["snow", 8.0, 2.0], "road": ["road", 6.0, 2.2]},
	"Lava Land": {"ground": ["lava", 12.0, 1.8, 0.9], "road": ["road", 6.0, 2.2]},
	"Volcano Run": {"ground": ["lava", 12.0, 1.8, 0.9], "road": ["road", 6.0, 2.2]},
}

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
var boosts: Array[Vector2] = []  # small boost pads in one lane: x = d, y = off
var strips: Array[float] = []  # boost strips right across the road
var tramps: Array[float] = []
var ponds: Array[float] = []
var pipes: Array = []  # each {d0, len}
var tunnels: Array = []  # each {d0, len}
var hoops: Array[Vector3] = []  # middle of each hoop
var drop := 0.0  # how many meters the whole road runs downhill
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
	_cur_a = rng.randf_range(15.0, 20.0) * float(r.get("curve", 1.0))
	drop = float(r.get("drop", 0.0))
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
	far = r.get("far", far)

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
			"hoop":
				f.len = RAMP_LEN
				f.h = 2.8
				ramps.append(f)
			"boost":
				f.len = BOOST_LEN + 4.0
				strips.append(f.d0 + 2.0)
			"tramp":
				f.len = TRAMP_LEN + 4.0
				tramps.append(f.d0 + 2.0)
			"pond":
				f.len = POND_LEN
				ponds.append(f.d0)
			"waves", "table":
				f.len = 40.0
			"mountain":
				f.len = 44.0
			"tunnel":
				f.len = 34.0
				tunnels.append(f)
			"longtunnel":
				f.len = 80.0
				tunnels.append(f)
			"pipe":
				f.len = 56.0
				pipes.append(f)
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
	if drop > 0.0:
		y -= drop * smoothstep(60.0, finish_d - 40.0, d)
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
			"waves":
				y += 2.0 * sin(u * PI * 3.0) * sin(u * PI * 3.0)
			"mountain":
				y += 6.0 * sin(u * PI) * sin(u * PI)
			"table":
				y += 3.2 * smoothstep(0.0, 0.28, u) * (1.0 - smoothstep(0.72, 1.0, u))
			"pond":
				y -= 2.6 * sin(u * PI) * sin(u * PI)
	return y


## How strongly the road is curled into a half-pipe at d (0 = flat, 1 = full).
func pipe(d: float) -> float:
	for f in pipes:
		if d > f.d0 and d < f.d0 + f.len:
			var u: float = (d - f.d0) / f.len
			return smoothstep(0.0, 0.2, u) * (1.0 - smoothstep(0.8, 1.0, u))
	return 0.0


## How much higher the road is at `off` from the middle (only inside a half-pipe).
func side_h(d: float, off: float) -> float:
	var p := pipe(d)
	if p <= 0.0:
		return 0.0
	var x := off / HALF_W
	return p * PIPE_H * x * x


## Sideways slope of the road under a car at (d, off).
func side_slope(d: float, off: float) -> float:
	return pipe(d) * PIPE_H * 2.0 * off / (HALF_W * HALF_W)


## The height a car drives on: the road plus any ramp.
func h(d: float, off := 0.0) -> float:
	var y := base_h(d) + side_h(d, off)
	for f in ramps:
		if d > f.d0 and d <= f.d0 + f.len:
			y += f.h * (d - f.d0) / f.len
	return y


func pos(d: float, off: float, up := 0.0) -> Vector3:
	return Vector3(cx(d) + off, h(d, off) + up, -d)


func pond_level(p: float) -> float:
	return maxf(base_h(p + 0.5), base_h(p + POND_LEN - 0.5)) - 0.5


func in_pond(d: float) -> bool:
	for p in ponds:
		if d > p + 5.0 and d < p + POND_LEN - 5.0:
			return true
	return false


func in_strip(d: float) -> bool:
	for b in strips:
		if d > b and d < b + BOOST_LEN:
			return true
	return false


func in_tramp(d: float) -> bool:
	for t in tramps:
		if d > t and d < t + TRAMP_LEN:
			return true
	return false


func in_tunnel(d: float) -> bool:
	for f in tunnels:
		if d > f.d0 and d < f.d0 + f.len:
			return true
	return false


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
	var near := base_h(d) - 0.12 + pipe(d) * PIPE_H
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
			"hoop":
				# a ring in the air after the ramp, full of stars
				var top := h(d0 + span)
				var dd := d0 + span + 11.0
				var mid := Vector3(cx(dd), top + 2.6, -dd)
				hoops.append(mid)
				for j in 3:
					star_points.append(mid + Vector3((j - 1) * 1.7, 0.0, 0.0))
				star_points.append(Vector3(cx(dd - 6.0), top + 2.0, -(dd - 6.0)))
				span += 26.0
			"tramp":
				# a tall arc of stars above the trampoline
				var vy := 17.0 * sqrt(grav)
				var gg := 23.0 * grav
				var air := 2.0 * vy / gg
				for j in 5:
					var tt := (j + 0.5) / 5.0 * air
					var dd := d0 + 4.5 + 25.0 * tt
					star_points.append(Vector3(cx(dd), base_h(d0 + 4.5) + vy * tt - 0.5 * gg * tt * tt + 1.0, -dd))
				span += 25.0 * air
			"pipe":
				# stars up both sides of the half-pipe, so she swooshes up to get them
				for j in 6:
					var dd := d0 + 10.0 + j * 7.0
					star_points.append(pos(dd, 4.6 * sin(j * 1.05), 1.1))
			"tunnel", "longtunnel":
				var n2 := int(span / 9.0)
				for j in n2:
					var dd := d0 + 5.0 + j * 9.0
					star_points.append(pos(dd, 3.5 * sin(j * 1.3 + d0), 1.1))
			"boost":
				for j in 3:
					star_points.append(pos(d0 + 14.0 + j * 7.0, 0.0, 1.1))
				span += 22.0
			"pond":
				for j in 3:
					star_points.append(pos(d0 + 9.0 + j * 6.0, (j - 1) * 3.0, 1.3))
			"mountain", "table", "waves":
				for j in 3:
					star_points.append(pos(d0 + span * 0.5 - 6.0 + j * 6.0, 0.0, 1.1))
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


## The textured material for "ground" or "road", or null when this world has none.
func _surface_material(part: String) -> ShaderMaterial:
	var look: Array = SURFACES.get(recipe.get("name", ""), {}).get(part, [])
	if look.is_empty():
		return null
	var path := "res://textures/%s.png" % look[0]
	if not ResourceLoader.exists(path):
		return null
	var m := ShaderMaterial.new()
	m.shader = preload("res://textures/surface3d.gdshader")
	m.set_shader_parameter("tex", load(path))
	m.set_shader_parameter("meters", look[1])
	m.set_shader_parameter("strength", look[2])
	if look.size() > 3:
		m.set_shader_parameter("own_color", look[3])
	return m


func _build_road() -> void:
	var mb := MB3D.new()
	var road_mat := _surface_material("road")
	var top := MB3D.new() if road_mat else mb  # the driving surface, apart from lines and kerbs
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
		var curled := pipe(d) > 0.0 or pipe(d2) > 0.0
		var segs := 10 if curled else 1
		for sg in segs:
			var x0 := -HALF_W + 2.0 * HALF_W * sg / segs
			var x1 := -HALF_W + 2.0 * HALF_W * (sg + 1) / segs
			var sc := shade
			if curled and sg % 2 == 0:
				sc = shade.lightened(0.08)
			top.quad(a + Vector3(x0, side_h(d, x0), 0), a + Vector3(x1, side_h(d, x1), 0), b + Vector3(x1, side_h(d2, x1), 0), b + Vector3(x0, side_h(d2, x0), 0), sc)
		var lift_a := Vector3(0, side_h(d, HALF_W), 0)
		var lift_b := Vector3(0, side_h(d2, HALF_W), 0)
		# dashed lines between the three lanes
		if i % 6 < 3:
			for lx in [-2.0, 2.0]:
				var la := Vector3(0, side_h(d, lx) + 0.03, 0)
				var lb := Vector3(0, side_h(d2, lx) + 0.03, 0)
				mb.quad(a + la + Vector3(lx - 0.12, 0, 0), a + la + Vector3(lx + 0.12, 0, 0), b + lb + Vector3(lx + 0.12, 0, 0), b + lb + Vector3(lx - 0.12, 0, 0), line)
		# bumpy kerbs along both edges
		var kc := kerb_a if (i / 2) % 2 == 0 else kerb_b
		for sgn in [-1.0, 1.0]:
			var e0: float = sgn * HALF_W
			var e1: float = sgn * (HALF_W + 0.9)
			var ka := a + lift_a
			var kb := b + lift_b
			mb.quad(ka + Vector3(e0, 0, 0), ka + Vector3(e0, 0.35, 0), kb + Vector3(e0, 0.35, 0), kb + Vector3(e0, 0, 0), kc)
			mb.quad(ka + Vector3(e0, 0.35, 0), ka + Vector3(e1, 0.35, 0), kb + Vector3(e1, 0.35, 0), kb + Vector3(e0, 0.35, 0), kc)
			mb.quad(ka + Vector3(e1, 0.35, 0), ka + Vector3(e1, -1.2, 0), kb + Vector3(e1, -1.2, 0), kb + Vector3(e1, 0.35, 0), kc.darkened(0.2))
		d = d2
		i += 1
	add_child(mb.instance())
	if road_mat:
		var surface := top.instance()
		surface.material_override = road_mat
		add_child(surface)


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
	var ground_mat := _surface_material("ground")
	mi.material_override = ground_mat if ground_mat else MB3D.material()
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
		mb.quad(Vector3(cx(d) + x0, ya + side_h(d, x0), -d), Vector3(cx(d) + x1, ya + side_h(d, x1), -d), Vector3(cx(d2) + x1, yb + side_h(d2, x1), -d2), Vector3(cx(d2) + x0, yb + side_h(d2, x0), -d2), col)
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
	# boost strips right across the road
	for b in strips:
		_strip(glow, b, b + BOOST_LEN, -HALF_W + 0.2, HALF_W - 0.2, 0.05, Color("3ae0ff"))
		for j in 4:
			var dd := b + 0.6 + j * 2.1
			for lx in [-4.0, 0.0, 4.0]:
				glow.tri(pos(dd, lx - 1.3, 0.09), pos(dd, lx + 1.3, 0.09), pos(dd + 1.6, lx, 0.09), Color("fff06a"))
	# trampolines
	for t in tramps:
		_strip(mb, t - 0.4, t + TRAMP_LEN + 0.4, -HALF_W + 0.1, HALF_W - 0.1, 0.05, Color("26262e"))
		_strip(mb, t, t + TRAMP_LEN, -HALF_W + 0.6, HALF_W - 0.6, 0.12, Color("ff5fa2"))
		_strip(mb, t + 1.0, t + TRAMP_LEN - 1.0, -HALF_W + 1.8, HALF_W - 1.8, 0.16, Color("ffe14a"))
		for sgn in [-1.0, 1.0]:
			for j in 3:
				mb.ball(pos(t + 0.5 + j * 2.0, sgn * (HALF_W - 0.2), 0.3), Vector3.ONE * 0.4, Color("4a7dff"), 6)
	# ponds: a dip full of water to splash through
	var water := MB3D.new()
	for p in ponds:
		var lvl := pond_level(p)
		var d := p
		while d < p + POND_LEN:
			var d2 := d + 1.0
			if base_h(d) < lvl or base_h(d2) < lvl:
				water.quad(Vector3(cx(d) - HALF_W, lvl, -d), Vector3(cx(d) + HALF_W, lvl, -d), Vector3(cx(d2) + HALF_W, lvl, -d2), Vector3(cx(d2) - HALF_W, lvl, -d2), Color(0.35, 0.75, 1.0, 0.62))
			d = d2
		for j in 4:
			var dd := p + 8.0 + j * 4.5
			mb.cyl(Vector3(cx(dd) + sin(j * 2.0) * 4.0, lvl - 0.02, -dd), 0.8, 0.8, 0.06, Color("4fae4a"), Vector3.ZERO, 8)
	if not water.is_empty():
		add_child(water.instance(false, true))
	# hoops in the air
	for hp in hoops:
		var ang := angle(-hp.z)
		for sgn in [-1.0, 1.0]:
			mb.cyl(Vector3(hp.x + sgn * (HALF_W + 0.6) * cos(ang), base_h(-hp.z) - 0.5, hp.z), 0.3, 0.3, hp.y - base_h(-hp.z) + 0.5, Color("dfe3ec"), Vector3.ZERO, 6)
		glow.torus(hp, 3.3, 4.1, Color("ff5fa2"), Vector3(PI / 2, -ang, 0))
		glow.torus(hp, 4.1, 4.5, Color("ffe14a"), Vector3(PI / 2, -ang, 0))
		mb.box(hp + Vector3(0, -0.2, 0), Vector3((HALF_W + 0.6) * 2.0, 0.25, 0.25), Color("dfe3ec"), Vector3(0, -ang, 0))
	_build_tunnels()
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


## Tunnels: each kind of world gets its own. Dinosaur worlds have a rib cage,
## space has glowing rings, swamps a hollow log, snow an ice cave.
func _build_tunnels() -> void:
	var solid := MB3D.new()
	var glow := MB3D.new()
	var glass := MB3D.new()
	var rad := HALF_W + 2.4
	var style := "rock"
	match kind:
		"dino", "lava":
			style = "ribs"
		"space", "galaxy":
			style = "rings"
		"swamp":
			style = "log"
		"snow", "sea":
			style = "ice"
	var wall: Color = (recipe.hill2 as Color).darkened(0.25)
	if style == "log":
		wall = Color("5a4028")
	for f in tunnels:
		var d0: float = f.d0 + 1.0
		var d1: float = f.d0 + f.len - 1.0
		var arc := 12
		var d := d0
		var k := 0
		while d < d1 - 0.01:
			var d2 := minf(d + 2.0, d1)
			var ca := Vector3(cx(d), base_h(d) - 0.3, -d)
			var cb := Vector3(cx(d2), base_h(d2) - 0.3, -d2)
			match style:
				"ribs":
					if k % 2 == 0:
						for j in arc + 1:
							var a := PI * j / arc
							solid.ball(ca + Vector3(cos(a) * rad, sin(a) * rad * 0.9, 0), Vector3.ONE * (0.75 - 0.25 * absf(cos(a))), Color("f4ecd8"), 6)
					solid.ball((ca + cb) * 0.5 + Vector3(0, rad * 0.9 + 0.5, 0), Vector3(0.9, 0.8, 1.2), Color("e8dcc0"), 6)
				"rings":
					if k % 2 == 0:
						var col: Color = [Color("3ae0ff"), Color("ff7ab8"), Color("ffe14a"), Color("8aff8a")][(k / 2) % 4]
						for j in arc:
							var a0 := PI * j / arc
							var a1 := PI * (j + 1) / arc
							var p0 := ca + Vector3(cos(a0) * rad, sin(a0) * rad * 0.9, 0)
							var p1 := ca + Vector3(cos(a1) * rad, sin(a1) * rad * 0.9, 0)
							glow.quad(p0 + Vector3(0, 0, 0.35), p1 + Vector3(0, 0, 0.35), p1 - Vector3(0, 0, 0.35), p0 - Vector3(0, 0, 0.35), col)
					for j in arc:
						var a0 := PI * j / arc
						var a1 := PI * (j + 1) / arc
						glass.quad(ca + Vector3(cos(a0) * rad, sin(a0) * rad * 0.9, 0), ca + Vector3(cos(a1) * rad, sin(a1) * rad * 0.9, 0), cb + Vector3(cos(a1) * rad, sin(a1) * rad * 0.9, 0), cb + Vector3(cos(a0) * rad, sin(a0) * rad * 0.9, 0), Color(0.6, 0.8, 1.0, 0.12))
				_:
					for j in arc:
						var a0 := PI * j / arc
						var a1 := PI * (j + 1) / arc
						var col := wall if (j + k) % 2 == 0 else wall.lightened(0.07)
						var target := glass if style == "ice" else solid
						if style == "ice":
							col = Color(0.75, 0.9, 1.0, 0.5 if (j + k) % 2 == 0 else 0.4)
						target.quad(ca + Vector3(cos(a0) * rad, sin(a0) * rad * 0.9, 0), ca + Vector3(cos(a1) * rad, sin(a1) * rad * 0.9, 0), cb + Vector3(cos(a1) * rad, sin(a1) * rad * 0.9, 0), cb + Vector3(cos(a0) * rad, sin(a0) * rad * 0.9, 0), col)
					# little lights along the roof
					if k % 3 == 1:
						glow.ball(ca + Vector3(0, rad * 0.9 - 0.4, 0), Vector3.ONE * 0.45, Color("ffe9a0") if style != "ice" else Color("bfe8ff"), 6)
					if style == "log" and k % 4 == 2:
						for sgn in [-1.0, 1.0]:
							glow.ball(ca + Vector3(sgn * (rad - 0.6), 2.2, 0), Vector3(0.5, 0.35, 0.5), Color("c8ff7a"), 6)
			d = d2
			k += 1
		# a thick rim at both ends
		for dd: float in [d0, d1]:
			var cc := Vector3(cx(dd), base_h(dd) - 0.3, -dd)
			var rim: Color = wall.lightened(0.25)
			match style:
				"ribs":
					rim = Color("f4ecd8")
				"rings":
					rim = Color("ffffff")
				"ice":
					rim = Color("e8f6ff")
			for j in arc + 1:
				var a := PI * j / arc
				(glow if style == "rings" else solid).ball(cc + Vector3(cos(a) * (rad + 0.3), sin(a) * (rad * 0.9 + 0.3), 0), Vector3.ONE * 1.0, rim, 6)
		if style == "ribs":
			# a friendly dinosaur skull over the way in
			var top := Vector3(cx(d0), base_h(d0) + rad * 0.9 + 2.2, -d0 + 1.0)
			solid.ball(top, Vector3(3.2, 2.4, 3.4), Color("f4ecd8"), 10)
			solid.ball(top + Vector3(0, -1.0, 2.6), Vector3(2.2, 1.2, 2.4), Color("f4ecd8"), 8)
			for sgn in [-1.0, 1.0]:
				solid.ball(top + Vector3(sgn * 1.3, 0.5, 2.6), Vector3(0.8, 0.9, 0.6), Color("26262e"), 6)
				for j in 3:
					solid.cyl(top + Vector3(sgn * (0.5 + j * 0.6), -2.6, 4.2), 0.0, 0.25, 0.8, Color.WHITE, Vector3.ZERO, 5)
		elif style == "log":
			for j in 5:
				var dd := d0 + 4.0 + j * (d1 - d0 - 8.0) / 4.0
				var base := Vector3(cx(dd) + sin(j * 2.0) * 3.0, base_h(dd) + rad * 0.9 - 0.5, -dd)
				solid.cyl(base, 0.35, 0.25, 1.3, Color("fff4d6"))
				solid.ball(base + Vector3(0, 1.3, 0), Vector3(1.1, 0.65, 1.1), Color("ff4d4d"))
	if not solid.is_empty():
		add_child(solid.instance())
	if not glow.is_empty():
		add_child(glow.instance(true))
	if not glass.is_empty():
		add_child(glass.instance(false, true))


## The recipe for a track number: 200 and up are the 3D-only tracks.
static func recipe_for(index: int) -> Dictionary:
	if index >= 200:
		return EXTRA[clampi(index - 200, 0, EXTRA.size() - 1)]
	return Game.recipe()
