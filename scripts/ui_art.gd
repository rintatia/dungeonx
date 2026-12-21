class_name UIArt
extends RefCounted
## Small pixel art for the HUD and buttons (sword, boot, hand, gear...), a 3x5
## micro font for badges and counters, and framed plates.

const PAL := {
	"k": Color("140e18"), "w": Color("f4f0e6"), "s": Color("a6b2c8"), "d": Color("66708a"),
	"g": Color("e8b44a"), "G": Color("a8741e"), "b": Color("8a5a36"), "B": Color("5a3a24"),
	"h": Color("f0d2b4"), "H": Color("c89a7c"), "r": Color("e8475a"), "R": Color("8e1e32"),
	"c": Color("6fd0f4"), "C": Color("2a7cb4"), "y": Color("ffe08a"),
}

const ICONS := {
	"sword": [
		".............kkk",
		"............kwwk",
		"...........kwssk",
		"..........kwssk.",
		".........kwssk..",
		"........kwssk...",
		".......kwssk....",
		"..kk..kwssk.....",
		"..kgkkwssk......",
		"...kgwssk.......",
		"...kGgsk........",
		"..kbkGgGk.......",
		".kbBk.kGgk......",
		"kyBk...kkk......",
		"kyyk............",
		".kk.............",
	],
	"boot": [
		"................",
		"....kkkkkk......",
		"....kbbbbk......",
		"....kbBbbk......",
		"....kbbbbk......",
		"....kbBbbk......",
		"....kbbbbk......",
		"...kbbbbbbk.....",
		"...kbbbbbbbkk...",
		"...kbbbbbbbbbk..",
		"...kBBBbbbbbbk..",
		"...kBBBBBBBBBk..",
		"...kkkkkkkkkkk..",
		"..k.k.k.........",
		"................",
		"................",
	],
	"hand": [
		"................",
		"......kk.kk.....",
		".....khhkhhk....",
		".....khhkhhkkk..",
		".....khhkhhkhhk.",
		"..kk.khhkhhkhhk.",
		".khhkkhhhhhhhhk.",
		".khhhkhhhhhhhhk.",
		"..khhhhhhhhhhhk.",
		"..kHhhhhhhhhhk..",
		"...kHhhhhhhhhk..",
		"....kHHhhhhhk...",
		".....kHHHHHk....",
		".....kkkkkkk....",
		"................",
		"................",
	],
	"gear": [
		"................",
		".......kk.......",
		"....kk.kdk.kk...",
		"....kskksskksk..",
		".....kssssssk...",
		"..kkksskkkssskk.",
		"..ksssk...ksssk.",
		"...kssk...ksk...",
		"..ksssk...ksssk.",
		"..kkssskkkssskk.",
		".....kssssssk...",
		"....ksskkssksk..",
		"....kk.kdk.kk...",
		".......kk.......",
		"................",
		"................",
	],
	"hero": [
		"................",
		".....kkkkkk.....",
		"....kssssssk....",
		"...kswwssssdk...",
		"...kswsssssdk...",
		"..kkkkkkkkkkkk..",
		"..kgkkdkkdkkgk..",
		"...kskkdkkdksk..",
		"...kssksddsdsk..",
		"...kssssssssdk..",
		"....kssssssdk...",
		"....kkdssdskk...",
		".....kkddkkk....",
		"......kkkk......",
		"................",
		"................",
	],
	"pause": [
		"................",
		"................",
		"...kkkk..kkkk...",
		"...kwwk..kwwk...",
		"...kwsk..kwsk...",
		"...kwsk..kwsk...",
		"...kwsk..kwsk...",
		"...kwsk..kwsk...",
		"...kwsk..kwsk...",
		"...kwsk..kwsk...",
		"...kwsk..kwsk...",
		"...kwsk..kwsk...",
		"...kssk..kssk...",
		"...kkkk..kkkk...",
		"................",
		"................",
	],
	"play": [
		"................",
		"....kk..........",
		"....kwkk........",
		"....kwwwkk......",
		"....kwwwwwkk....",
		"....kwwwwwwwkk..",
		"....kwwwwwwwwwk.",
		"....kwwwwwwwwwk.",
		"....kwwwwwwwwwk.",
		"....kwwwwwwwwsk.",
		"....kwwwwwwskk..",
		"....kwwwwskk....",
		"....kwwskk......",
		"....kskk........",
		"....kk..........",
		"................",
	],
	"heart": [
		".kk.kk.",
		"krrkrrk",
		"krRrrrk",
		"kRrrrRk",
		".kRrRk.",
		"..kRk..",
		"...k...",
	],
	"star": [
		"...k...",
		"..kck..",
		"kkkcckk",
		"kcccCCk",
		".kcCCk.",
		"kCCkCCk",
		"kk...kk",
	],
}

static var _tex := {}


static func icon(name: String) -> ImageTexture:
	if _tex.has(name):
		return _tex[name]
	var rows: Array = ICONS[name]
	var img := Image.create(rows[0].length(), rows.size(), false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			if PAL.has(row[x]):
				img.set_pixel(x, y, PAL[row[x]])
	_tex[name] = ImageTexture.create_from_image(img)
	return _tex[name]


static var _white := {}


## The icon as a clean white silhouette (outline turns into a soft dark edge),
## for the touch buttons.
static func icon_white(name: String) -> ImageTexture:
	if _white.has(name):
		return _white[name]
	var rows: Array = ICONS[name]
	var img := Image.create(rows[0].length(), rows.size(), false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			var ch := row[x]
			if ch == "k":
				img.set_pixel(x, y, Color(0, 0, 0, 0.45))
			elif PAL.has(ch):
				var l: float = PAL[ch].get_luminance()
				var v := 0.78 + 0.22 * clampf(l * 1.6, 0.0, 1.0)
				img.set_pixel(x, y, Color(v, v, v, 1.0))
	_white[name] = ImageTexture.create_from_image(img)
	return _white[name]


## Flat mobile-style touch button: dark glass disc, thin light ring.
static func glass_button(ci: CanvasItem, c: Vector2, r: float, pressed := false, accent := Color(1, 1, 1)) -> void:
	ci.draw_circle(c, r, Color(0.02, 0.02, 0.05, 0.5 if pressed else 0.36))
	if pressed:
		ci.draw_circle(c, r - 2, Color(accent, 0.18))
	ci.draw_arc(c, r - 1, 0, TAU, 48, Color(accent, 0.7 if pressed else 0.32), 2.0)
	ci.draw_arc(c, r - 4, PI * 1.15, PI * 1.85, 24, Color(1, 1, 1, 0.08), 2.0)


# ---------------------------------------------------------------- 3x5 font

const TINY := {
	"0": "###,#.#,#.#,#.#,###", "1": ".#.,##.,.#.,.#.,###", "2": "##.,..#,.#.,#..,###", "3": "##.,..#,.#.,..#,##.",
	"4": "#.#,#.#,###,..#,..#", "5": "###,#..,##.,..#,##.", "6": ".##,#..,###,#.#,###", "7": "###,..#,.#.,.#.,.#.",
	"8": "###,#.#,###,#.#,###", "9": "###,#.#,###,..#,##.", "A": ".#.,#.#,###,#.#,#.#", "B": "##.,#.#,##.,#.#,##.",
	"C": ".##,#..,#..,#..,.##", "D": "##.,#.#,#.#,#.#,##.", "E": "###,#..,##.,#..,###", "F": "###,#..,##.,#..,#..",
	"G": ".##,#..,#.#,#.#,.##", "H": "#.#,#.#,###,#.#,#.#", "I": "###,.#.,.#.,.#.,###", "J": "..#,..#,..#,#.#,.#.",
	"K": "#.#,#.#,##.,#.#,#.#", "L": "#..,#..,#..,#..,###", "M": "#.#,###,###,#.#,#.#", "N": "##.,#.#,#.#,#.#,#.#",
	"O": ".#.,#.#,#.#,#.#,.#.", "P": "##.,#.#,##.,#..,#..", "Q": ".#.,#.#,#.#,##.,.##", "R": "##.,#.#,##.,#.#,#.#",
	"S": ".##,#..,.#.,..#,##.", "T": "###,.#.,.#.,.#.,.#.", "U": "#.#,#.#,#.#,#.#,###", "V": "#.#,#.#,#.#,#.#,.#.",
	"W": "#.#,#.#,###,###,#.#", "X": "#.#,#.#,.#.,#.#,#.#", "Y": "#.#,#.#,.#.,.#.,.#.", "Z": "###,..#,.#.,#..,###",
	"/": "..#,..#,.#.,#..,#..", "+": "...,.#.,###,.#.,...", "-": "...,...,###,...,...", ".": "...,...,...,...,.#.",
	"%": "#.#,..#,.#.,#..,#.#", ",": "...,...,...,.#.,#..", "(": ".#.,#..,#..,#..,.#.", ")": ".#.,..#,..#,..#,.#.", "=": "...,###,...,###,...", "?": "##.,..#,.#.,...,.#.", "<": "..#,.#.,#..,.#.,..#", ">": "#..,.#.,..#,.#.,#..", ":": "...,.#.,...,.#.,...", "'": ".#.,.#.,...,...,...", "!": ".#.,.#.,.#.,...,.#.",
}


static func tiny_width(text: String) -> int:
	var w := 0
	for ch in text.to_upper():
		w += 2 if ch == " " else 4
	return maxi(0, w - 1)


## 3x5 text with its top-left at pos; shadow draws a dark copy 1 px below.
static func tiny(ci: CanvasItem, text: String, pos: Vector2, color: Color, shadow := true) -> void:
	var x := roundf(pos.x)
	var y := roundf(pos.y)
	for ch in text.to_upper():
		if ch == " ":
			x += 2
			continue
		var rows: PackedStringArray = TINY.get(ch, "###,#.#,#.#,#.#,###").split(",")
		for r in 5:
			for c in 3:
				if rows[r][c] == "#":
					if shadow:
						ci.draw_rect(Rect2(x + c, y + r + 1, 1, 1), Color(0.03, 0.02, 0.06, color.a))
					ci.draw_rect(Rect2(x + c, y + r, 1, 1), color)
		x += 4


static func tiny_centered(ci: CanvasItem, text: String, cx: float, y: float, color: Color, shadow := true) -> void:
	tiny(ci, text, Vector2(roundf(cx - tiny_width(text) / 2.0), y), color, shadow)


# ---------------------------------------------------------------- plates

## Dark plate with a 1 px outline, a lit top edge and clipped corners.
static func plate(ci: CanvasItem, r: Rect2, fill := Color(0.09, 0.07, 0.13, 0.82), edge := Color("3e3558")) -> void:
	var o := Color("0a0810")
	ci.draw_rect(Rect2(r.position.x + 1, r.position.y, r.size.x - 2, r.size.y), o)
	ci.draw_rect(Rect2(r.position.x, r.position.y + 1, r.size.x, r.size.y - 2), o)
	var i := r.grow(-1)
	ci.draw_rect(i, fill)
	ci.draw_rect(Rect2(i.position.x, i.position.y, i.size.x, 1), edge)
	ci.draw_rect(Rect2(i.position.x, i.end.y - 1, i.size.x, 1), Color(0, 0, 0, 0.35))


## Recessed slot: dark inside, shadow on top, light lip at the bottom.
static func socket(ci: CanvasItem, r: Rect2, fill := Color(0.04, 0.03, 0.07, 0.9)) -> void:
	ci.draw_rect(r, Color("07050b"))
	ci.draw_rect(r.grow(-1), fill)
	ci.draw_rect(Rect2(r.position.x + 1, r.position.y + 1, r.size.x - 2, 1), Color(0, 0, 0, 0.6))
	ci.draw_rect(Rect2(r.position.x + 1, r.end.y - 1, r.size.x - 2, 1), Color(1, 1, 1, 0.08))


## Round touch button: drop shadow, metal ring, dark lens with a top-left shine.
static func round_button(ci: CanvasItem, c: Vector2, r: float, ring: Color, pressed := false, alpha := 0.85) -> void:
	var o := Vector2(0, 0 if pressed else 2)
	ci.draw_circle(c + Vector2(0, 3), r + 1, Color(0, 0, 0, 0.35 * alpha))
	ci.draw_circle(c + o * 0.5, r + 1, Color(0.04, 0.03, 0.06, alpha))
	ci.draw_circle(c + o * 0.5, r, Color(ring.darkened(0.45), alpha))
	ci.draw_arc(c + o * 0.5, r - 1, PI * 1.05, PI * 1.95, 24, Color(ring.lightened(0.25), alpha), 1.0)
	ci.draw_circle(c + o * 0.5, r - 2, Color(ring, alpha))
	var fill := Color(0.16, 0.12, 0.2) if not pressed else Color(0.42, 0.28, 0.14)
	ci.draw_circle(c + o * 0.5, r - 4, Color(0.05, 0.04, 0.08, alpha))
	ci.draw_circle(c + o * 0.5 + Vector2(0, 1), r - 5, Color(fill, alpha))
	ci.draw_arc(c + o * 0.5, r - 7, PI * 1.1, PI * 1.6, 16, Color(1, 1, 1, 0.12 * alpha), 2.0)


## Bar with a dark frame, a lit top row and a shaded bottom row.
static func bar(ci: CanvasItem, r: Rect2, k: float, fill: Color, back := Color("1a1626")) -> void:
	ci.draw_rect(r.grow(1), Color("07050b"))
	ci.draw_rect(r, back)
	if k <= 0.0:
		return
	var w := maxf(1.0, roundf(r.size.x * clampf(k, 0.0, 1.0)))
	ci.draw_rect(Rect2(r.position, Vector2(w, r.size.y)), fill)
	ci.draw_rect(Rect2(r.position, Vector2(w, 1)), fill.lightened(0.4))
	if r.size.y > 3:
		ci.draw_rect(Rect2(r.position.x, r.end.y - 1, w, 1), fill.darkened(0.35))
