extends Node2D
## Animated magic circle. The exit circle sends you down a floor; on a boss
## floor it starts sealed until the boss key is picked up.

var locked := false
var is_exit := true
var color := Color.WHITE
var spr: AnimatedSprite2D
var light: PointLight2D
var parts: CPUParticles2D


func setup(c: Color, sealed: bool, exit: bool) -> void:
	color = c
	locked = sealed
	is_exit = exit
	spr = AnimatedSprite2D.new()
	add_child(spr)
	light = SpriteLib.make_light(c, 70, 0.9)
	add_child(light)
	parts = CPUParticles2D.new()
	parts.amount = 10
	parts.lifetime = 1.4
	parts.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	parts.emission_sphere_radius = 14.0
	parts.direction = Vector2.UP
	parts.spread = 10.0
	parts.gravity = Vector2.ZERO
	parts.initial_velocity_min = 8.0
	parts.initial_velocity_max = 18.0
	parts.scale_amount_min = 1.0
	parts.scale_amount_max = 1.0
	add_child(parts)
	_refresh()
	if not is_exit:
		modulate = Color(1, 1, 1, 0.55)
		light.energy = 0.35
		parts.emitting = false
		spr.speed_scale = 0.4


func _refresh() -> void:
	spr.sprite_frames = SpriteLib.magic_circle(color, locked)
	spr.play("default")
	light.color = Color("ff4a5c") if locked else color
	parts.color = (Color("ff8a8a") if locked else color.lightened(0.4))
	parts.emitting = is_exit


func unlock() -> void:
	locked = false
	_refresh()
	var t := create_tween()
	t.tween_property(light, "energy", 2.2, 0.2)
	t.tween_property(light, "energy", 0.9, 0.8)


func _process(_delta: float) -> void:
	if is_exit:
		light.energy = (0.75 if not locked else 0.6) + sin(Time.get_ticks_msec() / 400.0) * 0.15
