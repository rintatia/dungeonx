class_name TouchControls
extends Node2D
## On-screen controls for phones: floating joystick on the left half,
## ATTACK / OPEN / RUN buttons on the right. Drives the same input actions
## as the keyboard, so gameplay code does not care where input comes from.

var VIEW := Vector2(480, 288)
const STICK_R := 26.0
## Attack sits opposite the joystick; three skill slots arc around it; OPEN and
## DODGE are the small ones at the ends of the arc. Pushing the stick all the
## way out runs.
const BUTTONS := {
	"attack": {"pos": Vector2(-58, -58), "r": 24.0, "label": "", "icon": "sword"},
	"skill1": {"pos": Vector2(-103, -58), "r": 16.0, "label": "", "icon": "", "skill": true},
	"skill2": {"pos": Vector2(-90, -90), "r": 16.0, "label": "", "icon": "", "skill": true},
	"skill3": {"pos": Vector2(-58, -103), "r": 16.0, "label": "", "icon": "", "skill": true},
	"interact": {"pos": Vector2(-92, -24), "r": 14.0, "label": "OPEN", "icon": "hand"},
	"dodge": {"pos": Vector2(-24, -92), "r": 14.0, "label": "DODGE", "icon": "boot"},
}
## Button look: "frame" (pixel plates like the HUD), "rune" (carved stones), "hex".
static var STYLE := "rune"
static var SHOW_SKILLS := false
static var caster: Node = null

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
	add_to_group("touch")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--btnstyle="):
			STYLE = a.split("=")[1]
		if a == "--skills":
			SHOW_SKILLS = true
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
				elif InputMap.has_action(hit):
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
	if v.length() > 0.9:
		Input.action_press("run")
	elif not run_on:
		Input.action_release("run")


func _set_axis(action: String, s: float) -> void:
	if s > 0.0:
		Input.action_press(action, s)
	else:
		Input.action_release(action)


func release_all() -> void:
	_apply_stick(Vector2.ZERO)
	for a in ["attack", "interact", "run", "dodge"]:
		Input.action_release(a)
	stick_touch = -1
	button_touch.clear()
	run_on = false


func _exit_tree() -> void:
	release_all()


func _draw() -> void:
	if stick_touch != -1:
		draw_circle(stick_base, STICK_R + 4, Color(0.02, 0.02, 0.05, 0.36))
		draw_arc(stick_base, STICK_R + 3, 0, TAU, 48, Color(1, 1, 1, 0.32), 2.0)
		draw_circle(stick_pos, 11, Color(1, 1, 1, 0.3))
		draw_arc(stick_pos, 11, 0, TAU, 32, Color(1, 1, 1, 0.55), 1.0)
	else:
		var hint := Vector2(62, VIEW.y - 60)
		draw_circle(hint, STICK_R + 4, Color(0.02, 0.02, 0.05, 0.22))
		draw_arc(hint, STICK_R + 3, 0, TAU, 48, Color(1, 1, 1, 0.16), 2.0)
		draw_circle(hint, 10, Color(1, 1, 1, 0.14))
	for a in BUTTONS:
		var b: Dictionary = BUTTONS[a]
		if b.get("skill", false) and not (SHOW_SKILLS or not Game.skills_known.is_empty()):
			continue
		var down: bool = a in button_touch.values() or (a == "run" and run_on)
		var bp := _bpos(b)
		var gold: bool = a == "attack"
		match STYLE:
			"rune":
				_rune(bp, b.r, down, gold)
			"hex":
				_hex(bp, b.r, down, gold)
			_:
				_frame_btn(bp, b.r, down, gold)
		if b.icon != "":
			var tex := UIArt.icon(b.icon)
			var k := 2.0
			var sz := tex.get_size() * k
			var ip := (bp - sz / 2.0 + Vector2(0, 1 if down else 0)).round()
			if b.r < 20.0:
				k = 1.0
				sz = tex.get_size()
				ip = (bp - sz / 2.0 + Vector2(0, (1 if down else 0) - 2)).round()
			draw_texture_rect(tex, Rect2(ip, sz), false, Color(1.2, 1.15, 1.05) if down else Color.WHITE)
		elif b.get("skill", false):
			var si := int(a.substr(5)) - 1
			var sid: String = Game.skill_slots[si]
			if sid == "":
				UIArt.tiny_centered(self, "+", bp.x, bp.y - 5, Color(1, 1, 1, 0.3), false)
				UIArt.tiny_centered(self, "SKILL", bp.x, bp.y + 2, Color(1, 1, 1, 0.3), false)
			else:
				# same rune stone as RUN/OPEN; a ring in the element's colour and the icon at 1x
				var ec: Color = SkillDB.ELEMENT_COLORS[SkillDB.SKILLS[sid].element]
				draw_arc(bp, b.r - 4, 0, TAU, 32, ec.darkened(0.35), 2.0)
				draw_arc(bp, b.r - 4, PI * 1.15, PI * 1.85, 16, ec.lightened(0.25), 1.0)
				var stex := ItemDB.icon_named("skill_" + sid)
				draw_texture_rect(stex, Rect2((bp - Vector2(8, 8) + Vector2(0, 1 if down else 0)).round(), Vector2(16, 16)), false)
				var frac: float = caster.cooldown_frac(si) if caster else 0.0
				if frac > 0.0:
					var pts := PackedVector2Array([bp])
					for k in 25:
						var ang := -PI / 2.0 + TAU * frac * k / 24.0
						pts.append(bp + Vector2(cos(ang), sin(ang)) * (b.r - 3))
					draw_colored_polygon(pts, Color(0.02, 0.01, 0.05, 0.65))
					UIArt.tiny_centered(self, str(ceili(caster.cooldown_left(si))), bp.x, bp.y - 2, Color.WHITE)
		if b.label != "":
			UIArt.tiny_centered(self, b.label, bp.x, bp.y + 4 + (1 if down else 0), Color(1, 1, 1, 0.8))


const C_EDGE := Color("0a0810")
const C_GOLD := Color("d8a440")
const C_STEEL := Color("7c86a2")


## Rounded pixel plate like the HUD: dark fill, metal top edge, rivets.
func _frame_btn(c: Vector2, r: float, down: bool, gold: bool) -> void:
	var h := roundf(r * 0.92)
	var rect := Rect2((c - Vector2(h, h)).round(), Vector2(h * 2, h * 2))
	var metal := C_GOLD if gold else C_STEEL
	draw_rect(Rect2(rect.position + Vector2(1, 3), rect.size), Color(0, 0, 0, 0.35))
	draw_rect(Rect2(rect.position.x + 2, rect.position.y, rect.size.x - 4, rect.size.y), C_EDGE)
	draw_rect(Rect2(rect.position.x, rect.position.y + 2, rect.size.x, rect.size.y - 4), C_EDGE)
	draw_rect(Rect2(rect.position.x + 1, rect.position.y + 1, rect.size.x - 2, rect.size.y - 2), C_EDGE)
	var inner := rect.grow(-2)
	draw_rect(inner, metal.darkened(0.55))
	draw_rect(inner.grow(-1), Color(0.11, 0.09, 0.16, 0.92) if not down else Color(0.26, 0.19, 0.12, 0.95))
	draw_rect(Rect2(inner.position, Vector2(inner.size.x, 1)), metal)
	draw_rect(Rect2(inner.position.x, inner.end.y - 1, inner.size.x, 1), metal.darkened(0.4))
	for p in [inner.position, Vector2(inner.end.x - 2, inner.position.y), Vector2(inner.position.x, inner.end.y - 2), inner.end - Vector2(2, 2)]:
		draw_rect(Rect2(p, Vector2(2, 2)), metal.lightened(0.2))


## Carved rune stone: grey disc, chiselled rim and notches.
func _rune(c: Vector2, r: float, down: bool, gold: bool) -> void:
	var rim := C_GOLD if gold else Color("8a8296")
	draw_circle(c + Vector2(0, 3), r, Color(0, 0, 0, 0.35))
	draw_circle(c, r, C_EDGE)
	draw_circle(c, r - 1, rim.darkened(0.45))
	draw_circle(c, r - 3, Color("3a3446") if not down else Color("5a4a3a"))
	draw_circle(c + Vector2(0, 1), r - 5, Color("2a2533") if not down else Color("43382c"))
	draw_arc(c, r - 2, PI * 1.1, PI * 1.9, 24, rim, 1.0)
	for k in 8:
		var a := k * TAU / 8.0 + PI / 8.0
		draw_rect(Rect2((c + Vector2(cos(a), sin(a)) * (r - 2)).round() - Vector2(0.5, 0.5), Vector2(1, 1)), rim.lightened(0.3))


## Hexagon with a gold or steel outline.
func _hex(c: Vector2, r: float, down: bool, gold: bool) -> void:
	var pts := PackedVector2Array()
	for k in 6:
		var a := k * TAU / 6.0 + PI / 6.0
		pts.append((c + Vector2(cos(a), sin(a)) * r).round())
	var shadow := PackedVector2Array()
	for p in pts:
		shadow.append(p + Vector2(0, 3))
	draw_colored_polygon(shadow, Color(0, 0, 0, 0.35))
	draw_colored_polygon(pts, Color(0.1, 0.08, 0.15, 0.9) if not down else Color(0.27, 0.2, 0.12, 0.95))
	var line := pts.duplicate()
	line.append(pts[0])
	draw_polyline(line, C_EDGE, 3.0)
	draw_polyline(line, C_GOLD if gold else C_STEEL, 1.0)
	var inner := PackedVector2Array()
	for p in line:
		inner.append(c + (p - c) * 0.82)
	draw_polyline(inner, Color(1, 1, 1, 0.08), 1.0)
