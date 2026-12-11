class_name Scenery3D
extends RefCounted
## Everything around a 3D road: sky, light, trees, dinosaurs, craters, planets...
## Every prop is built from balls, cones and boxes in code and placed many times.


static func decorate(t: Track3D) -> void:
	_sky_and_light(t)
	_props(t)
	_set_pieces(t)
	if t.kind in ["space", "galaxy"] or t.recipe.sky_top.v < 0.25:
		_stars(t)
	if t.kind in ["space", "galaxy"]:
		_planets(t)


static func _sky_and_light(t: Track3D) -> void:
	var r := t.recipe
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = r.sky_top
	sky.sky_horizon_color = r.sky_bot
	sky.sky_curve = 0.25
	sky.ground_bottom_color = r.sky_bot
	sky.ground_horizon_color = r.sky_bot
	sky.sun_angle_max = 0.0
	env.sky = Sky.new()
	env.sky.sky_material = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.62
	if not t.kind in ["space", "galaxy"]:
		env.fog_enabled = true
		env.fog_light_color = r.sky_bot
		env.fog_density = 0.012 if t.kind == "sea" else 0.0035
		env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	t.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.95, 0.5, 0)
	sun.light_energy = 1.0
	t.add_child(sun)


# ---- props ----

static func _props(t: Track3D) -> void:
	var names: Array = t.recipe.deco.duplicate()
	var spots := {}  # prop name -> Array of Transform3D
	var rng := RandomNumberGenerator.new()
	rng.seed = int(t.recipe.seed) + 99
	var wet := t.far in ["water", "lava", "cloud"]
	var d := -30.0
	while d < t.length + 60.0:
		for sgn in [-1.0, 1.0]:
			if rng.randf() < 0.25:
				continue
			var name: String = names[rng.randi() % names.size()]
			var big := name in ["dino", "swamptree", "palm", "tree", "pine"]
			var off: float = sgn * (Track3D.HALF_W + 3.0 + rng.randf() * (34.0 if big else 20.0) + (5.0 if name == "dino" else 0.0))
			var dd := d + rng.randf() * 5.0
			var y := t.land_h(dd, off)
			if t.far == "void":
				# floating islands of crystal beside the road
				y = t.base_h(dd) + rng.randf_range(-6.0, 5.0)
				name = ["crystal", "alienplant", "crystal", "rock"][rng.randi() % 4]
			elif wet and y < t.water_y + 0.15:
				y = t.water_y
				match t.far:
					"water":
						name = ["lily", "reed", "lily", "log"][rng.randi() % 4] if t.kind == "swamp" else (["seaweed", "coral", "rock"][rng.randi() % 3] if t.kind == "sea" else "rock")
						if t.kind == "sea":
							y = t.land_h(dd, off)
					"lava":
						name = "lavarock"
					"cloud":
						name = "cloud"
			if name == "dino":
				name = ["dino", "dino2", "dino3"][rng.randi() % 3]
			var s := rng.randf_range(0.8, 1.35)
			var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s))
			if name.begins_with("dino"):
				# dinosaurs look toward the road
				basis = Basis(Vector3.UP, (PI * 0.5 if sgn < 0.0 else -PI * 0.5) + rng.randf_range(-0.6, 0.6)).scaled(Vector3(s, s, s))
			if not spots.has(name):
				spots[name] = []
			spots[name].append(Transform3D(basis, Vector3(t.cx(dd) + off, y, -dd)))
		d += 6.0
	var mat := MB3D.material()
	for name: String in spots:
		var mb := MB3D.new()
		build_prop(mb, name, t.recipe)
		if mb.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mb.mesh()
		var list: Array = spots[name]
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, list[i])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = mat
		t.add_child(mi)


static func build_prop(mb: MB3D, name: String, r: Dictionary) -> void:
	var brown := Color("7a4a22")
	match name:
		"tree":
			mb.cyl(Vector3.ZERO, 0.45, 0.35, 3.0, brown)
			mb.ball(Vector3(0, 4.4, 0), Vector3(2.4, 2.2, 2.4), Color("3fa84a"))
			mb.ball(Vector3(1.3, 3.6, 0.4), Vector3(1.5, 1.4, 1.5), Color("54c25a"))
			mb.ball(Vector3(-1.2, 3.8, -0.5), Vector3(1.6, 1.5, 1.6), Color("36983f"))
		"pine":
			mb.cyl(Vector3.ZERO, 0.4, 0.3, 1.6, brown)
			for k in 3:
				mb.cyl(Vector3(0, 1.2 + k * 1.7, 0), 2.3 - k * 0.6, 0.0, 2.6, Color("2f7a4a") if k < 2 else Color("f4faff"), Vector3.ZERO, 8)
		"palm":
			var p := Vector3.ZERO
			for k in 5:
				mb.cyl(p, 0.36 - k * 0.03, 0.33 - k * 0.03, 1.5, Color("a87a44"), Vector3(0, 0, -0.08 * k))
				p += Basis.from_euler(Vector3(0, 0, -0.08 * k)) * Vector3(0, 1.4, 0)
			for k in 7:
				var a := TAU * k / 7.0
				var dir := Vector3(cos(a), -0.35, sin(a))
				var b := Basis.looking_at(dir, Vector3.UP)
				mb.add(_unit_ball(6), Transform3D(b * Basis.from_scale(Vector3(0.55, 0.1, 2.0)), p + dir * 1.8), Color("3fae4a") if k % 2 == 0 else Color("58c860"))
			for k in 3:
				mb.ball(p + Vector3(cos(k * 2.1) * 0.4, -0.3, sin(k * 2.1) * 0.4), Vector3.ONE * 0.28, Color("6a4420"), 6)
		"flower":
			mb.cyl(Vector3.ZERO, 0.08, 0.08, 1.3, Color("3fa84a"), Vector3.ZERO, 5)
			var pc: Color = [Color("ff7ab8"), Color("ffe14a"), Color("ffffff"), Color("ff8a2a")][int(r.seed) % 4]
			for k in 5:
				var a := TAU * k / 5.0
				mb.ball(Vector3(cos(a) * 0.38, 1.4, sin(a) * 0.38), Vector3(0.3, 0.12, 0.3), pc, 6)
			mb.ball(Vector3(0, 1.45, 0), Vector3(0.24, 0.16, 0.24), Color("ffd84a"), 6)
		"rock":
			var rc: Color = (r.hill2 as Color).lerp(Color("8a8a96"), 0.6)
			mb.ball(Vector3(0, 0.5, 0), Vector3(1.3, 0.9, 1.1), rc, 6)
			mb.ball(Vector3(0.9, 0.3, 0.5), Vector3(0.7, 0.5, 0.6), rc.darkened(0.15), 6)
		"reed":
			for k in 4:
				var x := (k - 1.5) * 0.3
				mb.cyl(Vector3(x, -0.3, sin(k * 2.0) * 0.25), 0.05, 0.04, 2.2 + (k % 2) * 0.5, Color("5a9a3a"), Vector3(0.05 * k, 0, 0.06 * (k - 1.5)), 4)
				mb.cyl(Vector3(x + 0.1 * (k - 1.5), 1.7 + (k % 2) * 0.5, sin(k * 2.0) * 0.25 + 0.1), 0.12, 0.12, 0.55, Color("6a4420"), Vector3.ZERO, 5)
		"swamptree":
			var bark := Color("4a3a2a")
			mb.cyl(Vector3.ZERO, 0.9, 0.5, 4.2, bark, Vector3(0, 0, 0.08))
			for k in 4:
				var a := TAU * k / 4.0 + 0.4
				mb.cyl(Vector3(cos(a) * 0.5, -0.2, sin(a) * 0.5), 0.3, 0.12, 1.6, bark, Vector3(sin(a) * 0.9, 0, -cos(a) * 0.9), 5)
			var leaf: Color = (r.hill1 as Color).lerp(Color("3a6e3a"), 0.4)
			mb.ball(Vector3(-0.3, 5.0, 0), Vector3(3.2, 1.3, 3.0), leaf)
			mb.ball(Vector3(1.6, 4.4, 0.8), Vector3(1.8, 0.9, 1.8), leaf.darkened(0.12))
			for k in 6:
				var a := TAU * k / 6.0
				mb.cyl(Vector3(cos(a) * 2.2 - 0.3, 2.9, sin(a) * 2.0), 0.03, 0.09, 1.8, Color("8ab86a"), Vector3.ZERO, 4)
		"mushroom":
			var cap := Color("ff4d4d")
			if (r.sky_top as Color).v < 0.3:
				cap = Color("c08aff")
			mb.cyl(Vector3.ZERO, 0.42, 0.3, 1.5, Color("fff4d6"))
			mb.ball(Vector3(0, 1.5, 0), Vector3(1.3, 0.75, 1.3), cap)
			for k in 5:
				var a := TAU * k / 5.0
				mb.ball(Vector3(cos(a) * 0.8, 1.9, sin(a) * 0.8), Vector3(0.22, 0.14, 0.22), Color.WHITE, 5)
			mb.cyl(Vector3(1.4, 0, 0.6), 0.2, 0.15, 0.7, Color("fff4d6"), Vector3.ZERO, 6)
			mb.ball(Vector3(1.4, 0.7, 0.6), Vector3(0.6, 0.38, 0.6), cap.lightened(0.15), 6)
		"dino":  # long-neck
			var g := Color("58b86a")
			mb.ball(Vector3(0, 4.0, 0), Vector3(2.0, 1.9, 3.4), g)
			for sx in [-1.0, 1.0]:
				for sz in [-1.8, 1.8]:
					mb.cyl(Vector3(sx * 1.1, 0, sz), 0.6, 0.55, 3.2, g.darkened(0.1))
			for k in 6:
				mb.ball(Vector3(0, 5.0 + k * 1.25, -2.9 - k * 0.55), Vector3.ONE * (1.05 - k * 0.09), g, 6)
			mb.ball(Vector3(0, 12.4, -6.6), Vector3(0.85, 0.7, 1.3), g)
			for sx in [-1.0, 1.0]:
				mb.ball(Vector3(sx * 0.55, 12.7, -6.9), Vector3.ONE * 0.2, Color("1c1c22"), 5)
			mb.cyl(Vector3(0, 4.2, 2.8), 1.2, 0.0, 5.0, g, Vector3(1.9, 0, 0))
			for k in 5:
				mb.ball(Vector3(0, 5.9, -1.6 + k * 0.9), Vector3(0.4, 0.3, 0.4), Color("3f8a54"), 5)
		"dino2":  # big-tooth
			var o := Color("e8843a")
			mb.ball(Vector3(0, 4.6, 0.4), Vector3(1.7, 2.0, 2.8), o)
			for sx in [-1.0, 1.0]:
				mb.cyl(Vector3(sx * 0.95, 0, 0.4), 0.7, 0.6, 3.6, o.darkened(0.1))
				mb.ball(Vector3(sx * 0.95, 0.25, -0.4), Vector3(0.7, 0.3, 1.0), o.darkened(0.1), 6)
				mb.cyl(Vector3(sx * 1.2, 5.2, -2.0), 0.2, 0.14, 1.0, o, Vector3(-2.2, 0, 0), 5)
			mb.ball(Vector3(0, 7.0, -2.2), Vector3(1.3, 1.25, 1.9), o)
			mb.box(Vector3(0, 6.3, -3.6), Vector3(1.6, 0.6, 1.6), Color("fff4d6"))
			mb.ball(Vector3(0, 6.9, -3.7), Vector3(0.95, 0.6, 1.0), o)
			for sx in [-1.0, 1.0]:
				mb.ball(Vector3(sx * 0.9, 7.7, -2.9), Vector3.ONE * 0.24, Color("1c1c22"), 5)
			mb.cyl(Vector3(0, 4.6, 2.6), 1.2, 0.0, 5.4, o, Vector3(1.75, 0, 0))
			for k in 5:
				mb.ball(Vector3(0, 6.0 - k * 0.3, 1.0 + k * 1.0), Vector3(0.25, 0.5, 0.4), Color("b8521a"), 5)
		"dino3":  # plate-back
			var b := Color("7a8ad8")
			mb.ball(Vector3(0, 2.6, 0), Vector3(1.8, 1.7, 3.2), b)
			for sx in [-1.0, 1.0]:
				for sz in [-1.7, 1.7]:
					mb.cyl(Vector3(sx * 1.1, 0, sz), 0.5, 0.45, 2.0, b.darkened(0.1))
			mb.ball(Vector3(0, 2.0, -3.6), Vector3(0.8, 0.7, 1.2), b)
			for sx in [-1.0, 1.0]:
				mb.ball(Vector3(sx * 0.6, 2.3, -4.0), Vector3.ONE * 0.18, Color("1c1c22"), 5)
			mb.cyl(Vector3(0, 2.6, 2.6), 1.0, 0.0, 4.4, b, Vector3(1.8, 0, 0))
			for k in 6:
				var hh := 1.5 - absf(k - 2.5) * 0.3
				mb.cyl(Vector3(0, 3.9 - absf(k - 2.5) * 0.25, -2.5 + k * 1.0), 0.6, 0.0, hh, Color("ffb84a"), Vector3.ZERO, 4)
		"bone":
			var w := Color("f4ecd8")
			mb.cyl(Vector3(-1.5, 0.35, 0), 0.25, 0.25, 3.0, w, Vector3(0, 0, -PI / 2), 6)
			for sx in [-1.5, 1.5]:
				for sz in [-0.3, 0.3]:
					mb.ball(Vector3(sx, 0.35, sz), Vector3.ONE * 0.45, w, 6)
		"crater":
			var cc: Color = (r.ground as Color).darkened(0.2)
			mb.torus(Vector3(0, 0.05, 0), 1.6, 2.6, cc, Vector3.ZERO, Vector3(1, 0.8, 1), 14)
			mb.cyl(Vector3(0, -0.05, 0), 1.9, 1.9, 0.12, cc.darkened(0.25), Vector3.ZERO, 12)
		"flag":
			mb.cyl(Vector3.ZERO, 0.08, 0.08, 4.0, Color("dfe3ec"), Vector3.ZERO, 5)
			mb.box(Vector3(0.75, 3.5, 0), Vector3(1.5, 0.9, 0.06), [Color("ff4d4d"), Color("4a7dff"), Color("ffe14a")][int(r.seed) % 3])
		"alienplant":
			var st := Color("3ad0b0")
			var p := Vector3.ZERO
			for k in 7:
				mb.ball(p, Vector3.ONE * (0.34 - k * 0.025), st, 6)
				p += Vector3(sin(k * 0.9) * 0.35, 0.5, cos(k * 1.3) * 0.2)
			mb.ball(p, Vector3.ONE * 0.6, Color("ff7ab8"), 8)
			mb.ball(p + Vector3(0, 0.5, 0), Vector3.ONE * 0.22, Color("ffe14a"), 6)
			mb.cyl(Vector3(0.8, 0, 0.3), 0.12, 0.05, 1.3, st, Vector3(0, 0, -0.3), 5)
			mb.ball(Vector3(1.2, 1.3, 0.3), Vector3.ONE * 0.3, Color("a779e9"), 6)
		"snowman":
			mb.ball(Vector3(0, 0.9, 0), Vector3.ONE * 1.0, Color.WHITE)
			mb.ball(Vector3(0, 2.3, 0), Vector3.ONE * 0.75, Color.WHITE)
			mb.ball(Vector3(0, 3.35, 0), Vector3.ONE * 0.55, Color.WHITE)
			mb.cyl(Vector3(0, 3.35, 0.45), 0.12, 0.0, 0.6, Color("ff8a2a"), Vector3(PI / 2, 0, 0), 5)
			mb.cyl(Vector3(0, 3.8, 0), 0.6, 0.6, 0.08, Color("26262e"), Vector3.ZERO, 8)
			mb.cyl(Vector3(0, 3.85, 0), 0.4, 0.4, 0.6, Color("26262e"), Vector3.ZERO, 8)
			for sx in [-0.2, 0.2]:
				mb.ball(Vector3(sx, 3.5, 0.48), Vector3.ONE * 0.08, Color("26262e"), 4)
		"lavarock":
			mb.ball(Vector3(0, 0.7, 0), Vector3(1.5, 1.3, 1.3), Color("3a2a2a"), 6)
			mb.ball(Vector3(0.8, 1.4, 0.2), Vector3(0.8, 1.0, 0.7), Color("2a1f1f"), 6)
			mb.ball(Vector3(-0.4, 1.5, 0.5), Vector3.ONE * 0.3, Color("ff8a2a"), 5)
			mb.ball(Vector3(0.5, 0.6, 1.1), Vector3.ONE * 0.25, Color("ffc02a"), 5)
		"crystal":
			var cols := [Color("ff7ab8"), Color("4ad3e8"), Color("c08aff")]
			for k in 3:
				var rot := Vector3(0.3 * (k - 1), 0, 0.35 * (k - 1))
				var hh := 3.2 - absf(k - 1) * 1.2
				mb.cyl(Vector3((k - 1) * 0.7, -0.2, 0), 0.5, 0.5, hh, cols[k], rot, 6)
				mb.cyl(Vector3((k - 1) * 0.7, -0.2, 0) + Basis.from_euler(rot) * Vector3(0, hh, 0), 0.5, 0.0, 0.9, cols[k].lightened(0.3), rot, 6)
		"seaweed":
			for s in 3:
				for k in 6:
					mb.ball(Vector3(s * 0.7 - 0.7 + sin(k * 1.2 + s) * 0.3, 0.5 + k * 0.85, cos(k + s) * 0.2), Vector3(0.28, 0.55, 0.12), Color("2fa86a") if s != 1 else Color("58c870"), 5)
		"coral":
			var cc := Color("ff7a8a") if int(r.seed) % 2 == 0 else Color("ffa84a")
			mb.cyl(Vector3.ZERO, 0.4, 0.3, 1.4, cc, Vector3.ZERO, 6)
			for k in 5:
				var a := TAU * k / 5.0
				var rot := Vector3(sin(a) * 0.7, 0, -cos(a) * 0.7)
				mb.cyl(Vector3(0, 1.1, 0), 0.22, 0.16, 1.6, cc, rot, 5)
				mb.ball(Vector3(0, 1.1, 0) + Basis.from_euler(rot) * Vector3(0, 1.7, 0), Vector3.ONE * 0.3, cc.lightened(0.3), 5)
		"lily":
			mb.cyl(Vector3(0, 0.02, 0), 1.3, 1.3, 0.06, Color("4fae4a"), Vector3.ZERO, 10)
			mb.cyl(Vector3(1.9, 0.02, 1.1), 0.8, 0.8, 0.06, Color("5fc25a"), Vector3.ZERO, 10)
			for k in 5:
				var a := TAU * k / 5.0
				mb.ball(Vector3(cos(a) * 0.3, 0.25, sin(a) * 0.3), Vector3(0.25, 0.14, 0.25), Color("ff9ac8"), 5)
			mb.ball(Vector3(0, 0.32, 0), Vector3.ONE * 0.16, Color("ffe14a"), 5)
		"log":
			mb.cyl(Vector3(-2.0, 0.15, 0), 0.5, 0.45, 4.0, Color("5a4028"), Vector3(0, 0, -PI / 2), 7)
			mb.ball(Vector3(0.4, 0.75, 0), Vector3(0.45, 0.3, 0.4), Color("5fcf5a"), 6)  # a frog on the log
			for sx in [-0.15, 0.15]:
				mb.ball(Vector3(0.4 + sx, 1.02, 0.2), Vector3.ONE * 0.1, Color.WHITE, 4)
		"cloud":
			mb.ball(Vector3(0, 1.0, 0), Vector3(3.0, 1.6, 2.4), Color.WHITE)
			mb.ball(Vector3(2.4, 0.8, 0.5), Vector3(2.0, 1.2, 1.8), Color("f0f6ff"))
			mb.ball(Vector3(-2.3, 0.7, -0.4), Vector3(1.8, 1.1, 1.6), Color("f0f6ff"))
		_:
			mb.ball(Vector3(0, 0.5, 0), Vector3(1.2, 0.8, 1.0), Color("8a8a96"), 6)


static func _unit_ball(detail: int) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = 1.0
	m.height = 2.0
	m.radial_segments = detail
	m.rings = maxi(3, detail / 2)
	return m


# ---- big things: arches over the road, volcano, rocket ----

static func _set_pieces(t: Track3D) -> void:
	var mb := MB3D.new()
	var glow := MB3D.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(t.recipe.seed) + 5
	var d := 170.0
	var k := 0
	while d < t.finish_d - 60.0:
		var clear := true
		for f in t.feats:
			if d > f.d0 - 12.0 and d < f.d0 + f.len + 30.0:
				clear = false
		if clear:
			var base := Vector3(t.cx(d), t.base_h(d), -d)
			var xf := Transform3D(Basis(Vector3.UP, -t.angle(d)), base)
			mb.xf = xf
			glow.xf = xf
			match t.kind:
				"dino", "lava":
					# giant rib bones curving over the road
					for sgn in [-1.0, 1.0]:
						for j in 7:
							var a := j / 6.0 * 1.25
							var p := Vector3(sgn * (11.0 * cos(a)), 10.0 * sin(a) - 0.5, 0)
							mb.ball(p, Vector3.ONE * (1.0 - j * 0.09), Color("f4ecd8"), 6)
				"space", "galaxy":
					glow.torus(Vector3(0, 2.5, 0), 9.6, 10.6, [Color("3ae0ff"), Color("ff7ab8"), Color("ffe14a")][k % 3], Vector3(PI / 2, 0, 0))
				"swamp":
					for sgn in [-1.0, 1.0]:
						mb.cyl(Vector3(sgn * 10.5, -1.0, 0), 1.0, 0.6, 10.5, Color("4a3a2a"), Vector3(0, 0, sgn * 0.42))
					mb.ball(Vector3(0, 9.2, 0), Vector3(9.0, 1.6, 3.4), (t.recipe.hill1 as Color).lerp(Color("3a6e3a"), 0.4))
					for j in 9:
						mb.cyl(Vector3(-6.0 + j * 1.5, 8.6 - 1.2 - (j % 3) * 0.7, sin(j) * 1.0), 0.04, 0.12, 1.2 + (j % 3) * 0.7, Color("8ab86a"), Vector3.ZERO, 4)
				"snow":
					for sgn in [-1.0, 1.0]:
						for j in 7:
							var a := j / 6.0 * 1.35
							glow.ball(Vector3(sgn * 10.5 * cos(a), 9.5 * sin(a), 0), Vector3.ONE * 0.9, Color("bfe8ff") if j % 2 == 0 else Color.WHITE, 6)
				"sea":
					for sgn in [-1.0, 1.0]:
						for j in 7:
							var a := j / 6.0 * 1.3
							mb.ball(Vector3(sgn * 10.5 * cos(a), 9.5 * sin(a), 0), Vector3.ONE * (1.1 - j * 0.07), Color("ff7a8a") if j % 2 == 0 else Color("ffa84a"), 6)
				_:
					# balloon arch
					for j in 13:
						var a := j / 12.0 * PI
						mb.ball(Vector3(10.2 * cos(a), 9.0 * sin(a), 0), Vector3.ONE * 0.95, Color.from_hsv(j / 13.0, 0.7, 1.0), 6)
			mb.xf = Transform3D.IDENTITY
			glow.xf = Transform3D.IDENTITY
			k += 1
		d += 150.0 + rng.randf() * 30.0
	# far-away landmarks
	var mid := t.length * 0.5
	match t.kind:
		"dino", "lava":
			for sgn in [-1.0, 1.0]:
				var dd: float = mid + sgn * t.length * 0.22
				var base := Vector3(t.cx(dd) + sgn * 130.0, t.water_y - 2.0, -dd)
				mb.cyl(base, 60.0, 14.0, 55.0, Color("6a4a3a") if t.kind == "dino" else Color("3a2224"), Vector3.ZERO, 12)
				glow.cyl(base + Vector3(0, 54.5, 0), 13.0, 13.0, 1.0, Color("ff8a2a"), Vector3.ZERO, 12)
				glow.cyl(base + Vector3(9.0, 30.0, 10.0), 3.0, 1.5, 25.0, Color("ff8a2a"), Vector3(0.3, 0, -0.3), 6)
		"space":
			var dd := mid * 0.6
			var base := Vector3(t.cx(dd) - 38.0, t.land_h(dd, -38.0), -dd)
			mb.cyl(base + Vector3(0, 2.0, 0), 2.6, 2.6, 12.0, Color("f2f2f7"), Vector3.ZERO, 10)
			mb.cyl(base + Vector3(0, 14.0, 0), 2.6, 0.0, 5.0, Color("ff4d4d"), Vector3.ZERO, 10)
			mb.ball(base + Vector3(0, 10.0, 2.4), Vector3.ONE * 1.1, Color("4ad3e8"), 8)
			for j in 3:
				var a := TAU * j / 3.0
				mb.box(base + Vector3(cos(a) * 3.2, 2.6, sin(a) * 3.2), Vector3(0.4, 5.0, 2.4), Color("ff4d4d"), Vector3(0, -a + PI / 2, 0))
	if not mb.is_empty():
		t.add_child(mb.instance())
	if not glow.is_empty():
		t.add_child(glow.instance(true))


static func _stars(t: Track3D) -> void:
	var mb := MB3D.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var mid := Vector3(0, 0, -t.length * 0.5)
	for i in 500:
		var dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(0.03, 1.0), rng.randf_range(-1, 1)).normalized()
		var p := mid + dir * (t.length * 0.5 + 700.0)
		var s := rng.randf_range(2.0, 6.0)
		var right := dir.cross(Vector3.UP).normalized() * s
		var up := right.cross(dir).normalized() * s
		var col := Color.WHITE.lerp(Color.from_hsv(rng.randf(), 0.5, 1.0), 0.4)
		mb.quad(p - right, p + up, p + right, p - up, col)
	var mi := mb.instance(true)
	(mi.material_override as StandardMaterial3D).disable_fog = true
	t.add_child(mi)


static func _planets(t: Track3D) -> void:
	var mb := MB3D.new()
	var mid := -t.length * 0.5
	var far := t.length * 0.5 + 500.0
	var defs := [
		[Vector3(-0.55, 0.42, -1.0), 120.0, Color("ff9a5a"), true],
		[Vector3(0.7, 0.3, -0.6), 70.0, Color("4ad3e8"), false],
		[Vector3(0.3, 0.62, -1.0), 45.0, Color("c08aff"), false],
		[Vector3(-0.8, 0.25, 0.3), 90.0, Color("5fcf5a"), true],
	]
	for def in defs:
		var dir: Vector3 = (def[0] as Vector3).normalized()
		var p := Vector3(0, 0, mid) + dir * far
		var rad: float = def[1]
		mb.ball(p, Vector3.ONE * rad, def[2], 16)
		mb.ball(p + Vector3(rad * 0.4, rad * 0.3, rad * 0.75), Vector3.ONE * rad * 0.22, (def[2] as Color).darkened(0.2), 8)
		if def[3]:
			mb.torus(p, rad * 1.35, rad * 1.8, (def[2] as Color).lightened(0.4), Vector3(0.5, 0, 0.3), Vector3(1, 0.05, 1), 28)
	var mi := mb.instance()
	(mi.material_override as StandardMaterial3D).disable_fog = true
	t.add_child(mi)
