class_name CarDesign
extends RefCounted
## One saved car: its parts and its paint job.

const PAINT_W := 800
const PAINT_H := 400

var id := ""
var body := 0
var wheel := 0
var driver := 0
var extras: Array = []  # attachment numbers; a car can wear several
var extra_pos := {}  # add-ons she has moved: "number" -> [dx, dy, quarter turns]
var passengers: Array = []  # animals in the extra seats of the bus and the long car
var rainbow := false
var glitter := false
var magic := false  # true once glow or color-changing paint has been used
var paint: Image
var fx: Image  # magic paint map, same size as the paint: red = glows, green = changes color


func _init() -> void:
	id = "%d_%04d" % [int(Time.get_unix_time_from_system()), randi() % 10000]
	paint = Image.create(PAINT_W, PAINT_H, false, Image.FORMAT_RGBA8)
	paint.fill(Color.WHITE)
	fx = Image.create(PAINT_W, PAINT_H, false, Image.FORMAT_RGBA8)
	fx.fill(Color.BLACK)


static func make_default(col: Color, body_index: int) -> CarDesign:
	var d := CarDesign.new()
	d.body = body_index
	d.paint.fill(col)
	for i in 40:
		var p := Vector2i(randi() % PAINT_W, randi() % PAINT_H)
		d.paint.fill_rect(Rect2i(p, Vector2i(26, 26)), col.lightened(0.5))
	return d


func to_dict() -> Dictionary:
	return {"id": id, "body": body, "wheel": wheel, "driver": driver, "extras": extras, "rainbow": rainbow, "glitter": glitter, "magic": magic, "extra_pos": extra_pos, "passengers": passengers}


static func from_dict(d: Dictionary) -> CarDesign:
	var c := CarDesign.new()
	c.id = str(d.get("id", c.id))
	c.body = int(d.get("body", 0))
	c.wheel = int(d.get("wheel", 0))
	c.driver = int(d.get("driver", 0))
	for e in d.get("extras", [d.get("extra", 0)]):
		if int(e) > 0 and int(e) < Game.extras.size() and not c.extras.has(int(e)):
			c.extras.append(int(e))
	c.rainbow = bool(d.get("rainbow", false))
	c.glitter = bool(d.get("glitter", false))
	var path := c.paint_path()
	if FileAccess.file_exists(path):
		var img := Image.load_from_file(path)
		if img and img.get_width() == PAINT_W and img.get_height() == PAINT_H:
			img.convert(Image.FORMAT_RGBA8)
			c.paint = img
	var moved: Variant = d.get("extra_pos", {})
	if moved is Dictionary:
		for k in moved:
			var v: Variant = moved[k]
			if v is Array and v.size() == 3:
				c.extra_pos[str(k)] = [float(v[0]), float(v[1]), int(v[2])]
	for a in d.get("passengers", []):
		c.passengers.append(clampi(int(a), 0, Game.drivers.size() - 1))
	c.magic = bool(d.get("magic", false))
	if c.magic and FileAccess.file_exists(c.fx_path()):
		var fimg := Image.load_from_file(c.fx_path())
		if fimg and fimg.get_width() == PAINT_W and fimg.get_height() == PAINT_H:
			fimg.convert(Image.FORMAT_RGBA8)
			c.fx = fimg
	return c


## Who sits in extra seat `i`: her pick, or else the next animal that is not driving.
func passenger(i: int) -> int:
	if i < passengers.size():
		return passengers[i]
	var others: Array = []
	for a: int in Game.driver_order:
		if a != driver:
			others.append(a)
	return others[i % others.size()]


func paint_path() -> String:
	return "user://cars/%s.png" % id


func save_paint() -> void:
	DirAccess.make_dir_recursive_absolute("user://cars")
	paint.save_png(paint_path())
	if magic:
		fx.save_png(fx_path())


func fx_path() -> String:
	return "user://cars/%s_fx.png" % id


## A few colors from the paint job, used for the trail behind the car.
func trail_colors() -> Array[Color]:
	var out: Array[Color] = []
	if rainbow:
		for i in 6:
			out.append(Color.from_hsv(i / 6.0, 0.75, 1.0))
		return out
	for p in [Vector2i(200, 250), Vector2i(400, 200), Vector2i(600, 250), Vector2i(400, 300), Vector2i(300, 150)]:
		var c := paint.get_pixelv(p)
		c.a = 1.0
		out.append(c)
	return out
