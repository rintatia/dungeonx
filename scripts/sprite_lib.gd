class_name SpriteLib
extends RefCounted
## Builds SpriteFrames from the CraftPix sheets (64x64 frames, one row per direction).

const FRAME := 64
const HERO_DIRS := ["down", "left", "right", "up"]
const SLIME_DIRS := ["down", "up", "left", "right"]
const OBJECTS := "res://assets/sprites/objects.png"

## Sprite regions inside objects.png (x, y, w, h).
const PROP := {
	"crate": Rect2(80, 64, 16, 24),
	"crate_big": Rect2(119, 69, 19, 27),
	"barrel": Rect2(96, 64, 16, 24),
	"pot_blue": Rect2(193, 64, 14, 19),
	"pot_blue_s": Rect2(210, 67, 11, 16),
	"pot_brown": Rect2(241, 64, 14, 19),
	"pot_brown_s": Rect2(258, 67, 11, 16),
	"gold_s": Rect2(307, 84, 10, 7),
	"gold_m": Rect2(243, 41, 10, 7),
	"gold_l": Rect2(225, 40, 15, 13),
	"stairs_down": Rect2(4, 69, 24, 24),
	"shield_a": Rect2(353, 69, 15, 15),
	"shield_b": Rect2(368, 64, 15, 15),
	"key": Rect2(50, 0, 12, 8),
}

static var _cache := {}


static func tex(path: String) -> Texture2D:
	if not _cache.has(path):
		_cache[path] = load(path)
	return _cache[path]


static func region(path: String, rect: Rect2) -> AtlasTexture:
	var at := AtlasTexture.new()
	at.atlas = tex(path)
	at.region = rect
	return at


static func region_tex(t: Texture2D, rect: Rect2) -> AtlasTexture:
	var at := AtlasTexture.new()
	at.atlas = t
	at.region = rect
	return at


static var _atlas_data := {}


static func atlas_data() -> Dictionary:
	if _atlas_data.is_empty():
		var f := FileAccess.open("res://assets/data/atlas.json", FileAccess.READ)
		_atlas_data = JSON.parse_string(f.get_as_text())
	return _atlas_data


static func prop(name: String) -> AtlasTexture:
	return region(OBJECTS, PROP[name])


static func _add_sheet(frames: SpriteFrames, anim: String, path: String, dirs: Array, fps: float, loop: bool, size := FRAME) -> void:
	var t := tex(path)
	var count := int(t.get_width() / size)
	for row in dirs.size():
		var name := "%s_%s" % [anim, dirs[row]]
		frames.add_animation(name)
		frames.set_animation_speed(name, fps)
		frames.set_animation_loop(name, loop)
		for i in count:
			var at := AtlasTexture.new()
			at.atlas = t
			at.region = Rect2(i * size, row * size, size, size)
			frames.add_frame(name, at)


static func hero_frames(hero: String, costume := "?") -> SpriteFrames:
	if costume == "?":
		costume = Game.costume
	if costume != "":
		hero = "%s_%s" % [hero, costume]
	var key := "hero_" + hero
	if _cache.has(key):
		return _cache[key]
	var f := SpriteFrames.new()
	f.remove_animation("default")
	var base := "res://assets/characters/%s/" % hero
	_add_sheet(f, "idle", base + "idle.png", HERO_DIRS, 8, true)
	_add_sheet(f, "walk", base + "walk.png", HERO_DIRS, 10, true)
	_add_sheet(f, "run", base + "run.png", HERO_DIRS, 13, true)
	_add_sheet(f, "attack", base + "attack.png", HERO_DIRS, 22, false)
	_add_sheet(f, "hurt", base + "hurt.png", HERO_DIRS, 14, false)
	_add_sheet(f, "death", base + "death.png", HERO_DIRS, 9, false)
	_cache[key] = f
	return f


## Town people: idle and walk only (unarmed bodies, see tools/costume.py).
static func npc_frames(look: String) -> SpriteFrames:
	var key := "npc_" + look
	if _cache.has(key):
		return _cache[key]
	var f := SpriteFrames.new()
	f.remove_animation("default")
	var base := "res://assets/characters/npc_%s/" % look
	_add_sheet(f, "idle", base + "idle.png", HERO_DIRS, 8, true)
	_add_sheet(f, "walk", base + "walk.png", HERO_DIRS, 9, true)
	_cache[key] = f
	return f


static func mob_frames(id: String) -> SpriteFrames:
	var key := "mob_" + id
	if _cache.has(key):
		return _cache[key]
	var f := SpriteFrames.new()
	f.remove_animation("default")
	var base := "res://assets/mobs/%s/" % id
	var fps := {"idle": 8, "walk": 10, "run": 12, "attack": 14, "hurt": 14, "death": 12}
	var size: int = int(MobDB.sheets()[id].get("size", FRAME))
	for a in fps:
		_add_sheet(f, a, base + a + ".png", SLIME_DIRS, fps[a], a in ["idle", "walk", "run"], size)
	_cache[key] = f
	return f


## Horizontal strip of equal frames -> one animation called "default".
static func strip(path: String, frame_w: int, frame_h: int, fps: float, loop := true) -> SpriteFrames:
	var key := "strip_" + path
	if _cache.has(key):
		return _cache[key]
	var t := tex(path)
	var f := SpriteFrames.new()
	f.set_animation_speed("default", fps)
	f.set_animation_loop("default", loop)
	for i in int(t.get_width() / frame_w):
		var at := AtlasTexture.new()
		at.atlas = t
		at.region = Rect2(i * frame_w, 0, frame_w, frame_h)
		f.add_frame("default", at)
	_cache[key] = f
	return f


static func chest_frames() -> SpriteFrames:
	if _cache.has("chest"):
		return _cache["chest"]
	var t := tex("res://assets/sprites/doors_chest.png")
	var f := SpriteFrames.new()
	f.set_animation_speed("default", 12)
	f.set_animation_loop("default", false)
	for i in 5:
		var at := AtlasTexture.new()
		at.atlas = t
		at.region = Rect2(i * 32, 128, 32, 32)
		f.add_frame("default", at)
	_cache["chest"] = f
	return f


static var _flash_shader: Shader

## Hit-flash + optional 1px outline (grade aura). Params: flash 0..1, outline colour.
static func flash_material(outline := Color(0, 0, 0, 0)) -> ShaderMaterial:
	if _flash_shader == null:
		_flash_shader = Shader.new()
		_flash_shader.code = """
shader_type canvas_item;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 outline : source_color = vec4(0.0);
void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	c.rgb = mix(c.rgb, vec3(1.0), flash);
	// grade aura: a 1 px glow line around the body only. The baked shadow is
	// 35% alpha, so it neither counts as body nor gets tinted itself.
	if (outline.a > 0.0 && c.a < 0.9) {
		vec2 px = TEXTURE_PIXEL_SIZE;
		float a = step(0.9, texture(TEXTURE, UV + vec2(px.x, 0.0)).a) + step(0.9, texture(TEXTURE, UV - vec2(px.x, 0.0)).a)
			+ step(0.9, texture(TEXTURE, UV + vec2(0.0, px.y)).a) + step(0.9, texture(TEXTURE, UV - vec2(0.0, px.y)).a);
		if (a > 0.5) {
			float pulse = 0.8 + 0.2 * sin(TIME * 4.0);
			c = mix(c, vec4(outline.rgb, 1.0), pulse);
		}
	}
	COLOR = c;
}
"""
	var m := ShaderMaterial.new()
	m.shader = _flash_shader
	m.set_shader_parameter("outline", outline)
	return m


static var _circles := {}

## Animated magic circle (ellipse seen in 3/4 view), drawn pixel by pixel so it
## matches the art without needing a sprite sheet. 16 frames, 56x34 each.
static func magic_circle(color: Color, locked := false) -> SpriteFrames:
	var key := "%s_%s" % [color.to_html(), locked]
	if _circles.has(key):
		return _circles[key]
	const W := 56
	const H := 34
	const N := 16
	var f := SpriteFrames.new()
	f.set_animation_speed("default", 10)
	f.set_animation_loop("default", true)
	var bright := color.lightened(0.45)
	var dim := color.darkened(0.35)
	var dark := Color(0.08, 0.06, 0.12, 1)
	if locked:
		bright = Color("ff8a8a")
		color = Color("d23a4a")
		dim = Color("6a1a24")
	var c := Vector2(W / 2.0, H / 2.0)
	for k in N:
		var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		var rot := TAU * k / N
		var plot := func(a: float, r: float, col: Color) -> void:
			var x := int(round(c.x + cos(a) * r))
			var y := int(round(c.y + sin(a) * r * 0.58))
			if x >= 0 and y >= 0 and x < W and y < H:
				img.set_pixel(x, y, col)
		# outer double ring
		for i in 220:
			var a := TAU * i / 220.0
			plot.call(a, 26.0, color)
			plot.call(a, 23.0, dim)
		# runes between the rings, turning
		for i in 12:
			var a := rot + TAU * i / 12.0
			plot.call(a, 24.5, bright)
			plot.call(a + 0.06, 24.5, bright if i % 2 == 0 else color)
		# inner ring
		for i in 140:
			plot.call(TAU * i / 140.0, 15.0, color)
		# hexagram, turning the other way
		for t in 2:
			for s in 3:
				var a0 := -rot * 0.5 + TAU * s / 3.0 + t * PI / 3.0
				var a1 := a0 + TAU / 3.0
				var p0 := Vector2(cos(a0), sin(a0)) * 15.0
				var p1 := Vector2(cos(a1), sin(a1)) * 15.0
				for j in 24:
					var p := p0.lerp(p1, j / 23.0)
					var x := int(round(c.x + p.x))
					var y := int(round(c.y + p.y * 0.58))
					if x >= 0 and y >= 0 and x < W and y < H:
						img.set_pixel(x, y, dim if not locked else color)
		# glowing core
		var pulse := 0.5 + 0.5 * sin(TAU * k / N)
		for dy in range(-2, 3):
			for dx in range(-3, 4):
				if abs(dx) + abs(dy) <= 3:
					img.set_pixel(int(c.x) + dx, int(c.y) + dy, bright.lerp(Color.WHITE, pulse * 0.5) if abs(dx) + abs(dy) <= 1 else color)
		if locked:  # a bar across: sealed
			for x in range(int(c.x) - 20, int(c.x) + 21):
				img.set_pixel(x, int(c.y), dark)
				img.set_pixel(x, int(c.y) + 1, bright if (x + k) % 6 < 3 else color)
		f.add_frame("default", ImageTexture.create_from_image(img))
	_circles[key] = f
	return f


static var _light_tex: Texture2D

## Soft round texture for PointLight2D (radius 128 px at texture_scale 1).
static func light_texture() -> Texture2D:
	if _light_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.45, Color(1, 1, 1, 0.55))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.width = 256
		gt.height = 256
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		_light_tex = gt
	return _light_tex


static func make_light(color: Color, radius_px: float, energy: float) -> PointLight2D:
	var l := PointLight2D.new()
	l.texture = light_texture()
	l.color = color
	l.energy = energy
	l.texture_scale = radius_px / 128.0
	return l
