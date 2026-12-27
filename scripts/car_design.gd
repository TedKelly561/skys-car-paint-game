class_name CarDesign
extends RefCounted
## One saved car: its parts and its paint job.

const PAINT_W := 800
const PAINT_H := 400
const TOP_W := 2400  # the 3D paint band that runs right round the car: roof, hood, back and belly
const TOP_H := 400

var id := ""
var body := 0
var wheel := 0
var driver := 0
var extras: Array = []  # attachment numbers; a car can wear several
var extra_pos := {}  # add-ons she has moved: "number" -> [dx, dy, quarter turns]
var passengers: Array = []  # animals in the extra seats of the bus and the long car
var rainbow := false
var glitter := false
var glitter_all := false  # an older car: glitter twinkles over the whole car (new glitter paint is marked where it lies)
var magic := false  # true once glow or color-changing paint has been used
var paint: Image
var fx: Image  # magic paint map, same size as the paint: red = glows, green = changes color
# 3D paint. The 2D paint above is the car's right side. Once she paints the car
# in 3D it also gets its own left side and a band that runs over the roof, hood,
# back and belly. Before that, the 3D car makes those from the 2D paint.
var skin3d := false
var left: Image
var top: Image
var left_fx: Image
var top_fx: Image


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
	return {"id": id, "body": body, "wheel": wheel, "driver": driver, "extras": extras, "rainbow": rainbow, "glitter": glitter, "glitter_all": glitter_all, "magic": magic, "extra_pos": extra_pos, "passengers": passengers, "skin3d": skin3d}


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
	c.glitter_all = bool(d.get("glitter_all", c.glitter))  # saved before glitter was marked: keep twinkling everywhere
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
	if bool(d.get("skin3d", false)):
		c.left = _load(c.side_path("left"), PAINT_W, PAINT_H)
		c.top = _load(c.side_path("top"), TOP_W, TOP_H)
		c.skin3d = c.left != null and c.top != null
		if c.skin3d and c.magic:
			c.left_fx = _load(c.side_path("left_fx"), PAINT_W, PAINT_H)
			c.top_fx = _load(c.side_path("top_fx"), TOP_W, TOP_H)
		c.fix_skin_fx()
	return c


static func _load(path: String, w: int, h: int) -> Image:
	if not FileAccess.file_exists(path):
		return null
	var img := Image.load_from_file(path)
	if img == null or img.get_width() != w or img.get_height() != h:
		return null
	img.convert(Image.FORMAT_RGBA8)
	return img


## Every image that holds paint, with its magic map: [paint, fx] pairs.
## The left side and the band only exist once the car has been painted in 3D.
func surfaces() -> Array:
	var out: Array = [[paint, fx]]
	if skin3d:
		fix_skin_fx()
		out.append([left, left_fx])
		out.append([top, top_fx])
	return out


## Makes sure the 3D left side and band have magic maps to paint on.
func fix_skin_fx() -> void:
	if not skin3d:
		return
	if left_fx == null:
		left_fx = Image.create(PAINT_W, PAINT_H, false, Image.FORMAT_RGBA8)
		left_fx.fill(Color.BLACK)
	if top_fx == null:
		top_fx = Image.create(TOP_W, TOP_H, false, Image.FORMAT_RGBA8)
		top_fx.fill(Color.BLACK)


func side_path(part: String) -> String:
	return "user://cars/%s_%s.png" % [id, part]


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
	if skin3d:
		left.save_png(side_path("left"))
		top.save_png(side_path("top"))
		if magic:
			fix_skin_fx()
			left_fx.save_png(side_path("left_fx"))
			top_fx.save_png(side_path("top_fx"))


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
