extends PointLight2D
## Torch light that flickers a little.

var base_energy := 1.0
var base_scale := 1.0
var _t := 0.0


func _ready() -> void:
	base_energy = energy
	base_scale = texture_scale
	_t = randf() * 100.0


func _process(delta: float) -> void:
	_t += delta
	var n := sin(_t * 7.3) * 0.5 + sin(_t * 13.1) * 0.3 + sin(_t * 23.7) * 0.2
	energy = base_energy * (0.9 + n * 0.08)
	texture_scale = base_scale * (1.0 + n * 0.025)
