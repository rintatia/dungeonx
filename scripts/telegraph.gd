extends Node2D
## Red warning ring under a boss attack.

var radius := 40.0
var time := 0.8
var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var k := clampf(_t / time, 0.0, 1.0)
	var c := Color(1.0, 0.25, 0.3, 0.25 + 0.35 * k)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.6))
	draw_circle(Vector2.ZERO, radius * k, Color(1.0, 0.2, 0.25, 0.18))
	draw_arc(Vector2.ZERO, radius, 0, TAU, 48, c, 2.0)
