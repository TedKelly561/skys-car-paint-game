extends CanvasLayer
## A pointer moved with the left stick or d-pad. Button A taps.
## Lets every menu and the paint studio work with a controller.

const SPEED := 760.0

var pos := Vector2(640, 400)
var pressed := false
var dot: Node2D


class Dot extends Node2D:
	func _draw() -> void:
		draw_circle(Vector2.ZERO, 20, Color(0, 0, 0, 0.35))
		draw_circle(Vector2.ZERO, 16, Color.WHITE)
		draw_circle(Vector2.ZERO, 9, Color("ff5fa2"))


func _ready() -> void:
	layer = 100
	dot = Dot.new()
	dot.visible = false
	add_child(dot)


func _process(delta: float) -> void:
	if not Game.cursor_enabled:
		dot.visible = false
		if pressed:
			_button(false)
		return
	var v := Vector2.ZERO
	for d in Input.get_connected_joypads():
		var a := Vector2(Input.get_joy_axis(d, JOY_AXIS_LEFT_X), Input.get_joy_axis(d, JOY_AXIS_LEFT_Y))
		if a.length() > 0.25:
			v += a
		if Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_LEFT):
			v.x -= 0.6
		if Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_RIGHT):
			v.x += 0.6
		if Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_UP):
			v.y -= 0.6
		if Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_DOWN):
			v.y += 0.6
	if v != Vector2.ZERO:
		dot.visible = true
		var old := pos
		pos = (pos + v.limit_length(1.0) * SPEED * delta).clamp(Vector2.ZERO, Vector2(1280, 800))
		var ev := InputEventMouseMotion.new()
		ev.position = pos
		ev.global_position = pos
		ev.relative = pos - old
		ev.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		get_viewport().push_input(ev, true)
	dot.position = pos


func _input(event: InputEvent) -> void:
	if not Game.cursor_enabled:
		return
	if event is InputEventJoypadButton and event.button_index == JOY_BUTTON_A:
		dot.visible = true
		_button.call_deferred(event.pressed)
	elif event is InputEventScreenTouch:
		dot.visible = false


func _button(down: bool) -> void:
	if down == pressed:
		return
	pressed = down
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = down
	ev.position = pos
	ev.global_position = pos
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	get_viewport().push_input(ev, true)
