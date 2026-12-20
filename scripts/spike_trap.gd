extends Node2D
## Floor spikes on a timer. Hurts the player while the spikes are up.

var level: Node
var spr: AnimatedSprite2D
var period := 2.6
var offset := 0.0
var _t := 0.0


func setup(lvl: Node, phase: float) -> void:
	level = lvl
	offset = phase
	spr = AnimatedSprite2D.new()
	spr.sprite_frames = SpriteLib.strip("res://assets/sprites/spike_trap.png", 16, 32, 1, false)
	spr.offset = Vector2(0, -8)
	add_child(spr)


func _process(delta: float) -> void:
	_t += delta
	var p := fmod(_t + offset, period)
	# 0-1.4 down, 1.4-1.7 warning, 1.7-1.85 rising, 1.85-2.45 up, then retract
	var f := 0
	if p < 1.4:
		f = 0
	elif p < 1.7:
		f = 1
	elif p < 1.78:
		f = 2
	elif p < 1.85:
		f = 3
	elif p < 2.45:
		f = 4
	elif p < 2.52:
		f = 3
	else:
		f = 2
	spr.frame = f
	if f >= 3 and level.player and level.player.is_alive():
		var d: Vector2 = level.player.global_position - global_position
		if absf(d.x) < 8.0 and absf(d.y) < 8.0:
			Audio.play("trap")
			level.player.take_damage(maxi(2, int(3 * MobDB.power(Game.floor_num))), global_position + Vector2(0, -4))
