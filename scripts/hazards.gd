class_name Hazards
extends RefCounted
## Dungeon hazards besides the spike trap, all drawn in code:
##   GasVent      floor vent, puffs a poison cloud on a timer
##   ArrowTrap    slit in a north wall, shoots arrows south across the room
##   BoulderPlate pressure plate; stepping on it rolls a boulder down the row
##   FireGrate    floor grate that blasts a column of fire on a timer


static func trap_damage(k := 1.0) -> int:
	return maxi(2, int(3.0 * k * MobDB.power_atk(Game.floor_num)))


static func near_player(level: Node, p: Vector2, rx: float, ry: float) -> bool:
	if level.player == null or not level.player.is_alive():
		return false
	var d: Vector2 = level.player.global_position - p
	return absf(d.x) < rx and absf(d.y) < ry


class GasVent extends Node2D:
	var level: Node
	var period := 4.2
	var phase := 0.0
	var _t := 0.0
	var _puff := 0.0

	func setup(lvl: Node, ph: float) -> void:
		level = lvl
		phase = ph
		z_index = 1

	func _process(delta: float) -> void:
		_t += delta
		var p := fmod(_t + phase, period)
		var was := _puff
		_puff = clampf((p - 2.4) / 1.6, 0.0, 1.0) if p > 2.4 else 0.0
		if was == 0.0 and _puff > 0.0 and global_position.distance_to(level.player.global_position) < 140.0:
			Audio.play("gas", 0.1, 0.7)
		if _puff > 0.05 and _puff < 0.95:
			var r := 6.0 + 16.0 * _puff
			if level.has_method("poison_player") and global_position.distance_to(level.player.global_position + Vector2(0, -2)) < r - 2.0:
				level.poison_player(5.0)
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(-6, -4, 12, 8), Color("15121c"))
		for x in [-4, -1, 2]:
			draw_rect(Rect2(x, -3, 2, 6), Color("3a4a2c"))
		draw_rect(Rect2(-6, -4, 12, 1), Color("5a6a48"))
		var t := fmod(_t + phase, period)
		if t > 1.6 and t < 2.4:   # warning: a few green bubbles
			var k := (t - 1.6) / 0.8
			draw_circle(Vector2(-2, -4 - k * 4), 1.2, Color(0.5, 1.0, 0.3, 0.7))
			draw_circle(Vector2(3, -2 - k * 6), 1.0, Color(0.5, 1.0, 0.3, 0.6))
		if _puff > 0.0:
			var r := 6.0 + 16.0 * _puff
			var a := 0.55 * (1.0 - _puff * 0.6)
			for i in 7:
				var ang := i * TAU / 7.0 + _t * 0.8
				draw_circle(Vector2(cos(ang), sin(ang) * 0.6) * r * 0.55 + Vector2(0, -r * 0.3), r * 0.45, Color(0.45, 0.85, 0.25, a * 0.6))
			draw_circle(Vector2(0, -r * 0.3), r * 0.5, Color(0.55, 0.95, 0.3, a * 0.5))


class Arrow extends Node2D:
	var level: Node
	var dir := Vector2.DOWN
	var speed := 230.0
	var dmg := 3
	var _life := 3.0

	func _process(delta: float) -> void:
		position += dir * speed * delta
		_life -= delta
		var c: Vector2i = level.to_cell(global_position)
		if _life <= 0.0 or (not level.gen.is_floor_v(c) and not level.gen.is_liquid(c.x, c.y)):
			queue_free()
			return
		if Hazards.near_player(level, global_position + Vector2(0, 6), 6.0, 7.0):
			level.player.take_damage(dmg, global_position - dir * 10.0)
			queue_free()

	func _draw() -> void:
		var back := -dir * 9.0
		draw_line(back, Vector2.ZERO, Color("8a6a46"), 1.0)
		draw_colored_polygon(PackedVector2Array([dir * 3.0, dir.orthogonal() * 2.0, -dir.orthogonal() * 2.0]), Color("c8ccd8"))
		draw_line(back, back + (-dir + dir.orthogonal()) * 2.0, Color("e8e2d0"), 1.0)
		draw_line(back, back + (-dir - dir.orthogonal()) * 2.0, Color("e8e2d0"), 1.0)


## Plant spit: a slow green ball that poisons on a hit.
class Spit extends Node2D:
	var level: Node
	var dir := Vector2.DOWN
	var speed := 105.0
	var dmg := 3
	var _life := 2.6

	func _ready() -> void:
		var l := SpriteLib.make_light(Color(0.5, 1.0, 0.4), 30, 0.6)
		add_child(l)

	func _process(delta: float) -> void:
		position += dir * speed * delta
		_life -= delta
		queue_redraw()
		var c: Vector2i = level.to_cell(global_position)
		if _life <= 0.0 or (not level.gen.is_floor_v(c) and not level.gen.is_liquid(c.x, c.y)):
			queue_free()
			return
		if Hazards.near_player(level, global_position + Vector2(0, 6), 7.0, 8.0):
			level.player.take_damage(dmg, global_position - dir * 10.0)
			if randf() < 0.5:
				level.poison_player(3.0)
			queue_free()

	func _draw() -> void:
		var w := 1.0 + 0.3 * sin(_life * 20.0)
		draw_circle(Vector2.ZERO, 4.0 * w, Color("2f6a2a"))
		draw_circle(Vector2.ZERO, 3.0 * w, Color("7ee06a"))
		draw_circle(Vector2(-1, -1), 1.2, Color("e8ffd8"))
		draw_circle(-dir * 5.0, 1.6, Color(0.5, 0.9, 0.4, 0.5))


class ArrowTrap extends Node2D:
	var level: Node
	var period := 2.4
	var phase := 0.0
	var _t := 0.0
	var _fired := false

	func setup(lvl: Node, ph: float) -> void:
		level = lvl
		phase = ph

	func _process(delta: float) -> void:
		_t += delta
		var p := fmod(_t + phase, period)
		if p < 0.1:
			_fired = false
		if p > period - 0.1 and not _fired:
			_fired = true
			if global_position.distance_to(level.player.global_position) < 220.0:
				var a := Arrow.new()
				a.level = level
				a.dmg = Hazards.trap_damage()
				a.position = global_position + Vector2(0, 8)
				level.entities.add_child(a)
				Audio.play("arrow", 0.1, 0.8)
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(-5, -4, 10, 8), Color("2a2633"))
		draw_rect(Rect2(-5, -4, 10, 1), Color("5a5468"))
		var warn := fmod(_t + phase, period) > period - 0.5
		draw_rect(Rect2(-3, 1, 6, 2), Color("ff6040") if warn else Color("0a080e"))


class Boulder extends Node2D:
	var level: Node
	var dir := Vector2.RIGHT
	var speed := 150.0
	var dmg := 6
	var _rot := 0.0
	var _hit := false

	func _process(delta: float) -> void:
		position += dir * speed * delta
		_rot += delta * speed / 7.0
		var ahead: Vector2i = level.to_cell(global_position + dir * 8.0)
		if not level.gen.is_floor_v(ahead):
			level.spawn_debris(global_position + Vector2(0, -6), Color(0.55, 0.5, 0.48))
			Audio.play("break", 0.05)
			queue_free()
			return
		if not _hit and Hazards.near_player(level, global_position, 11.0, 10.0):
			_hit = true
			level.player.take_damage(dmg, global_position - dir * 20.0)
		queue_redraw()

	func _draw() -> void:
		var c := Vector2(0, -7)
		draw_circle(c + Vector2(1, 8), 7.0, Color(0, 0, 0, 0.3))
		draw_circle(c, 7.5, Color("1c1820"))
		draw_circle(c, 6.5, Color("6e6670"))
		draw_circle(c + Vector2(-1.5, -1.5), 4.0, Color("8a8290"))
		for k in 3:
			var a := _rot + k * TAU / 3.0
			draw_line(c + Vector2(cos(a), sin(a)) * 1.5, c + Vector2(cos(a), sin(a)) * 5.5, Color("4a444e"), 1.0)


class BoulderPlate extends Node2D:
	var level: Node
	var start := Vector2.ZERO     # where the boulder appears
	var dir := Vector2.RIGHT
	var _cool := 0.0
	var _down := false

	func setup(lvl: Node, from: Vector2, d: Vector2) -> void:
		level = lvl
		start = from
		dir = d

	func _process(delta: float) -> void:
		_cool = maxf(0.0, _cool - delta)
		var on := Hazards.near_player(level, global_position, 7.0, 7.0)
		if on and not _down and _cool <= 0.0:
			_cool = 6.0
			Audio.play("boulder", 0.0)
			level.player.shake(3.0)
			var b := Boulder.new()
			b.level = level
			b.dir = dir
			b.dmg = Hazards.trap_damage(2.0)
			b.position = start
			level.entities.add_child(b)
		_down = on
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(-6, -5, 12, 10), Color("18151e"))
		draw_rect(Rect2(-5, -4 + (1 if _down else 0), 10, 8), Color("6a6272") if _cool <= 0.0 else Color("4a4452"))
		draw_rect(Rect2(-5, -4, 10, 1), Color("8a8294"))


class FireGrate extends Node2D:
	var level: Node
	var period := 3.4
	var phase := 0.0
	var _t := 0.0
	var _on := false

	func setup(lvl: Node, ph: float) -> void:
		level = lvl
		phase = ph

	func _process(delta: float) -> void:
		_t += delta
		var p := fmod(_t + phase, period)
		var was := _on
		_on = p > 2.4 and p < 3.2
		if _on and not was and global_position.distance_to(level.player.global_position) < 160.0:
			Audio.play("fire", 0.1, 0.7)
		if _on and Hazards.near_player(level, global_position + Vector2(0, -6), 7.0, 12.0):
			level.player.take_damage(Hazards.trap_damage(1.3), global_position + Vector2(0, 6))
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(-7, -5, 14, 10), Color("120e10"))
		for y in [-3, 0, 3]:
			draw_rect(Rect2(-6, y, 12, 1), Color("4a3630"))
		var p := fmod(_t + phase, period)
		if p > 1.8 and p < 2.4:
			draw_rect(Rect2(-5, -2, 10, 4), Color(1.0, 0.4, 0.1, (p - 1.8) * 1.2))
		if _on:
			var h := 26.0
			for i in 5:
				var x := -5.0 + i * 2.5
				var hh := h * (0.6 + 0.4 * sin(_t * 30.0 + i * 1.7))
				draw_colored_polygon(PackedVector2Array([Vector2(x - 2, 2), Vector2(x + 2, 2), Vector2(x, -hh)]), Color(1.0, 0.45, 0.1, 0.85))
				draw_colored_polygon(PackedVector2Array([Vector2(x - 1, 2), Vector2(x + 1, 2), Vector2(x, -hh * 0.6)]), Color(1.0, 0.9, 0.4, 0.9))
