class_name Paint3D
extends Control
## The 3D painting view inside the paint studio. Her car stands on a little
## turntable: dragging on the car paints it, dragging anywhere else spins and
## tilts it, so she can paint both sides, the roof, the hood, the back and
## even underneath. The right stick spins it too. The lock button holds the
## car still, so a finger that slides off the car cannot move it.

const VIEW := Rect2(250, 96, 850, 588)
const MIN_PITCH := 0.08  # lowest the camera goes: just above the ground, never underneath
const MAX_PITCH := 1.35
const HOME_YAW := 0.75
const HOME_PITCH := 0.32
const STEP := 7.0  # screen pixels between paint blobs along a stroke

var studio: Control
var car: Car3D
var cam: Camera3D
var vp: SubViewport
var yaw := HOME_YAW
var pitch := HOME_PITCH
var dist := 8.2
var painting := false
var turning := false
var locked := false  # the car stays put
var lock_yaw := 0.0  # where the car sat the moment she locked it
var lock_pitch := 0.0
var waiting := false  # locked, and her finger came down beside the car
var movers: Array[IconButton] = []  # the buttons that move the car, hidden while locked
var last := Vector2.ZERO


func setup(st: Control) -> void:
	studio = st
	position = VIEW.position
	size = VIEW.size
	mouse_filter = Control.MOUSE_FILTER_STOP
	var box := SubViewportContainer.new()
	box.stretch = true
	box.size = size
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	vp = SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_2X
	box.add_child(vp)

	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.75
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.6, 0)
	sun.light_energy = 0.8
	vp.add_child(sun)
	var sun2 := DirectionalLight3D.new()  # a softer light from the other side, so no side is left dark
	sun2.rotation = Vector3(-0.5, PI + 0.6, 0)
	sun2.light_energy = 0.45
	vp.add_child(sun2)

	var stage := MB3D.new()
	stage.cyl(Vector3(0, -0.22, 0), 3.0, 3.0, 0.22, Color("ffd84a"), Vector3.ZERO, 40)
	stage.cyl(Vector3(0, -0.36, 0), 3.3, 3.3, 0.14, Color("ff8a2a"), Vector3.ZERO, 40)
	vp.add_child(stage.instance())
	cam = Camera3D.new()
	cam.fov = 40.0
	vp.add_child(cam)
	rebuild()
	_place_camera()
	# big spin arrows, for when dragging round the car is not obvious yet
	for k in 2:
		var arrow := IconButton.make(Vector2(76, 76), Color("7a5af0"), "back" if k == 0 else "next")
		arrow.position = Vector2(8 if k == 0 else size.x - 84, size.y - 92)
		var dir := -1.0 if k == 0 else 1.0
		arrow.pressed.connect(func() -> void: turn(Vector2(dir * 0.7, 0.0)))
		add_child(arrow)
		movers.append(arrow)
	# one big button that puts the view back the way it started
	var home := IconButton.make(Vector2(76, 76), Color("3fbf5a"))
	home.draw_fn = func(ci: CanvasItem, r: Rect2) -> void:  # a little car inside a turning arrow
		var c := r.get_center()
		ci.draw_arc(c, 27.0, -2.6, 2.2, 24, Color.WHITE, 5.0)
		ci.draw_colored_polygon(PackedVector2Array([c + Vector2(30, 8), c + Vector2(18, 2), c + Vector2(34, -6)]), Color.WHITE)
		ci.draw_rect(Rect2(c + Vector2(-14, -2), Vector2(28, 11)), Color.WHITE)
		ci.draw_rect(Rect2(c + Vector2(-8, -9), Vector2(16, 8)), Color.WHITE)
		ci.draw_circle(c + Vector2(-8, 10), 4.0, Color("3fbf5a"))
		ci.draw_circle(c + Vector2(8, 10), 4.0, Color("3fbf5a"))
	home.position = Vector2(size.x * 0.5 - 38, size.y - 92)
	home.pressed.connect(reset_view)
	add_child(home)
	movers.append(home)


## Holds the car where it is, or lets it move again.
func set_locked(on: bool) -> void:
	locked = on
	turning = false
	waiting = false
	if on:  # hold it exactly where it sits right now
		lock_yaw = yaw
		lock_pitch = pitch
		_place_camera()
	for b in movers:
		b.visible = not on


## Makes the 3D car again after she changes a part (body, wheels, add-ons...).
func rebuild() -> void:
	if car:
		car.queue_free()
	car = Car3D.make(studio.design)
	vp.add_child(car)
	pending = 0


var pending := 0  # paint pictures to send to the screen on the next frame


func refresh_paint(which: int) -> void:
	pending |= which


func _place_camera() -> void:
	var target := Vector3(0, 0.75, 0)
	var off := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * dist
	cam.position = target + off
	cam.look_at(target)


func _process(delta: float) -> void:
	if not visible:
		return
	if pending and car:
		car.refresh_paint(pending)
		pending = 0
	if locked and (not is_equal_approx(yaw, lock_yaw) or not is_equal_approx(pitch, lock_pitch)):
		yaw = lock_yaw  # nothing may move a locked car
		pitch = lock_pitch
		_place_camera()
	var stick := Vector2.ZERO
	for p in Input.get_connected_joypads():
		var a := Vector2(Input.get_joy_axis(p, JOY_AXIS_RIGHT_X), Input.get_joy_axis(p, JOY_AXIS_RIGHT_Y))
		if a.length() > 0.25:
			stick += a
	if stick != Vector2.ZERO:
		turn(stick * 2.4 * delta)


## Back to the starting view: car side-on, camera a little above.
func reset_view() -> void:
	if locked:
		return
	yaw = HOME_YAW
	pitch = HOME_PITCH
	_place_camera()


## Spins (x) and tilts (y) the car, in radians.
func turn(by: Vector2) -> void:
	if locked:
		return
	yaw -= by.x
	pitch = clampf(pitch + by.y, MIN_PITCH, MAX_PITCH)  # never under the turntable
	_place_camera()


## Where the screen point (in this view's own pixels) touches the car, in the car's space, or null.
func touch_point(at: Vector2) -> Variant:
	var from := cam.project_ray_origin(at)
	var dir := cam.project_ray_normal(at)
	var inv := car.global_transform.affine_inverse()
	return car.hit(inv * from, inv.basis * dir)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			press(event.position)
		else:
			release()
	elif event is InputEventMouseMotion and (painting or turning or waiting):
		move(event.position)


func press(at: Vector2) -> void:
	last = at
	var p: Variant = touch_point(at)
	if p == null:
		if locked:
			waiting = true
		else:
			turning = true
		return
	painting = studio.begin_3d(p)


func move(at: Vector2) -> void:
	if turning:
		turn((at - last) * Vector2(0.011, 0.008))
		last = at
		return
	var d := last.distance_to(at)
	if d < STEP:
		return
	var n := mini(int(d / STEP), 40)
	for i in range(1, n + 1):
		var p: Variant = touch_point(last.lerp(at, float(i) / n))
		if p == null:
			continue
		if waiting:  # she has slid onto the car: start the stroke here
			waiting = false
			painting = studio.begin_3d(p)
			if not painting:
				break
		else:
			studio.dab_3d(p, d / n)
	last = at
	studio.show_paint()


func release() -> void:
	if painting:
		studio.end_stroke()
	painting = false
	turning = false
	waiting = false
