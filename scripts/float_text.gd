extends Node2D
## Small rising text, e.g. "+3" when gold is picked up.

var text := ""
var color := Color.WHITE


func _ready() -> void:
	z_index = 50
	var t := create_tween()
	t.set_parallel(true)
	t.tween_property(self, "position:y", position.y - 14.0, 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_property(self, "modulate:a", 0.0, 0.7).set_delay(0.3)
	t.chain().tween_callback(queue_free)


func _draw() -> void:
	PixelFont.draw_centered(self, text, 0, 0, 1, color)
