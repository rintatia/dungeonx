class_name SkillCaster
extends Node
## Casts the three equipped element skills (keys U/O/L or 7/8/9, the rune
## stones on touch screens), keeps their cooldowns and draws their effects.
## Every effect is drawn in code: projectiles, rings, pillars, rain, stones.

var level: Node
var cd := {}               # skill id -> seconds left


func setup(lvl: Node) -> void:
	level = lvl


func cooldown_frac(slot: int) -> float:
	var s: String = Game.skill_slots[slot]
	if s == "" or not cd.has(s):
		return 0.0
	return clampf(cd[s] / SkillDB.SKILLS[s].cd, 0.0, 1.0)


func cooldown_left(slot: int) -> float:
	return cd.get(Game.skill_slots[slot], 0.0)


func _process(delta: float) -> void:
	for k in cd.keys():
		cd[k] -= delta
		if cd[k] <= 0.0:
			cd.erase(k)
	if level.player == null or not level.player.is_alive() or get_tree().paused:
		return
	for i in 3:
		if Input.is_action_just_pressed("skill%d" % (i + 1)):
			cast(i)


func cast(slot: int) -> bool:
	var s: String = Game.skill_slots[slot]
	var p: Node2D = level.player
	if s == "":
		level.toast("NO SKILL IN THIS SLOT. READ AN ELEMENT BOOK")
		return false
	if cd.has(s):
		Audio.play("denied", 0.0, 0.6)
		return false
	if p.state in ["dead", "fishing"]:
		return false
	var dir: Vector2 = p.DIR_VEC[p.facing]
	var origin: Vector2 = p.global_position + Vector2(0, -8)
	var ok := true
	match s:
		"fireball":
			_spawn(Fireball.new(), origin, {"dir": dir})
			Audio.play("skill_fire")
		"flame_pillar":
			var tgt = nearest(p.global_position, 110.0)
			var at: Vector2 = tgt.global_position if tgt != null else p.global_position + dir * 46.0
			_spawn(FlamePillar.new(), at, {})
			Audio.play("skill_fire", 0.0, 1.1)
		"frost_nova":
			_spawn(FrostNova.new(), p.global_position, {})
			Audio.play("skill_frost")
		"healing_rain":
			_spawn(HealingRain.new(), p.global_position, {})
			Audio.play("skill_heal")
		"stone_spikes":
			_spawn(StoneSpikes.new(), p.global_position, {"dir": dir})
			Audio.play("skill_rock")
		"earth_shield":
			p.shield_t = 6.0
			_spawn(EarthShield.new(), p.global_position, {})
			Audio.play("skill_shield")
		"gale_blade":
			_spawn(GaleBlade.new(), origin, {"dir": dir})
			Audio.play("skill_wind")
		"wind_dash":
			p.dash_v = dir * 400.0
			p.dash_t = 0.18
			_spawn(WindDash.new(), p.global_position, {"dir": dir})
			Audio.play("skill_wind", 0.0, 1.2)
		"holy_light":
			_spawn(HolyLight.new(), p.global_position, {})
			Audio.play("skill_holy")
		"soul_drain":
			var target := nearest(p.global_position, 110.0)
			if target == null:
				level.toast("NO MONSTER IN REACH")
				ok = false
			else:
				_spawn(SoulDrain.new(), p.global_position, {"target": target})
				Audio.play("skill_dark")
	if ok:
		cd[s] = SkillDB.SKILLS[s].cd
	return ok


func _spawn(fx: Node2D, pos: Vector2, args: Dictionary) -> void:
	fx.set("caster", self)
	for k in args:
		fx.set(k, args[k])
	fx.position = pos
	level.entities.add_child(fx)


# ---------------------------------------------------------------- helpers

func mobs_in(center: Vector2, radius: float) -> Array:
	var out := []
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.is_alive() and (e.global_position + Vector2(0, -6)).distance_to(center) < radius:
			out.append(e)
	return out


func nearest(from: Vector2, reach: float) -> Node2D:
	var best: Node2D = null
	var bd := reach
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.is_alive():
			var d: float = e.global_position.distance_to(from)
			if d < bd and level.has_los(from, e.global_position):
				bd = d
				best = e
	return best


## Skill damage on one monster; returns the damage dealt.
func hit(m: Node2D, skill: String, from: Vector2, k := 1.0) -> int:
	var sd: Dictionary = SkillDB.SKILLS[skill]
	var mult := SkillDB.element_mult(sd.element, m.element)
	var dmg: float = Game.matk * float(sd.power) * k * mult * (1.0 + Game.dmg_bonus) * randf_range(0.9, 1.1)
	var crit := randf() < Game.crit
	if crit:
		dmg *= 1.6
	var n := maxi(1, int(round(dmg)))
	m.take_hit(n, from)
	if mult > 1.0:
		level.float_text(m.global_position + Vector2(0, -34), "WEAK!", SkillDB.ELEMENT_COLORS[sd.element])
	elif crit:
		level.float_text(m.global_position + Vector2(0, -34), "CRIT!", Color("ffd55a"))
	return n


func heal(amount: int) -> void:
	var p = level.player
	var before := Game.hp
	Game.hp = mini(Game.max_hp, Game.hp + amount)
	if Game.hp > before:
		level.float_text(p.global_position + Vector2(0, -30), "+%d" % (Game.hp - before), Color("8fe08a"))


static func light(c: Color, r: float, e: float) -> PointLight2D:
	return SpriteLib.make_light(c, r, e)


# ---------------------------------------------------------------- effects

class Fx extends Node2D:
	var caster: SkillCaster
	var t := 0.0
	var parts: Array = []     # [pos, vel, life, max, color, size]

	func add_part(p: Vector2, v: Vector2, life: float, c: Color, s := 1.5) -> void:
		parts.append([p, v, life, life, c, s])

	func step_parts(delta: float) -> void:
		for q in parts:
			q[0] += q[1] * delta
			q[2] -= delta
		parts = parts.filter(func(q): return q[2] > 0.0)

	func draw_parts() -> void:
		for q in parts:
			var a: float = q[2] / q[3]
			draw_circle(q[0], q[5] * (0.5 + a * 0.5), Color(q[4], a))


class Fireball extends Fx:
	var dir := Vector2.RIGHT
	var done := false
	var gl: PointLight2D

	func _ready() -> void:
		z_index = 5
		gl = SkillCaster.light(Color(1, 0.55, 0.2), 60, 0.9)
		add_child(gl)

	func _process(delta: float) -> void:
		t += delta
		step_parts(delta)
		if not done:
			position += dir * 190.0 * delta
			add_part(Vector2.ZERO + Vector2(randf_range(-2, 2), randf_range(-2, 2)), -dir * 40.0 + Vector2(0, -10), 0.35, Color(1, 0.5 + randf() * 0.3, 0.15), 2.2)
			for q in parts:
				q[0] -= dir * 190.0 * delta
			var c: Vector2i = caster.level.to_cell(global_position + Vector2(0, 6))
			var hits := caster.mobs_in(global_position, 12.0)
			if t > 1.6 or not caster.level.gen.is_floor_v(c) or not hits.is_empty():
				done = true
				t = 0.0
				for m in caster.mobs_in(global_position, 26.0):
					caster.hit(m, "fireball", global_position)
				caster.level.fx("burst_fire", global_position)
				for i in 18:
					var a := randf() * TAU
					add_part(Vector2.ZERO, Vector2(cos(a), sin(a)) * randf_range(30, 90), randf_range(0.2, 0.45), Color(1, randf_range(0.4, 0.8), 0.1), 2.0)
				Audio.play("skill_boom")
		else:
			gl.energy = maxf(0.0, 1.6 - t * 4.0)
			if t > 0.5:
				queue_free()
		queue_redraw()

	func _draw() -> void:
		draw_parts()
		if not done:
			draw_circle(Vector2.ZERO, 5.0, Color(1, 0.45, 0.1))
			draw_circle(Vector2(-1, -1), 3.0, Color(1, 0.85, 0.4))
			draw_circle(Vector2(-1.5, -1.5), 1.2, Color(1, 1, 0.9))
		elif t < 0.25:
			draw_circle(Vector2.ZERO, 6.0 + t * 80.0, Color(1, 0.6, 0.2, 0.5 - t * 2.0))


class FlamePillar extends Fx:
	var hit_done := false

	func _ready() -> void:
		z_index = 5
		add_child(SkillCaster.light(Color(1, 0.5, 0.15), 80, 1.0))

	func _process(delta: float) -> void:
		t += delta
		step_parts(delta)
		if t > 0.25:
			if not hit_done:
				hit_done = true
				for m in caster.mobs_in(global_position, 32.0):
					caster.hit(m, "flame_pillar", global_position)
				caster.level.fx("ground_fire", global_position + Vector2(0, 4), 1.2)
				caster.level.player.shake(3.0)
			if t < 0.9:
				for i in 3:
					add_part(Vector2(randf_range(-24, 24), randf_range(-8, 8)), Vector2(randf_range(-6, 6), randf_range(-90, -40)), randf_range(0.3, 0.6), Color(1, randf_range(0.3, 0.7), 0.1), randf_range(1.5, 3.0))
		if t > 1.3:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		if t < 0.25:
			var k := t / 0.25
			draw_arc(Vector2.ZERO, 30.0, 0, TAU, 32, Color(1, 0.4, 0.1, 0.4 + 0.4 * k), 1.0)
			draw_circle(Vector2.ZERO, 30.0 * k, Color(1, 0.4, 0.1, 0.15))
		elif t < 0.9:
			draw_circle(Vector2.ZERO, 30.0, Color(1, 0.35, 0.05, 0.25))
			for i in 5:
				var x := -20.0 + i * 10.0
				var hgt := 30.0 + 16.0 * sin(t * 25.0 + i * 1.7)
				draw_colored_polygon(PackedVector2Array([Vector2(x - 5, 4), Vector2(x + 5, 4), Vector2(x, -hgt)]), Color(1, 0.45, 0.1, 0.8))
				draw_colored_polygon(PackedVector2Array([Vector2(x - 2.5, 4), Vector2(x + 2.5, 4), Vector2(x, -hgt * 0.6)]), Color(1, 0.9, 0.45, 0.9))
		draw_parts()


class FrostNova extends Fx:
	func _ready() -> void:
		z_index = 5
		add_child(SkillCaster.light(Color(0.6, 0.85, 1.0), 80, 0.8))
		for m in caster.mobs_in(global_position, 58.0):
			caster.hit(m, "frost_nova", global_position)
			m.slow_t = 3.0
		caster.level.fx("frost_ring", global_position + Vector2(0, -4), 1.4)
		for i in 26:
			var a := randf() * TAU
			add_part(Vector2.ZERO, Vector2(cos(a), sin(a) * 0.6) * randf_range(60, 140), randf_range(0.3, 0.6), Color(0.8, 0.95, 1.0), 1.5)

	func _process(delta: float) -> void:
		t += delta
		step_parts(delta)
		if t > 0.7:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		var r := minf(t / 0.35, 1.0) * 58.0
		var a := 1.0 - t / 0.7
		draw_arc(Vector2.ZERO, r, 0, TAU, 48, Color(0.7, 0.9, 1.0, a), 2.0)
		draw_arc(Vector2.ZERO, r * 0.8, 0, TAU, 48, Color(1, 1, 1, a * 0.5), 1.0)
		for i in 12:
			var ang := i * TAU / 12.0
			var p := Vector2(cos(ang), sin(ang) * 0.6) * r
			draw_colored_polygon(PackedVector2Array([p + Vector2(0, -6), p + Vector2(2, 0), p + Vector2(0, 2), p + Vector2(-2, 0)]), Color(0.85, 0.95, 1.0, a))
		draw_parts()


class HealingRain extends Fx:
	var tick := 0.0

	func _ready() -> void:
		z_index = 6

	func _process(delta: float) -> void:
		t += delta
		position = caster.level.player.global_position
		step_parts(delta)
		tick -= delta
		if tick <= 0.0 and t < 5.0:
			tick = 0.5
			caster.heal(maxi(1, int((Game.max_hp * 0.25 + Game.matk * 2.0) / 10.0)))
		if t < 5.0:
			for i in 2:
				add_part(Vector2(randf_range(-18, 18), -40), Vector2(0, 160), 0.25, Color(0.6, 0.85, 1.0), 1.0)
			if randf() < 0.3:
				add_part(Vector2(randf_range(-10, 10), randf_range(-16, 0)), Vector2(0, -20), 0.6, Color(0.6, 1.0, 0.6), 1.2)
		if t > 5.4:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		var a := clampf(minf(t * 4.0, (5.4 - t) * 3.0), 0.0, 1.0)
		for i in 4:
			draw_circle(Vector2(-14 + i * 9, -44 + (i % 2) * 2), 7.0, Color(0.55, 0.65, 0.8, 0.55 * a))
		draw_circle(Vector2(0, -46), 8.0, Color(0.65, 0.75, 0.9, 0.5 * a))
		for q in parts:
			var al: float = q[2] / q[3]
			draw_line(q[0], q[0] + Vector2(0, 4), Color(q[4], al * a), 1.0)


class StoneSpikes extends Fx:
	var dir := Vector2.RIGHT
	var hit_ids := {}

	func _ready() -> void:
		z_index = 4

	func _process(delta: float) -> void:
		t += delta
		for i in 5:
			if t > i * 0.07 and not hit_ids.has("s%d" % i):
				hit_ids["s%d" % i] = true
				var p := global_position + dir * (16.0 + 14.0 * i)
				if not caster.level.gen.is_floor_v(caster.level.to_cell(p)):
					continue
				for m in caster.mobs_in(p, 14.0):
					if not hit_ids.has(m.get_instance_id()):
						hit_ids[m.get_instance_id()] = true
						caster.hit(m, "stone_spikes", global_position)
				caster.level.spawn_debris(p, Color(0.6, 0.5, 0.4))
		if t > 1.1:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		for i in 5:
			var st := t - i * 0.07
			if st <= 0.0:
				continue
			var p := dir * (16.0 + 14.0 * i)
			var grow := minf(st / 0.08, 1.0) * (1.0 - clampf((st - 0.6) / 0.3, 0.0, 1.0))
			var hgt := 16.0 * grow
			draw_colored_polygon(PackedVector2Array([p + Vector2(-6, 2), p + Vector2(6, 2), p + Vector2(1, -hgt)]), Color("8a7660"))
			draw_colored_polygon(PackedVector2Array([p + Vector2(-6, 2), p + Vector2(-1, 2), p + Vector2(1, -hgt)]), Color("b09a7a"))
			draw_colored_polygon(PackedVector2Array([p + Vector2(3, 2), p + Vector2(8, 2), p + Vector2(5, -hgt * 0.55)]), Color("6e5c4a"))


class EarthShield extends Fx:
	func _ready() -> void:
		z_index = 6

	func _process(delta: float) -> void:
		t += delta
		position = caster.level.player.global_position
		if caster.level.player.shield_t <= 0.0:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		var a := clampf(caster.level.player.shield_t, 0.0, 1.0)
		draw_arc(Vector2(0, -10), 16.0, 0, TAU, 32, Color(0.85, 0.7, 0.4, 0.35 * a), 1.0)
		for i in 4:
			var ang := t * 3.0 + i * TAU / 4.0
			var p := Vector2(cos(ang) * 16.0, -10 + sin(ang) * 7.0)
			draw_rect(Rect2(p - Vector2(3, 3), Vector2(6, 5)), Color(0.12, 0.09, 0.07, a))
			draw_rect(Rect2(p - Vector2(2, 2), Vector2(4, 3)), Color(0.66, 0.53, 0.36, a))
			draw_rect(Rect2(p - Vector2(2, 2), Vector2(2, 1)), Color(0.85, 0.72, 0.5, a))


class GaleBlade extends Fx:
	var dir := Vector2.RIGHT
	var hit_ids := {}
	var travelled := 0.0

	func _ready() -> void:
		z_index = 5

	func _process(delta: float) -> void:
		t += delta
		step_parts(delta)
		var stepd := 250.0 * delta
		position += dir * stepd
		travelled += stepd
		for q in parts:
			q[0] -= dir * stepd
		add_part(Vector2(randf_range(-3, 3), randf_range(-6, 6)), -dir * 30.0, 0.25, Color(0.75, 1.0, 0.85), 1.2)
		for m in caster.mobs_in(global_position, 14.0):
			if not hit_ids.has(m.get_instance_id()):
				hit_ids[m.get_instance_id()] = true
				caster.hit(m, "gale_blade", global_position - dir * 10.0)
		var c: Vector2i = caster.level.to_cell(global_position + Vector2(0, 6))
		if travelled > 210.0 or not caster.level.gen.is_floor_v(c):
			queue_free()
		queue_redraw()

	func _draw() -> void:
		draw_parts()
		var ang := dir.angle()
		var pts := PackedVector2Array()
		for i in 9:
			var a := ang - 1.2 + i * 0.3
			pts.append(Vector2(cos(a), sin(a)) * 9.0)
		draw_polyline(pts, Color(0.85, 1.0, 0.9, 0.95), 2.0)
		var pts2 := PackedVector2Array()
		for i in 9:
			var a := ang - 1.0 + i * 0.25
			pts2.append(Vector2(cos(a), sin(a)) * 6.0 - dir * 2.0)
		draw_polyline(pts2, Color(0.55, 0.95, 0.7, 0.7), 1.0)


class WindDash extends Fx:
	var dir := Vector2.RIGHT
	var hit_ids := {}
	var ghosts: Array = []

	func _ready() -> void:
		z_index = 4

	func _process(delta: float) -> void:
		t += delta
		var p: Node2D = caster.level.player
		if t < 0.2:
			ghosts.append([p.global_position - global_position, 0.3])
			for m in caster.mobs_in(p.global_position + Vector2(0, -8), 16.0):
				if not hit_ids.has(m.get_instance_id()):
					hit_ids[m.get_instance_id()] = true
					caster.hit(m, "wind_dash", p.global_position)
		for g in ghosts:
			g[1] -= delta
		if t > 0.5:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		for g in ghosts:
			var a: float = maxf(0.0, g[1] / 0.3)
			draw_circle(g[0] + Vector2(0, -10), 6.0, Color(0.7, 1.0, 0.85, 0.35 * a))
		for i in 4:
			var off := dir.orthogonal() * (i - 1.5) * 5.0
			var l := 14.0 + i * 3.0
			var a := maxf(0.0, 1.0 - t * 2.0)
			draw_line(off - dir * l, off - dir * (l + 12.0), Color(1, 1, 1, 0.5 * a), 1.0)


class HolyLight extends Fx:
	func _ready() -> void:
		z_index = 6
		add_child(SkillCaster.light(Color(1, 0.95, 0.7), 110, 1.4))
		for m in caster.mobs_in(global_position, 62.0):
			caster.hit(m, "holy_light", global_position)
		caster.heal(int(Game.max_hp * 0.15))

	func _process(delta: float) -> void:
		t += delta
		if t > 0.9:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		var a := clampf(1.0 - t / 0.9, 0.0, 1.0)
		var w := 10.0 * (1.0 - t)
		draw_rect(Rect2(-w, -200, w * 2, 200), Color(1, 0.97, 0.75, 0.45 * a))
		draw_rect(Rect2(-w * 0.4, -200, w * 0.8, 200), Color(1, 1, 1, 0.6 * a))
		var r := minf(t / 0.3, 1.0) * 62.0
		draw_arc(Vector2.ZERO, r, 0, TAU, 48, Color(1, 0.95, 0.6, a), 2.0)
		for i in 8:
			var ang := i * TAU / 8.0 + t
			draw_line(Vector2(cos(ang), sin(ang) * 0.6) * (r * 0.5), Vector2(cos(ang), sin(ang) * 0.6) * r, Color(1, 0.95, 0.7, 0.5 * a), 1.0)


class SoulDrain extends Fx:
	var target: Node2D
	var dealt := false

	func _ready() -> void:
		z_index = 6

	func _process(delta: float) -> void:
		t += delta
		step_parts(delta)
		var p: Node2D = caster.level.player
		position = p.global_position
		if not dealt and t > 0.15 and is_instance_valid(target) and target.is_alive():
			dealt = true
			var n := caster.hit(target, "soul_drain", p.global_position)
			caster.heal(int(n * 0.5))
		if is_instance_valid(target) and t < 0.6:
			var from := target.global_position - global_position + Vector2(0, -10)
			add_part(from + Vector2(randf_range(-4, 4), randf_range(-4, 4)), (Vector2(0, -10) - from) * 2.2, 0.45, Color(0.75, 0.4, 1.0), 1.6)
		if t > 0.8:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		if is_instance_valid(target) and t < 0.6:
			var from := target.global_position - global_position + Vector2(0, -10)
			var pts := PackedVector2Array()
			for i in 13:
				var k := i / 12.0
				var q := from.lerp(Vector2(0, -10), k) + from.orthogonal().normalized() * sin(k * 10.0 + t * 20.0) * 4.0 * (1.0 - absf(k - 0.5) * 2.0)
				pts.append(q)
			draw_polyline(pts, Color(0.6, 0.25, 0.9, 0.85), 2.0)
			draw_polyline(pts, Color(0.95, 0.75, 1.0, 0.8), 1.0)
		draw_parts()
