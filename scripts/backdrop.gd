extends Node2D
## Sky and far-away scenery for one player's view. It slides slower than the
## track to give a feeling of depth.

var theme: Dictionary
var cam: Camera2D
var view := Vector2(1280, 800)
var t := 0.0


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _draw() -> void:
	if theme.is_empty():
		return
	var cx := cam.global_position.x if cam else 0.0
	var w := view.x
	var h := view.y
	draw_polygon(
		PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)]),
		PackedColorArray([theme.sky_top, theme.sky_top, theme.sky_bot, theme.sky_bot]))
	var rng := RandomNumberGenerator.new()
	rng.seed = theme.seed
	match theme.kind:
		"day", "dino", "snow":
			draw_circle(Vector2(w * 0.8, h * 0.2), 60, Color("fff2a8"))
			for i in 6:
				var x := fposmod(rng.randf() * 2200.0 - cx * 0.05 + t * 8.0, w + 400.0) - 200.0
				var y := rng.randf_range(0.08, 0.4) * h
				Draw.ellipse(self, Vector2(x, y), 90, 28, Color(1, 1, 1, 0.8))
				Draw.ellipse(self, Vector2(x + 50, y - 16), 56, 26, Color(1, 1, 1, 0.8))
			if theme.kind == "dino":
				var vx := fposmod(900.0 - cx * 0.08, w + 600.0) - 300.0
				draw_colored_polygon(PackedVector2Array([Vector2(vx - 260, h * 0.75), Vector2(vx - 50, h * 0.3), Vector2(vx + 50, h * 0.3), Vector2(vx + 260, h * 0.75)]), Color("b0704a"))
				Draw.ellipse(self, Vector2(vx, h * 0.3), 50, 12, Color("ff8a2a"))
		"swamp":
			draw_circle(Vector2(w * 0.25, h * 0.22), 70, Color(1, 1, 0.8, 0.5))
			for i in 24:
				var x := fposmod(rng.randf() * 3000.0 - cx * 0.3, w + 100.0) - 50.0
				var y := rng.randf_range(0.3, 0.8) * h + sin(t * 2.0 + i) * 14.0
				draw_circle(Vector2(x, y), 4.0, Color(1, 1, 0.5, 0.5 + 0.5 * sin(t * 3.0 + i * 1.7)))
		"space", "galaxy":
			for i in 90:
				var x := fposmod(rng.randf() * 3000.0 - cx * 0.03, w)
				draw_circle(Vector2(x, rng.randf() * h * 0.85), rng.randf_range(1.0, 3.2), Color(1, 1, 1, 0.6 + 0.4 * sin(t * 2.0 + i)))
			var px := fposmod(1000.0 - cx * 0.04, w + 500.0) - 250.0
			if theme.kind == "space":
				draw_circle(Vector2(px, h * 0.24), 80, Color("4a9aff"))
				Draw.ellipse(self, Vector2(px - 20, h * 0.22), 36, 22, Color("5fcf5a"))
				Draw.ellipse(self, Vector2(px + 30, h * 0.28), 24, 14, Color("5fcf5a"))
			else:
				draw_circle(Vector2(px, h * 0.24), 70, Color("ffb36a"))
				draw_arc(Vector2(px, h * 0.24), 105, 0.0, TAU, 40, Color(1, 0.9, 0.6, 0.7), 10.0)
				var cols := [Color("ff4d4d"), Color("ffa23a"), Color("ffe14a"), Color("5fcf5a"), Color("4aa8ff"), Color("a779e9")]
				for i in cols.size():
					draw_arc(Vector2(w * 0.5, h * 1.05), w * 0.55 - i * 14.0, PI, TAU, 60, Color(cols[i], 0.35), 14.0)
		"sea":
			for i in 5:  # light rays from the surface
				var rx := fposmod(i * 330.0 - cx * 0.05, w + 300.0) - 150.0
				draw_colored_polygon(PackedVector2Array([Vector2(rx, 0), Vector2(rx + 70, 0), Vector2(rx - 120, h), Vector2(rx - 260, h)]), Color(1, 1, 1, 0.06))
			for i in 7:  # fish
				var fx := fposmod(rng.randf() * 3000.0 - cx * 0.12 - t * rng.randf_range(20.0, 50.0), w + 200.0) - 100.0
				var fy := rng.randf_range(0.12, 0.6) * h + sin(t + i) * 10.0
				var fc: Color = [Color("ffb02a"), Color("ff7ab8"), Color("ffe14a")][i % 3]
				Draw.ellipse(self, Vector2(fx, fy), 22, 11, fc)
				draw_colored_polygon(PackedVector2Array([Vector2(fx + 18, fy), Vector2(fx + 38, fy - 12), Vector2(fx + 38, fy + 12)]), fc)
				draw_circle(Vector2(fx - 12, fy - 3), 3.0, Color("26262e"))
			for i in 26:  # bubbles
				var bx := fposmod(rng.randf() * 3000.0 - cx * 0.2, w)
				var by := h - fposmod(rng.randf() * h + t * rng.randf_range(40.0, 90.0), h)
				draw_arc(Vector2(bx + sin(t * 2.0 + i) * 6.0, by), rng.randf_range(4.0, 10.0), 0.0, TAU, 12, Color(1, 1, 1, 0.5), 2.0)
		"lava":
			for i in 3:
				var vx := fposmod(i * 800.0 + 300.0 - cx * 0.08, w + 800.0) - 400.0
				draw_colored_polygon(PackedVector2Array([Vector2(vx - 300, h * 0.8), Vector2(vx - 50, h * 0.28), Vector2(vx + 50, h * 0.28), Vector2(vx + 300, h * 0.8)]), Color("2a1010"))
				Draw.ellipse(self, Vector2(vx, h * 0.28), 50, 12, Color("ffb02a"))
				draw_line(Vector2(vx - 10, h * 0.28), Vector2(vx - 40, h * 0.55), Color("ff6a1a"), 8.0)
			for i in 30:
				var x := fposmod(rng.randf() * 3000.0 - cx * 0.2, w)
				var y := h - fposmod(rng.randf() * h + t * rng.randf_range(30.0, 80.0), h)
				draw_circle(Vector2(x, y), rng.randf_range(2.0, 4.0), Color(1, 0.6, 0.2, 0.8))
	_hills(cx, 0.15, h * 0.62, 70.0, 520.0, theme.hill1)
	_hills(cx, 0.3, h * 0.74, 50.0, 330.0, theme.hill2)


func _hills(cx: float, par: float, base: float, amp: float, wave: float, col: Color) -> void:
	var pts := PackedVector2Array()
	var steps := 33
	for i in steps:
		var x := view.x * i / (steps - 1.0)
		var wx := x + cx * par
		pts.append(Vector2(x, base - sin(wx / wave) * amp - sin(wx / (wave * 0.41) + 1.3) * amp * 0.4))
	# draw as strips so the shape is always valid
	for i in steps - 1:
		draw_colored_polygon(PackedVector2Array([pts[i], pts[i + 1], Vector2(pts[i + 1].x, view.y), Vector2(pts[i].x, view.y)]), col)
