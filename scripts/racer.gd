class_name Racer
extends Node2D
## One car on the track. Gas and brake on the ground; in the air the same
## buttons tilt the car so it can do flips. It always lands safely.

signal flipped
signal reached_finish

const WB := 52.0  # half the distance between the wheels
const CAR_SCALE := 0.5

var track: Track
var visual: CarVisual
var trail: CPUParticles2D
var sparkle: CPUParticles2D
var splash: CPUParticles2D
var gas := false
var brake := false
var speed := 0.0
var vel := Vector2.ZERO
var grounded := true
var flip_acc := 0.0
var mud := 0.0
var stars := 0
var finished := false


func setup(design: CarDesign, on_track: Track, start_x: float) -> void:
	track = on_track
	visual = CarVisual.new()
	visual.setup(design)
	visual.scale = Vector2(CAR_SCALE, CAR_SCALE)
	trail = _particles(40, 0.7, 10.0)
	var grad := Gradient.new()
	var cols := design.trail_colors()
	grad.offsets = PackedFloat32Array()
	grad.colors = PackedColorArray()
	for i in cols.size():
		grad.add_point(float(i) / maxf(1.0, cols.size() - 1.0), cols[i])
	trail.color_initial_ramp = grad
	trail.position = Vector2(-90, -20)
	sparkle = _particles(24, 0.9, 4.0)
	sparkle.color = Color("fff4a8")
	sparkle.position = Vector2(-60, -50)
	sparkle.spread = 180.0
	splash = _particles(30, 0.5, 8.0)
	splash.color = Color("6b4423")
	splash.position = Vector2(-50, -6)
	splash.initial_velocity_min = 180.0
	splash.initial_velocity_max = 320.0
	splash.gravity = Vector2(0, 900)
	add_child(visual)
	position = Vector2(start_x, _ground_y(start_x))


func _particles(amount: int, life: float, sz: float) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.amount = amount
	p.lifetime = life
	p.local_coords = false
	p.emitting = false
	p.direction = Vector2(-1, -0.6)
	p.spread = 25.0
	p.gravity = Vector2(0, 200)
	p.initial_velocity_min = 40.0
	p.initial_velocity_max = 110.0
	p.scale_amount_min = sz * 0.6
	p.scale_amount_max = sz * 1.4
	add_child(p)
	return p


func _ground_y(x: float) -> float:
	return (track.height(x - WB) + track.height(x + WB)) * 0.5


func _ground_angle(x: float) -> float:
	return atan2(track.height(x + WB) - track.height(x - WB), 2.0 * WB)


func _physics_process(delta: float) -> void:
	var g: float = 1500.0 * track.theme.gravity
	var boost: float = track.theme.get("boost", 1.0)
	if finished:
		gas = false
		brake = false
	var muddy := grounded and track.in_mud(position.x)
	if grounded:
		var ang := _ground_angle(position.x)
		if gas:
			speed += 650.0 * boost * delta
		elif brake:
			speed -= (900.0 if speed > 0.0 else 420.0) * delta
		else:
			speed = move_toward(speed, 0.0, 200.0 * delta)
		speed += sin(ang) * g * 0.35 * delta
		speed = clampf(speed, -300.0, (440.0 if muddy else 760.0) * boost)
		if finished:
			speed = move_toward(speed, 0.0, 1400.0 * delta)
		vel = Vector2.from_angle(ang) * speed
		var nx := clampf(position.x + vel.x * delta, 90.0, track.length - 90.0)
		var gy := _ground_y(nx)
		var by := position.y + vel.y * delta
		if gy < position.y - 40.0:
			speed = 0.0  # a wall (the back of a ramp): just stop
		elif gy > by + 6.0:
			grounded = false
			flip_acc = 0.0
			position = Vector2(nx, by)
			if vel.y < -120.0:
				Sfx.play("jump")
		else:
			position = Vector2(nx, gy)
			rotation = lerp_angle(rotation, _ground_angle(nx), 1.0 - exp(-18.0 * delta))
	else:
		vel.y += g * delta
		position += vel * delta
		position.x = clampf(position.x, 90.0, track.length - 90.0)
		var turn := 0.0
		if gas:
			turn = -3.4
		elif brake:
			turn = 3.4
		rotation += turn * delta
		flip_acc += turn * delta
		if absf(flip_acc) >= TAU * 0.92:
			flip_acc = 0.0
			flipped.emit()
		var gy := _ground_y(position.x)
		if position.y >= gy:
			position.y = gy
			grounded = true
			var ang := _ground_angle(position.x)
			speed = vel.dot(Vector2.from_angle(ang))
	visual.spin(speed * delta / (visual.wheels[0].radius * CAR_SCALE))

	# mud and car wash
	if muddy and absf(speed) > 60.0:
		if mud < 0.05:
			Sfx.play("splat")
		mud = minf(1.0, mud + delta * 1.3)
		visual.mud_level = mud
	splash.emitting = muddy and absf(speed) > 120.0
	if mud > 0.0 and track.in_wash(position.x):
		mud = 0.0
		visual.mud_level = 0.0
		Sfx.play("wash")
	trail.emitting = grounded and speed > 250.0
	sparkle.emitting = visual.design.glitter and absf(speed) > 100.0

	if not finished and position.x >= track.finish_x:
		finished = true
		reached_finish.emit()
