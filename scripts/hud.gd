extends Node2D
## Pixel HUD: hearts, gold, floor number, toasts, death screen, screen fades.

const VIEW := Vector2(480, 270)

var toast_text := ""
var toast_time := 0.0
var big_text := ""
var big_time := 0.0
var dead := false
var fade := 0.0
var _gold_icon: AtlasTexture
var _blink := 0.0


func _ready() -> void:
	_gold_icon = SpriteLib.prop("gold_m")


func _process(delta: float) -> void:
	_blink += delta
	if toast_time > 0.0:
		toast_time -= delta
	if big_time > 0.0:
		big_time -= delta
	queue_redraw()


func toast(text: String, time := 1.6) -> void:
	toast_text = text
	toast_time = time


func announce(text: String, time := 2.2) -> void:
	big_text = text
	big_time = time


func _draw() -> void:
	# hearts
	var hearts := int(ceil(Game.max_hp / 2.0))
	for i in hearts:
		var fill := clampi(Game.hp - i * 2, 0, 2)
		PixelFont.draw_heart(self, Vector2(6 + i * 10, 6), fill)
	# gold
	draw_texture(_gold_icon, Vector2(6, 17))
	PixelFont.draw(self, str(Game.gold), Vector2(19, 18), 1, Color("ffd55a"))
	# floor
	var ft := "FLOOR %d" % Game.floor_num
	PixelFont.draw(self, ft, Vector2(VIEW.x - 6 - PixelFont.width(ft), 6), 1, Color("c9d1e8"))

	if toast_time > 0.0:
		var a := clampf(toast_time / 0.4, 0.0, 1.0)
		PixelFont.draw_centered(self, toast_text, VIEW.x / 2, VIEW.y - 34, 1, Color(1, 0.9, 0.6, a))

	if big_time > 0.0:
		var a := clampf(big_time / 0.6, 0.0, 1.0)
		draw_rect(Rect2(0, 92, VIEW.x, 34), Color(0.03, 0.02, 0.06, 0.55 * a))
		PixelFont.draw_centered(self, big_text, VIEW.x / 2, 100, 3, Color(1, 1, 1, a))

	if dead:
		draw_rect(Rect2(Vector2.ZERO, VIEW), Color(0.05, 0.0, 0.03, 0.6))
		PixelFont.draw_centered(self, "YOU DIED", VIEW.x / 2, 86, 4, Color("e8475a"))
		var stats := "FLOOR %d   GOLD %d   KILLS %d" % [Game.floor_num, Game.gold, Game.kills]
		PixelFont.draw_centered(self, stats, VIEW.x / 2, 124, 1, Color("c9d1e8"))
		if fmod(_blink, 1.0) < 0.65:
			PixelFont.draw_centered(self, "TAP OR PRESS ENTER" if TouchControls.wanted() else "PRESS ENTER", VIEW.x / 2, 146, 1, Color.WHITE)

	if fade > 0.0:
		draw_rect(Rect2(Vector2.ZERO, VIEW), Color(0.03, 0.02, 0.05, fade))
