extends Node2D
## Gold, heart or an item lying on the floor. Pulled toward the player when close.

var level: Node
var kind := "gold"       # gold, heart, item
var value := 1
var item_id := ""
var spr: Sprite2D
var _t := 0.0
var _ready_time := 0.4


func setup(k: String, v: int, lvl: Node, id := "") -> void:
	kind = k
	value = v
	level = lvl
	item_id = id
	spr = Sprite2D.new()
	match kind:
		"heart":
			spr.texture = PixelFont.heart_texture()
		"item":
			spr.texture = ItemDB.icon(id)
			var rar: int = ItemDB.get_item(id).get("rarity", 0)
			if rar >= 2:
				var l := SpriteLib.make_light(ItemDB.RARITY_COLORS[rar], 22, 0.7)
				add_child(l)
		_:
			spr.texture = SpriteLib.prop("gold_l" if v >= 8 else ("gold_m" if v >= 4 else "gold_s"))
	spr.offset = Vector2(0, -5)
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
	if kind == "heart" and Game.hp >= Game.max_hp:
		return
	var d := global_position.distance_to(p.global_position)
	if d < 36.0:
		global_position = global_position.move_toward(p.global_position, (150.0 + (36.0 - d) * 6.0) * delta)
	if d < 6.0:
		_collect(p)


func _collect(p: Node2D) -> void:
	match kind:
		"gold":
			Game.add_gold(value)
			Audio.play("coin")
			level.float_text(global_position + Vector2(0, -12), "+%dG" % value, Color("ffd55a"))
		"heart":
			p.heal(value)
			Audio.play("potion")
			level.float_text(global_position + Vector2(0, -12), "+%d HP" % value, Color("ff8090"))
		"item":
			Game.add_item(item_id, value)
			Audio.play("key" if ItemDB.get_item(item_id).cat == "key" else "pickup")
			var it := ItemDB.get_item(item_id)
			level.float_text(global_position + Vector2(0, -12), it.name, ItemDB.RARITY_COLORS[it.rarity])
			if it.cat == "key":
				level.on_key_collected(item_id)
	level.hud.queue_redraw()
	queue_free()
