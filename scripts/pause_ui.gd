extends Node2D
## Pause screen: freezes the game, shows a big PLAY button. Opened from the
## pause button on the HUD, P, or automatically when the app goes to the
## background (home button, a call...).

signal settings_wanted
signal home_wanted

var open := false
var VIEW := Vector2(480, 270)
var play_rect := Rect2()
var menu_rect := Rect2()
var home_rect := Rect2()
var _t := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	z_index = 121


func pause() -> void:
	if open or get_tree().paused:
		return
	open = true
	visible = true
	Audio.play("ui_open", 0.0)
	get_tree().paused = true


func resume() -> void:
	if not open:
		return
	open = false
	visible = false
	Audio.play("ui_close", 0.0)
	get_tree().paused = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		pause()


func _process(delta: float) -> void:
	VIEW = get_viewport_rect().size
	_t += delta
	if open:
		queue_redraw()


func _input(event: InputEvent) -> void:
	if not open:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_P and not get_tree().paused:
			pause()
			get_viewport().set_input_as_handled()
		return
	get_viewport().set_input_as_handled()
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_P, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_ESCAPE]:
			resume()
	elif event is InputEventMouseButton and event.pressed:
		if home_rect.size.x > 0 and home_rect.grow(3).has_point(event.position):
			resume()
			home_wanted.emit()
		elif menu_rect.grow(3).has_point(event.position):
			resume()
			settings_wanted.emit()
		elif play_rect.grow(4).has_point(event.position):
			resume()


func _draw() -> void:
	if not open:
		return
	draw_rect(Rect2(Vector2.ZERO, VIEW), Color(0.02, 0.01, 0.05, 0.7))
	var cx := VIEW.x / 2.0
	var cy := VIEW.y / 2.0
	PixelFont.draw_title(self, "Paused", cx, cy - 78, 48, Color("f2b24a"), Color("2a1630"), Color(0, 0, 0, 0.6))
	var pulse := 1.0 + 0.04 * sin(_t * 4.0)
	var r := 26.0 * pulse
	UIArt.round_button(self, Vector2(cx, cy + 6), r, Color("d8a03c"), false, 1.0)
	# play triangle, centred on its centroid so it sits optically in the middle
	var bc := Vector2(cx, cy + 6)
	var tw := r * 0.62
	var th := r * 0.72
	var tri := PackedVector2Array([bc + Vector2(-tw / 3.0, -th), bc + Vector2(-tw / 3.0, th), bc + Vector2(tw * 2.0 / 3.0, 0)])
	var sh := PackedVector2Array()
	for q in tri:
		sh.append((q + Vector2(1, 2)).round())
	draw_colored_polygon(sh, Color(0, 0, 0, 0.45))
	var tr := PackedVector2Array()
	for q in tri:
		tr.append(q.round())
	draw_colored_polygon(tr, Color("f4ecd8"))
	play_rect = Rect2(cx - r, cy + 6 - r, r * 2, r * 2)
	PixelFont.draw_centered(self, "PLAY", cx, cy + 40, 1, Color.WHITE)
	var can_home := Game.floor_num > 0 and Game.special == ""
	if can_home:
		menu_rect = Rect2(cx - 86, cy + 58, 80, 16)
		home_rect = Rect2(cx + 6, cy + 58, 80, 16)
		UIArt.plate(self, home_rect, Color(0.16, 0.1, 0.26, 0.9), Color("6a4fb0"))
		PixelFont.draw_centered(self, "GO HOME", home_rect.get_center().x, home_rect.position.y + 5, 1, Color("c9b0ff"))
	else:
		menu_rect = Rect2(cx - 40, cy + 58, 80, 16)
		home_rect = Rect2()
	UIArt.plate(self, menu_rect)
	PixelFont.draw_centered(self, "SETTINGS", menu_rect.get_center().x, menu_rect.position.y + 5, 1, Color("8f97b5"))
	UIArt.tiny_centered(self, "THE DUNGEON WAITS FOR YOU", cx, cy + 82, Color("6f7898"))
