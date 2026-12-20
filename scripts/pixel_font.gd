class_name PixelFont
extends RefCounted
## Tiny built-in 3x5 pixel font, drawn with rectangles so text is always crisp
## and matches the pixel art (no blurry system fonts).

const FONT_PATH := "res://fonts/tiny5.ttf"
const BASE := 8          # Tiny5 is drawn on an 8 px grid; sizes stay multiples of it
const CAP := 5           # cap height at BASE, used to place text by its top edge

static var _font: FontFile


static func font() -> FontFile:
	if _font == null:
		_font = load(FONT_PATH)
		_font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		_font.hinting = TextServer.HINTING_NONE
		_font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
		_font.generate_mipmaps = false
	return _font


static func width(text: String, scale := 1) -> int:
	if text.is_empty():
		return 0
	return int(font().get_string_size(text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, BASE * scale).x)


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
