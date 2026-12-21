extends Node2D
## Red warning ring under a monster attack. It always cleans itself up:
## when its owner dies or leaves, or a moment after the warning ends.

var radius := 40.0
var time := 0.8
var owner_mob: Node = null
var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	if _t > time + 0.6:
		queue_free()
		return
	if owner_mob != null and (not is_instance_valid(owner_mob) or str(owner_mob.get("state")) == "dead"):
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var k := clampf(_t / time, 0.0, 1.0)
	var c := Color(1.0, 0.25, 0.3, 0.25 + 0.35 * k)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.6))
	draw_circle(Vector2.ZERO, radius * k, Color(1.0, 0.2, 0.25, 0.18))
	draw_arc(Vector2.ZERO, radius, 0, TAU, 48, c, 2.0)
