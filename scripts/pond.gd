extends StaticBody2D
## Still pool in a dungeon room. Blocks walking; you can fish in it (OPEN).

var level: Node
var size := Vector2.ZERO
var fish_left := 3
var _t := 0.0
var _ripples: Array = []    # [pos, age]


func setup(cells: Rect2i, lvl: Node) -> void:
	level = lvl
	position = Vector2(cells.position * 16)
	size = Vector2(cells.size * 16)
	fish_left = randi_range(2, 4)
	add_to_group("pond")
	collision_layer = 1
	collision_mask = 0
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = size - Vector2(4, 6)
	col.shape = shape
	col.position = size / 2.0 + Vector2(0, 1)
	add_child(col)
	_t = randf() * 10.0


## Closest point on the water's edge to p (for the bobber), in global space.
func edge_point(p: Vector2) -> Vector2:
	var local := p - global_position
	var c := Vector2(clampf(local.x, 6, size.x - 6), clampf(local.y, 6, size.y - 6))
	return global_position + c


func distance_to(p: Vector2) -> float:
	var local := p - global_position
	var dx := maxf(0.0, maxf(-local.x, local.x - size.x))
	var dy := maxf(0.0, maxf(-local.y, local.y - size.y))
	return Vector2(dx, dy).length()


func ripple(p: Vector2) -> void:
	_ripples.append([p - global_position, 0.0])


func _process(delta: float) -> void:
	_t += delta
	if fish_left > 0 and randf() < delta * 0.5:
		ripple(global_position + Vector2(randf_range(6, size.x - 6), randf_range(6, size.y - 6)))
	for r in _ripples:
		r[1] += delta
	_ripples = _ripples.filter(func(r): return r[1] < 1.2)
	queue_redraw()


func _draw() -> void:
	var outline := Color("1d1c2b")
	var rim := Color("6e7894")
	var rim_hi := Color("9aa3bd")
	draw_rect(Rect2(Vector2(-2, -2), size + Vector2(4, 4)), outline)
	draw_rect(Rect2(Vector2(-1, -1), size + Vector2(2, 2)), rim)
	draw_rect(Rect2(Vector2(-1, -1), Vector2(size.x + 2, 1)), rim_hi)
	var inner := Rect2(Vector2(2, 2), size - Vector2(4, 4))
	draw_rect(inner.grow(1), outline)
	draw_rect(inner, Color("2b5a96"))
	draw_rect(Rect2(inner.position, Vector2(inner.size.x, 4)), Color("1f4074"))      # shade under the rim
	draw_rect(Rect2(inner.position + Vector2(0, inner.size.y - 1), Vector2(inner.size.x, 1)), Color("4f8fd0"))
	# drifting glints
	var n := int(inner.size.x * inner.size.y / 90.0) + 2
	for i in n:
		var row := inner.position.y + 6 + fmod(i * 7.3, maxf(1.0, inner.size.y - 9))
		var x := inner.position.x + fmod(i * 13.7 + _t * (6.0 + i % 3 * 3.0), inner.size.x - 6)
		var w := 3.0 + i % 3 * 2.0
		draw_rect(Rect2(roundf(x), roundf(row), w, 1), Color(0.55, 0.8, 1.0, 0.55))
	for r in _ripples:
		var k: float = r[1] / 1.2
		var rad := 2.0 + k * 7.0
		draw_arc(r[0], rad, 0, TAU, 16, Color(0.7, 0.9, 1.0, 0.6 * (1.0 - k)), 1.0)
