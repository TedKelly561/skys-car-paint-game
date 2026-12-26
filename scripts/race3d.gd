extends Control
## A race on the 3D road, seen from behind the car. One player gets the whole
## screen; two players each get half (player 1 on top). Nobody loses: every
## star counts, and the race ends when everyone has crossed the line.

const STAR_REACH := 2.6
const FRIENDS_GO_TIME := 3.6  # seconds after the race loads; the intro camera swing ends at 2.6

var track: Track3D
var world: Node3D
var racers: Array[Racer3D] = []
var friends: Array[Racer3D] = []  # computer cars that drive along for fun; they never win or lose
var cams: Array[Camera3D] = []
var cam_yaw: Array[float] = []
var cam_y: Array[float] = []
var rects: Array[Rect2] = []
var star_nodes: Array[MeshInstance3D] = []
var star_takers: Array[Dictionary] = []
var star_mat: StandardMaterial3D
var star_faded: StandardMaterial3D
var touches := {}
var stick_view: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]  # where the thumbstick ball leans
var stick_held: Array[bool] = [false, false]
var jump_held: Array[bool] = [false, false]
var spin_held: Array[bool] = [false, false]
var jump_taps: Array[int] = [0, 0]
var spin_taps: Array[int] = [0, 0]
var horn_taps: Array[int] = [0, 0]
var horn_held: Array[bool] = [false, false]
var done := false
var time := 0.0
var hud: Hud
var dev_air := 0.0


class Hud extends Control:
	var race: Control

	func _pad_label(text: String, at: Vector2, col: Color) -> void:
		draw_circle(at, 21, Color("26262e"))
		draw_circle(at, 17, col)
		draw_string(ThemeDB.fallback_font, at + Vector2(-20, 8), text, HORIZONTAL_ALIGNMENT_CENTER, 40, 22 if text.length() == 1 else 16, Color("26262e"))

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		for i in race.racers.size():
			var r: Rect2 = race.rects[i]
			var me: Racer3D = race.racers[i]
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(0, 0, 0, 0.35)
			sb.set_corner_radius_all(30)
			draw_style_box(sb, Rect2(r.position + Vector2(16, 14), Vector2(160, 60)))
			Draw.star(self, r.position + Vector2(50, 44), 20)
			draw_string(font, r.position + Vector2(82, 58), str(me.stars), HORIZONTAL_ALIGNMENT_LEFT, -1, 38, Color.WHITE)
			# how far along the road: a little line with a dot for each car and a flag at the end
			var bar := Rect2(r.position + Vector2(400, 34), Vector2(480, 12))
			draw_style_box(sb, bar.grow(8))
			draw_rect(bar, Color(1, 1, 1, 0.5))
			Draw.icon(self, "flag", Rect2(bar.end.x + 12, bar.position.y - 20, 40, 40), Color.WHITE)
			for f: Racer3D in race.friends:
				var fu := clampf((f.d - Track3D.START_D) / (race.track.finish_d - Track3D.START_D), 0.0, 1.0)
				draw_circle(Vector2(bar.position.x + bar.size.x * fu, bar.position.y + 6), 7, Color("26262e"))
				draw_circle(Vector2(bar.position.x + bar.size.x * fu, bar.position.y + 6), 5, Color.WHITE)
			for j in race.racers.size():
				var other: Racer3D = race.racers[j]
				var u := clampf((other.d - Track3D.START_D) / (race.track.finish_d - Track3D.START_D), 0.0, 1.0)
				draw_circle(Vector2(bar.position.x + bar.size.x * u, bar.position.y + 6), 13 if j == i else 9, Color("26262e"))
				draw_circle(Vector2(bar.position.x + bar.size.x * u, bar.position.y + 6), 10 if j == i else 6, Color("ffe14a") if j == i else Color("ff7ab8"))
			if race.done:
				continue
			# see-through touch buttons: steering on the left, go and jump on the right
			Draw.thumbstick(self, race.spot(i, "stick"), race.stick_view[i], race.stick_held[i])
			var gp: Vector2 = race.spot(i, "gas")
			draw_circle(gp, 66, Color(0.25, 0.8, 0.35, 0.8 if me.gas else 0.42))
			Draw.icon(self, "play", Rect2(gp - Vector2(40, 40), Vector2(80, 80)), Color.WHITE)
			var jp: Vector2 = race.spot(i, "jump")
			draw_circle(jp, 54, Color(1.0, 0.8, 0.2, 0.8 if race.jump_held[i] else 0.45))
			draw_colored_polygon(PackedVector2Array([jp + Vector2(-30, 22), jp + Vector2(-14, -8), jp + Vector2(0, -24), jp + Vector2(14, -8), jp + Vector2(30, 22), jp + Vector2(18, 22), jp + Vector2(0, -6), jp + Vector2(-18, 22)]), Color.WHITE)
			var sp: Vector2 = race.spot(i, "spin")
			draw_circle(sp, 48, Color(0.75, 0.45, 1.0, 0.8 if race.spin_held[i] else 0.45))
			Draw.icon(self, "again", Rect2(sp - Vector2(32, 32), Vector2(64, 64)), Color.WHITE)
			var bp: Vector2 = race.spot(i, "brake")
			draw_circle(bp, 40, Color(1, 0.3, 0.3, 0.8 if me.brake else 0.4))
			draw_rect(Rect2(bp - Vector2(15, 15), Vector2(30, 30)), Color.WHITE)
			var hp: Vector2 = race.spot(i, "horn")
			draw_circle(hp, 46, Color(0.95, 0.55, 0.3, 0.8 if me.honk_t > 0.0 else 0.45))
			Draw.icon(self, "horn", Rect2(hp - Vector2(28, 28), Vector2(56, 56)), Color.WHITE)
			var pads := Input.get_connected_joypads().size()
			if pads > i or (race.racers.size() == 1 and pads > 0):
				_pad_label("A", gp + Vector2(52, -52), Color("6fd86a"))
				_pad_label("Y", jp + Vector2(40, -42), Color("ffe14a"))
				_pad_label("RB", sp + Vector2(36, -38), Color("dfe3ec"))
				_pad_label("X", hp + Vector2(36, -36), Color("6aa8ff"))
				_pad_label("B", bp + Vector2(30, -32), Color("ff6a5a"))
		if race.racers.size() == 2:
			draw_rect(Rect2(0, 396, 1280, 8), Color("26262e"))


func _ready() -> void:
	size = Vector2(1280, 800)
	Game.cursor_enabled = false
	var recipe: Dictionary = Track3D.recipe_for(Game.track_index)
	var n := Game.players

	world = Node3D.new()
	track = Track3D.new()
	world.add_child(track)
	track.build(recipe)

	var star_mesh := _star_mesh()
	star_mat = StandardMaterial3D.new()
	star_mat.albedo_color = Color("ffd84a")
	star_mat.emission_enabled = true
	star_mat.emission = Color("ffb81a")
	star_mat.emission_energy_multiplier = 0.6
	star_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	star_faded = star_mat.duplicate()
	star_faded.albedo_color = Color(1, 0.9, 0.4, 0.35)
	star_faded.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	star_faded.emission_enabled = false
	for p in track.star_points:
		var s := MeshInstance3D.new()
		s.mesh = star_mesh
		s.material_override = star_mat
		s.position = p
		s.rotation.y = p.z * 0.1
		world.add_child(s)
		star_nodes.append(s)
		star_takers.append({})

	var designs := [Game.car(), Game.p2_car()]
	if Game.dev_tab != "":
		designs = [Car3D.dev_design(int(Game.dev_tab)), Car3D.dev_design(int(Game.dev_tab) + 3)]
	var first_vp: SubViewport
	for i in n:
		var rect := Rect2(0, 0, 1280, 800) if n == 1 else Rect2(0, i * 400.0, 1280, 400)
		rects.append(rect)
		var box := SubViewportContainer.new()
		box.stretch = true
		box.position = rect.position
		box.size = rect.size
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(box)
		var vp := SubViewport.new()
		vp.size = Vector2i(rect.size)
		box.add_child(vp)
		if i == 0:
			first_vp = vp
			vp.world_3d = World3D.new()
			vp.add_child(world)
		else:
			vp.world_3d = first_vp.world_3d
		var cam := Camera3D.new()
		cam.fov = 62.0 if n == 1 else 48.0
		cam.far = 3000.0
		cam.near = 0.3
		vp.add_child(cam)
		cams.append(cam)

		var racer := Racer3D.new()
		world.add_child(racer)
		racer.setup(designs[i], track, (-2.5 + i * 5.0) if n == 2 else 0.0, Track3D.START_D)
		racers.append(racer)
		racer.start_engine()
		racer.tricked.connect(func() -> void:
			racer.stars += 1
			Sfx.play("flip"))
		racer.reached_finish.connect(func() -> void: _on_finish(racer))
		cam_yaw.append(0.0)
		cam_y.append(racer.y)
	if n == 1:
		var cols := [Color("ff8a2a"), Color("4ad3e8")]
		for i in 2:
			var fd := CarDesign.make_default(cols[i], (int(recipe.seed) + i * 3) % Game.bodies.size())
			fd.driver = (int(recipe.seed) + i + 1) % Game.drivers.size()
			fd.wheel = (i + 1) % Game.wheels.size()
			var f := Racer3D.new()
			world.add_child(f)
			f.setup(fd, track, -4.0 + i * 8.0, Track3D.START_D + 14.0)
			f.lane = -4.0 + i * 8.0
			friends.append(f)
	_ambient(recipe)
	_update_cams(0.0)

	hud = Hud.new()
	hud.race = self
	hud.size = size
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud)
	var home := IconButton.make(Vector2(76, 76), Color("ff8a2a"), "home")
	home.position = Vector2(1190, 12)
	Game.back_button = home
	home.pressed.connect(func() -> void: Game.goto("tracks"))
	add_child(home)


func _star_mesh() -> ArrayMesh:
	var pts := Draw.star_pts(Vector2.ZERO, 0.75)
	var mb := MB3D.new()
	var n := pts.size()
	for i in n:
		var a := pts[i]
		var b := pts[(i + 1) % n]
		for z in [-1.0, 1.0]:
			mb.tri(Vector3(0, 0, z * 0.22), Vector3(a.x, -a.y, 0), Vector3(b.x, -b.y, 0), Color.WHITE)
	return mb.mesh()


## Little floating things in the air that suit the world: snow, fireflies, bubbles, embers.
func _ambient(recipe: Dictionary) -> void:
	var col := Color.TRANSPARENT
	var rise := 0.0
	match track.kind:
		"snow":
			col = Color.WHITE
			rise = -2.5
		"swamp":
			col = Color("d8ff6a")
			rise = 0.3
		"sea":
			col = Color(0.8, 0.95, 1.0, 0.7)
			rise = 2.5
		"lava":
			col = Color("ff9a2a")
			rise = 2.0
		"galaxy":
			col = Color("ffc8f0")
			rise = 0.2
	if col.a == 0.0:
		return
	for r in racers:
		var p := CPUParticles3D.new()
		p.amount = 90
		p.lifetime = 4.0
		p.preprocess = 4.0
		p.local_coords = false
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = Vector3(22, 7, 30)
		p.position = Vector3(0, 6, -26)
		p.gravity = Vector3(0, rise, 0)
		p.direction = Vector3(1, 0, 0)
		p.spread = 180.0
		p.initial_velocity_min = 0.2
		p.initial_velocity_max = 1.0
		var m := SphereMesh.new()
		m.radius = 0.09
		m.height = 0.18
		m.radial_segments = 4
		m.rings = 2
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = col
		if col.a < 1.0:
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.material = mat
		p.mesh = m
		r.add_child(p)


## Where player i's on-screen buttons are.
func spot(i: int, what: String) -> Vector2:
	var r := rects[i]
	var by := r.end.y - 84.0
	match what:
		"stick":
			return Vector2(r.position.x + 175, by - 40)
		"gas":
			return Vector2(r.end.x - 96, by)
		"jump":
			return Vector2(r.end.x - 250, by + 4)
		"spin":
			return Vector2(r.end.x - 226, by - 122)
		"brake":
			return Vector2(r.end.x - 84, by - 138)
		"horn":
			return Vector2(r.position.x + 372, by + 4)
	return Vector2.ZERO


## How far a finger at p leans player i's thumbstick, each side from -1 to 1. Null if p is not on the stick.
func stick_lean(i: int, p: Vector2) -> Variant:
	var off := p - spot(i, "stick")
	if off.length() > 140.0:
		return null
	return (off / 100.0).limit_length(1.0)


func _update_cams(delta: float) -> void:
	for i in racers.size():
		var r := racers[i]
		var want := track.angle(r.d + 6.0) + r.yaw * 0.35
		var k := 1.0 if delta == 0.0 else 1.0 - exp(-5.0 * delta)
		cam_yaw[i] = lerp_angle(cam_yaw[i], want, k)
		cam_y[i] = lerpf(cam_y[i], r.y, 1.0 if delta == 0.0 else 1.0 - exp(-7.0 * delta))
		# at the start the camera swings round from the side, to show off the paint job
		var intro := 1.0 - smoothstep(0.3, 2.6, time)
		var a := cam_yaw[i] + intro * 1.75
		var back := Vector3(-sin(a), 0, cos(a))
		var split := racers.size() > 1
		var dist := lerpf(9.5 if split else 8.2, 6.5, intro) + (r.speed / Racer3D.MAX_SPEED) * 1.2
		var height := lerpf(2.9 if split else 3.5, 2.2, intro)
		var target := Vector3(r.position.x, cam_y[i], r.position.z)
		cams[i].position = target + back * dist + Vector3(0, height, 0)
		cams[i].look_at(target - back * (2.0 if split else 5.0) * (1.0 - intro) + Vector3(0, 1.5 if split else 1.1, 0))
		cams[i].fov = (62.0 if racers.size() == 1 else 48.0) + (6.0 if r.boost_t > 0.0 else 0.0)


func _process(delta: float) -> void:
	time += delta
	_update_cams(delta)
	for i in star_nodes.size():
		if star_nodes[i].visible:
			star_nodes[i].rotation.y += delta * 2.5


## Makes the thumbstick gentle but steady: a tiny dead zone, then an even, straight ramp so
## the turn grows smoothly with the push (no "nothing, nothing, then too much"), capped a bit below full.
func _soft_steer(x: float) -> float:
	var a := maxf(absf(x) - 0.08, 0.0) / 0.92
	return signf(x) * a * 0.9


func _physics_process(delta: float) -> void:
	var pads := Input.get_connected_joypads()
	var solo := racers.size() == 1
	for i in racers.size():
		var r := racers[i]
		var gas := Game.dev_gas
		var brake := false
		var jump := false
		var spin := false
		var horn := false
		var steer := 0.0
		if solo or i == 0:
			gas = gas or Input.is_physical_key_pressed(KEY_W)
			brake = brake or Input.is_physical_key_pressed(KEY_S)
			jump = jump or Input.is_physical_key_pressed(KEY_SPACE)
			spin = spin or Input.is_physical_key_pressed(KEY_Q) or Input.is_physical_key_pressed(KEY_E)
			horn = horn or Input.is_physical_key_pressed(KEY_H)
			steer += float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
		if solo or i == 1:
			gas = gas or Input.is_physical_key_pressed(KEY_UP)
			brake = brake or Input.is_physical_key_pressed(KEY_DOWN)
			jump = jump or Input.is_physical_key_pressed(KEY_SHIFT) or Input.is_physical_key_pressed(KEY_ENTER)
			spin = spin or Input.is_physical_key_pressed(KEY_COMMA) or Input.is_physical_key_pressed(KEY_PERIOD)
			horn = horn or Input.is_physical_key_pressed(KEY_SLASH)
			steer += float(Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_LEFT))
		var mine: Array = pads if solo else (pads.slice(i, i + 1))
		for dv: int in mine:
			var lx := Input.get_joy_axis(dv, JOY_AXIS_LEFT_X)
			if absf(lx) > 0.2:
				steer += lx
			steer += float(Input.is_joy_button_pressed(dv, JOY_BUTTON_DPAD_RIGHT)) - float(Input.is_joy_button_pressed(dv, JOY_BUTTON_DPAD_LEFT))
			gas = gas or Input.is_joy_button_pressed(dv, JOY_BUTTON_A) or Input.get_joy_axis(dv, JOY_AXIS_TRIGGER_RIGHT) > 0.3
			brake = brake or Input.is_joy_button_pressed(dv, JOY_BUTTON_B) or Input.get_joy_axis(dv, JOY_AXIS_TRIGGER_LEFT) > 0.3
			jump = jump or Input.is_joy_button_pressed(dv, JOY_BUTTON_Y)
			spin = spin or Input.is_joy_button_pressed(dv, JOY_BUTTON_LEFT_SHOULDER) or Input.is_joy_button_pressed(dv, JOY_BUTTON_RIGHT_SHOULDER)
			horn = horn or Input.is_joy_button_pressed(dv, JOY_BUTTON_X)
		var lean := Vector2.ZERO
		stick_held[i] = false
		for p: Vector2 in touches.values():
			if not rects[i].has_point(p):
				continue
			var sl: Variant = stick_lean(i, p)
			if sl != null and p.distance_to(spot(i, "horn")) >= 56.0:
				lean = sl
				stick_held[i] = true
				steer += _soft_steer(lean.x)
				if lean.y < -0.4:
					jump = true  # push the stick up to jump; down does nothing
			elif p.distance_to(spot(i, "jump")) < 70.0:
				jump = true
			elif p.distance_to(spot(i, "spin")) < 62.0:
				spin = true
			elif p.distance_to(spot(i, "brake")) < 54.0:
				brake = true
			elif p.distance_to(spot(i, "horn")) < 56.0:
				horn = true
			elif p.x > rects[i].end.x - 420.0:
				gas = true
		if Game.dev_gas and OS.has_environment("CALM"):
			steer = 0.0  # a beginner: just holds go
		elif Game.dev_gas:
			steer = sin(time * 0.9 + i) * 0.9
			jump = fmod(time, 3.0) < 0.1
			spin = true
		stick_view[i] = lean
		# ease toward the wanted steering so a quick flick of the thumb can't whip the car round
		r.steer = move_toward(r.steer, clampf(steer, -1.0, 1.0), 12.0 * delta)
		r.gas = gas and not brake
		r.brake = brake
		if (jump and not jump_held[i]) or jump_taps[i] > 0:
			r.jump()
		if spin or spin_taps[i] > 0:
			r.start_spin(1.0 if r.steer >= 0.0 else -1.0)
		if (horn and not horn_held[i]) or horn_taps[i] > 0:
			r.honk()
		horn_taps[i] = 0
		horn_held[i] = horn
		jump_taps[i] = 0
		spin_taps[i] = 0
		jump_held[i] = jump
		spin_held[i] = spin
		r.step(delta)
	for f in friends:
		# the computer cars wait at the line until the camera has finished swinging round
		if time >= FRIENDS_GO_TIME:
			f.drive_self(delta, racers[0])
		f.step(delta)
	# cars gently push each other apart instead of crashing
	var all: Array[Racer3D] = racers + friends
	for ai in all.size():
		for bi in range(ai + 1, all.size()):
			var a := all[ai]
			var b := all[bi]
			if absf(a.d - b.d) < 4.4 and absf(a.off - b.off) < 2.3 and absf(a.y - b.y) < 1.5:
				var push := (2.3 - absf(a.off - b.off)) * 0.5 * (1.0 if a.off >= b.off else -1.0)
				if bi >= racers.size() and ai < racers.size():
					b.off -= push * 2.0  # friends move out of the player's way
				else:
					a.off += push
					b.off -= push
	# stars
	for i in racers.size():
		var r := racers[i]
		var at := r.position + Vector3(0, 0.9, 0)
		for k in star_nodes.size():
			var s := star_nodes[k]
			if not s.visible or star_takers[k].has(i):
				continue
			if absf(s.position.z - at.z) < STAR_REACH and s.position.distance_to(at) < STAR_REACH:
				star_takers[k][i] = true
				r.stars += 1
				Sfx.play("star")
				if star_takers[k].size() >= racers.size():
					_pop(s)
				else:
					s.material_override = star_faded
	if Game.dev_gas:
		dev_air = maxf(dev_air, racers[0].y - track.h(racers[0].d, racers[0].off))
	if Game.dev_gas and Engine.get_physics_frames() % 300 == 0:
		var r := racers[0]
		print("check3d: d=%.0f/%.0f off=%.1f y=%.1f speed=%.1f stars=%d/%d t=%.1f" % [r.d, track.finish_d, r.off, r.y, r.speed, r.stars, star_nodes.size(), time])


func _pop(s: MeshInstance3D) -> void:
	var tw := create_tween()
	tw.tween_property(s, "scale", Vector3.ONE * 1.8, 0.12)
	tw.tween_property(s, "scale", Vector3.ZERO, 0.12)
	tw.tween_callback(func() -> void: s.visible = false)


func _input(event: InputEvent) -> void:
	if done:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			touches[event.index] = event.position
			for i in racers.size():
				if event.position.distance_to(spot(i, "jump")) < 70.0:
					jump_taps[i] += 1
				elif event.position.distance_to(spot(i, "spin")) < 62.0:
					spin_taps[i] += 1
				elif event.position.distance_to(spot(i, "horn")) < 56.0:
					horn_taps[i] += 1
		else:
			touches.erase(event.index)
	elif event is InputEventScreenDrag:
		touches[event.index] = event.position
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			touches[-1] = event.position
		else:
			touches.erase(-1)
	elif event is InputEventMouseMotion and touches.has(-1):
		touches[-1] = event.position


func _on_finish(racer: Racer3D) -> void:
	var confetti := CPUParticles3D.new()
	confetti.position = track.pos(track.finish_d + 6.0, 0.0, 7.0)
	confetti.amount = 150
	confetti.lifetime = 3.0
	confetti.one_shot = true
	confetti.explosiveness = 0.85
	confetti.spread = 180.0
	confetti.initial_velocity_min = 5.0
	confetti.initial_velocity_max = 13.0
	confetti.gravity = Vector3(0, -7, 0)
	var m := BoxMesh.new()
	m.size = Vector3(0.3, 0.3, 0.04)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	m.material = mat
	confetti.mesh = m
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array()
	grad.colors = PackedColorArray()
	for i in 6:
		grad.add_point(i / 5.0, Color.from_hsv(i / 6.0, 0.8, 1.0))
	confetti.color_initial_ramp = grad
	world.add_child(confetti)
	confetti.emitting = true
	Sfx.play("finish")
	for r in racers:
		if not r.finished:
			return
	if done:
		return
	done = true
	touches.clear()
	var total := 0
	for r in racers:
		total += r.stars
	Game.stars += total
	Game.save_game()
	if Game.dev_gas:
		print("finish3d: %s t=%.1f stars=%d of %d highest=%.1f" % [track.recipe.name, time, racers[0].stars, star_nodes.size(), dev_air])
	get_tree().create_timer(1.8).timeout.connect(_show_results)


func _show_results() -> void:
	Game.cursor_enabled = true
	var panel := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("fff4d6")
	sb.set_corner_radius_all(40)
	sb.set_border_width_all(8)
	sb.border_color = Color("ff8a2a")
	panel.add_theme_stylebox_override("panel", sb)
	panel.position = Vector2(290, 150)
	panel.size = Vector2(700, 500)
	add_child(panel)
	for i in racers.size():
		var cx := 350.0 if racers.size() == 1 else 190.0 + i * 320.0
		var cv := CarVisual.new()
		cv.setup(racers[i].car.design)
		cv.scale = Vector2(0.6, 0.6)
		cv.position = Vector2(cx, 190)
		panel.add_child(cv)
		var row := StarRow.new()
		row.count = racers[i].stars
		row.position = Vector2(cx - 110, 215)
		panel.add_child(row)
	var defs := [["again", Color("4a7dff"), "race3d"], ["flag", Color("3fbf5a"), "tracks"], ["brush", Color("ff5fa2"), "studio"]]
	for i in defs.size():
		var b := IconButton.make(Vector2(150, 130), defs[i][1], defs[i][0])
		b.position = Vector2(85 + i * 190, 335)
		var target: String = defs[i][2]
		b.pressed.connect(func() -> void: Game.goto(target))
		panel.add_child(b)


class StarRow extends Control:
	var count := 0

	func _draw() -> void:
		Draw.star(self, Vector2(60, 50), 40)
		draw_string(ThemeDB.fallback_font, Vector2(115, 76), str(count), HORIZONTAL_ALIGNMENT_LEFT, -1, 72, Color("26262e"))
