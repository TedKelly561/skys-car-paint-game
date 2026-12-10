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
			var brake_on: bool = race.racers[i].brake
			var gas_on: bool = race.racers[i].gas
			draw_circle(Vector2(r.position.x + 90, by), 62, Color(1, 0.3, 0.3, 0.75 if brake_on else 0.4))
			Draw.icon(self, "back", Rect2(r.position.x + 50, by - 40, 80, 80), Color.WHITE)
			draw_circle(Vector2(r.end.x - 90, by), 62, Color(0.25, 0.8, 0.35, 0.75 if gas_on else 0.4))
			Draw.icon(self, "play", Rect2(r.end.x - 130, by - 40, 80, 80), Color.WHITE)
		if race.racers.size() == 2:
			draw_rect(Rect2(0, 396, 1280, 8), Color("26262e"))


func _ready() -> void:
	size = Vector2(1280, 800)
	Game.cursor_enabled = false
	var recipe: Dictionary = Game.tracks[Game.track_index]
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

	hud = Hud.new()
	hud.race = self
	hud.size = size
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud)
	var home := IconButton.make(Vector2(76, 76), Color("ff8a2a"), "home")
	home.position = Vector2(1190, 12)
	home.pressed.connect(func() -> void: Game.goto("tracks"))
	add_child(home)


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
		if solo or i == 0:
			gas = gas or Input.is_physical_key_pressed(KEY_D)
			brake = brake or Input.is_physical_key_pressed(KEY_A)
		if solo or i == 1:
			gas = gas or Input.is_physical_key_pressed(KEY_RIGHT)
			brake = brake or Input.is_physical_key_pressed(KEY_LEFT)
		var mine: Array = pads if solo else (pads.slice(i, i + 1))
		for d: int in mine:
			var lx := Input.get_joy_axis(d, JOY_AXIS_LEFT_X)
			gas = gas or Input.is_joy_button_pressed(d, JOY_BUTTON_A) or Input.get_joy_axis(d, JOY_AXIS_TRIGGER_RIGHT) > 0.3 or lx > 0.4 or Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_RIGHT)
			brake = brake or Input.is_joy_button_pressed(d, JOY_BUTTON_B) or Input.is_joy_button_pressed(d, JOY_BUTTON_X) or Input.get_joy_axis(d, JOY_AXIS_TRIGGER_LEFT) > 0.3 or lx < -0.4 or Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_LEFT)
		for p: Vector2 in touches.values():
			if rects[i].has_point(p):
				if p.x > 640.0:
					gas = true
				else:
					brake = true
		racers[i].gas = gas and not brake
		racers[i].brake = brake
		# stars
		var at := racers[i].position + Vector2(0, -45)
		for s in star_nodes:
			if not s.taken and not s.takers.has(i) and s.position.distance_to(at) < STAR_REACH:
				s.takers[i] = true
				s.taken = s.takers.size() >= racers.size()
				racers[i].stars += 1
				Sfx.play("star")


func _input(event: InputEvent) -> void:
	if done:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			touches[event.index] = event.position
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
