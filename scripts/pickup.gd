extends Node2D
## Gold or heart lying on the floor. Pulled toward the player when close.

var level: Node
var kind := "gold"       # gold, heart
var value := 1
var spr: Sprite2D
var _t := 0.0
var _ready_time := 0.35


func setup(k: String, v: int, lvl: Node) -> void:
	kind = k
	value = v
	level = lvl
	spr = Sprite2D.new()
	if kind == "heart":
		spr.texture = PixelFont.heart_texture()
	else:
		spr.texture = SpriteLib.prop("gold_l" if v >= 5 else ("gold_m" if v >= 3 else "gold_s"))
	spr.offset = Vector2(0, -4)
	add_child(spr)
	_t = randf() * TAU


func _process(delta: float) -> void:
	_t += delta
	_ready_time -= delta
	spr.position.y = roundf(sin(_t * 4.0) * 1.0)
	if _ready_time > 0.0:
		return
	var p: Node2D = level.player
	if p == null or not p.is_alive():
		return
	var d := global_position.distance_to(p.global_position)
	if kind == "heart" and Game.hp >= Game.max_hp:
		return
	if d < 34.0:
		global_position = global_position.move_toward(p.global_position, (140.0 + (34.0 - d) * 6.0) * delta)
	if d < 6.0:
		if kind == "gold":
			Game.gold += value
			level.float_text(global_position + Vector2(0, -12), "+%d" % value, Color("ffd55a"))
		else:
			p.heal(value)
			level.float_text(global_position + Vector2(0, -12), "+HP", Color("ff8090"))
		level.hud.queue_redraw()
		queue_free()
