extends Node
## Global game state: stars, unlocked parts, saved cars, catalogs and screen switching.

const SAVE_PATH := "user://save.json"
const SCREENS := {
	"menu": "res://scripts/menu.gd",
	"studio": "res://scripts/studio.gd",
	"garage": "res://scripts/garage.gd",
	"tracks": "res://scripts/track_select.gd",
	"race": "res://scripts/race.gd",
	"builder": "res://scripts/builder.gd",
	"race3d": "res://scripts/race3d.gd",
	"show3d": "res://scripts/show3d.gd",
}

var main: Node
var start_screen := "menu"
var cursor_enabled := true
var back_button: Button  # the current screen's back or home button, so a controller can press it
var dev_gas := false
var dev_tab := ""
var dev_page := 0
var dev_wear: Array = []  # dev: add-ons to put on the car (a number over 99 picks wheel type n - 100)

var stars := 0
var unlocked := {}
var cars: Array[CarDesign] = []
var current := 0
var p2_id := ""
var players := 1
var mode3d := false  # race on the 3D road instead of the side-view track
var track_index := 0  # 0-12 are the built-in worlds, 100+ are her own tracks
var custom_slot := 0
var custom_tracks: Array = []  # each: {"pieces": [...], "world": int, "mode": int}
const MODES := [{"gravity": 1.0, "boost": 1.0}, {"gravity": 0.4, "boost": 1.0}, {"gravity": 1.0, "boost": 1.5}]
const CUSTOM_SLOTS := 4

var colors: Array[Color] = [
	Color("ff4d4d"), Color("ff8a2a"), Color("ffe14a"), Color("5fcf5a"),
	Color("1fa87a"), Color("4ad3e8"), Color("4a7dff"), Color("a779e9"),
	Color("ff7ab8"), Color("ffffff"), Color("9aa0ad"), Color("26262e"),
	Color("8a5a2b"), Color("ffc9a3"),
]

var bodies: Array = []
var wheels := [{"cost": 0}, {"cost": 0}, {"cost": 10}, {"cost": 20}, {"cost": 10}, {"cost": 15}, {"cost": 15}, {"cost": 20}]
var drivers := [{"cost": 0}, {"cost": 0}, {"cost": 10}, {"cost": 20}, {"cost": 0}]  # cat, frog, dino, alien, dog
var driver_order := [0, 4, 2, 1, 3]  # shown as cat, dog, dinosaur, frog, alien
var extras := [{"cost": 0}, {"cost": 0}, {"cost": 5}, {"cost": 5}, {"cost": 10}, {"cost": 10}, {"cost": 15}, {"cost": 15}, {"cost": 10}, {"cost": 5}, {"cost": 10}, {"cost": 15}, {"cost": 5},
	{"cost": 5}, {"cost": 10}, {"cost": 10}, {"cost": 5}, {"cost": 15}, {"cost": 15}, {"cost": 10}, {"cost": 5}, {"cost": 10}, {"cost": 5}, {"cost": 10}, {"cost": 20}]
var stamps := ["star", "heart", "flower", "bolt", "moon", "dot", "diamond", "paw", "cloud", "crown", "butterfly", "sun"]
const STICKER_SLOTS := 8
# pattern paints: pictures in res://patterns that the brush, stamps and bucket can paint with
const PATTERNS := ["scales", "swamp", "galaxy", "polka", "lava", "zebra", "leopard", "flames", "rainbow", "checker", "hearts", "camo"]
const PATTERN_COSTS := [0, 0, 0, 0, 10, 10, 10, 10, 10, 10, 10, 10]
var pattern_images := {}
const STICKER_SIZE := 160
var stickers: Array = []  # her own drawn stickers: an Image, or null for an empty slot

var tracks := [
	{
		"name": "Sunny Hills", "kind": "day", "seed": 11, "length": 15000.0, "gravity": 1.0, "amp": 55.0, "wave": 420.0,
		"sky_top": Color("4aa8ff"), "sky_bot": Color("c8ecff"), "hill1": Color("8fd68a"), "hill2": Color("6cc267"),
		"ground": Color("8a5a2b"), "top": Color("5fcf5a"), "deco": ["tree", "flower", "flower", "rock"],
		"features": ["dip", "bumps", "boost", "dip", "tramp", "bumps", "ramp", "hill", "table", "hill", "bumps", "hoop"],
	},
	{
		"name": "Squishy Swamp", "kind": "swamp", "seed": 23, "length": 18000.0, "gravity": 1.0, "amp": 40.0, "wave": 520.0,
		"sky_top": Color("3f6b57"), "sky_bot": Color("b9d6a0"), "hill1": Color("4f8a5c"), "hill2": Color("3a6e4a"),
		"ground": Color("4a3a26"), "top": Color("6f9a3a"), "deco": ["reed", "reed", "swamptree", "mushroom"],
		"features": ["ramp", "mud", "wash", "pond", "dip", "bumps", "tunnel", "ramp", "mud", "pond", "boost", "dip", "mud", "wash"],
	},
	{
		"name": "Dino Valley", "kind": "dino", "seed": 37, "length": 20000.0, "gravity": 1.0, "amp": 75.0, "wave": 480.0,
		"sky_top": Color("ff9a5a"), "sky_bot": Color("ffe9b0"), "hill1": Color("c98a5a"), "hill2": Color("a86a44"),
		"ground": Color("7a4a2a"), "top": Color("9ab83a"), "deco": ["palm", "dino", "bone", "rock", "palm"],
		"features": ["mud", "wash", "bumps", "tunnel", "mud", "bigramp", "wash", "mountain", "mud", "wash", "bigramp", "hoop", "mud", "dip", "tramp", "hill", "wash"],
	},
	{
		"name": "Moon Hop", "kind": "space", "seed": 41, "length": 20000.0, "gravity": 0.42, "amp": 60.0, "wave": 380.0,
		"sky_top": Color("0b0b2a"), "sky_bot": Color("2a1f5a"), "hill1": Color("5a5a78"), "hill2": Color("44445e"),
		"ground": Color("6e6e84"), "top": Color("c4c4d6"), "deco": ["crater", "rock", "flag", "crater", "alienplant"],
		"features": ["hill", "bigramp", "tramp", "ramp", "hoop", "hill", "dip", "waves", "bigramp", "boost", "dip", "bigramp", "hill", "bumps", "tramp", "dip", "ramp"],
	},
	{
		"name": "Beach Blast", "kind": "day", "seed": 83, "length": 20000.0, "gravity": 1.0, "amp": 45.0, "wave": 460.0,
		"sky_top": Color("2a9df4"), "sky_bot": Color("bff0ff"), "hill1": Color("5ad0e8"), "hill2": Color("38b8d8"),
		"ground": Color("e0b878"), "top": Color("ffe9a8"), "deco": ["palm", "palm", "rock", "flower"],
		"features": ["bumps", "ramp", "pond", "ramp", "hill", "boost", "bumps", "hoop", "ramp", "waves", "ramp", "hill", "pond", "hill", "table", "hill", "dip", "ramp"],
	},
	{
		"name": "Jungle Stomp", "kind": "dino", "seed": 89, "length": 21000.0, "gravity": 1.0, "amp": 85.0, "wave": 430.0,
		"sky_top": Color("2f8a5a"), "sky_bot": Color("c8f0a0"), "hill1": Color("3f9a54"), "hill2": Color("2f7a44"),
		"ground": Color("5a3a22"), "top": Color("4fbf4a"), "deco": ["palm", "swamptree", "dino", "mushroom", "tree"],
		"features": ["ramp", "bigramp", "tunnel", "bumps", "mud", "wash", "bigramp", "ramp", "mountain", "ramp", "bigramp", "dip", "pond", "hill", "hoop", "ramp", "hill", "mud", "wash"],
	},
	{
		"name": "Frosty Peaks", "kind": "snow", "seed": 53, "length": 21000.0, "gravity": 1.0, "amp": 110.0, "wave": 560.0,
		"sky_top": Color("6a9eea"), "sky_bot": Color("eaf6ff"), "hill1": Color("d6e6f5"), "hill2": Color("b4cde6"),
		"ground": Color("8fb4d9"), "top": Color("ffffff"), "deco": ["pine", "pine", "snowman", "rock"],
		"features": ["mud", "wash", "ramp", "mountain", "dip", "ramp", "mud", "boost", "hill", "wash", "ramp", "bigramp", "waves", "hill", "ramp", "tunnel", "bigramp", "hill", "ramp"],
	},
	{
		"name": "Spooky Swamp", "kind": "swamp", "seed": 97, "length": 21000.0, "gravity": 1.0, "amp": 55.0, "wave": 470.0,
		"sky_top": Color("1a1430"), "sky_bot": Color("5a4a7a"), "hill1": Color("3a2f5a"), "hill2": Color("2a2244"),
		"ground": Color("2a2433"), "top": Color("8a6ad0"), "deco": ["swamptree", "mushroom", "reed", "bone", "mushroom"],
		"features": ["ramp", "dip", "tunnel", "bumps", "mud", "wash", "mud", "ramp", "pond", "wash", "mud", "tramp", "wash", "hill", "mud", "pond", "bumps", "ramp"],
	},
	{
		"name": "Lava Land", "kind": "lava", "seed": 67, "length": 22000.0, "gravity": 1.0, "amp": 85.0, "wave": 400.0,
		"sky_top": Color("2a0a14"), "sky_bot": Color("c8421f"), "hill1": Color("5a1f1f"), "hill2": Color("3a1414"),
		"ground": Color("3a2a2a"), "top": Color("ff8a2a"), "deco": ["lavarock", "bone", "lavarock", "dino"],
		"features": ["ramp", "hoop", "ramp", "mud", "hill", "wash", "boost", "dip", "mountain", "hill", "hill", "dip", "ramp", "bigramp", "tramp", "bumps", "ramp", "bumps", "bigramp", "ramp"],
	},
	{
		"name": "Mars Dash", "kind": "space", "seed": 101, "length": 23000.0, "gravity": 0.55, "amp": 80.0, "wave": 410.0,
		"sky_top": Color("2a0f1a"), "sky_bot": Color("a84a2a"), "hill1": Color("9a4a2a"), "hill2": Color("7a3a22"),
		"ground": Color("b8562e"), "top": Color("e89a5a"), "deco": ["crater", "rock", "rock", "flag", "alienplant"],
		"features": ["bumps", "bigramp", "waves", "bumps", "hill", "tramp", "dip", "ramp", "hoop", "ramp", "bumps", "bigramp", "boost", "bumps", "bigramp", "hill", "tunnel", "dip", "ramp", "bigramp", "hill"],
	},
	{
		"name": "Cloud City", "kind": "day", "seed": 103, "length": 24000.0, "gravity": 0.7, "amp": 90.0, "wave": 500.0,
		"sky_top": Color("6ab8ff"), "sky_bot": Color("e8f6ff"), "hill1": Color("ffffff"), "hill2": Color("e0ecfa"),
		"ground": Color("d8e6f8"), "top": Color("ffffff"), "deco": ["flag", "crystal", "flower", "tree"],
		"features": ["ramp", "dip", "tramp", "ramp", "ramp", "hoop", "ramp", "ramp", "ramp", "bigramp", "waves", "bumps", "ramp", "boost", "bigramp", "ramp", "dip", "tramp", "dip", "hill", "ramp", "bigramp"],
	},
	{
		"name": "Deep Sea Dive", "kind": "sea", "seed": 107, "length": 23000.0, "gravity": 0.5, "amp": 80.0, "wave": 450.0,
		"sky_top": Color("0a3a6a"), "sky_bot": Color("2a9ac8"), "hill1": Color("1f6a8a"), "hill2": Color("17557a"),
		"ground": Color("c8a86a"), "top": Color("e8d49a"), "deco": ["seaweed", "coral", "seaweed", "rock", "coral"],
		"features": ["hill", "bigramp", "tunnel", "bigramp", "ramp", "waves", "ramp", "bumps", "ramp", "dip", "boost", "hill", "bumps", "bigramp", "hoop", "ramp", "dip", "tramp", "dip", "bigramp", "ramp"],
	},
	{
		"name": "Rainbow Galaxy", "kind": "galaxy", "seed": 79, "length": 27000.0, "gravity": 0.6, "amp": 95.0, "wave": 440.0,
		"sky_top": Color("14083a"), "sky_bot": Color("7a2a9a"), "hill1": Color("4a2a8a"), "hill2": Color("38206e"),
		"ground": Color("3a2a7a"), "top": Color("ff7ab8"), "deco": ["crystal", "alienplant", "crystal", "crater"],
		"features": ["bigramp", "hill", "boost", "ramp", "dip", "hoop", "bigramp", "bigramp", "tramp", "bigramp", "bumps", "ramp", "waves", "hill", "bigramp", "ramp", "tunnel", "ramp", "ramp", "bigramp", "mountain", "ramp", "bumps", "hill", "bumps"],
	},
]


func _ready() -> void:
	_build_bodies()
	load_game()
	_load_stickers()


func sticker_path(slot: int) -> String:
	return "user://stickers/%d.png" % slot


func _load_stickers() -> void:
	stickers.resize(STICKER_SLOTS)
	for i in STICKER_SLOTS:
		if FileAccess.file_exists(sticker_path(i)):
			var img := Image.load_from_file(sticker_path(i))
			if img and img.get_width() == STICKER_SIZE and img.get_height() == STICKER_SIZE:
				img.convert(Image.FORMAT_RGBA8)
				stickers[i] = img


func save_sticker(slot: int, img: Image) -> void:
	stickers[slot] = img
	DirAccess.make_dir_recursive_absolute("user://stickers")
	img.save_png(sticker_path(slot))


func _build_bodies() -> void:
	var dome := PackedVector2Array()
	for i in 25:
		var a := PI + PI * i / 24.0
		dome.append(Vector2(200 + 186 * cos(a), 160 + 132 * sin(a)))
	var dome_win := PackedVector2Array()
	for i in 17:
		var a := PI + PI * i / 16.0
		dome_win.append(Vector2(205 + 92 * cos(a), 104 + 58 * sin(a)))
	bodies = [
		{
			"cost": 0,
			"poly": PackedVector2Array([Vector2(8, 160), Vector2(14, 106), Vector2(65, 92), Vector2(125, 30), Vector2(230, 34), Vector2(275, 90), Vector2(350, 98), Vector2(390, 118), Vector2(386, 160)]),
			"window": PackedVector2Array([Vector2(90, 92), Vector2(132, 43), Vector2(218, 46), Vector2(252, 92)]),
			"face": Vector2(172, 70), "roof": Vector2(178, 30), "rear": Vector2(40, 96), "front": Vector2(392, 140), "tail": Vector2(10, 148),
		},
		{"cost": 0, "poly": dome, "window": dome_win, "face": Vector2(205, 80), "roof": Vector2(200, 28), "rear": Vector2(44, 104), "front": Vector2(386, 142), "tail": Vector2(14, 148)},
		{
			"cost": 15,
			"poly": PackedVector2Array([Vector2(12, 160), Vector2(12, 96), Vector2(150, 96), Vector2(150, 28), Vector2(262, 28), Vector2(302, 88), Vector2(382, 98), Vector2(390, 160)]),
			"window": PackedVector2Array([Vector2(166, 90), Vector2(166, 44), Vector2(254, 44), Vector2(284, 90)]),
			"face": Vector2(222, 68), "roof": Vector2(206, 28), "rear": Vector2(34, 96), "front": Vector2(390, 140), "tail": Vector2(12, 148),
		},
		{
			"cost": 25,
			"poly": PackedVector2Array([Vector2(10, 160), Vector2(22, 118), Vector2(50, 100), Vector2(62, 72), Vector2(84, 82), Vector2(104, 46), Vector2(128, 62), Vector2(152, 24), Vector2(178, 46), Vector2(206, 14), Vector2(232, 44), Vector2(258, 26), Vector2(280, 56), Vector2(304, 50), Vector2(322, 84), Vector2(350, 92), Vector2(388, 118), Vector2(392, 160)]),
			"window": PackedVector2Array([Vector2(168, 104), Vector2(180, 64), Vector2(264, 62), Vector2(292, 104)]),
			"face": Vector2(230, 84), "roof": Vector2(206, 16), "rear": Vector2(34, 112), "front": Vector2(392, 142), "tail": Vector2(10, 148),
		},
		{  # monster truck: tall body on giant wheels
			"cost": 20, "wheel_r": 60.0, "wheel_y": 140.0, "wheel_x": [84.0, 316.0],
			"poly": PackedVector2Array([Vector2(26, 120), Vector2(26, 60), Vector2(148, 60), Vector2(160, 4), Vector2(274, 4), Vector2(306, 58), Vector2(374, 66), Vector2(378, 120)]),
			"window": PackedVector2Array([Vector2(172, 56), Vector2(180, 14), Vector2(266, 14), Vector2(292, 56)]),
			"face": Vector2(228, 38), "roof": Vector2(217, 4), "rear": Vector2(44, 60), "front": Vector2(378, 100), "tail": Vector2(26, 108),
		},
		# race car, bus, rocket car, shark car, long car
		{
			"cost": 10,
			"poly": PackedVector2Array([Vector2(8, 160), Vector2(8, 70), Vector2(40, 70), Vector2(40, 112), Vector2(120, 104), Vector2(170, 60), Vector2(250, 58), Vector2(300, 104), Vector2(392, 128), Vector2(392, 160)]),
			"window": PackedVector2Array([Vector2(176, 100), Vector2(196, 70), Vector2(246, 68), Vector2(282, 100)]),
			"face": Vector2(226, 80), "roof": Vector2(215, 58), "rear": Vector2(24, 70), "front": Vector2(392, 145), "tail": Vector2(8, 140),
		},
		{
			"cost": 10,
			"poly": PackedVector2Array([Vector2(14, 160), Vector2(14, 24), Vector2(330, 24), Vector2(380, 70), Vector2(388, 160)]),
			"window": PackedVector2Array([Vector2(150, 96), Vector2(150, 42), Vector2(318, 42), Vector2(356, 96)]),
			"seats": [Vector2(236, 70), Vector2(176, 70)],
			"face": Vector2(296, 70), "roof": Vector2(180, 24), "rear": Vector2(34, 24), "front": Vector2(388, 140), "tail": Vector2(14, 148),
		},
		{
			"cost": 20,
			"poly": PackedVector2Array([Vector2(10, 160), Vector2(30, 110), Vector2(10, 70), Vector2(70, 84), Vector2(140, 50), Vector2(250, 50), Vector2(330, 90), Vector2(396, 140), Vector2(380, 160)]),
			"window": PackedVector2Array([Vector2(160, 100), Vector2(176, 64), Vector2(244, 64), Vector2(286, 100)]),
			"face": Vector2(226, 82), "roof": Vector2(195, 50), "rear": Vector2(44, 80), "front": Vector2(394, 146), "tail": Vector2(14, 140),
		},
		{
			"cost": 25,
			"poly": PackedVector2Array([Vector2(12, 160), Vector2(4, 90), Vector2(40, 112), Vector2(120, 92), Vector2(170, 70), Vector2(196, 14), Vector2(226, 66), Vector2(300, 80), Vector2(392, 128), Vector2(384, 160)]),
			"window": PackedVector2Array([Vector2(214, 112), Vector2(222, 78), Vector2(298, 88), Vector2(336, 116)]),
			"face": Vector2(272, 98), "roof": Vector2(262, 74), "rear": Vector2(34, 106), "front": Vector2(392, 146), "tail": Vector2(10, 145),
		},
		{
			"cost": 15,
			"poly": PackedVector2Array([Vector2(6, 160), Vector2(6, 104), Vector2(60, 92), Vector2(110, 50), Vector2(300, 50), Vector2(340, 96), Vector2(394, 106), Vector2(394, 160)]),
			"window": PackedVector2Array([Vector2(124, 92), Vector2(144, 60), Vector2(292, 60), Vector2(320, 92)]),
			"seats": [Vector2(214, 76), Vector2(162, 76)],
			"face": Vector2(268, 76), "roof": Vector2(205, 50), "rear": Vector2(30, 98), "front": Vector2(394, 140), "tail": Vector2(6, 148),
		},
	]


## The recipe for the track about to be raced.
func recipe() -> Dictionary:
	if track_index < 100:
		return tracks[track_index]
	var c: Dictionary = custom(track_index - 100)
	var r: Dictionary = tracks[int(c.world)].duplicate()
	r.pieces = c.pieces
	r.amp = 14.0
	r.seed = 900 + track_index
	r.gravity = MODES[int(c.mode)].gravity
	r.boost = MODES[int(c.mode)].boost
	return r


func custom(slot: int) -> Dictionary:
	while custom_tracks.size() < CUSTOM_SLOTS:
		custom_tracks.append({"pieces": [], "world": custom_tracks.size() % tracks.size(), "mode": 0})
	return custom_tracks[slot]


func goto(screen: String) -> void:
	cursor_enabled = true
	back_button = null
	main.show_screen.call_deferred(SCREENS[screen])


# ---- stars and unlocks ----

func is_unlocked(kind: String, index: int) -> bool:
	return cost_of(kind, index) == 0 or unlocked.has("%s:%d" % [kind, index])


func cost_of(kind: String, index: int) -> int:
	match kind:
		"body":
			return bodies[index].cost
		"wheel":
			return wheels[index].cost
		"driver":
			return drivers[index].cost
		"extra":
			return extras[index].cost
		"pattern":
			return PATTERN_COSTS[index]
	return 0


## One tile of pattern paint `index` (it repeats without seams).
func pattern_image(index: int) -> Image:
	if not pattern_images.has(index):
		var tex: Texture2D = load("res://patterns/%s.png" % PATTERNS[index])
		var img := tex.get_image()
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		pattern_images[index] = img
	return pattern_images[index]


func try_buy(kind: String, index: int) -> bool:
	var c := cost_of(kind, index)
	if stars < c:
		Sfx.play("no")
		return false
	stars -= c
	unlocked["%s:%d" % [kind, index]] = true
	Sfx.play("buy")
	save_game()
	return true


# ---- cars ----

func car() -> CarDesign:
	if cars.is_empty():
		cars.append(CarDesign.new())
		current = 0
	current = clampi(current, 0, cars.size() - 1)
	return cars[current]


func new_car() -> CarDesign:
	cars.append(CarDesign.new())
	current = cars.size() - 1
	return cars[current]


func p2_car() -> CarDesign:
	for c in cars:
		if c.id == p2_id:
			return c
	return CarDesign.make_default(Color("ff8a2a"), 1)


func delete_car(index: int) -> void:
	var c := cars[index]
	for path in [c.paint_path(), c.fx_path(), c.side_path("left"), c.side_path("top"), c.side_path("left_fx"), c.side_path("top_fx")]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	cars.remove_at(index)
	if current >= index and current > 0:
		current -= 1
	save_game()


# ---- saving ----

func save_game() -> void:
	var list := []
	for c in cars:
		list.append(c.to_dict())
	var data := {"stars": stars, "unlocked": unlocked.keys(), "cars": list, "current": current, "p2": p2_id, "custom": custom_tracks}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if not parsed is Dictionary:
		return
	stars = int(parsed.get("stars", 0))
	for k in parsed.get("unlocked", []):
		unlocked[str(k)] = true
	for d in parsed.get("cars", []):
		if d is Dictionary:
			cars.append(CarDesign.from_dict(d))
	current = int(parsed.get("current", 0))
	p2_id = str(parsed.get("p2", ""))
	for c in parsed.get("custom", []):
		if c is Dictionary and c.get("pieces") is Array:
			var pieces: Array = []
			for piece in c.pieces:
				if str(piece) in Track.PIECES:
					pieces.append(str(piece))
			custom_tracks.append({"pieces": pieces, "world": clampi(int(c.get("world", 0)), 0, tracks.size() - 1), "mode": clampi(int(c.get("mode", 0)), 0, MODES.size() - 1)})


# ---- small shared UI bits ----

func star_counter() -> Control:
	var c := StarCounter.new()
	c.size = Vector2(190, 70)
	return c


class StarCounter extends Control:
	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0, 0, 0, 0.35)
		sb.set_corner_radius_all(35)
		draw_style_box(sb, Rect2(Vector2.ZERO, size))
		Draw.star(self, Vector2(40, 35), 24)
		draw_string(ThemeDB.fallback_font, Vector2(78, 50), str(Game.stars), HORIZONTAL_ALIGNMENT_LEFT, -1, 42, Color.WHITE)
