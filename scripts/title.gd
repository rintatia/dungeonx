extends Node2D
## Title screen: pick a hero, press Enter to enter the dungeon.

const VIEW := Vector2(480, 270)

var heroes: Array[AnimatedSprite2D] = []
var choice := 0
var _t := 0.0


func _ready() -> void:
	choice = maxi(0, Game.HEROES.find(Game.hero))
	var cm := CanvasModulate.new()
	cm.color = Color(0.35, 0.32, 0.48)
	add_child(cm)

	# floor strip the heroes stand on
	var floor_tex := SpriteLib.region("res://assets/tiles/dungeon_atlas.png", Rect2(0, 0, 16, 16))
	for x in range(0, int(VIEW.x), 16):
		for y in range(150, 214, 16):
			var s := Sprite2D.new()
			s.texture = floor_tex
			s.centered = false
			s.position = Vector2(x, y)
			add_child(s)
	var top_tex := SpriteLib.region("res://assets/tiles/dungeon_atlas.png", Rect2(0, 16, 16, 16))
	var mid_tex := SpriteLib.region("res://assets/tiles/dungeon_atlas.png", Rect2(4 * 16, 16, 16, 16))
	var bot_tex := SpriteLib.region("res://assets/tiles/dungeon_atlas.png", Rect2(8 * 16, 16, 16, 16))
	for x in range(0, int(VIEW.x), 16):
		for pair in [[top_tex, 102], [mid_tex, 118], [bot_tex, 134]]:
			var s := Sprite2D.new()
			s.texture = pair[0]
			s.centered = false
			s.position = Vector2(x, pair[1])
			add_child(s)

	for x in [120, 360]:
		var a := AnimatedSprite2D.new()
		a.sprite_frames = SpriteLib.strip("res://assets/sprites/torch.png", 32, 48, 10)
		a.play("default")
		a.position = Vector2(x, 129)
		add_child(a)
		var l := SpriteLib.make_light(Color(1.0, 0.6, 0.3), 130, 1.2)
		l.set_script(preload("res://scripts/flicker_light.gd"))
		l.position = Vector2(x, 124)
		add_child(l)

	for i in Game.HEROES.size():
		var h := AnimatedSprite2D.new()
		h.sprite_frames = SpriteLib.hero_frames(Game.HEROES[i])
		h.play("idle_down")
		h.position = Vector2(205 + i * 70, 172)
		h.scale = Vector2(2, 2)
		add_child(h)
		heroes.append(h)
	var hl := SpriteLib.make_light(Color(1, 0.95, 0.85), 90, 0.8)
	hl.position = Vector2(240, 172)
	add_child(hl)

	var layer := CanvasLayer.new()
	add_child(layer)
	var ui := Node2D.new()
	ui.draw.connect(_draw_ui.bind(ui))
	layer.add_child(ui)
	set_meta("ui", ui)


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed):
		return
	var pos: Vector2 = event.position
	for i in heroes.size():
		if absf(pos.x - heroes[i].position.x) < 30 and pos.y > 110 and pos.y < 205:
			if choice == i:
				_start()
			choice = i
			return
	if pos.y >= 205:
		_start()


func _start() -> void:
	Game.hero = Game.HEROES[choice]
	Game.start_run()


func _process(delta: float) -> void:
	_t += delta
	if Input.is_action_just_pressed("move_left"):
		choice = (choice + Game.HEROES.size() - 1) % Game.HEROES.size()
	if Input.is_action_just_pressed("move_right"):
		choice = (choice + 1) % Game.HEROES.size()
	for i in heroes.size():
		var sel := i == choice
		heroes[i].modulate = Color.WHITE if sel else Color(0.45, 0.45, 0.55)
		var want := "walk_down" if sel else "idle_down"
		if heroes[i].animation != want:
			heroes[i].play(want)
	(get_meta("ui") as Node2D).queue_redraw()
	if Input.is_action_just_pressed("confirm") or Input.is_action_just_pressed("attack"):
		_start()


func _draw_ui(ui: Node2D) -> void:
	var bob := roundf(sin(_t * 2.0) * 1.5)
	PixelFont.draw_centered(ui, "DUNGEONX", VIEW.x / 2 + 2, 34 + bob + 2, 7, Color("2a1f3d"), false)
	PixelFont.draw_centered(ui, "DUNGEONX", VIEW.x / 2, 34 + bob, 7, Color("f2a23a"), false)
	PixelFont.draw_centered(ui, "HOW DEEP CAN YOU GO?", VIEW.x / 2, 80, 1, Color("c9d1e8"))

	var x := 205.0 + choice * 70.0
	var ay := 141.0 + roundf(sin(_t * 5.0) * 2.0)
	PixelFont.draw_centered(ui, "V", x, ay, 1, Color("ffd55a"))
	PixelFont.draw_centered(ui, "CHOOSE YOUR HERO" if TouchControls.wanted() else "< CHOOSE YOUR HERO >", VIEW.x / 2, 222, 1, Color("8f97b5"))
	var touch := TouchControls.wanted()
	if fmod(_t, 1.0) < 0.7:
		PixelFont.draw_centered(ui, "TAP TO START" if touch else "PRESS ENTER", VIEW.x / 2, 236, 2, Color.WHITE)
	var help := "TAP A HERO TO CHOOSE" if touch else "WASD MOVE   J ATTACK   SHIFT RUN   E OPEN"
	PixelFont.draw_centered(ui, help, VIEW.x / 2, 258, 1, Color("6c7391"))
	PixelFont.draw(ui, "V" + ProjectSettings.get_setting("application/config/version", "0"), Vector2(4, 260), 1, Color("4a4f68"), false)
