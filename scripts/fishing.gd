extends Node2D
## A fishing attempt: bobber on the water, wait for the bite, press OPEN or
## ATTACK while the "!" shows. Moving away cancels.

var level: Node
var player: Node2D
var pond: Node2D
var state := "wait"     # wait, bite, done
var timer := 0.0
var bob: Vector2
var age := 0.0


func start(lvl: Node, p: Node2D, pd: Node2D) -> void:
	level = lvl
	player = p
	pond = pd
	z_index = 45
	bob = pond.edge_point(p.global_position)
	timer = randf_range(1.2, 3.6)
	level.toast("FISHING... WAIT FOR THE BITE")
	pond.ripple(bob)


func _process(delta: float) -> void:
	if state == "done":
		return
	age += delta
	if not is_instance_valid(player) or not player.is_alive() or player.state != "fishing" or Input.get_vector("move_left", "move_right", "move_up", "move_down").length() > 0.3:
		_finish("")
		return
	timer -= delta
	var pressed := age > 0.25 and (Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("attack"))
	if state == "wait":
		if pressed:
			_finish("TOO EARLY. THE FISH SWAM OFF")
			return
		if timer <= 0.0:
			state = "bite"
			Audio.play("fish_bite")
			Audio.vibrate(30)
			timer = 0.75
			pond.ripple(bob)
	elif state == "bite":
		if pressed:
			_catch()
			return
		if timer <= 0.0:
			_finish("IT GOT AWAY")
			return
	queue_redraw()


func _catch() -> void:
	pond.fish_left -= 1
	var roll := randf()
	var fish: String = "fish_gold" if roll < 0.05 else ("fish_cave" if roll < 0.25 else level.theme.get("fish", "fish_cave"))
	level.spawn_item(bob, fish)
	pond.ripple(bob)
	level.float_text(player.global_position + Vector2(0, -34), "CATCH!", Color("9fe0ff"))
	Audio.play("fish_catch", 0.0)
	_finish("")


func _finish(msg: String) -> void:
	state = "done"
	if msg != "":
		level.toast(msg)
	if is_instance_valid(player):
		player.end_fishing()
	queue_free()


func _draw() -> void:
	var dip := 1.0 if state == "bite" and fmod(Time.get_ticks_msec() / 120.0, 2.0) < 1.0 else 0.0
	var b := bob - global_position
	var hand := player.global_position - global_position + Vector2(0, -14)
	draw_line(hand, b, Color(0.85, 0.85, 0.9, 0.6), 1.0)
	draw_rect(Rect2(b + Vector2(-1, -2 + dip), Vector2(3, 3)), Color("e8475a"))
	draw_rect(Rect2(b + Vector2(-1, 1 + dip), Vector2(3, 1)), Color.WHITE)
	if state == "bite":
		PixelFont.draw_centered(self, "!", hand.x, hand.y - 26, 2, Color("ffd55a"))
