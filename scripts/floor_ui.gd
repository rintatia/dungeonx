extends Node2D
## The home magic circle: choose where to go down. Floor 1, the first floor
## after every beaten boss, and the deepest floor reached.

signal chosen(floor_num: int)

const W := 230.0
const ROW := 18
const ROWS := 8

var open := false
var VIEW := Vector2(480, 270)
var panel := Rect2()
var floors: Array[int] = []
var sel := 0
var scroll := 0
var _rows: Array[Rect2] = []
var _go := Rect2()
var _close := Rect2()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	z_index = 120


static func choices() -> Array[int]:
	var s := {1: true}
	for f in Game.cleared:
		s[int(f) + 1] = true
	s[maxi(1, Game.deepest)] = true
	var out: Array[int] = []
	for f in s:
		if f <= maxi(1, Game.deepest):
			out.append(f)
	out.sort()
	return out


func show_floors() -> void:
	floors = choices()
	sel = floors.size() - 1
	scroll = maxi(0, floors.size() - ROWS)
	open = true
	visible = true
	Audio.play("ui_open", 0.0)
	get_tree().paused = true


func close() -> void:
	if not open:
		return
	open = false
	visible = false
	Audio.play("ui_close", 0.0)
	get_tree().paused = false


func _go_down() -> void:
	var f := floors[sel]
	close()
	chosen.emit(f)


func _process(_delta: float) -> void:
	VIEW = get_viewport_rect().size
	var h := 52.0 + mini(ROWS, maxi(1, floors.size())) * ROW + 30
	panel = Rect2(floorf((VIEW.x - W) / 2.0), floorf((VIEW.y - h) / 2.0), W, h)
	_close = Rect2(panel.end.x - 22, panel.position.y + 5, 16, 16)
	if open:
		queue_redraw()


func _input(event: InputEvent) -> void:
	if not open:
		return
	get_viewport().set_input_as_handled()
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE, KEY_BACKSPACE:
				close()
			KEY_UP, KEY_W:
				_pick(sel - 1)
			KEY_DOWN, KEY_S:
				_pick(sel + 1)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E:
				_go_down()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			scroll = maxi(0, scroll - 1)
			return
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			scroll = clampi(scroll + 1, 0, maxi(0, floors.size() - ROWS))
			return
		if _close.grow(5).has_point(event.position) or not panel.has_point(event.position):
			close()
			return
		if _go.grow(2).has_point(event.position):
			_go_down()
			return
		for i in _rows.size():
			if _rows[i].has_point(event.position):
				if scroll + i == sel:
					_go_down()
				else:
					_pick(scroll + i)
				return


func _pick(i: int) -> void:
	sel = clampi(i, 0, floors.size() - 1)
	if sel < scroll:
		scroll = sel
	elif sel >= scroll + ROWS:
		scroll = sel - ROWS + 1
	Audio.play("ui_click", 0.0)


func _draw() -> void:
	if not open:
		return
	draw_rect(Rect2(Vector2.ZERO, VIEW), Color(0.02, 0.01, 0.05, 0.7))
	UIArt.plate(self, panel, Color("191524"), Color("6a4fb0"))
	PixelFont.draw_centered(self, "MAGIC CIRCLE", panel.get_center().x, panel.position.y + 8, 1, Color("c9b0ff"))
	UIArt.tiny_centered(self, "WHERE DO YOU GO DOWN?", panel.get_center().x, panel.position.y + 21, Color("8a90ae"))
	UIArt.plate(self, _close, Color("3a1a24"))
	PixelFont.draw_centered(self, "X", _close.get_center().x, _close.position.y + 5, 1, Color("ff9aa6"), false)
	_rows.clear()
	var y := panel.position.y + 32
	for i in range(scroll, mini(floors.size(), scroll + ROWS)):
		var f := floors[i]
		var r := Rect2(panel.position.x + 8, y, W - 16, ROW - 2)
		_rows.append(r)
		var on := i == sel
		draw_rect(r, Color(0.55, 0.4, 1.0, 0.2) if on else Color(0, 0, 0, 0.25))
		if on:
			draw_rect(Rect2(r.position, Vector2(2, r.size.y)), Color("c9b0ff"))
		var th: Dictionary = MobDB.theme(f)
		PixelFont.draw(self, "FLOOR %d" % f, r.position + Vector2(6, 4), 1, Color.WHITE if on else Color("c8cce0"))
		UIArt.tiny(self, th.name, r.position + Vector2(64, 6), Color("8a90ae"))
		var tag := ""
		if f == Game.deepest and f > 1:
			tag = "DEEPEST"
		elif f == 1:
			tag = "START"
		if tag != "":
			UIArt.tiny(self, tag, Vector2(r.end.x - UIArt.tiny_width(tag) - 4, r.position.y + 6), Color("e8b44a"))
		y += ROW
	_go = Rect2(panel.position.x + 8, panel.end.y - 24, W - 16, 18)
	UIArt.plate(self, _go, Color("3a2a6a"), Color("8f6cff"))
	PixelFont.draw_centered(self, "GO DOWN TO FLOOR %d" % floors[sel], _go.get_center().x, _go.position.y + 5, 1, Color.WHITE)
