extends Node2D
## Hero status window: portrait, level, HP and every stat with its potion bonus.
## Opened from the HERO button on the HUD or C. Pauses the game while open.

const SIZE := Vector2(384, 214)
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
var sel := 0
var _plus: Array[Rect2] = []
var _rows: Array[Rect2] = []
var _costume_btn := Rect2()
const INFO := {
	"str": "STR: ATTACK. ALSO: BETTER REFINING AT THE ANVIL.",
	"agi": "AGI: FASTER SWINGS AND A CHANCE TO DODGE.",
	"vit": "VIT: MORE MAX HP AND DEFENCE.",
	"int": "INT: MAGIC ATTACK. ALSO: EXTRA DISHES AND POTIONS.",
	"dex": "DEX: MORE FINAL DAMAGE AND CRITICAL HITS.",
	"luk": "LUK: MORE DROPS AND GOLD, AND CRITICAL HITS.",
}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	z_index = 120
	portrait = AnimatedSprite2D.new()
	portrait.sprite_frames = SpriteLib.hero_frames(Game.hero)
	portrait.scale = Vector2(2, 2)
	portrait.z_index = 1
	add_child(portrait)


func show_status() -> void:
	portrait.sprite_frames = SpriteLib.hero_frames(Game.hero)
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
	portrait.position = panel.position + Vector2(54, 84)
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
		var k: int = event.keycode - KEY_1
		if k >= 0 and k < Game.STATS.size():
			sel = k
			_spend(k)
		elif event.keycode in [KEY_UP, KEY_W]:
			sel = (sel + Game.STATS.size() - 1) % Game.STATS.size()
		elif event.keycode in [KEY_DOWN, KEY_S]:
			sel = (sel + 1) % Game.STATS.size()
		elif event.keycode in [KEY_RIGHT, KEY_D, KEY_SPACE]:
			_spend(sel)
	elif event is InputEventMouseButton and event.pressed:
		if _close.grow(6).has_point(event.position) or not panel.has_point(event.position):
			close()
			return
		for i in _plus.size():
			if _plus[i].grow(3).has_point(event.position):
				sel = i
				_spend(i)
				return
		if _costume_btn.grow(2).has_point(event.position):
			var looks: Array = Game.wardrobe()
			var at := 0
			for i in looks.size():
				if looks[i][0] == Game.hero and looks[i][1] == Game.costume:
					at = i
			var nx: Array = looks[(at + 1) % looks.size()]
			Game.hero = nx[0]
			Game.costume = nx[1]
			for c in Game.CHARACTERS:
				if c.costume == Game.costume:
					Game.character = c.id
			portrait.sprite_frames = SpriteLib.hero_frames(Game.hero)
			portrait.play("idle_down")
			get_tree().call_group("player", "refresh_look")
			Game.save()
			Audio.play("ui_click", 0.0)
			return
		for i in _rows.size():
			if _rows[i].has_point(event.position):
				sel = i
				Audio.play("ui_click", 0.0)
				return


func _spend(i: int) -> void:
	if Game.spend_point(Game.STATS[i]):
		Audio.play("ui_click", 0.0)
		Game.save()
	else:
		Audio.play("denied", 0.0)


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
	var pc := Rect2(panel.position + Vector2(12, 28), Vector2(84, 104))
	UIArt.socket(self, pc, Color("110e18"))
	draw_circle(pc.get_center() + Vector2(0, 28), 22, Color(0.9, 0.7, 0.4, 0.06))
	_costume_btn = Rect2(pc.position.x + 4, pc.position.y + 4, pc.size.x - 8, 12)
	UIArt.plate(self, _costume_btn, Color("231c38"))
	UIArt.tiny_centered(self, "< %s >" % Game.COSTUMES.get(Game.costume, "NO COSTUME"), _costume_btn.get_center().x, _costume_btn.position.y + 4, Color("c9b8ff"), false)
	PixelFont.draw_centered(self, "LV %d" % Game.level, pc.get_center().x, pc.end.y + 6, 1, Color("ffd55a"))
	var xk := float(Game.xp) / Game.exp_needed()
	UIArt.bar(self, Rect2(pc.position.x + 4, pc.end.y + 17, pc.size.x - 8, 3), xk, Color("5ac8f0"))
	UIArt.tiny_centered(self, "EXP %d/%d" % [Game.xp, Game.exp_needed()], pc.get_center().x, pc.end.y + 24, Color("9fd8f0"))

	# base stats with + buttons
	var cx := panel.position.x + 106
	var y := panel.position.y + 30
	PixelFont.draw(self, "STATS", Vector2(cx, y - 1), 1, C_MUTED)
	var pts := "POINTS %d" % Game.points
	PixelFont.draw(self, pts, Vector2(cx + 128 - PixelFont.width(pts), y - 1), 1, C_GOLD if Game.points > 0 else C_MUTED)
	y += 14
	_plus.clear()
	_rows.clear()
	for i in Game.STATS.size():
		var k: String = Game.STATS[i]
		var row := Rect2(cx - 3, y - 3, 132, 15)
		_rows.append(row)
		if i == sel:
			draw_rect(row, Color(0.9, 0.7, 0.3, 0.13))
			draw_rect(Rect2(row.position, Vector2(2, row.size.y)), C_GOLD)
		PixelFont.draw(self, Game.STAT_NAMES[k], Vector2(cx + 2, y), 1, C_TEXT if i == sel else C_MUTED)
		var vx := cx + 34
		var base := str(int(Game.stats[k]))
		PixelFont.draw(self, base, Vector2(vx, y), 1, C_TEXT)
		vx += PixelFont.width(base) + 5
		var pb := int(Game.bonus.get(k, 0))
		if pb > 0:
			PixelFont.draw(self, "+%d" % pb, Vector2(vx, y), 1, C_BONUS)
			vx += PixelFont.width("+%d" % pb) + 4
		var eb := Game.buff(k)
		if eb > 0:
			PixelFont.draw(self, "+%d" % eb, Vector2(vx, y), 1, Color("7fd8ff"))
		var pr := Rect2(cx + 114, y - 2, 13, 12)
		_plus.append(pr)
		if Game.points > 0:
			UIArt.plate(self, pr, Color("2f6b3a"), Color("5fb070"))
			UIArt.tiny_centered(self, "+", pr.get_center().x, pr.position.y + 3, Color.WHITE, false)
		y += 15

	# sword and meal, under the stats
	var w: Dictionary = Game.weapon
	draw_texture(ItemDB.icon_named(CraftDB.WEAPONS[int(w.tier)].icon), Vector2(cx - 2, y - 3))
	var wn := CraftDB.weapon_name(w)
	if w.element != "":
		wn += " " + SkillDB.ELEMENT_NAMES[w.element]
	UIArt.tiny(self, wn, Vector2(cx + 16, y + 2), C_GOLD)
	if not Game.meal.is_empty():
		var mi: String = Game.meal.item
		draw_texture(ItemDB.icon(mi), Vector2(cx + 66 + 6, y - 3) + Vector2(60, 0))
		var mt := int(ceil(Game.meal.time))
		UIArt.tiny(self, "%d:%02d" % [mt / 60, mt % 60], Vector2(cx + 150, y + 2) - Vector2(0, 0), Color("8fe08a"))

	# what the stats come to
	var dx := panel.position.x + 250
	var dy := panel.position.y + 30
	PixelFont.draw(self, "DETAILS", Vector2(dx, dy - 1), 1, C_MUTED)
	dy += 14
	var lines := [
		["HP", "%d/%d" % [Game.hp, Game.max_hp], Color("ff8090")], ["ATK", str(Game.attack), C_TEXT],
		["MATK", str(Game.matk), Color("b8a0ff")], ["DEF", str(Game.defense), C_TEXT],
		["ASPD", "%d%%" % int(round(Game.aspd * 100)), C_TEXT], ["FLEE", "%d%%" % int(round(Game.flee * 100)), C_TEXT],
		["CRIT", "%d%%" % int(round(Game.crit * 100)), C_TEXT], ["DMG", "+%d%%" % int(round(Game.dmg_bonus * 100)), C_TEXT],
		["DROP", "+%d%%" % (Game.luck * 2), Color("ffd55a")],
	]
	for l in lines:
		PixelFont.draw(self, l[0], Vector2(dx, dy), 1, C_MUTED)
		PixelFont.draw(self, l[1], Vector2(dx + 120 - PixelFont.width(l[1]), dy), 1, l[2])
		dy += 13
	draw_rect(Rect2(dx - 8, panel.position.y + 28, 1, 132), Color("2e2846"))

	# selected stat explained, then the legend
	var tip_y := panel.end.y - 34
	draw_rect(Rect2(panel.position.x + 12, tip_y - 6, panel.size.x - 24, 1), Color("2e2846"))
	PixelFont.draw_centered(self, INFO[Game.STATS[sel]], panel.get_center().x, tip_y, 1, C_TEXT)
	var lx := panel.position.x + 40
	PixelFont.draw(self, "+N", Vector2(lx, tip_y + 14), 1, C_BONUS)
	UIArt.tiny(self, "STAT POTIONS, FOREVER", Vector2(lx + 18, tip_y + 15), C_MUTED)
	PixelFont.draw(self, "+N", Vector2(lx + 170, tip_y + 14), 1, Color("7fd8ff"))
	UIArt.tiny(self, "ELIXIRS, TIMED (MAX X2)", Vector2(lx + 188, tip_y + 15), C_MUTED)


func _bf(stat: String) -> String:
	var v := Game.buff(stat)
	return "+%d" % v if v > 0 else ""
