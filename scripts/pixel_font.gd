class_name PixelFont
extends RefCounted
## Tiny built-in 3x5 pixel font, drawn with rectangles so text is always crisp
## and matches the pixel art (no blurry system fonts).

const GLYPHS := {
	"A": ".#.#.#####.##.#",
	"B": "##.#.###.#.###.",
	"C": ".###..#..#...##",
	"D": "##.#.##.##.###.",
	"E": "####..##.#..###",
	"F": "####..##.#..#..",
	"G": ".###..#.##.#.##",
	"H": "#.##.#####.##.#",
	"I": "###.#..#..#.###",
	"J": "..#..#..##.#.#.",
	"K": "#.##.###.#.##.#",
	"L": "#..#..#..#..###",
	"M": "#.########.##.#",
	"N": "##.#.##.##.##.#",
	"O": ".#.#.##.##.#.#.",
	"P": "##.#.###.#..#..",
	"Q": ".#.#.##.###..##",
	"R": "##.#.###.#.##.#",
	"S": ".###...#...###.",
	"T": "###.#..#..#..#.",
	"U": "#.##.##.##.####",
	"V": "#.##.##.##.#.#.",
	"W": "#.##.########.#",
	"X": "#.##.#.#.#.##.#",
	"Y": "#.##.#.#..#..#.",
	"Z": "###..#.#.#..###",
	"0": "####.##.##.####",
	"1": ".#.##..#..#.###",
	"2": "##...#.#.#..###",
	"3": "##...#.#...###.",
	"4": "#.##.####..#..#",
	"5": "####..##...###.",
	"6": ".###..####.####",
	"7": "###..#.#..#..#.",
	"8": "####.#####.####",
	"9": "####.####..###.",
	" ": "...............",
	".": ".............#.",
	":": "....#.....#....",
	"-": "......###......",
	"!": ".#..#..#.....#.",
	"/": "..#..#.#.#..#..",
	"<": "..#.#.#...#...#",
	">": "#...#...#.#.#..",
	"+": "....#.###.#....",
	"?": "##...#.#.....#.",
	"'": ".#..#..........",
	"*": "...#.#.#.#.#...",
	"%": "#.#..#.#.#..#.#",
}


static func _rows(ch: String) -> String:
	return GLYPHS.get(ch, GLYPHS["?"])


static func width(text: String, scale := 1) -> int:
	if text.is_empty():
		return 0
	return (text.length() * 4 - 1) * scale


## Draws text with its top-left at pos. shadow draws a 1-step dark copy below.
static func draw(ci: CanvasItem, text: String, pos: Vector2, scale := 1, color := Color.WHITE, shadow := true) -> void:
	text = text.to_upper()
	if shadow:
		_draw_raw(ci, text, pos + Vector2(0, scale), scale, Color(0.06, 0.05, 0.1, color.a))
	_draw_raw(ci, text, pos, scale, color)


static func draw_centered(ci: CanvasItem, text: String, center_x: float, y: float, scale := 1, color := Color.WHITE, shadow := true) -> void:
	draw(ci, text, Vector2(roundf(center_x - width(text, scale) / 2.0), y), scale, color, shadow)


static func _draw_raw(ci: CanvasItem, text: String, pos: Vector2, scale: int, color: Color) -> void:
	var x := pos.x
	for ch in text:
		var g := _rows(ch)
		for i in 15:
			if g[i] == "#":
				ci.draw_rect(Rect2(x + (i % 3) * scale, pos.y + int(i / 3) * scale, scale, scale), color)
		x += 4 * scale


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
