extends Node2D
## Hero status window: portrait, level, HP and every stat with its potion bonus.
## Opened from the HERO button on the HUD or C. Pauses the game while open.

const SIZE := Vector2(300, 204)
const C_BG := Color("191524")
const C_GOLD := Color("e8b44a")
const C_TEXT := Color("d8dcf0")
const C_MUTED := Color("8a90ae")
const C_BONUS := Color("8fe08a")

var open := false
var VIEW := Vector2(480, 270)
var panel := Rect2()
var _close := Rect2()
var portrait: AnimatedSprite2D


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	z_index = 58
	portrait = AnimatedSprite2D.new()
	portrait.sprite_frames = SpriteLib.hero_frames(Game.hero)
	portrait.scale = Vector2(2, 2)
	portrait.z_index = 1
	add_child(portrait)


func show_status() -> void:
	open = true
	visible = true
	portrait.play("idle_down")
	Audio.play("ui_open", 0.0)
	get_tree().paused = true


func close() -> void:
	if not open:
		return
	open = false
	visible = false
	Audio.play("ui_close", 0.0)
	get_tree().paused = false


func _process(_delta: float) -> void:
	VIEW = get_viewport_rect().size
	panel = Rect2(((VIEW - SIZE) / 2.0).floor(), SIZE)
	_close = Rect2(panel.end.x - 24, panel.position.y + 6, 16, 16)
	portrait.position = panel.position + Vector2(56, 84)
	if open:
		queue_redraw()


func _input(event: InputEvent) -> void:
	if not open:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_C and not get_tree().paused:
			show_status()
			get_viewport().set_input_as_handled()
		return
	get_viewport().set_input_as_handled()
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_C, KEY_ESCAPE, KEY_BACKSPACE, KEY_ENTER]:
			close()
	elif event is InputEventMouseButton and event.pressed:
		if _close.grow(6).has_point(event.position) or not panel.has_point(event.position):
			close()


func _row(y: float, label: String, base: String, bonus: String, color := C_TEXT, buff := "") -> void:
	var x := panel.position.x + 112
	PixelFont.draw(self, label, Vector2(x, y), 1, C_MUTED)
	PixelFont.draw(self, base, Vector2(x + 64, y), 1, color)
	var bx := x + 64 + PixelFont.width(base) + 6
	if bonus != "":
		PixelFont.draw(self, bonus, Vector2(bx, y), 1, C_BONUS)
		bx += PixelFont.width(bonus) + 5
	if buff != "":
		PixelFont.draw(self, buff, Vector2(bx, y), 1, Color("7fd8ff"))


func _draw() -> void:
	if not open:
		return
	draw_rect(Rect2(Vector2.ZERO, VIEW), Color(0.02, 0.01, 0.04, 0.72))
	UIArt.plate(self, panel, C_BG, Color("4a4068"))
	UIArt.plate(self, panel.grow(-3), C_BG, Color("2e2846"))
	PixelFont.draw(self, "STATUS", panel.position + Vector2(12, 10), 1, C_GOLD)
	UIArt.plate(self, _close, Color("3a1a24"))
	PixelFont.draw_centered(self, "X", _close.get_center().x, _close.position.y + 5, 1, Color("ff9aa6"), false)

	# portrait column
	var pc := Rect2(panel.position + Vector2(12, 28), Vector2(88, 104))
	UIArt.socket(self, pc, Color("110e18"))
	draw_circle(pc.get_center() + Vector2(0, 28), 22, Color(0.9, 0.7, 0.4, 0.06))
	PixelFont.draw_centered(self, "LV %d" % Game.level, pc.get_center().x, pc.end.y + 6, 1, Color("ffd55a"))
	var xk := float(Game.xp) / Game.exp_needed()
	UIArt.bar(self, Rect2(pc.position.x + 4, pc.end.y + 17, pc.size.x - 8, 3), xk, Color("5ac8f0"))
	UIArt.tiny_centered(self, "EXP %d/%d" % [Game.xp, Game.exp_needed()], pc.get_center().x, pc.end.y + 24, Color("9fd8f0"))

	# stats
	var b: Dictionary = Game.bonus
	var y := panel.position.y + 30
	var lh := 15
	_row(y, "HP", "%d/%d" % [Game.hp, Game.max_hp], "+%d" % b.hp if b.hp > 0 else "", Color("ff8090"), _bf("hp"))
	y += lh
	_row(y, "ATK", str(Game.attack), "+%d" % b.atk if b.atk > 0 else "", C_TEXT, _bf("atk"))
	y += lh
	_row(y, "DEF", str(Game.defense), "+%d" % b.def if b.def > 0 else "", C_TEXT, _bf("def"))
	y += lh
	_row(y, "LUK", str(Game.luck), "+%d" % b.luk if b.luk > 0 else "", C_TEXT, _bf("luk"))
	y += lh
	_row(y, "SPD", "%d%%" % (100 + mini(3 * Game.speed, 60)), "+%d" % b.spd if b.spd > 0 else "", C_TEXT, _bf("spd"))
	y += lh
	_row(y, "CRIT", "%d%%" % int(round(Game.crit * 100)), "")
	y += lh
	_row(y, "GOLD", str(Game.gold), "", Color("ffd55a"))
	y += lh
	_row(y, "DEEPEST", "FLOOR %d" % Game.deepest, "")
	# legend and how to raise stats
	var tip_y := panel.end.y - 30
	draw_rect(Rect2(panel.position.x + 12, tip_y - 6, panel.size.x - 24, 1), Color("2e2846"))
	var lx := panel.position.x + 14
	PixelFont.draw(self, "+N", Vector2(lx, tip_y), 1, C_BONUS)
	UIArt.tiny(self, "STAT POTIONS, FOREVER", Vector2(lx + 20, tip_y + 1), C_MUTED)
	PixelFont.draw(self, "+N", Vector2(lx + 150, tip_y), 1, Color("7fd8ff"))
	UIArt.tiny(self, "ELIXIRS, TIMED (MAX X2)", Vector2(lx + 170, tip_y + 1), C_MUTED)
	UIArt.tiny_centered(self, "DEF CUTS DAMAGE.  LUK GIVES MORE DROPS AND CRITS.", panel.get_center().x, tip_y + 13, C_MUTED)


func _bf(stat: String) -> String:
	var v := Game.buff(stat)
	return "+%d" % v if v > 0 else ""
