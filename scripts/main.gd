extends Node
## Root of the game. Holds the current screen and the gamepad cursor.

var screen: Node


func _ready() -> void:
	Game.main = self
	var cursor := CanvasLayer.new()
	cursor.set_script(load("res://scripts/cursor.gd"))
	add_child(cursor)
	_dev_args()
	# on a computer the game fills the whole screen; F11 switches between full screen and a window
	if not OS.has_feature("web") and not OS.has_feature("editor") and OS.get_cmdline_user_args().is_empty():
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	Game.goto(Game.start_screen)


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F11 and not OS.has_feature("web"):
		var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)


## Developer helpers: `-- --screen=race --track=2 --players=2 --gas --shot=out.png --wait=3`
func _dev_args() -> void:
	var shot := ""
	var wait := 1.5
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--screen="):
			Game.start_screen = a.get_slice("=", 1)
		elif a.begins_with("--track="):
			Game.track_index = int(a.get_slice("=", 1))
		elif a.begins_with("--players="):
			Game.players = int(a.get_slice("=", 1))
		elif a.begins_with("--stars="):
			Game.stars = int(a.get_slice("=", 1))
		elif a.begins_with("--tab="):
			Game.dev_tab = a.get_slice("=", 1)
		elif a == "--3d":
			Game.mode3d = true
		elif a.begins_with("--page="):
			Game.dev_page = int(a.get_slice("=", 1))
		elif a.begins_with("--wear="):
			for e in a.get_slice("=", 1).split(","):
				Game.dev_wear.append(int(e))
		elif a == "--gas":
			Game.dev_gas = true
		elif a.begins_with("--shot="):
			shot = a.get_slice("=", 1)
		elif a.begins_with("--wait="):
			wait = float(a.get_slice("=", 1))
	if shot != "":
		await get_tree().create_timer(wait).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(shot)
		get_tree().quit()


func show_screen(path: String) -> void:
	if screen:
		screen.queue_free()
	screen = load(path).new()
	add_child(screen)
	move_child(screen, 0)
