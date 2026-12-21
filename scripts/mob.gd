extends CharacterBody2D
## Any monster: slime, orc, vampire, predator plant. Stats from MobDB, scaled by
## floor depth and grade (normal, elite, champion, boss).

const ATTACK_DIST := 20.0
const HIT_DIST := 16.0
const SLAM_RADIUS := 40.0

var level: Node
var player: Node2D
var type_id := "slime1"
var grade := "normal"
var info: Dictionary
var gdata: Dictionary
var display_name := ""
var element := "earth"
var max_hp := 10
var hp := 10
var atk := 3
var walk_speed := 22.0
var chase_speed := 44.0
var aggro := 100.0
var state := "idle"          # idle, chase, attack, hurt, dead, slam
var facing := "down"
var wander := Vector2.ZERO
var timer := 0.0
var cooldown := 0.0
var slam_timer := 5.0
var knock := Vector2.ZERO
var lunge := Vector2.ZERO
var hit_done := false
var engaged := false
var spr: AnimatedSprite2D
var last_good := Vector2.ZERO
var slow_t := 0.0            # frost: half speed while > 0
## Each family has one move with a warning first:
##   slime hop (leaps onto you), orc charge (rushes in a line),
##   vampire blink (vanishes, strikes from behind), plant spit (poison shot).
var special_cd := 0.0
var charge_v := Vector2.ZERO
var charge_t := 0.0
var _charge_hit := false
var _scale := 1
var _attack_frames := 8


func setup(id: String, grade_id: String, floor_num: int, lvl: Node, target: Node2D) -> void:
	type_id = id
	grade = grade_id
	level = lvl
	player = target
	info = MobDB.MOBS[id]
	gdata = MobDB.GRADES[grade_id]
	element = info.element
	display_name = info.name
	var pw := MobDB.power(floor_num)
	max_hp = int(round(info.hp * pw * gdata.hp))
	hp = max_hp
	atk = maxi(1, int(round(info.atk * MobDB.power_atk(floor_num) * gdata.atk)))
	walk_speed = info.walk
	chase_speed = info.chase * (1.0 + 0.02 * mini(floor_num - 1, 15))
	aggro = 110.0 if grade == "normal" else 150.0
	_scale = gdata.scale
	add_to_group("enemy")
	collision_layer = 4
	collision_mask = 1 | 4
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING

	var foot: int = MobDB.sheets()[id].foot
	_attack_frames = int(MobDB.sheets()[id].frames.attack)
	spr = AnimatedSprite2D.new()
	spr.sprite_frames = SpriteLib.mob_frames(id)
	var fsize: int = int(MobDB.sheets()[id].get("size", 64))
	spr.offset = Vector2(0, fsize / 2.0 - foot + 1)
	spr.scale = Vector2(_scale, _scale)
	spr.material = SpriteLib.flash_material(gdata.outline)
	spr.animation_finished.connect(_on_anim_finished)
	add_child(spr)

	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = (8 if info.get("big", false) else 5) * _scale
	col.shape = shape
	col.position = Vector2(0, -3 * _scale)
	add_child(col)

	if info.has("light") or grade == "boss" or grade == "champion":
		var lc: Color = info.get("light", gdata.outline)
		var l := SpriteLib.make_light(lc, 40 * _scale, 0.7)
		l.position = Vector2(0, -8 * _scale)
		add_child(l)
	if grade == "elite" or grade == "champion":
		var tag := Node2D.new()
		tag.name = "GradeTag"
		tag.z_index = 40
		tag.position = Vector2(0, (-40 if info.get("big", false) else -30) * _scale)
		var tag_col: Color = gdata.outline
		var txt: String = gdata.name
		# small 3x5 badge: a gem, then the grade name
		tag.draw.connect(func():
			var w := UIArt.tiny_width(txt) + 6
			var x0 := -roundf(w / 2.0)
			tag.draw_rect(Rect2(x0 - 1, -1, w + 2, 8), Color(0.03, 0.02, 0.06, 0.55))
			tag.draw_rect(Rect2(x0 + 1, 2, 2, 2), tag_col)
			UIArt.tiny(tag, txt, Vector2(x0 + 5, 0), tag_col, false))
		add_child(tag)
	timer = randf_range(0.2, 1.5)
	special_cd = randf_range(1.5, 3.5)
	_play("idle")


func is_alive() -> bool:
	return state != "dead"


func is_boss() -> bool:
	return grade == "boss"


func _physics_process(delta: float) -> void:
	if state == "dead":
		return
	cooldown -= delta
	special_cd -= delta
	match state:
		"special":
			velocity = Vector2.ZERO
		"charge":
			charge_t -= delta
			velocity = charge_v
			if not _charge_hit and player.is_alive() and global_position.distance_to(player.global_position) < 14.0 * _scale:
				_charge_hit = true
				player.take_damage(int(atk * 1.25), global_position)
			if charge_t <= 0.0 or get_slide_collision_count() > 0:
				state = "chase"
				cooldown = 0.6
		"hurt":
			velocity = knock
			knock = knock.move_toward(Vector2.ZERO, 500.0 * delta)
		"attack":
			velocity = lunge
			lunge = lunge.move_toward(Vector2.ZERO, 260.0 * delta)
			var f := spr.frame
			if not hit_done and f >= int(_attack_frames * 0.4) and f <= int(_attack_frames * 0.75):
				if player.is_alive() and global_position.distance_to(player.global_position) < HIT_DIST * _scale:
					hit_done = true
					player.take_damage(atk, global_position)
					if type_id.begins_with("plant") and randf() < 0.3:
						level.poison_player(4.0)
		"slam":
			velocity = Vector2.ZERO
		_:
			_think(delta)
	if slow_t > 0.0:
		slow_t -= delta
		velocity *= 0.5
		spr.modulate = Color(0.7, 0.85, 1.2)
	elif spr.modulate != Color.WHITE:
		spr.modulate = Color.WHITE
	move_and_slide()
	_stay_on_floor()


## Safety net: crowding or knockback can squeeze a body into a wall tile;
## if that happens, put it back where it last stood on open floor.
func _stay_on_floor() -> void:
	if level.gen.is_floor_v(level.to_cell(global_position)):
		last_good = global_position
	elif last_good != Vector2.ZERO:
		global_position = last_good
		velocity = Vector2.ZERO
		knock = Vector2.ZERO
		lunge = Vector2.ZERO


func _think(delta: float) -> void:
	var to_p := player.global_position - global_position
	var d := to_p.length()
	var sees: bool = player.is_alive() and d < aggro and level.has_los(global_position, player.global_position)
	if sees or (engaged and player.is_alive() and d < aggro * 1.6):
		if not engaged:
			engaged = true
			level.on_mob_engaged(self)
		state = "chase"
		facing = _dir_name(to_p)
		if is_boss():
			slam_timer -= delta
			if slam_timer <= 0.0 and d < 90.0:
				_start_slam()
				return
		if special_cd <= 0.0 and d > 34.0 and d < 130.0 and sees:
			_start_special(to_p)
			return
		if d < ATTACK_DIST * _scale and cooldown <= 0.0:
			state = "attack"
			hit_done = false
			lunge = to_p.normalized() * 70.0
			_play("attack", true)
			return
		velocity = to_p.normalized() * chase_speed if d > 10.0 * _scale else Vector2.ZERO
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


## Boss move: a red ring warns for 0.8 s, then everything inside is hit.
func _start_slam() -> void:
	state = "slam"
	slam_timer = randf_range(5.0, 7.0)
	_play("idle")
	var ring: Node2D = level.telegraph(global_position, SLAM_RADIUS, 0.8, self)
	await get_tree().create_timer(0.8).timeout
	if state == "dead" or not is_instance_valid(self):
		return
	_play("attack", true)
	player.shake(5.0)
	level.spawn_debris(global_position, Color("6a5a7a"))
	level.fx("slam", global_position + Vector2(0, 4), SLAM_RADIUS / 40.0)
	if player.is_alive() and player.global_position.distance_to(global_position) < SLAM_RADIUS:
		player.take_damage(int(atk * 1.3), global_position)
	if is_instance_valid(ring):
		ring.queue_free()
	state = "chase"


## Which move each family uses (the four originals use their own name).
const MOVE_OF := {"sprout": "slime", "mimic": "slime", "golem": "slime", "beetle": "orc", "bee": "orc", "bat": "orc",
	"mole": "vamp", "wisp": "vamp", "imp": "vamp", "doll": "vamp", "shroom": "plant", "snail": "plant", "eye": "plant", "candle": "plant"}


func _special_wait() -> float:
	match grade:
		"elite":
			return randf_range(3.0, 4.5)
		"champion", "boss":
			return randf_range(2.5, 3.5)
	return randf_range(4.5, 7.0)


func _flash(v: float) -> void:
	(spr.material as ShaderMaterial).set_shader_parameter("flash", v)


func _start_special(to_p: Vector2) -> void:
	special_cd = _special_wait()
	var fam := type_id.rstrip("0123456789")
	fam = MOVE_OF.get(fam, fam)
	match fam:
		"slime":
			_hop()
		"orc":
			_charge(to_p)
		"vamp":
			_blink()
		"plant":
			_spit()


## Slime: squash, a ring where it will land, then it drops onto that spot.
func _hop() -> void:
	state = "special"
	var target: Vector2 = player.global_position
	_play("idle")
	var ring: Node2D = level.telegraph(target, 20.0 * _scale, 0.7, self)
	var t := create_tween()
	t.tween_property(spr, "scale", Vector2(1.25, 0.75) * _scale, 0.3)
	t.tween_property(spr, "scale", Vector2(0.8, 1.25) * _scale, 0.1)
	t.tween_property(self, "global_position", target, 0.3).set_trans(Tween.TRANS_QUAD)
	t.parallel().tween_property(spr, "position:y", -14.0, 0.15).set_ease(Tween.EASE_OUT)
	t.tween_property(spr, "position:y", 0.0, 0.0)
	t.tween_property(spr, "scale", Vector2(_scale, _scale), 0.08)
	await t.finished
	if state == "dead" or not is_instance_valid(self):
		return
	if is_instance_valid(ring):
		ring.queue_free()
	level.spawn_debris(global_position, Color("7ab070"))
	if player.is_alive() and player.global_position.distance_to(global_position) < 22.0 * _scale:
		player.take_damage(atk, global_position)
	if not level.gen.is_floor_v(level.to_cell(global_position)):
		global_position = last_good
	state = "chase"


## Orc: glows white while it braces, then rushes in a straight line.
func _charge(to_p: Vector2) -> void:
	state = "special"
	_play("idle")
	var dir := to_p.normalized()
	var line: Node2D = level.telegraph(global_position + dir * 50.0, 10.0, 0.55, self)
	for k in 3:
		_flash(0.8)
		await get_tree().create_timer(0.09).timeout
		_flash(0.0)
		await get_tree().create_timer(0.09).timeout
		if state == "dead" or not is_instance_valid(self):
			return
	if is_instance_valid(line):
		line.queue_free()
	charge_v = dir * 210.0
	charge_t = 0.45
	_charge_hit = false
	state = "charge"
	facing = _dir_name(dir)
	_play("run", true)


## Vampire: fades out, comes back right behind you and strikes.
func _blink() -> void:
	state = "special"
	var t := create_tween()
	t.tween_property(self, "modulate:a", 0.0, 0.25)
	await t.finished
	if state == "dead" or not is_instance_valid(self):
		return
	var back: Vector2 = -Player_dir()
	var spot: Vector2 = player.global_position + back * 22.0
	if level.gen.is_floor_v(level.to_cell(spot)):
		global_position = spot
	await get_tree().create_timer(0.15).timeout
	if state == "dead" or not is_instance_valid(self):
		return
	modulate.a = 1.0
	var to_p: Vector2 = player.global_position - global_position
	facing = _dir_name(to_p)
	state = "attack"
	hit_done = false
	lunge = to_p.normalized() * 50.0
	_play("attack", true)


func Player_dir() -> Vector2:
	var f: String = player.facing
	return {"down": Vector2.DOWN, "up": Vector2.UP, "left": Vector2.LEFT, "right": Vector2.RIGHT}.get(f, Vector2.DOWN)


## Plant: rears back and spits a slow poison ball.
func _spit() -> void:
	state = "special"
	_play("attack", true)
	_flash(0.5)
	await get_tree().create_timer(0.35).timeout
	if state == "dead" or not is_instance_valid(self):
		return
	_flash(0.0)
	var b := Hazards.Spit.new()
	b.level = level
	b.dmg = atk
	b.position = global_position + Vector2(0, -8)
	b.dir = (player.global_position - b.position).normalized()
	level.entities.add_child(b)
	Audio.play("gas", 0.1)
	state = "chase"
	cooldown = 0.5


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
	if Game.settings.get("damage_numbers", true):
		level.float_text(global_position + Vector2(0, -24 * _scale), str(amount), Color.WHITE)
	Audio.play("hit")
	var m := spr.material as ShaderMaterial
	m.set_shader_parameter("flash", 1.0)
	create_tween().tween_method(func(v): m.set_shader_parameter("flash", v), 1.0, 0.0, 0.15)
	if not engaged:
		engaged = true
		level.on_mob_engaged(self)
	var push := 160.0 / (_scale * (2.0 if grade == "boss" else 1.0))
	knock = (global_position - from).normalized() * push
	if hp <= 0:
		state = "dead"
		collision_layer = 0
		collision_mask = 0
		# the grade colour is only an aura of the living: the corpse is plain
		(spr.material as ShaderMaterial).set_shader_parameter("outline", Color(0, 0, 0, 0))
		if has_node("GradeTag"):
			get_node("GradeTag").queue_free()
		_play("death", true)
		Audio.play("mob_die")
		var fam := type_id.rstrip("0123456789")
		if grade == "boss" or grade == "champion":
			level.fx("burst_fire", global_position + Vector2(0, -8), 1.6 if grade == "boss" else 1.1, Color(1, 0.95, 0.7))
		elif type_id == "jelly1":
			level.fx("splat", global_position + Vector2(0, 2), 1.1)
		elif type_id == "jelly2":
			level.fx("frost_ring", global_position + Vector2(0, -4), 0.5)
		elif type_id == "jelly3" or fam == "phoenix":
			level.fx("burst_fire", global_position + Vector2(0, -8), 0.9)
		elif fam == "fungus":
			level.fx("spores", global_position + Vector2(0, -6), 0.8)
		level.on_mob_killed(self)
		return
	if grade == "boss" or grade == "champion":
		return  # big monsters do not flinch
	Audio.play("mob_hurt", 0.12)
	state = "hurt"
	cooldown = 0.5
	_play("hurt", true)


func _on_anim_finished() -> void:
	match state:
		"dead":
			var t := create_tween()
			t.tween_property(self, "modulate:a", 0.0, 0.5)
			t.tween_callback(queue_free)
		"hurt":
			state = "chase"
		"attack":
			state = "chase"
			cooldown = randf_range(0.7, 1.1)
		"special":
			pass
