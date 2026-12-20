class_name TouchControls
extends Node2D
## On-screen controls for phones: floating joystick on the left half,
## ATTACK / OPEN / RUN buttons on the right. Drives the same input actions
## as the keyboard, so gameplay code does not care where input comes from.

var VIEW := Vector2(480, 288)
const STICK_R := 26.0
const BUTTONS := {
	"attack": {"pos": Vector2(-46, -50), "r": 25.0, "label": "ATTACK", "icon": "sword"},
	"interact": {"pos": Vector2(-104, -30), "r": 18.0, "label": "OPEN", "icon": "hand"},
	"run": {"pos": Vector2(-38, -108), "r": 16.0, "label": "RUN", "icon": "boot"},
}

static var blocked: Array = []   # rects where a touch must not start the joystick (shortcut bar)
var stick_touch := -1
var stick_base := Vector2.ZERO
var stick_pos := Vector2.ZERO
var button_touch := {}        # touch index -> action
var run_on := false


static func wanted() -> bool:
	return OS.has_feature("mobile") or DisplayServer.is_touchscreen_available() or "--touch" in OS.get_cmdline_user_args()


func _ready() -> void:
	z_index = 100
	visible = wanted()
	set_process_input(visible)


## Buttons are placed from the bottom-right corner of whatever screen size we get.
func _bpos(b: Dictionary) -> Vector2:
	return VIEW + b.pos


func _process(_delta: float) -> void:
	var v := get_viewport_rect().size
	if v != VIEW:
		VIEW = v
		queue_redraw()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var pos := _to_view(event.position)
		if event.pressed:
			var hit := _button_at(pos)
			if hit != "":
				button_touch[event.index] = hit
				if hit == "run":
					run_on = not run_on
					if run_on:
						Input.action_press("run")
					else:
						Input.action_release("run")
				else:
					Input.action_press(hit)
			elif pos.x < VIEW.x * 0.55 and stick_touch == -1 and not _is_blocked(pos):
				stick_touch = event.index
				stick_base = pos
				stick_pos = pos
		else:
			if event.index == stick_touch:
				stick_touch = -1
				_apply_stick(Vector2.ZERO)
			if button_touch.has(event.index):
				var a: String = button_touch[event.index]
				if a != "run":
					Input.action_release(a)
				button_touch.erase(event.index)
		queue_redraw()
	elif event is InputEventScreenDrag and event.index == stick_touch:
		stick_pos = _to_view(event.position)
		var d := stick_pos - stick_base
		if d.length() > STICK_R:
			stick_base = stick_pos - d.normalized() * STICK_R   # base follows the thumb
		_apply_stick((stick_pos - stick_base) / STICK_R)
		queue_redraw()


func _to_view(p: Vector2) -> Vector2:
	return p


func _is_blocked(p: Vector2) -> bool:
	for r in blocked:
		if (r as Rect2).has_point(p):
			return true
	return false


func _button_at(p: Vector2) -> String:
	for a in BUTTONS:
		var b: Dictionary = BUTTONS[a]
		if p.distance_to(_bpos(b)) <= b.r + 6.0:
			return a
	return ""


func _apply_stick(v: Vector2) -> void:
	if v.length() < 0.2:
		v = Vector2.ZERO
	v = v.limit_length(1.0)
	_set_axis("move_right", maxf(v.x, 0.0))
	_set_axis("move_left", maxf(-v.x, 0.0))
	_set_axis("move_down", maxf(v.y, 0.0))
	_set_axis("move_up", maxf(-v.y, 0.0))


func _set_axis(action: String, s: float) -> void:
	if s > 0.0:
		Input.action_press(action, s)
	else:
		Input.action_release(action)


func release_all() -> void:
	_apply_stick(Vector2.ZERO)
	for a in ["attack", "interact", "run"]:
		Input.action_release(a)
	stick_touch = -1
	button_touch.clear()
	run_on = false


func _exit_tree() -> void:
	release_all()


func _draw() -> void:
	var ring := Color(1, 1, 1, 0.22)
	var fill := Color(0.08, 0.07, 0.12, 0.35)
	if stick_touch != -1:
		draw_circle(stick_base, STICK_R + 4, fill)
		draw_arc(stick_base, STICK_R + 4, 0, TAU, 32, ring, 1.0)
		draw_circle(stick_pos, 10, Color(1, 1, 1, 0.35))
	else:
		var hint := Vector2(70, VIEW.y - 66)
		draw_arc(hint, STICK_R + 4, 0, TAU, 32, Color(1, 1, 1, 0.12), 1.0)
		draw_circle(hint, 9, Color(1, 1, 1, 0.12))
	for a in BUTTONS:
		var b: Dictionary = BUTTONS[a]
		var down: bool = a in button_touch.values() or (a == "run" and run_on)
		var bp := _bpos(b)
		var ring_col := Color("d8a03c") if a == "attack" else Color("7a8aa8")
		UIArt.round_button(self, bp, b.r, ring_col, down)
		var tex := UIArt.icon(b.icon)
		var k := 2.0 if b.r >= 24.0 else 1.0
		var sz := tex.get_size() * k
		var ip := (bp - sz / 2.0 + Vector2(0, (1 if down else 0) - (0 if k > 1.0 else 3))).round()
		draw_texture_rect(tex, Rect2(ip, sz), false, Color(1, 1, 1, 0.95))
		if k == 1.0:
			UIArt.tiny_centered(self, b.label, bp.x, bp.y + 6 + (1 if down else 0), Color(1, 1, 1, 0.8))
