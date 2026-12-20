extends CharacterBody2D
## Slime enemy. 1 = green (weak), 2 = bone slime (medium), 3 = lava slime (strong).

const STATS := {
	1: {"hp": 3, "walk": 22.0, "chase": 44.0, "damage": 1, "gold": Vector2i(1, 3), "aggro": 96.0},
	2: {"hp": 5, "walk": 26.0, "chase": 52.0, "damage": 1, "gold": Vector2i(2, 5), "aggro": 110.0},
	3: {"hp": 9, "walk": 20.0, "chase": 40.0, "damage": 2, "gold": Vector2i(5, 9), "aggro": 120.0},
}
const ATTACK_DIST := 20.0
const HIT_DIST := 15.0

var level: Node
var player: Node2D
var kind := 1
var hp := 3
var walk_speed := 22.0
var chase_speed := 44.0
var damage := 1
var gold := Vector2i(1, 3)
var aggro := 96.0
var state := "idle"          # idle, chase, attack, hurt, dead
var facing := "down"
var wander := Vector2.ZERO
var timer := 0.0
var cooldown := 0.0
var knock := Vector2.ZERO
var lunge := Vector2.ZERO
var hit_done := false
var spr: AnimatedSprite2D


func setup(k: int, floor_num: int, lvl: Node, target: Node2D) -> void:
	kind = k
	level = lvl
	player = target
	var s: Dictionary = STATS[k]
	hp = int(roundf(s.hp * (1.0 + 0.2 * (floor_num - 1))))
	walk_speed = s.walk
	chase_speed = s.chase * (1.0 + 0.03 * mini(floor_num - 1, 10))
	damage = s.damage + int((floor_num - 1) / 4)
	gold = s.gold
	aggro = s.aggro
	add_to_group("enemy")
	collision_layer = 4
	collision_mask = 1 | 4
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING

	spr = AnimatedSprite2D.new()
	spr.sprite_frames = SpriteLib.slime_frames(k)
	spr.offset = Vector2(0, -9)
	spr.material = SpriteLib.flash_material()
	spr.animation_finished.connect(_on_anim_finished)
	add_child(spr)

	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 5
	col.shape = shape
	col.position = Vector2(0, -3)
	add_child(col)

	if k == 3:
		var l := SpriteLib.make_light(Color(1.0, 0.5, 0.2), 40, 0.8)
		l.position = Vector2(0, -8)
		add_child(l)
	timer = randf_range(0.2, 1.5)
	spr.frame = randi() % 4
	_play("idle")


func is_alive() -> bool:
	return state != "dead"


func _physics_process(delta: float) -> void:
	if state == "dead":
		return
	cooldown -= delta
	match state:
		"hurt":
			velocity = knock
			knock = knock.move_toward(Vector2.ZERO, 500.0 * delta)
		"attack":
			velocity = lunge
			lunge = lunge.move_toward(Vector2.ZERO, 260.0 * delta)
			if not hit_done and spr.frame >= 4 and spr.frame <= 7:
				if player.is_alive() and global_position.distance_to(player.global_position) < HIT_DIST:
					hit_done = true
					player.take_damage(damage, global_position)
		_:
			_think(delta)
	move_and_slide()


func _think(delta: float) -> void:
	var to_p := player.global_position - global_position
	var d := to_p.length()
	if player.is_alive() and d < aggro and level.has_los(global_position, player.global_position):
		state = "chase"
		facing = _dir_name(to_p)
		if d < ATTACK_DIST and cooldown <= 0.0:
			state = "attack"
			hit_done = false
			lunge = to_p.normalized() * 70.0
			_play("attack", true)
			return
		velocity = to_p.normalized() * chase_speed if d > 10.0 else Vector2.ZERO
		_play("run")
		return
	state = "idle"
	timer -= delta
	if timer <= 0.0:
		timer = randf_range(0.8, 2.4)
		wander = Vector2.ZERO if randf() < 0.4 else Vector2.from_angle(randf() * TAU)
	velocity = wander * walk_speed
	if wander != Vector2.ZERO:
		facing = _dir_name(wander)
		_play("walk")
	else:
		_play("idle")


static func _dir_name(v: Vector2) -> String:
	if absf(v.x) > absf(v.y):
		return "right" if v.x > 0 else "left"
	return "down" if v.y > 0 else "up"


func _play(anim: String, restart := false) -> void:
	var name := "%s_%s" % [anim, facing]
	if restart or spr.animation != name:
		spr.play(name)


func take_hit(amount: int, from: Vector2) -> void:
	if state == "dead":
		return
	hp -= amount
	var m := spr.material as ShaderMaterial
	m.set_shader_parameter("flash", 1.0)
	create_tween().tween_method(func(v): m.set_shader_parameter("flash", v), 1.0, 0.0, 0.15)
	knock = (global_position - from).normalized() * 160.0
	if hp <= 0:
		state = "dead"
		collision_layer = 0
		collision_mask = 0
		_play("death", true)
		Game.kills += 1
		level.spawn_gold(global_position, randi_range(gold.x, gold.y))
		if randf() < 0.08:
			level.spawn_heart(global_position)
		return
	state = "hurt"
	cooldown = 0.5
	_play("hurt", true)


func _on_anim_finished() -> void:
	match state:
		"dead":
			var t := create_tween()
			t.tween_property(self, "modulate:a", 0.0, 0.4)
			t.tween_callback(queue_free)
		"hurt":
			state = "chase"
		"attack":
			state = "chase"
			cooldown = randf_range(0.7, 1.1)
