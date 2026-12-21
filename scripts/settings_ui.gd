extends Node2D
## Settings window: music and sound volume, screen shake, vibration, damage
## numbers, plus save / save code / back to title when opened in a dungeon.
## Pauses the game while open. Keys: up/down pick, left/right change, Enter, Esc.

signal closed

const SIZE := Vector2(236, 196)
const C_BG := Color("191524")
const C_GOLD := Color("e8b44a")
const C_TEXT := Color("d8dcf0")
const C_MUTED := Color("8a90ae")

var open := false
var in_game := true
var sel := 0
var msg := ""
var msg_time := 0.0
var _confirm_quit := false
var VIEW := Vector2(480, 270)
var panel := Rect2()
var _rows: Array[Rect2] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	z_index = 120


func _items() -> Array:
	var out := [
		["MUSIC", "vol", "music"], ["SOUND FX", "vol", "sfx"], ["SCREEN SHAKE", "bool", "shake"],
		["VIBRATION", "bool", "vibrate"], ["DAMAGE NUMBERS", "bool", "damage_numbers"],
	]
	if in_game:
		out += [["SAVE GAME", "btn", "save"], ["COPY SAVE CODE", "btn", "code"], ["BACK TO TITLE", "btn", "quit"]]
	out.append(["CLOSE", "btn", "close"])
	return out


func show_menu() -> void:
	open = true
	visible = true
	sel = 0
	_confirm_quit = false
	Audio.play("ui_open", 0.0)
	get_tree().paused = true


func close() -> void:
	if not open:
		return
	open = false
	visible = false
	Game.save_settings()
	Audio.play("ui_close", 0.0)
	get_tree().paused = false
	closed.emit()


func _process(delta: float) -> void:
	if not open:
		return
	VIEW = get_viewport_rect().size
	var h := 40.0 + _items().size() * 16.0
	panel = Rect2(((VIEW - Vector2(SIZE.x, h)) / 2.0).floor(), Vector2(SIZE.x, h))
	msg_time = maxf(0.0, msg_time - delta)
	queue_redraw()


func _say(t: String) -> void:
	msg = t
	msg_time = 2.2


func _change(i: int, dir: int) -> void:
	var it: Array = _items()[i]
	match it[1]:
		"vol":
			var v := clampf(snappedf(float(Game.settings[it[2]]) + 0.1 * dir, 0.1), 0.0, 1.0)
			Game.settings[it[2]] = v
			Audio.apply_volume()
			Audio.play("ui_click", 0.0)
		"bool":
			Game.settings[it[2]] = not Game.settings[it[2]]
			Audio.play("ui_click", 0.0)
			if it[2] == "vibrate":
				Audio.vibrate(50)
		"btn":
			if dir != 0:
				return
			_press(it[2])


func _press(id: String) -> void:
	Audio.play("ui_click", 0.0)
	match id:
		"save":
			Game.save()
			_say("GAME SAVED")
		"code":
			Game.save()
			DisplayServer.clipboard_set(Game.export_code())
			_say("SAVE CODE COPIED")
		"quit":
			if not _confirm_quit:
				_confirm_quit = true
				_say("TAP AGAIN TO LEAVE. PROGRESS IS SAVED")
				return
			Game.save()
			close()
			Game.to_title()
		"close":
			close()


func _input(event: InputEvent) -> void:
	if not open:
		return
	var n := _items().size()
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_UP, KEY_W:
				sel = (sel - 1 + n) % n
			KEY_DOWN, KEY_S:
				sel = (sel + 1) % n
			KEY_LEFT, KEY_A:
				_change(sel, -1)
			KEY_RIGHT, KEY_D:
				_change(sel, 1)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_J:
				_change(sel, 0 if _items()[sel][1] != "vol" else 1)
			KEY_ESCAPE, KEY_BACKSPACE:
				close()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed:
		get_viewport().set_input_as_handled()
		var p: Vector2 = event.position
		if not panel.has_point(p):
			close()
			return
		for i in _rows.size():
			var r := _rows[i]
			if r.has_point(p):
				sel = i
				var it: Array = _items()[i]
				if it[1] == "vol":
					_change(i, -1 if p.x < r.end.x - 52 else 1)
				else:
					_change(i, 0 if it[1] == "btn" else 1)
				return
	elif event is InputEventScreenTouch:
		get_viewport().set_input_as_handled()


func _draw() -> void:
	if not open:
		return
	draw_rect(Rect2(Vector2.ZERO, VIEW), Color(0.02, 0.01, 0.04, 0.72))
	UIArt.plate(self, panel, C_BG, Color("4a4068"))
	UIArt.plate(self, panel.grow(-3), C_BG, Color("2e2846"))
	draw_texture(UIArt.icon("gear"), panel.position + Vector2(8, 6))
	PixelFont.draw(self, "SETTINGS", panel.position + Vector2(28, 10), 1, C_GOLD)
	_rows.clear()
	var y := panel.position.y + 30
	var items := _items()
	for i in items.size():
		var it: Array = items[i]
		var r := Rect2(panel.position.x + 8, y, panel.size.x - 16, 14)
		_rows.append(r)
		var on := i == sel
		if on:
			draw_rect(r, Color(0.9, 0.7, 0.3, 0.14))
			draw_rect(Rect2(r.position, Vector2(2, r.size.y)), C_GOLD)
		var tc := C_TEXT if on else C_MUTED
		if it[1] == "btn":
			var col := Color("ff9aa6") if it[2] == "quit" else tc
			PixelFont.draw(self, it[0], r.position + Vector2(6, 4), 1, col, on)
		else:
			PixelFont.draw(self, it[0], r.position + Vector2(6, 4), 1, tc, on)
			if it[1] == "vol":
				var v := float(Game.settings[it[2]])
				var bx := r.end.x - 74
				UIArt.tiny(self, "-", Vector2(bx, r.position.y + 5), tc)
				for k in 10:
					var lit := k < int(round(v * 10))
					draw_rect(Rect2(bx + 6 + k * 5, r.position.y + 4, 4, 6), C_GOLD if lit else Color("2a2440"))
				UIArt.tiny(self, "+", Vector2(bx + 58, r.position.y + 5), tc)
			else:
				var b: bool = Game.settings[it[2]]
				var sw := Rect2(r.end.x - 30, r.position.y + 2, 26, 10)
				UIArt.socket(self, sw, Color("2f8a52") if b else Color("2a2440"))
				var knob := Rect2(sw.position.x + (14 if b else 2), sw.position.y + 2, 10, 6)
				draw_rect(knob, Color("e6eaf6") if b else Color("6f7898"))
				UIArt.tiny(self, "ON" if b else "OFF", Vector2(sw.position.x - (12 if b else 15), sw.position.y + 3), Color("8fe0a8") if b else C_MUTED)
		y += 16
	if msg_time > 0.0:
		PixelFont.draw_centered(self, msg, panel.get_center().x, panel.end.y + 6, 1, Color(1, 0.9, 0.6, clampf(msg_time / 0.4, 0.0, 1.0)))
