extends CharacterBody2D
## The hero. 4-direction sprite, 8-direction movement, sword attack.

signal died

const WALK_SPEED := 72.0
const RUN_SPEED := 112.0
const ATTACK_RANGE := 15.0
const ATTACK_RADIUS := 15.0
const INVULN_TIME := 1.0

const DIR_VEC := {
	"down": Vector2.DOWN, "up": Vector2.UP, "left": Vector2.LEFT, "right": Vector2.RIGHT,
}

var level: Node
var facing := "down"
var dash_t := 0.0          # wind dash: fly along dash_v, untouchable
var dash_v := Vector2.ZERO
var shield_t := 0.0        # earth shield: half damage while > 0
var state := "move"          # move, attack, hurt, dead
var invuln := 0.0
var knock := Vector2.ZERO
var hit_done := false
var spr: AnimatedSprite2D
var camera: Camera2D
var light: PointLight2D
var _shake := 0.0


func setup(hero: String, lvl: Node) -> void:
	level = lvl
	collision_layer = 2
	collision_mask = 1
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	add_to_group("player")

	spr = AnimatedSprite2D.new()
	spr.sprite_frames = SpriteLib.hero_frames(hero)
	spr.offset = Vector2(0, -14)
	spr.material = SpriteLib.flash_material()
	spr.animation_finished.connect(_on_anim_finished)
	add_child(spr)

	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(10, 6)
	col.shape = shape
	col.position = Vector2(0, -3)
	add_child(col)

	light = SpriteLib.make_light(Color(1.0, 0.95, 0.88), 110, 0.55)
	light.position = Vector2(0, -10)
	add_child(light)

	camera = Camera2D.new()
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 9.0
	camera.position = Vector2(0, -8)
	add_child(camera)
	_play("idle")


# ---------------------------------------------------------------- rest (bed, chair)

var rest_mode := ""           # "sleep" or "sit" while state == "rest"
var _rest_back := Vector2.ZERO
var _rest_overlay: Node2D
var _z_t := 0.0


## Lie in bed or sit on a chair. seat: where the hero goes; overlay: the
## blanket or chair front drawn over the hero (may be null). Any move,
## attack or OPEN gets up again.
func rest(mode: String, seat: Vector2, face: String, overlay: Node2D) -> void:
	if state != "move":
		return
	_rest_back = global_position
	state = "rest"
	rest_mode = mode
	velocity = Vector2.ZERO
	global_position = seat
	facing = face
	z_index = 1                 # over the bed or chair it is in
	if mode == "sit":
		spr.position.y = 3        # lower, as if seated
	_play("idle", true)
	if mode == "sleep":
		spr.pause()
		spr.frame = 0
	_z_t = 0.6
	if overlay:
		_rest_overlay = overlay
		level.entities.add_child(overlay)


func stand_up() -> void:
	if state != "rest":
		return
	state = "move"
	rest_mode = ""
	z_index = 0
	spr.position.y = 0
	global_position = _rest_back
	if _rest_overlay and is_instance_valid(_rest_overlay):
		_rest_overlay.queue_free()
	_rest_overlay = null
	_play("idle", true)


func _rest_tick(delta: float) -> void:
	velocity = Vector2.ZERO
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if dir.length() > 0.3 or Input.is_action_just_pressed("attack") or Input.is_action_just_pressed("interact"):
		stand_up()
		return
	if rest_mode == "sleep":
		_z_t -= delta
		if _z_t <= 0.0:
			_z_t = 1.1
			level.float_text(global_position + Vector2(8, -28), "z" if randf() < 0.5 else "Z", Color("c9d8ff"))


func is_alive() -> bool:
	return state != "dead"


var _poison_tick := 1.0


func _physics_process(delta: float) -> void:
	invuln = maxf(0.0, invuln - delta)
	shield_t = maxf(0.0, shield_t - delta)
	if Game.poison > 0.0 and state != "dead":
		Game.poison = maxf(0.0, Game.poison - delta)
		_poison_tick -= delta
		spr.self_modulate = Color(0.75, 1.0, 0.6)
		if _poison_tick <= 0.0:
			_poison_tick = 1.0
			var dmg := maxi(1, int(Game.max_hp * 0.03))
			if Game.hp > 1:
				Game.hp = maxi(1, Game.hp - dmg)
				level.float_text(global_position + Vector2(0, -30), "-%d" % dmg, Color("8fe060"))
				Audio.play("poison", 0.1, 0.6)
	elif spr.self_modulate != Color.WHITE:
		spr.self_modulate = Color.WHITE
	if state != "dead":
		spr.modulate.a = 0.35 if (invuln > 0.0 and fmod(invuln, 0.14) < 0.07) else 1.0

	if state == "rest":
		_rest_tick(delta)
		return
	if dash_t > 0.0 and state != "dead":
		dash_t -= delta
		invuln = maxf(invuln, 0.1)
		velocity = dash_v
		move_and_slide()
		return
	match state:
		"dead", "fishing":
			velocity = Vector2.ZERO
		"hurt":
			velocity = knock
			knock = knock.move_toward(Vector2.ZERO, 700.0 * delta)
		"attack":
			velocity = velocity.move_toward(Vector2.ZERO, 900.0 * delta)
			if not hit_done and spr.frame >= 3:
				hit_done = true
				var dir: Vector2 = DIR_VEC[facing]
				level.player_attack(global_position + Vector2(0, -6) + dir * ATTACK_RANGE, ATTACK_RADIUS, Game.attack, global_position)
		"move":
			_move()
	move_and_slide()

	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta * 30.0)
		camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake
	else:
		camera.offset = Vector2.ZERO


func _move() -> void:
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var running := Input.is_action_pressed("run")
	if dir.length() > 0.1:
		facing = _dir_name(dir, facing)
		velocity = dir.normalized() * (RUN_SPEED if running else WALK_SPEED) 
		_play("run" if running else "walk")
	else:
		velocity = Vector2.ZERO
		_play("idle")
	if Input.is_action_just_pressed("attack"):
		state = "attack"
		hit_done = false
		_play("attack", true)
		Audio.play("swing", 0.1)
	elif Input.is_action_just_pressed("interact"):
		level.try_interact(self)


static func _dir_name(v: Vector2, current: String) -> String:
	if absf(v.x) > absf(v.y) + 0.05:
		return "right" if v.x > 0 else "left"
	if absf(v.y) > absf(v.x) + 0.05:
		return "down" if v.y > 0 else "up"
	return current


func _play(anim: String, restart := false) -> void:
	var name := "%s_%s" % [anim, facing]
	spr.speed_scale = Game.aspd if anim == "attack" else 1.0
	if restart or spr.animation != name:
		spr.play(name)


## Re-reads the hero's sheets (after a costume change), keeping the current pose.
func refresh_look() -> void:
	var anim := spr.animation
	spr.sprite_frames = SpriteLib.hero_frames(Game.hero)
	spr.play(anim)


func start_fishing() -> void:
	state = "fishing"
	_play("idle")


func end_fishing() -> void:
	if state == "fishing":
		state = "move"


func take_damage(amount: int, from: Vector2) -> void:
	if state == "dead" or invuln > 0.0 or get_tree().paused:
		return
	if state == "fishing":
		state = "move"
	if shield_t > 0.0:
		amount = maxi(1, amount / 2)
	if randf() < Game.flee:
		level.float_text(global_position + Vector2(0, -30), "MISS", Color("9fe0ff"))
		invuln = 0.3
		return
	amount = Game.reduce_damage(amount)
	Game.hp = maxi(0, Game.hp - amount)
	level.float_text(global_position + Vector2(0, -30), "-%d" % amount, Color("ff6070"))
	shake(4.0)
	Audio.play("hurt")
	Audio.vibrate(60)
	level.on_player_hurt()
	_flash()
	if Game.hp <= 0:
		state = "dead"
		_play("death", true)
		light.energy = 0.4
		died.emit()
		return
	state = "hurt"
	invuln = INVULN_TIME
	knock = (global_position - from).normalized() * 150.0
	_play("hurt", true)


func heal(amount: int) -> void:
	Game.hp = mini(Game.max_hp, Game.hp + amount)


func shake(amount: float) -> void:
	if not Game.settings.get("shake", true):
		return
	_shake = maxf(_shake, amount)


func _flash() -> void:
	var m := spr.material as ShaderMaterial
	m.set_shader_parameter("flash", 1.0)
	var t := create_tween()
	t.tween_method(func(v): m.set_shader_parameter("flash", v), 1.0, 0.0, 0.18)


func _on_anim_finished() -> void:
	if state == "attack" or state == "hurt":
		state = "move"
		_play("idle")
