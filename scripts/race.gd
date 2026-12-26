extends Control
## The race itself. One player gets the whole screen; two players each get
## half (player 1 on top). Nobody loses: every star counts.

const STAR_REACH := 85.0

var track: Track
var world: Node2D
var racers: Array[Racer] = []
var cams: Array[Camera2D] = []
var rects: Array[Rect2] = []
var star_nodes: Array[StarPickup] = []
var touches := {}
var jump_held: Array[bool] = [false, false]
var stick_view: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]  # where the thumbstick ball leans
var stick_held: Array[bool] = [false, false]
var jump_taps: Array[int] = [0, 0]  # touch-button presses waiting to be used
var horn_taps: Array[int] = [0, 0]
var horn_held: Array[bool] = [false, false]
var done := false
var zoom := 1.0
var hud: Hud


class StarPickup extends Node2D:
	var taken := false  # true once every player has it
	var takers := {}  # which players already collected this star
	var pop := 0.0
	var phase := 0.0

	func _process(delta: float) -> void:
		phase += delta
		if taken:
			pop += delta * 4.0
			if pop >= 1.0:
				visible = false
				set_process(false)
		queue_redraw()

	func _draw() -> void:
		var bob := Vector2(0, sin(phase * 3.0) * 6.0)
		if taken:
			Draw.star(self, bob + Vector2(0, -pop * 60.0), 26.0 * (1.0 + pop), Color(1, 0.9, 0.4, 1.0 - pop), false)
		elif takers.is_empty():
			Draw.star(self, bob, 26.0)
		else:
			Draw.star(self, bob, 26.0, Color(1, 0.9, 0.4, 0.45), false)


class Hud extends Control:
	var race: Control

	## A small round label showing which controller button does this.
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
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(0, 0, 0, 0.35)
			sb.set_corner_radius_all(30)
			draw_style_box(sb, Rect2(r.position + Vector2(16, 14), Vector2(160, 60)))
			Draw.star(self, r.position + Vector2(50, 44), 20)
			draw_string(font, r.position + Vector2(82, 58), str(race.racers[i].stars), HORIZONTAL_ALIGNMENT_LEFT, -1, 38, Color.WHITE)
			if race.done:
				continue
			# see-through touch buttons: brake on the left, go on the right
			var by := r.end.y - 80.0
			var gas_on: bool = race.racers[i].gas
			Draw.thumbstick(self, race.stick_spot(i), race.stick_view[i], race.stick_held[i])
			for dir in [-1.0, 1.0]:
				var fp: Vector2 = race.flip_spot(i, dir)
				draw_circle(fp, 50, Color(0.45, 0.55, 1.0, 0.8 if race.racers[i].flip_dir == dir else 0.45))
				Draw.icon(self, "flipb" if dir < 0.0 else "flipf", Rect2(fp - Vector2(34, 34), Vector2(68, 68)), Color.WHITE)
			var jp: Vector2 = race.jump_spot(i)
			draw_circle(jp, 56, Color(1.0, 0.8, 0.2, 0.75 if race.jump_held[i] else 0.45))
			Draw.icon(self, "up", Rect2(jp - Vector2(36, 36), Vector2(72, 72)), Color.WHITE)
			var hp: Vector2 = race.horn_spot(i)
			draw_circle(hp, 50, Color(0.75, 0.45, 0.95, 0.8 if race.racers[i].honk_t > 0.0 else 0.45))
			Draw.icon(self, "horn", Rect2(hp - Vector2(30, 30), Vector2(60, 60)), Color.WHITE)
			draw_circle(Vector2(r.end.x - 90, by), 62, Color(0.25, 0.8, 0.35, 0.75 if gas_on else 0.4))
			Draw.icon(self, "play", Rect2(r.end.x - 130, by - 40, 80, 80), Color.WHITE)
			# controller button labels, shown when this player has a controller
			var pads := Input.get_connected_joypads().size()
			if pads > i or (race.racers.size() == 1 and pads > 0):
				_pad_label("A", Vector2(r.end.x - 42, by - 52), Color("6fd86a"))
				_pad_label("B", Vector2(r.position.x + 138, by - 52), Color("ff6a5a"))
				_pad_label("Y", jp + Vector2(44, -44), Color("ffe14a"))
				_pad_label("X", hp + Vector2(-40, -40), Color("6ab8ff"))
				_pad_label("LB", race.flip_spot(i, -1.0) + Vector2(42, -38), Color("dfe3ec"))
				_pad_label("RB", race.flip_spot(i, 1.0) + Vector2(-42, -38), Color("dfe3ec"))
		if race.racers.size() == 2:
			draw_rect(Rect2(0, 396, 1280, 8), Color("26262e"))


func _ready() -> void:
	size = Vector2(1280, 800)
	Game.cursor_enabled = false
	var recipe: Dictionary = Game.recipe()
	var n := Game.players
	zoom = 1.0 if n == 1 else 0.72

	world = Node2D.new()
	track = Track.new()
	world.add_child(track)
	track.build(recipe)
	for p in track.star_points:
		var s := StarPickup.new()
		s.position = p
		s.phase = p.x * 0.01
		world.add_child(s)
		star_nodes.append(s)

	var designs := [Game.car(), Game.p2_car()]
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
			vp.add_child(world)
		else:
			vp.world_2d = first_vp.world_2d
		var cam := Camera2D.new()
		cam.zoom = Vector2(zoom, zoom)
		vp.add_child(cam)
		cams.append(cam)
		var layer := CanvasLayer.new()
		layer.layer = -10
		vp.add_child(layer)
		var back := Node2D.new()
		back.set_script(load("res://scripts/backdrop.gd"))
		back.theme = recipe
		back.cam = cam
		back.view = rect.size
		layer.add_child(back)

		var racer := Racer.new()
		racer.setup(designs[i], track, 330.0 - i * 110.0)
		world.add_child(racer)
		racers.append(racer)
		racer.flipped.connect(func() -> void:
			racer.stars += 1
			Sfx.play("flip"))
		racer.reached_finish.connect(func() -> void: _on_finish(racer))
		cam.position = _cam_target(racer)

	Sfx.play("vroom")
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


## Where player i's on-screen jump button is.
func jump_spot(i: int) -> Vector2:
	return Vector2(rects[i].position.x + 310.0, rects[i].end.y - 76.0)


## Where player i's horn button is.
func horn_spot(i: int) -> Vector2:
	return Vector2(rects[i].end.x - 310.0, rects[i].end.y - 76.0)


## Where player i's flip buttons are: back flip on the left, forward flip on the right.
func flip_spot(i: int, dir: float) -> Vector2:
	var x := rects[i].position.x + 310.0 if dir < 0.0 else rects[i].end.x - 310.0
	return Vector2(x, rects[i].end.y - 205.0)


## Where the middle of player i's thumbstick is (left thumb: left = brake, right = go, up = jump).
func stick_spot(i: int) -> Vector2:
	return Vector2(rects[i].position.x + 140.0, rects[i].end.y - 130.0)


## How far a finger at p leans the thumbstick, each side from -1 to 1. Null if p is not on the stick.
## The stick grabs a wide round area so a thumb that drifts off the edge keeps steering.
func stick_lean(i: int, p: Vector2) -> Variant:
	var off := p - stick_spot(i)
	if off.length() > 125.0:
		return null
	return (off / 100.0).limit_length(1.0)


func _cam_target(r: Racer) -> Vector2:
	return r.position + Vector2(230.0, -110.0 if racers.size() <= 1 else -30.0) / zoom


func _process(delta: float) -> void:
	for i in racers.size():
		var target := _cam_target(racers[i])
		cams[i].position.x = target.x
		cams[i].position.y = lerpf(cams[i].position.y, target.y, 1.0 - exp(-6.0 * delta))


func _physics_process(_delta: float) -> void:
	var pads := Input.get_connected_joypads()
	var solo := racers.size() == 1
	for i in racers.size():
		var gas := Game.dev_gas
		var brake := false
		var jump := false
		var horn := false
		var flip := 0.0
		if (solo or i == 0) and Input.is_physical_key_pressed(KEY_Q):
			flip = -1.0
		if (solo or i == 0) and Input.is_physical_key_pressed(KEY_E):
			flip = 1.0
		if (solo or i == 1) and Input.is_physical_key_pressed(KEY_COMMA):
			flip = -1.0
		if (solo or i == 1) and Input.is_physical_key_pressed(KEY_PERIOD):
			flip = 1.0
		if solo or i == 0:
			gas = gas or Input.is_physical_key_pressed(KEY_D)
			brake = brake or Input.is_physical_key_pressed(KEY_A)
			jump = jump or Input.is_physical_key_pressed(KEY_W)
			horn = horn or Input.is_physical_key_pressed(KEY_H)
		if solo or i == 1:
			horn = horn or Input.is_physical_key_pressed(KEY_SLASH)
			gas = gas or Input.is_physical_key_pressed(KEY_RIGHT)
			brake = brake or Input.is_physical_key_pressed(KEY_LEFT)
			jump = jump or Input.is_physical_key_pressed(KEY_UP)
		if solo:
			jump = jump or Input.is_physical_key_pressed(KEY_SPACE)
		var mine: Array = pads if solo else (pads.slice(i, i + 1))
		for d: int in mine:
			var lx := Input.get_joy_axis(d, JOY_AXIS_LEFT_X)
			gas = gas or Input.is_joy_button_pressed(d, JOY_BUTTON_A) or Input.get_joy_axis(d, JOY_AXIS_TRIGGER_RIGHT) > 0.3 or lx > 0.4 or Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_RIGHT)
			brake = brake or Input.is_joy_button_pressed(d, JOY_BUTTON_B) or Input.get_joy_axis(d, JOY_AXIS_TRIGGER_LEFT) > 0.3 or lx < -0.4 or Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_LEFT)
			jump = jump or Input.is_joy_button_pressed(d, JOY_BUTTON_Y) or Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_UP) or Input.get_joy_axis(d, JOY_AXIS_LEFT_Y) < -0.6
			horn = horn or Input.is_joy_button_pressed(d, JOY_BUTTON_X)
			if Input.is_joy_button_pressed(d, JOY_BUTTON_LEFT_SHOULDER):
				flip = -1.0
			if Input.is_joy_button_pressed(d, JOY_BUTTON_RIGHT_SHOULDER):
				flip = 1.0
		var lean := Vector2.ZERO
		stick_held[i] = false
		for p: Vector2 in touches.values():
			var sl: Variant = stick_lean(i, p)
			if sl != null and p.distance_to(jump_spot(i)) >= 66.0 and p.distance_to(flip_spot(i, -1.0)) >= 66.0:
				lean = sl
				stick_held[i] = true
				if lean.x > 0.3:
					gas = true
				elif lean.x < -0.3:
					brake = true
				if lean.y < -0.45:
					jump = true
			elif p.distance_to(jump_spot(i)) < 66.0:
				jump = true
			elif p.distance_to(horn_spot(i)) < 66.0:
				horn = true
			elif p.distance_to(flip_spot(i, -1.0)) < 66.0:
				flip = -1.0
			elif p.distance_to(flip_spot(i, 1.0)) < 66.0:
				flip = 1.0
			elif rects[i].has_point(p):
				if p.x > 640.0:
					gas = true
				else:
					brake = true
		stick_view[i] = lean
		racers[i].gas = gas and not brake
		racers[i].brake = brake
		racers[i].flip_dir = flip
		if (jump and not jump_held[i]) or jump_taps[i] > 0:
			racers[i].jump()
		jump_taps[i] = 0
		jump_held[i] = jump
		if (horn and not horn_held[i]) or horn_taps[i] > 0:
			racers[i].honk()
		horn_taps[i] = 0
		horn_held[i] = horn
		if Game.dev_gas:
			_dev_check(racers[i])
		# stars
		var at := racers[i].position + Vector2(0, -45)
		for s in star_nodes:
			if not s.taken and not s.takers.has(i) and s.position.distance_to(at) < STAR_REACH:
				s.takers[i] = true
				s.taken = s.takers.size() >= racers.size()
				racers[i].stars += 1
				Sfx.play("star")


## Developer check: hop now and then, and report if the car body ever sinks into the ground.
var dev_frames := 0
var dev_worst := 0.0
var dev_jumps := 0
var dev_fail := 0
var dev_jump_y := 0.0

func _dev_check(r: Racer) -> void:
	dev_frames += 1
	if dev_frames % 100 == 0 and r.grounded and not r.finished:
		r.jump()
		dev_jumps += 1
		dev_jump_y = r.position.y
	if dev_frames % 100 == 20 and dev_jump_y != 0.0:
		if r.grounded:
			dev_fail += 1
			print("jumpfail x=%.0f y=%.0f from=%.0f speed=%.0f" % [r.position.x, r.position.y, dev_jump_y, r.speed])
		dev_jump_y = 0.0
	r.flip_dir = [0.0, 1.0, -1.0][(dev_frames / 100) % 3] if dev_frames % 100 < 60 else 0.0
	if dev_frames % 600 == 0:
		print("check: x=%.0f stars=%d worst sink=%.0f jumps=%d failed=%d" % [r.position.x, r.stars, dev_worst, dev_jumps, dev_fail])
	for corner in [Vector2(-90, -8), Vector2(90, -8), Vector2(-70, -92), Vector2(70, -92)]:
		var p: Vector2 = r.position + corner.rotated(r.rotation)
		var sink := p.y - track.height(p.x)
		if sink > dev_worst + 4.0:
			dev_worst = sink
			print("sink %.0f px at x=%.0f rot=%.2f grounded=%s" % [sink, r.position.x, r.rotation, r.grounded])


func _input(event: InputEvent) -> void:
	if done:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			touches[event.index] = event.position
			for i in racers.size():
				if event.position.distance_to(jump_spot(i)) < 66.0:
					jump_taps[i] += 1
				elif event.position.distance_to(horn_spot(i)) < 66.0:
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


func _on_finish(racer: Racer) -> void:
	var confetti := CPUParticles2D.new()
	confetti.position = Vector2(track.finish_x + 60.0, track.height(track.finish_x) - 320.0)
	confetti.amount = 120
	confetti.lifetime = 2.5
	confetti.one_shot = true
	confetti.explosiveness = 0.85
	confetti.spread = 180.0
	confetti.initial_velocity_min = 150.0
	confetti.initial_velocity_max = 420.0
	confetti.gravity = Vector2(0, 380)
	confetti.scale_amount_min = 6.0
	confetti.scale_amount_max = 12.0
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array()
	grad.colors = PackedColorArray()
	for i in 6:
		grad.add_point(i / 5.0, Color.from_hsv(i / 6.0, 0.8, 1.0))
	confetti.color_initial_ramp = grad
	world.add_child(confetti)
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
	get_tree().create_timer(1.6).timeout.connect(_show_results)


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
		cv.setup(racers[i].visual.design)
		cv.scale = Vector2(0.6, 0.6)
		cv.position = Vector2(cx, 190)
		panel.add_child(cv)
		var row := StarRow.new()
		row.count = racers[i].stars
		row.position = Vector2(cx - 110, 215)
		panel.add_child(row)
	var defs := [["again", Color("4a7dff"), "race"], ["flag", Color("3fbf5a"), "tracks"], ["brush", Color("ff5fa2"), "studio"]]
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
