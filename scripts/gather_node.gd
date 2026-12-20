extends StaticBody2D
## Crystal vein. Hit it with the sword to mine ores.

var level: Node
var ore := "ore_iron"
var hp := 3
var spr: Sprite2D


func setup(ore_id: String, lvl: Node) -> void:
	ore = ore_id
	level = lvl
	add_to_group("breakable")
	collision_layer = 1
	collision_mask = 0
	var r: Array = SpriteLib.atlas_data().nodes[ore]
	spr = Sprite2D.new()
	spr.texture = SpriteLib.region("res://assets/sprites/nodes.png", Rect2(r[0], r[1], r[2], r[3]))
	spr.offset = Vector2(0, -r[3] / 2.0 + 3)
	add_child(spr)
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(minf(r[2], 20), 10)
	col.shape = shape
	col.position = Vector2(0, -4)
	add_child(col)
	var l := SpriteLib.make_light(Color(0.7, 0.85, 1.0), 26, 0.35)
	l.position = Vector2(0, -10)
	add_child(l)


func take_hit(_amount: int, _from: Vector2) -> void:
	hp -= 1
	Audio.play("mine", 0.1)
	var t := create_tween()
	t.tween_property(spr, "position:x", 2.0, 0.04)
	t.tween_property(spr, "position:x", -2.0, 0.04)
	t.tween_property(spr, "position:x", 0.0, 0.04)
	level.spawn_debris(global_position + Vector2(0, -10), Color(0.75, 0.8, 0.95))
	level.spawn_item(global_position + Vector2(0, 4), ore)
	if hp > 0:
		return
	remove_from_group("breakable")
	if randf() < 0.5:
		level.spawn_item(global_position + Vector2(0, 4), ore)
	level.free_cell(global_position)
	queue_free()
