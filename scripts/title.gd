extends Node2D
## Title screen: pick a hero, press Enter to enter the dungeon.

const VIEW := Vector2(480, 270)
const BTN_CONT := Rect2(150, 214, 180, 18)
const BTN_NEW := Rect2(150, 236, 180, 18)
const BTN_COPY := Rect2(10, 214, 130, 18)
const BTN_PASTE := Rect2(340, 214, 130, 18)
const BTN_GEAR := Rect2(452, 6, 22, 22)
const HERO_NAMES := ["MALE", "FEMALE"]
const SettingsScript := preload("res://scripts/settings_ui.gd")
var settings_ui: Node2D
const HERO_Y := 150.0

var heroes: Array[AnimatedSprite2D] = []
var _off := Vector2.ZERO   # the 480x288 layout is centred in whatever the screen gives
var choice := 0
var _t := 0.0


func _ready() -> void:
	Audio.music("title", 0.5)
	var sl := CanvasLayer.new()
	sl.layer = 50
	add_child(sl)
	settings_ui = SettingsScript.new()
	settings_ui.in_game = false
	sl.add_child(settings_ui)
	choice = maxi(0, Game.HEROES.find(Game.hero))
	if Game.has_save():
		var f := FileAccess.open(Game.SAVE_PATH, FileAccess.READ)
		var d = JSON.parse_string(f.get_as_text())
		if typeof(d) == TYPE_DICTIONARY:
			_save_line = "SAVED: FLOOR %d   LV %d   %dG" % [int(d.get("floor", 1)), int(d.get("level", 1)), int(d.get("gold", 0))]
	var vs := get_viewport_rect().size
	_off = ((vs - VIEW) / 2.0).floor()
	position = _off
	var x0 := -int(_off.x) - 16
	var x1 := int(vs.x - _off.x) + 16
	var cm := CanvasModulate.new()
	cm.color = Color(0.35, 0.32, 0.48)
	add_child(cm)

	# floor strip the heroes stand on
	var floor_tex := SpriteLib.region("res://assets/tiles/dungeon_atlas.png", Rect2(0, 0, 16, 16))
	for x in range(x0, x1, 16):
		for y in range(134, 182, 16):
			var s := Sprite2D.new()
			s.texture = floor_tex
			s.centered = false
			s.position = Vector2(x, y)
			add_child(s)
	var top_tex := SpriteLib.region("res://assets/tiles/dungeon_atlas.png", Rect2(0, 16, 16, 16))
	var mid_tex := SpriteLib.region("res://assets/tiles/dungeon_atlas.png", Rect2(4 * 16, 16, 16, 16))
	var bot_tex := SpriteLib.region("res://assets/tiles/dungeon_atlas.png", Rect2(8 * 16, 16, 16, 16))
	for x in range(x0, x1, 16):
		for pair in [[top_tex, 86], [mid_tex, 102], [bot_tex, 118]]:
			var s := Sprite2D.new()
			s.texture = pair[0]
			s.centered = false
			s.position = Vector2(x, pair[1])
			add_child(s)

	for x in [120, 360]:
		var a := AnimatedSprite2D.new()
		a.sprite_frames = SpriteLib.strip("res://assets/sprites/torch.png", 32, 48, 10)
		a.play("default")
		a.position = Vector2(x, 113)
		add_child(a)
		var l := SpriteLib.make_light(Color(1.0, 0.6, 0.3), 130, 1.2)
		l.set_script(preload("res://scripts/flicker_light.gd"))
		l.position = Vector2(x, 108)
		add_child(l)

	for i in Game.HEROES.size():
		var h := AnimatedSprite2D.new()
		h.sprite_frames = SpriteLib.hero_frames(Game.HEROES[i])
		h.play("idle_down")
		h.position = Vector2(205 + i * 70, HERO_Y)
		h.scale = Vector2(2, 2)
		add_child(h)
		heroes.append(h)
	var hl := SpriteLib.make_light(Color(1, 0.95, 0.85), 90, 0.8)
	hl.position = Vector2(240, HERO_Y)
	add_child(hl)

	var layer := CanvasLayer.new()
	layer.offset = _off
	add_child(layer)
	var ui := Node2D.new()
	ui.draw.connect(_draw_ui.bind(ui))
	layer.add_child(ui)
	set_meta("ui", ui)


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed):
		return
	var pos: Vector2 = event.position - _off
	for i in heroes.size():
		if absf(pos.x - heroes[i].position.x) < 32 and pos.y > 100 and pos.y < 204:
			choice = i
			return
	if BTN_GEAR.grow(3).has_point(pos):
		settings_ui.show_menu()
		return
	if Game.has_save() and BTN_COPY.grow(3).has_point(pos):
		_copy_code()
		return
	if BTN_PASTE.grow(3).has_point(pos):
		_paste_code()
		return
	if Game.has_save() and BTN_CONT.grow(3).has_point(pos):
		Game.continue_game()
	elif BTN_NEW.grow(3).has_point(pos) or (not Game.has_save() and BTN_CONT.grow(3).has_point(pos)):
		_start()


func _copy_code() -> void:
	DisplayServer.clipboard_set(Game.export_code())
	_say("SAVE CODE COPIED. KEEP IT IN NOTES OR A CHAT")


var _confirm_paste := false


func _paste_code() -> void:
	var code := DisplayServer.clipboard_get()
	if not code.strip_edges().begins_with("DX1-"):
		_say("COPY A SAVE CODE TO THE CLIPBOARD FIRST")
		return
	if Game.has_save() and not _confirm_paste:
		_confirm_paste = true
		_say("THIS WILL REPLACE YOUR SAVE. TAP AGAIN")
		return
	_confirm_paste = false
	var err := Game.import_code(code)
	if err != "":
		_say(err)
		return
	choice = maxi(0, Game.HEROES.find(Game.hero))
	_save_line = "SAVED: FLOOR %d   LV %d   %dG" % [Game.floor_num, Game.level, Game.gold]
	_say("SAVE RESTORED. PRESS CONTINUE")


var _msg := ""
var _msg_t := 0.0


func _say(text: String) -> void:
	_msg = text
	_msg_t = 3.0


func _start() -> void:
	Game.hero = Game.HEROES[choice]
	Game.start_new_game()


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
		if Game.has_save():
			Game.continue_game()
		else:
			_start()
	if Input.is_physical_key_pressed(KEY_N) and Game.has_save():
		_start()
	_msg_t = maxf(0.0, _msg_t - delta)


func _draw_ui(ui: Node2D) -> void:
	var bob := roundf(sin(_t * 2.0) * 1.0)
	PixelFont.draw_title(ui, "DungeonX", VIEW.x / 2, -8 + bob, 72, Color("f2b24a"), Color("2a1630"), Color(0.05, 0.03, 0.08, 0.8))
	PixelFont.draw_centered(ui, "HOW DEEP DO YOU DARE TO GO?", VIEW.x / 2, 66, 1, Color("c9d1e8"))

	# hero name plates
	for i in heroes.size():
		var hx := heroes[i].position.x
		var name: String = HERO_NAMES[i]
		var on := i == choice
		var r := Rect2(roundf(hx - 30), 186, 60, 14)
		ui.draw_rect(r, Color("0b0910"))
		ui.draw_rect(r.grow(-1), Color("3a2f5a") if on else Color("1c1828"))
		if on:
			ui.draw_rect(Rect2(r.position.x + 1, r.end.y - 2, r.size.x - 2, 1), Color("e8b44a"))
		PixelFont.draw_centered(ui, name, hx, r.position.y + 3, 1, Color("ffd55a") if on else Color("6c7391"))
	var ax := 205.0 + choice * 70.0
	var ay := 112.0 + roundf(sin(_t * 5.0) * 2.0)
	ui.draw_colored_polygon(PackedVector2Array([Vector2(ax - 4, ay), Vector2(ax + 4, ay), Vector2(ax, ay + 5)]), Color("ffd55a"))

	UIArt.plate(ui, BTN_GEAR)
	ui.draw_texture(UIArt.icon("gear"), BTN_GEAR.position + Vector2(3, 3))
	var touch := TouchControls.wanted()
	var cont := Game.has_save()
	_button(ui, BTN_CONT, "CONTINUE" if cont else "START", true)
	if cont:
		_button(ui, BTN_NEW, "NEW GAME", false)
		PixelFont.draw_centered(ui, _save_line, VIEW.x / 2, 203, 1, Color("8f97b5"))
		_button(ui, BTN_COPY, "COPY SAVE CODE", false)
	_button(ui, BTN_PASTE, "LOAD SAVE CODE", false)
	if _msg_t > 0.0:
		var a := clampf(_msg_t, 0.0, 1.0)
		var w := PixelFont.width(_msg) + 16
		ui.draw_rect(Rect2(VIEW.x / 2 - w / 2, 78, w, 16), Color(0.04, 0.03, 0.07, 0.85 * a))
		PixelFont.draw_centered(ui, _msg, VIEW.x / 2, 82, 1, Color(1, 0.85, 0.5, a))
	var help := "TAP A HERO TO CHOOSE" if touch else ("ENTER CONTINUE   N NEW   ARROWS CHOOSE HERO" if cont else "ARROWS CHOOSE HERO   ENTER START")
	PixelFont.draw_centered(ui, help, VIEW.x / 2, 259, 1, Color("6c7391"))
	PixelFont.draw(ui, "V" + Game.VERSION, Vector2(4, 259), 1, Color("4a4f68"), false)


func _button(ui: Node2D, r: Rect2, label: String, primary: bool) -> void:
	ui.draw_rect(r, Color("0b0910"))
	ui.draw_rect(r.grow(-1), Color("4a3a78") if primary else Color("2a2240"))
	ui.draw_rect(Rect2(r.position + Vector2(1, 1), Vector2(r.size.x - 2, 1)), Color("8f7cd0") if primary else Color("4a4068"))
	ui.draw_rect(Rect2(r.position + Vector2(1, r.size.y - 2), Vector2(r.size.x - 2, 1)), Color("140f22"))
	PixelFont.draw_centered(ui, label, r.position.x + r.size.x / 2, r.position.y + 5, 1, Color.WHITE)


var _save_line := ""
