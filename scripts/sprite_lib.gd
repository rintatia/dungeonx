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


static func prop(name: String) -> AtlasTexture:
	return region(OBJECTS, PROP[name])


static func _add_sheet(frames: SpriteFrames, anim: String, path: String, dirs: Array, fps: float, loop: bool) -> void:
	var t := tex(path)
	var count := int(t.get_width() / FRAME)
	for row in dirs.size():
		var name := "%s_%s" % [anim, dirs[row]]
		frames.add_animation(name)
		frames.set_animation_speed(name, fps)
		frames.set_animation_loop(name, loop)
		for i in count:
			var at := AtlasTexture.new()
			at.atlas = t
			at.region = Rect2(i * FRAME, row * FRAME, FRAME, FRAME)
			frames.add_frame(name, at)


static func hero_frames(hero: String) -> SpriteFrames:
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


static func slime_frames(kind: int) -> SpriteFrames:
	var key := "slime_%d" % kind
	if _cache.has(key):
		return _cache[key]
	var f := SpriteFrames.new()
	f.remove_animation("default")
	var base := "res://assets/enemies/slime%d/" % kind
	_add_sheet(f, "idle", base + "idle.png", SLIME_DIRS, 8, true)
	_add_sheet(f, "walk", base + "walk.png", SLIME_DIRS, 10, true)
	_add_sheet(f, "run", base + "run.png", SLIME_DIRS, 12, true)
	_add_sheet(f, "attack", base + "attack.png", SLIME_DIRS, 16, false)
	_add_sheet(f, "hurt", base + "hurt.png", SLIME_DIRS, 14, false)
	_add_sheet(f, "death", base + "death.png", SLIME_DIRS, 14, false)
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

## White hit-flash material. Set "flash" between 0 and 1.
static func flash_material() -> ShaderMaterial:
	if _flash_shader == null:
		_flash_shader = Shader.new()
		_flash_shader.code = """
shader_type canvas_item;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	COLOR = vec4(mix(c.rgb, vec3(1.0), flash), c.a);
}
"""
	var m := ShaderMaterial.new()
	m.shader = _flash_shader
	return m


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
