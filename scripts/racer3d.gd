class_name Racer3D
extends Node3D
## One car on the 3D road. It always drives forward along the road and
## follows the bends by itself; steering moves it left and right across the
## lanes. Soft kerbs keep it on the road, so there is no way to crash out.

signal reached_finish
signal tricked  # finished a spin in the air

const MAX_SPEED := 27.0
const BOOST_SPEED := 41.0
const MAX_YAW := 0.55

var track: Track3D
var car: Car3D
var tilt: Node3D
var shadow: MeshInstance3D
var trail: CPUParticles3D
var sparkle: CPUParticles3D
var splash: CPUParticles3D
var flame: CPUParticles3D

var d := 0.0  # how far along the road
var off := 0.0  # how far right of the middle
var y := 0.0
var vy := 0.0
var ground_vy := 0.0
var speed := 0.0
var yaw := 0.0  # relative to the road's direction
var grounded := true
var steer := 0.0
var gas := false
var brake := false
var spin_dir := 0.0
var spin := 0.0
var spin_left := 0.0
var boost_t := 0.0
var mud := 0.0
var stars := 0
var finished := false
var top_mul := 1.0  # friend cars drive a little slower or faster to stay near the player
var lane := 0.0
var lane_t := 0.0
var pitch := 0.0
var lean := 0.0
var air_time := 0.0
var honk_t := 0.0
var engine: AudioStreamPlayer
var quiet := false  # friend cars make no engine sound


func setup(design: CarDesign, t: Track3D, start_off: float, start_d: float) -> void:
	track = t
	d = start_d
	off = start_off
	y = t.h(d, off)
	tilt = Node3D.new()
	add_child(tilt)
	car = Car3D.make(design)
	tilt.add_child(car)

	var sm := CylinderMesh.new()
	sm.top_radius = 1.0
	sm.bottom_radius = 1.0
	sm.height = 0.01
	sm.radial_segments = 16
	sm.rings = 0
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0, 0, 0, 0.32)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shadow = MeshInstance3D.new()
	shadow.mesh = sm
	shadow.material_override = smat
	add_child(shadow)

	var cols := design.trail_colors()
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array()
	grad.colors = PackedColorArray()
	for i in cols.size():
		grad.add_point(float(i) / maxf(1.0, cols.size() - 1.0), cols[i])
	trail = _particles(30, 0.6, 0.2)
	trail.color_initial_ramp = grad
	trail.position = Vector3(0, 0.35, 2.1)
	trail.direction = Vector3(0, 0.4, 1)
	trail.spread = 25.0
	trail.initial_velocity_min = 1.0
	trail.initial_velocity_max = 3.0
	trail.gravity = Vector3(0, 1.5, 0)
	sparkle = _particles(24, 0.8, 0.14)
	sparkle.color = Color("fff6c8")
	sparkle.position = Vector3(0, 1.0, 0)
	sparkle.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	sparkle.emission_box_extents = Vector3(1.0, 0.7, 2.0)
	sparkle.gravity = Vector3(0, 1.0, 0)
	splash = _particles(30, 0.5, 0.3)
	splash.color = Color("6b4423")
	splash.position = Vector3(0, 0.2, 1.0)
	splash.direction = Vector3(0, 1, 0.5)
	splash.spread = 50.0
	splash.initial_velocity_min = 3.0
	splash.initial_velocity_max = 7.0
	splash.gravity = Vector3(0, -14, 0)
	flame = _particles(40, 0.35, 0.4)
	var fg := Gradient.new()
	fg.set_color(0, Color("fff06a"))
	fg.set_color(1, Color(1.0, 0.35, 0.1, 0.0))
	flame.color_ramp = fg
	flame.position = Vector3(0, 0.6, 2.2)
	flame.direction = Vector3(0, 0, 1)
	flame.spread = 12.0
	flame.initial_velocity_min = 6.0
	flame.initial_velocity_max = 10.0
	flame.gravity = Vector3.ZERO
	_place()


## The engine hum; call once for cars a player drives.
func start_engine() -> void:
	if Sfx.get("engine") == null:
		return
	engine = AudioStreamPlayer.new()
	engine.stream = Sfx.engine
	engine.volume_db = -30.0
	add_child(engine)
	engine.play()


## Beep! Every driver has its own horn sound, and the car puffs up for a moment.
func honk() -> void:
	if honk_t > 0.0:
		return
	honk_t = 0.35
	Sfx.play("horn%d" % car.design.driver)


func _particles(amount: int, life: float, size: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.emitting = false
	var m := SphereMesh.new()
	m.radius = size * 0.5
	m.height = size
	m.radial_segments = 5
	m.rings = 3
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.material = mat
	p.mesh = m
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	tilt.add_child(p)
	return p


func jump() -> void:
	if not grounded or finished:
		return
	grounded = false
	air_time = 0.0
	vy = maxf(ground_vy, 0.0) + 9.0
	Sfx.play("jump")


func start_spin(dir: float) -> void:
	if grounded or spin_left > 0.0 or finished:
		return
	spin_dir = dir
	spin_left = TAU


func step(delta: float) -> void:
	var g := 23.0 * track.grav
	if finished:
		gas = false
		brake = true
		steer = 0.0
	var muddy := grounded and track.in_mud(d)
	boost_t = maxf(0.0, boost_t - delta)
	var top := (BOOST_SPEED if boost_t > 0.0 else MAX_SPEED) * track.boost_mul
	top *= top_mul
	if muddy:
		top *= 0.55
	var wet := grounded and track.in_pond(d)
	if wet:
		top *= 0.75
	# rolling downhill is a little faster
	var slope := (track.base_h(d + 2.0) - track.base_h(d - 2.0)) / 4.0
	top *= 1.0 + clampf(-slope * 1.2, 0.0, 0.22)
	honk_t = maxf(0.0, honk_t - delta)
	if gas:
		speed += (26.0 if boost_t > 0.0 else 15.0) * delta
	elif brake:
		speed -= 34.0 * delta
	else:
		speed -= 6.0 * delta
	if speed > top:
		speed = move_toward(speed, top, 30.0 * delta)
	speed = maxf(speed, 0.0)

	# steering: turn a little away from the road's direction, drift back when let go
	var grip := clampf(speed / 8.0, 0.0, 1.0)
	if absf(steer) > 0.05:
		yaw += steer * 1.55 * grip * delta
	else:
		yaw = move_toward(yaw, 0.0, 1.6 * delta)
	# in a half-pipe the car slides back down toward the middle
	if grounded:
		yaw -= track.side_slope(d, off) * 0.9 * grip * delta
	yaw = clampf(yaw, -MAX_YAW, MAX_YAW)
	var heading := track.angle(d) + yaw
	var old_d := d
	d += speed * cos(heading) * delta
	var road_x := track.cx(d) - track.cx(old_d)
	off += speed * sin(heading) * delta - road_x
	# soft kerbs
	var edge := Track3D.HALF_W - 1.7
	if absf(off) > edge:
		off = clampf(off, -edge, edge)
		if signf(yaw) == signf(off):
			yaw = move_toward(yaw, 0.0, 5.0 * delta)
		speed = maxf(speed - 8.0 * delta, minf(speed, 14.0))
	d = minf(d, track.length + 30.0)

	# up and down
	var ground := track.h(d, off)
	if grounded and track.in_tramp(d) and not finished:
		# trampoline: boing!
		grounded = false
		air_time = 0.0
		vy = 17.0 * sqrt(track.grav)
		y += vy * delta
		Sfx.play("boing")
	elif grounded:
		var gv := (ground - y) / delta
		if gv < ground_vy - g * delta * 3.0 - 0.5 and ground_vy > 1.0:
			# the road dropped away (the end of a ramp, or the top of a bump): fly
			grounded = false
			air_time = 0.0
			vy = ground_vy
			y += vy * delta
			if vy > 3.0:
				Sfx.play("jump")
		else:
			y = ground
			ground_vy = lerpf(ground_vy, gv, 0.5)
	else:
		air_time += delta
		vy -= g * delta
		y += vy * delta
		if track.in_tunnel(d) and y > track.base_h(d) + 5.6:
			y = track.base_h(d) + 5.6  # bump gently off a tunnel roof
			vy = minf(vy, 0.0)
		if y <= ground:
			y = ground
			grounded = true
			ground_vy = 0.0
			vy = 0.0
			spin_left = 0.0
			spin = 0.0
	if spin_left > 0.0:
		var turn := minf(spin_left, 9.5 * delta)
		spin += turn * spin_dir
		spin_left -= turn
		if spin_left <= 0.0:
			spin = 0.0
			tricked.emit()

	# mud, car wash, boost pads
	if muddy and speed > 2.0:
		if mud < 0.05:
			Sfx.play("splat")
		mud = minf(1.0, mud + delta * 1.4)
		car.mud = mud
	if grounded and track.in_strip(d) and boost_t < 1.0 and not finished:
		boost_t = 1.8
		speed = maxf(speed, MAX_SPEED)
		Sfx.play("boost")
	if mud > 0.0 and (track.in_wash(d) or wet):
		mud = 0.0
		car.mud = 0.0
		Sfx.play("wash")
	if grounded:
		for b in track.boosts:
			if d > b.x and d < b.x + 5.0 and absf(off - b.y) < 2.4 and boost_t < 1.0:
				boost_t = 1.8
				speed = maxf(speed, MAX_SPEED)
				Sfx.play("boost")
	splash.emitting = (muddy or wet) and speed > 4.0
	splash.color = Color("6b4423") if muddy else Color("bfe8ff")
	trail.emitting = grounded and speed > 9.0
	sparkle.emitting = car.design.glitter and speed > 3.0
	flame.emitting = boost_t > 0.0

	if engine:
		engine.pitch_scale = clampf(0.7 + speed / 22.0, 0.7, 2.6)
		var loud := -40.0 if finished else (-15.0 if gas else -21.0)
		engine.volume_db = lerpf(engine.volume_db, loud, 1.0 - exp(-6.0 * delta))
	if not finished and d >= track.finish_d:
		finished = true
		reached_finish.emit()
	_place(delta)


func _place(delta := 0.0) -> void:
	var heading := track.angle(d) + yaw
	position = Vector3(track.cx(d) + off, y, -d)
	rotation.y = -heading
	var want := 0.0
	if grounded:
		want = atan((track.h(d + 1.6, off) - track.h(d - 1.6, off)) / 3.2)
	else:
		want = clampf(atan2(vy, maxf(speed, 6.0)) * 0.8, -0.6, 0.6)
	var k := 1.0 if delta == 0.0 else 1.0 - exp(-12.0 * delta)
	pitch = lerp_angle(pitch, want, k)
	var bank := atan(track.side_slope(d, off)) if grounded else 0.0
	lean = lerpf(lean, -steer * 0.07 * clampf(speed / 15.0, 0.0, 1.0) - bank, k)
	var puff := 1.0 + 0.16 * sin(honk_t / 0.35 * PI) if honk_t > 0.0 else 1.0
	tilt.scale = Vector3.ONE * puff
	tilt.rotation = Vector3(pitch, -spin, lean)
	if car:
		car.spin_wheels(speed * delta / maxf(0.2, car.wheel_radius))
	var gy := track.h(d, off)
	shadow.global_position = Vector3(position.x, gy + 0.06, position.z)
	var s := clampf(1.0 - (y - gy) * 0.08, 0.4, 1.0)
	shadow.scale = Vector3(1.45 * s, 1, 2.4 * s)


## Friend cars drive themselves: stay in a lane, change lanes now and then.
func drive_self(delta: float, near: Racer3D) -> void:
	lane_t -= delta
	if lane_t <= 0.0:
		lane_t = randf_range(2.0, 5.0)
		lane = [-4.0, 0.0, 4.0][randi() % 3]
	gas = true
	brake = false
	steer = clampf((lane - off) * 0.35 - yaw * 2.5, -1.0, 1.0)
	if absf(lane - off) < 0.4:
		steer = 0.0
	# wait for the player if far ahead, hurry if far behind
	var gap := d - near.d
	top_mul = clampf(0.9 - gap * 0.012, 0.55, 1.15)
