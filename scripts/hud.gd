extends Node2D
## Pixel HUD: status bar (level, HP, EXP), gold, floor and theme, boss bar,
## bag button, announcements, toasts, death screen and fades.

signal bag_pressed

var VIEW := Vector2(480, 288)
var BAG_RECT := Rect2(452, 26, 22, 20)

var toast_text := ""
var toast_time := 0.0
var big_text := ""
var big_sub := ""
var big_time := 0.0
var dead := false
var death_info := {}
var fade := 0.0
var hurt_flash := 0.0
var boss: Node2D
var _gold_icon: AtlasTexture
var _bag_icon: AtlasTexture
var _blink := 0.0


func _ready() -> void:
	_gold_icon = SpriteLib.prop("gold_m")
	_bag_icon = SpriteLib.prop("pot_brown_s")


func _process(delta: float) -> void:
	VIEW = get_viewport_rect().size
	BAG_RECT = Rect2(VIEW.x - 30, 32, 24, 22)
	_blink += delta
	toast_time = maxf(0.0, toast_time - delta)
	big_time = maxf(0.0, big_time - delta)
	hurt_flash = maxf(0.0, hurt_flash - delta * 3.0)
	if boss and not is_instance_valid(boss):
		boss = null
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if dead or not (event is InputEventMouseButton and event.pressed):
		return
	if BAG_RECT.grow(4).has_point(event.position):
		bag_pressed.emit()
		get_viewport().set_input_as_handled()


func toast(text: String, time := 1.8) -> void:
	toast_text = text
	toast_time = time


func announce(text: String, sub := "", time := 2.4) -> void:
	big_text = text
	big_sub = sub
	big_time = time


func _bar(r: Rect2, k: float, fill: Color, back := Color("1c1828")) -> void:
	draw_rect(r.grow(1), Color("0c0a12"))
	draw_rect(r, back)
	if k > 0.0:
		var w := maxf(1.0, roundf(r.size.x * clampf(k, 0.0, 1.0)))
		draw_rect(Rect2(r.position, Vector2(w, r.size.y)), fill)
		draw_rect(Rect2(r.position, Vector2(w, 1)), fill.lightened(0.35))


func _draw() -> void:
	# status panel: level box, HP bar, EXP bar, gold
	draw_rect(Rect2(3, 3, 132, 36), Color(0.04, 0.03, 0.07, 0.6))
	draw_rect(Rect2(5, 5, 26, 32), Color("0b0910"))
	draw_rect(Rect2(6, 6, 24, 30), Color("241e36"))
	PixelFont.draw_centered(self, "LV", 18, 8, 1, Color("8f97b5"), false)
	PixelFont.draw_centered(self, str(Game.level), 18, 22, 1, Color("ffd55a"))
	_bar(Rect2(36, 6, 95, 12), float(Game.hp) / Game.max_hp, Color("d8394c"))
	PixelFont.draw(self, "HP %d/%d" % [Game.hp, Game.max_hp], Vector2(39, 8), 1, Color.WHITE)
	_bar(Rect2(36, 22, 95, 3), float(Game.xp) / Game.exp_needed(), Color("5ac8f0"))
	PixelFont.draw(self, "EXP %d/%d" % [Game.xp, Game.exp_needed()], Vector2(36, 28), 1, Color("9fd8f0"))
	draw_texture(_gold_icon, Vector2(6, 44))
	PixelFont.draw(self, str(Game.gold), Vector2(20, 44), 1, Color("ffd55a"))

	# floor + theme, top right
	var ft := "FLOOR %d" % Game.floor_num
	PixelFont.draw(self, ft, Vector2(VIEW.x - 6 - PixelFont.width(ft, 1), 6), 1, Color("e6eaf6"))
	var th: String = MobDB.theme(Game.floor_num).name
	PixelFont.draw(self, th, Vector2(VIEW.x - 6 - PixelFont.width(th), 19), 1, Color("8f97b5"))
	# bag button
	draw_rect(BAG_RECT, Color("0b0910"))
	draw_rect(BAG_RECT.grow(-1), Color(0.14, 0.12, 0.2, 0.9))
	draw_rect(Rect2(BAG_RECT.position + Vector2(1, 1), Vector2(BAG_RECT.size.x - 2, 1)), Color("4a4068"))
	draw_texture(_bag_icon, BAG_RECT.position + Vector2(4, 3))
	PixelFont.draw_centered(self, "BAG", BAG_RECT.get_center().x, BAG_RECT.end.y + 3, 1, Color("8f97b5"))

	# boss bar
	if boss and boss.is_alive():
		var w := 220.0
		var x := (VIEW.x - w) / 2.0
		PixelFont.draw_centered(self, boss.display_name, VIEW.x / 2, 8, 1, Color("ff8a96"))
		_bar(Rect2(x, 20, w, 6), float(boss.hp) / boss.max_hp, Color("c42a40"))

	if toast_time > 0.0:
		var a := clampf(toast_time / 0.4, 0.0, 1.0)
		PixelFont.draw_centered(self, toast_text, VIEW.x / 2, VIEW.y - 56, 1, Color(1, 0.9, 0.6, a))

	if big_time > 0.0:
		var a := clampf(big_time / 0.6, 0.0, 1.0)
		var by := roundf(VIEW.y / 3.0)
		draw_rect(Rect2(0, by, VIEW.x, 52), Color(0.03, 0.02, 0.06, 0.6 * a))
		PixelFont.draw_centered(self, big_text, VIEW.x / 2, by + 6, 2, Color(1, 1, 1, a))
		if big_sub != "":
			PixelFont.draw_centered(self, big_sub, VIEW.x / 2, by + 32, 1, Color(0.8, 0.84, 0.95, a))

	if hurt_flash > 0.0:
		var c := Color(0.8, 0.05, 0.1, 0.35 * hurt_flash)
		draw_rect(Rect2(0, 0, VIEW.x, 6), c)
		draw_rect(Rect2(0, VIEW.y - 6, VIEW.x, 6), c)
		draw_rect(Rect2(0, 0, 6, VIEW.y), c)
		draw_rect(Rect2(VIEW.x - 6, 0, 6, VIEW.y), c)

	if dead:
		draw_rect(Rect2(Vector2.ZERO, VIEW), Color(0.05, 0.0, 0.03, 0.7))
		var dy := roundf((VIEW.y - 288) / 2.0)
		draw_set_transform(Vector2(0, dy))
		PixelFont.draw_title(self, "You Died", VIEW.x / 2, 50, 48, Color("e8475a"), Color("2a0810"), Color(0, 0, 0, 0.6))
		var info := "LOST FROM FLOOR %d: %d ITEMS AND %dG" % [death_info.get("floor", 0), death_info.get("lost_items", 0), death_info.get("lost_gold", 0)]
		PixelFont.draw_centered(self, info, VIEW.x / 2, 118, 1, Color("c9d1e8"))
		PixelFont.draw_centered(self, "YOUR LEVEL AND OTHER ITEMS ARE SAFE", VIEW.x / 2, 132, 1, Color("8f97b5"))
		PixelFont.draw_centered(self, "RISE AGAIN ON FLOOR %d" % Game.floor_num, VIEW.x / 2, 150, 1, Color("ffd55a"))
		if fmod(_blink, 1.0) < 0.65:
			PixelFont.draw_centered(self, "TAP OR PRESS ENTER" if TouchControls.wanted() else "PRESS ENTER", VIEW.x / 2, 172, 1, Color.WHITE)
		draw_set_transform(Vector2.ZERO)

	if fade > 0.0:
		draw_rect(Rect2(Vector2.ZERO, VIEW), Color(0.03, 0.02, 0.05, fade))
