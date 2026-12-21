class_name PixelFont
extends RefCounted
## Tiny built-in 3x5 pixel font, drawn with rectangles so text is always crisp
## and matches the pixel art (no blurry system fonts).

const FONT_PATH := "res://fonts/dungeon-5x7.ttf"
const FALLBACK_PATH := "res://fonts/departure-mono.ttf"
const TITLE_PATH := "res://fonts/jacquard-24.ttf"
const BASE := 8          # Dungeon 5x7 pixel grid (tools/make_font.py): sizes stay multiples of 8
const CAP := 7           # cap height at BASE; text is placed by the top of its capitals
const LINE := 10         # line step at scale 1

static var _font: FontFile
static var _title: FontFile


static func _pixel(path: String) -> FontFile:
	var f: FontFile = load(path)
	f.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	f.hinting = TextServer.HINTING_NONE
	f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	f.generate_mipmaps = false
	return f


static func font() -> FontFile:
	if _font == null:
		_font = _pixel(FONT_PATH)
		_font.fallbacks = [_pixel(FALLBACK_PATH)]
	return _font


static func title_font() -> FontFile:
	if _title == null:
		_title = _pixel(TITLE_PATH)
	return _title


## Blackletter title (Jacquard 24, sizes in multiples of 24) with outline and drop shadow.
static func draw_title(ci: CanvasItem, text: String, center_x: float, top: float, size: int, fill: Color, outline: Color, shadow: Color) -> void:
	var f := title_font()
	var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var px := size / 24
	var base := Vector2(roundf(center_x - w / 2.0), roundf(top + f.get_ascent(size)))
	ci.draw_string(f, base + Vector2(px * 2, px * 3), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, shadow)
	for o in [Vector2(-px, 0), Vector2(px, 0), Vector2(0, -px), Vector2(0, px), Vector2(-px, -px), Vector2(px, px), Vector2(-px, px), Vector2(px, -px)]:
		ci.draw_string(f, base + o, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline)
	ci.draw_string(f, base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, fill)


static func width(text: String, scale := 1) -> int:
	if text.is_empty():
		return 0
	# every glyph carries 1 px of spacing on its right: the last one is not ink
	return int(font().get_string_size(text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, BASE * scale).x) - scale


## Draws text with the top of its capitals at pos. shadow draws a dark copy 1 step below.
static func draw(ci: CanvasItem, text: String, pos: Vector2, scale := 1, color := Color.WHITE, shadow := true) -> void:
	text = text.to_upper()
	var base := Vector2(roundf(pos.x), roundf(pos.y) + CAP * scale)
	if shadow:
		ci.draw_string(font(), base + Vector2(0, scale), text, HORIZONTAL_ALIGNMENT_LEFT, -1, BASE * scale, Color(0.06, 0.05, 0.1, color.a))
	ci.draw_string(font(), base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, BASE * scale, color)


static func draw_centered(ci: CanvasItem, text: String, center_x: float, y: float, scale := 1, color := Color.WHITE, shadow := true) -> void:
	draw(ci, text, Vector2(roundf(center_x - width(text, scale) / 2.0), y), scale, color, shadow)


## Splits text into lines no wider than max_px.
static func wrap(text: String, max_px: float, scale := 1) -> Array[String]:
	var out: Array[String] = []
	var line := ""
	for w in text.split(" "):
		var test := w if line == "" else line + " " + w
		if line != "" and width(test, scale) > max_px:
			out.append(line)
			line = w
		else:
			line = test
	if line != "":
		out.append(line)
	return out


## 9x8 pixel heart. fill: 2 = full, 1 = half, 0 = empty.
const HEART := [
	".##...##.",
	"#22#.#22#",
	"#2222222#",
	"#2222222#",
	".#22222#.",
	"..#222#..",
	"...#2#...",
	"....#....",
]


static func draw_heart(ci: CanvasItem, pos: Vector2, fill: int) -> void:
	var full := Color("e8475a")
	var empty := Color("3a3550")
	var outline := Color("140f1e")
	for y in HEART.size():
		var row: String = HEART[y]
		for x in row.length():
			var c := row[x]
			if c == ".":
				continue
			var col := outline
			if c == "2":
				var lit := fill == 2 or (fill == 1 and x < 5)
				col = full if lit else empty
				if lit and y == 1 and (x == 1 or x == 2):
					col = Color("ff9aa6")
			ci.draw_rect(Rect2(pos.x + x, pos.y + y, 1, 1), col)


static func heart_texture() -> ImageTexture:
	var img := Image.create(9, 8, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in HEART.size():
		var row: String = HEART[y]
		for x in row.length():
			match row[x]:
				"#": img.set_pixel(x, y, Color("140f1e"))
				"2": img.set_pixel(x, y, Color("ff9aa6") if (y == 1 and x < 3) else Color("e8475a"))
	return ImageTexture.create_from_image(img)


## 16x16 leather satchel used for the bag button and the bag window.
const BAG := [
	"......####......",
	".....#4444#.....",
	"....#4#..#4#....",
	"....#4#..#4#....",
	"..############..",
	".#333333333333#.",
	".#322222222223#.",
	".#222222222222#.",
	".#2222#55#2222#.",
	".#222#5##5#222#.",
	".#2222#55#2222#.",
	".#222222222222#.",
	".#122222222221#.",
	".#111111111111#.",
	"..############..",
	"................",
]
static var _bag_tex: ImageTexture


static func bag_texture() -> ImageTexture:
	if _bag_tex == null:
		var pal := {"#": Color("140f1e"), "1": Color("4e3222"), "2": Color("7f5236"), "3": Color("a87347"), "4": Color("5e3e2a"), "5": Color("e8b44a")}
		var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		for y in BAG.size():
			var row: String = BAG[y]
			for x in mini(row.length(), 16):
				if pal.has(row[x]):
					img.set_pixel(x, y, pal[row[x]])
		_bag_tex = ImageTexture.create_from_image(img)
	return _bag_tex
