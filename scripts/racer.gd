class_name Racer
extends Node2D
## One car on the track. Gas and brake on the ground; in the air the same
## buttons tilt the car so it can do flips. It always lands safely.

signal flipped
signal reached_finish

const WB := 52.0  # half the distance between the wheels
const CAR_SCALE := 0.5
const HALF_H := 48.0  # half the car's height on screen
const BELLY := 14.0  # how far a bump may rise between the wheels
const HALF_L := 86.0  # a bit under half its length

var track: Track
var visual: CarVisual
var trail: CPUParticles2D
var sparkle: CPUParticles2D
var splash: CPUParticles2D
var gas := false
var brake := false
var flip_dir := 0.0  # -1 back flip, +1 forward flip, 0 none
var speed := 0.0
var vel := Vector2.ZERO
var grounded := true
var flip_acc := 0.0
var righting := false
var air_time := 0.0
var mud := 0.0
var stars := 0
var finished := false
var turbo := 0.0  # seconds of speed-strip boost left
var honk_t := 0.0
var skid_t := 0.0
var last_ang := 0.0  # the slope the car drove along on the last frame
var engine: AudioStreamPlayer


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
	Sfx.play("horn%d" % visual.design.driver)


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


## Height a wheel rests at: the highest bit of ground under the tyre, so it rolls over bumps.
func _wheel_y(x: float) -> float:
	return minf(track.height(x), minf(track.height(x - 18.0), track.height(x + 18.0)))


## Where the car sits: on its two wheels, but lifted if a bump would poke into its belly.
func _ground_y(x: float) -> float:
	var y := (_wheel_y(x - WB) + _wheel_y(x + WB)) * 0.5
	for off in [-26.0, 0.0, 26.0]:
		y = minf(y, track.height(x + off) + BELLY)
	return y


func _ground_angle(x: float) -> float:
	return atan2(_wheel_y(x + WB) - _wheel_y(x - WB), 2.0 * WB)


## Hop into the air. Only works when the wheels are on the ground.
func jump() -> void:
	if not grounded or finished:
		return
	grounded = false
	righting = false
	air_time = 0.0
	flip_acc = 0.0
	# A hop always goes up by the same amount, even when driving downhill.
	vel = Vector2.from_angle(_ground_angle(position.x)) * speed
	vel.y = minf(vel.y, 0.0) - 560.0
	position.y -= 2.0
	Sfx.play("jump")


func _physics_process(delta: float) -> void:
	var g: float = 1150.0 * track.theme.gravity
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
		var top_speed: float = (440.0 if muddy else 760.0) * boost
		if track.in_boost(position.x) and speed > -50.0 and not finished:
			if turbo <= 0.0:
				Sfx.play("boost")
			turbo = 1.1
		if turbo > 0.0:
			turbo -= delta
			top_speed = 1120.0 * minf(boost, 1.2)
			speed += 1500.0 * delta
		if track.in_pond(position.x):
			top_speed *= 0.75
		# over the top speed (after a speed strip or a long downhill) the car eases back down
		if speed > top_speed:
			speed = maxf(top_speed, speed - 700.0 * delta)
		speed = maxf(speed, -300.0)
		if finished:
			speed = move_toward(speed, 0.0, 1400.0 * delta)
		# The ground suddenly falls away in front (the lip of a ramp): keep going the way the car
		# was heading, so it flies off the ramp instead of tipping over the edge.
		var off_lip := ang - last_ang > 0.22 and speed > 150.0
		if off_lip:
			ang = last_ang
		last_ang = ang
		vel = Vector2.from_angle(ang) * speed
		var nx := clampf(position.x + vel.x * delta, 90.0, track.length - 90.0)
		var gy := _ground_y(nx)
		var by := position.y + vel.y * delta
		if off_lip:
			grounded = false
			righting = false
			air_time = 0.0
			flip_acc = 0.0
			position = Vector2(nx, by)
			Sfx.play("jump")
		elif track.in_tramp(nx) and not finished:
			# trampoline: boing! The hop is the same height in every world.
			grounded = false
			righting = false
			air_time = 0.0
			flip_acc = 0.0
			vel = Vector2(speed, -820.0 * sqrt(track.theme.gravity))
			position = Vector2(nx, gy - 2.0)
			Sfx.play("boing")
		elif gy < position.y - maxf(40.0, absf(vel.x) * delta * 2.6):
			speed = 0.0  # a wall (the back of a ramp): just stop
		elif gy > by + 10.0:
			grounded = false
			righting = false
			air_time = 0.0
			flip_acc = 0.0
			position = Vector2(nx, by)
			if vel.y < -120.0:
				Sfx.play("jump")
		else:
			position = Vector2(nx, gy)
			rotation = lerp_angle(rotation, _ground_angle(nx), 1.0 - exp(-18.0 * delta))
	else:
		# In the air the car turns around its middle, so it never dips under the ground.
		air_time += delta
		var center := position + Vector2(0, -HALF_H).rotated(rotation)
		vel.y += g * delta
		center += vel * delta
		center.x = clampf(center.x, 90.0, track.length - 90.0)
		var slope := _ground_angle(center.x)
		if righting:
			rotation = rotate_toward(rotation, slope, 9.0 * delta)
		elif flip_dir != 0.0 and not finished:
			rotation += flip_dir * 4.4 * delta
			flip_acc += flip_dir * 4.4 * delta
			if absf(flip_acc) >= TAU * 0.92:
				flip_acc = 0.0
				flipped.emit()
		else:
			# No flip button held: the nose follows the arc of the jump, up on the way up
			# and down on the way down, so the car lands on its front wheels, not its tail.
			var aim := slope
			if absf(vel.x) > 60.0:
				aim = clampf(atan2(vel.y, absf(vel.x)) * 0.75, -0.6, 0.75)
			rotation = rotate_toward(rotation, aim, 3.2 * delta)
		var tilt := absf(angle_difference(rotation, slope))
		# Touching the ground? Check all four corners of the car against the ground under each.
		var dig := -INF
		for corner in [Vector2(-HALF_L, -HALF_H), Vector2(HALF_L, -HALF_H), Vector2(-HALF_L, HALF_H), Vector2(HALF_L, HALF_H)]:
			var p: Vector2 = center + corner.rotated(rotation)
			dig = maxf(dig, p.y - track.height(p.x))
		if dig >= 0.0:
			if tilt > 0.9:
				# Landed on its side or roof: bounce and roll back onto the wheels.
				center.y -= dig
				vel.y = -maxf(380.0, absf(vel.y) * 0.45)
				vel.x *= 0.85
				righting = true
				air_time = 0.0
				Sfx.play("jump")
			elif vel.y < -80.0:
				# Still on the way up (just jumped, or skimming a slope): slide over it.
				center.y -= dig
			else:
				grounded = true
				righting = false
				if air_time > 0.3:
					Sfx.play("thump")
				last_ang = slope
				rotation = slope
				speed = vel.dot(Vector2.from_angle(slope))
				position = Vector2(center.x, _ground_y(center.x))
		if not grounded:
			position = center - Vector2(0, -HALF_H).rotated(rotation)
	visual.spin(speed * delta / (visual.wheels[0].radius * CAR_SCALE))
	honk_t = maxf(0.0, honk_t - delta)
	var puff := 1.0 + 0.16 * sin(honk_t / 0.35 * PI)
	visual.scale = Vector2(CAR_SCALE * puff, CAR_SCALE * puff)
	# engine hum: higher when faster, louder on the gas, quiet when the race is over
	engine.pitch_scale = clampf(0.6 + absf(speed) / 560.0, 0.6, 2.6) * (1.0 if grounded else 1.15)
	var loud := -40.0 if finished else (-8.0 if gas else -15.0)
	# tyres squeal when braking hard
	skid_t = maxf(0.0, skid_t - delta)
	if grounded and brake and speed > 260.0 and skid_t <= 0.0:
		skid_t = 0.36
		Sfx.play("skid")
	engine.volume_db = lerpf(engine.volume_db, loud, 1.0 - exp(-6.0 * delta))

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
	trail.emitting = (grounded and speed > 250.0) or turbo > 0.0
	sparkle.emitting = visual.design.glitter and absf(speed) > 100.0

	if not finished and position.x >= track.finish_x:
		finished = true
		reached_finish.emit()
