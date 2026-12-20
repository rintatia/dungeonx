extends StaticBody2D
## Treasure chest. Open with the interact key (or a sword hit).

var level: Node
var opened := false
var spr: AnimatedSprite2D
var light: PointLight2D


func setup(lvl: Node) -> void:
	level = lvl
	add_to_group("chest")
	add_to_group("breakable")
	collision_layer = 1
	collision_mask = 0
	spr = AnimatedSprite2D.new()
	spr.sprite_frames = SpriteLib.chest_frames()
	spr.offset = Vector2(0, -6)
	spr.frame = 0
	add_child(spr)
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(16, 8)
	col.shape = shape
	col.position = Vector2(0, -4)
	add_child(col)
	light = SpriteLib.make_light(Color(1.0, 0.85, 0.4), 28, 0.5)
	light.position = Vector2(0, -8)
	add_child(light)
	var t := create_tween().set_loops()
	t.tween_property(light, "energy", 0.15, 0.9)
	t.tween_property(light, "energy", 0.5, 0.9)


func take_hit(_amount: int, _from: Vector2) -> void:
	open()


func open() -> void:
	if opened:
		return
	opened = true
	remove_from_group("chest")
	remove_from_group("breakable")
	spr.play("default")
	var amount := randi_range(6, 12) + Game.floor_num * 2
	level.spawn_gold(global_position + Vector2(0, 6), amount)
	if randf() < 0.45:
		level.spawn_heart(global_position + Vector2(0, 8))
	level.toast("+%d GOLD" % amount)
	var t := create_tween()
	t.tween_property(light, "energy", 1.4, 0.15)
	t.tween_property(light, "energy", 0.0, 1.0)
