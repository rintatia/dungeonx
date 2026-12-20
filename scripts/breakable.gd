extends StaticBody2D
## Crates, barrels and pots. Blocks movement, breaks when hit, may drop gold.

var level: Node
var hp := 1
var drop_chance := 0.35
var debris_color := Color("8a5a3b")
var spr: Sprite2D


func setup(prop_name: String, lvl: Node) -> void:
	level = lvl
	add_to_group("breakable")
	collision_layer = 1
	collision_mask = 0
	var tex := SpriteLib.prop(prop_name)
	spr = Sprite2D.new()
	spr.texture = tex
	spr.centered = true
	spr.offset = Vector2(0, -tex.region.size.y / 2.0 + 2)
	add_child(spr)
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(minf(tex.region.size.x, 14), 8)
	col.shape = shape
	col.position = Vector2(0, -3)
	add_child(col)
	if prop_name.begins_with("pot"):
		debris_color = Color("3f4a78") if "blue" in prop_name else Color("7a4b3a")
		drop_chance = 0.45
	elif prop_name == "crate_big":
		hp = 2


func take_hit(_amount: int, _from: Vector2) -> void:
	hp -= 1
	var t := create_tween()
	t.tween_property(spr, "position:x", 2.0, 0.04)
	t.tween_property(spr, "position:x", -2.0, 0.04)
	t.tween_property(spr, "position:x", 0.0, 0.04)
	if hp > 0:
		return
	remove_from_group("breakable")
	Audio.play("break")
	level.spawn_debris(global_position + Vector2(0, -6), debris_color)
	level.free_cell(global_position)
	if randf() < drop_chance:
		level.spawn_gold(global_position, randi_range(1, 4))
	queue_free()
