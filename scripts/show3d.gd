extends Control
## The 3D showroom: her car on a turntable. Drag (or use the stick) to spin it.

var car: Car3D
var pivot: Node3D
var cam: Camera3D
var yaw := 0.6
var auto := true
var dragging := false


func _ready() -> void:
	size = Vector2(1280, 800)
	var box := SubViewportContainer.new()
	box.stretch = true
	box.size = size
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_2X
	box.add_child(vp)

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("4a7dff")
	sky.sky_horizon_color = Color("c8ecff")
	sky.ground_bottom_color = Color("6a5ab8")
	sky.ground_horizon_color = Color("c8ecff")
	env.sky = Sky.new()
	env.sky.sky_material = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.6
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.6, 0)
	vp.add_child(sun)

	var stage := MB3D.new()
	stage.cyl(Vector3(0, -0.3, 0), 3.4, 3.4, 0.3, Color("ffd84a"), Vector3.ZERO, 32)
	stage.cyl(Vector3(0, -0.5, 0), 3.8, 3.8, 0.2, Color("ff8a2a"), Vector3.ZERO, 32)
	stage.cyl(Vector3(0, -0.52, 0), 40.0, 40.0, 0.02, Color("7a6ad0"), Vector3.ZERO, 32)
	pivot = Node3D.new()
	vp.add_child(pivot)
	pivot.add_child(stage.instance())
	var design := Game.car()
	if Game.dev_tab != "":
		design = Car3D.dev_design(int(Game.dev_tab))
	car = Car3D.make(design)
	pivot.add_child(car)

	cam = Camera3D.new()
	cam.fov = 40.0
	vp.add_child(cam)
	cam.position = Vector3(0, 3.0, 9.5)
	cam.look_at(Vector3(0, 0.8, 0))

	var back := IconButton.make(Vector2(90, 90), Color("ff8a2a"), "back")
	back.position = Vector2(20, 20)
	Game.back_button = back
	back.pressed.connect(func() -> void: Game.goto("garage"))
	add_child(back)
	var paint := IconButton.make(Vector2(150, 110), Color("ff5fa2"), "brush")
	paint.position = Vector2(390, 670)
	paint.pressed.connect(func() -> void: Game.goto("studio"))
	add_child(paint)
	var race := IconButton.make(Vector2(150, 110), Color("3fbf5a"), "flag")
	race.position = Vector2(740, 670)
	race.pressed.connect(func() -> void:
		Game.mode3d = true
		Game.goto("tracks"))
	add_child(race)


func _process(delta: float) -> void:
	var stick := 0.0
	for p in Input.get_connected_joypads():
		var ax := Input.get_joy_axis(p, JOY_AXIS_RIGHT_X)
		if absf(ax) > 0.25:
			stick += ax
	if stick != 0.0:
		auto = false
		yaw += stick * 2.5 * delta
	elif auto and not dragging:
		yaw += delta * 0.7
	pivot.rotation.y = yaw
	car.spin_wheels(delta * 2.0)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		dragging = event.pressed
		if event.pressed:
			auto = false
	elif event is InputEventMouseMotion and dragging:
		yaw += event.relative.x * 0.01
