extends Node2D
## Pixel HUD: status bar (level, HP, EXP), gold, floor and theme, boss bar,
## bag button, announcements, toasts, death screen and fades.

signal bag_pressed
signal settings_pressed
signal pause_pressed
signal status_pressed
signal book_pressed

var VIEW := Vector2(480, 288)
var BAG_RECT := Rect2(452, 26, 22, 20)
var GEAR_RECT := Rect2(426, 26, 22, 20)
var PAUSE_RECT := Rect2(400, 26, 22, 20)
var HERO_RECT := Rect2(374, 26, 22, 20)
var BOOK_RECT := Rect2(348, 26, 22, 20)
const M := 6            # one margin for every screen edge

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
var _bag_icon: Texture2D
var level: Node
const SLOT := 20
const GAP := 2
var _blink := 0.0


func _ready() -> void:
	_gold_icon = SpriteLib.prop("gold_m")
	_bag_icon = PixelFont.bag_texture()


func _process(delta: float) -> void:
	VIEW = get_viewport_rect().size
	BAG_RECT = Rect2(VIEW.x - M - 22, 28, 22, 22)
	GEAR_RECT = Rect2()           # settings now live in the pause screen
	PAUSE_RECT = Rect2(BAG_RECT.position.x - 26, 28, 22, 22)
	HERO_RECT = Rect2(PAUSE_RECT.position.x - 26, 28, 22, 22)
	BOOK_RECT = Rect2(HERO_RECT.position.x - 26, 28, 22, 22)
	TouchControls.blocked = [quickbar_rect().grow(5), BAG_RECT.grow(3), PAUSE_RECT.grow(3), HERO_RECT.grow(3), BOOK_RECT.grow(3)]
	_blink += delta
	toast_time = maxf(0.0, toast_time - delta)
	for i in 5:
		_slot_flash[i] = maxf(0.0, _slot_flash[i] - delta)
	big_time = maxf(0.0, big_time - delta)
	hurt_flash = maxf(0.0, hurt_flash - delta * 3.0)
	if boss and not is_instance_valid(boss):
		boss = null
	queue_redraw()


func quickbar_rect() -> Rect2:
	var w := 5 * SLOT + 4 * GAP
	return Rect2(roundf((VIEW.x - w) / 2.0), VIEW.y - SLOT - 7, w, SLOT)


func slot_rect(i: int) -> Rect2:
	var q := quickbar_rect()
	return Rect2(q.position.x + i * (SLOT + GAP), q.position.y, SLOT, SLOT)


func use_slot(i: int) -> void:
	var id: String = Game.shortcuts[i]
	if id == "":
		toast("EMPTY SHORTCUT. ADD ONE FROM THE BAG")
		return
	toast(Game.use_item(id))
	_slot_flash[i] = 0.25


var _slot_flash := [0.0, 0.0, 0.0, 0.0, 0.0]


func _unhandled_input(event: InputEvent) -> void:
	if dead:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var k: int = event.physical_keycode - KEY_1
		if k >= 0 and k < 5:
			use_slot(k)
			get_viewport().set_input_as_handled()
		return
	if not (event is InputEventMouseButton and event.pressed):
		return
	if BAG_RECT.grow(3).has_point(event.position):
		bag_pressed.emit()
		get_viewport().set_input_as_handled()
		return
	if BOOK_RECT.grow(3).has_point(event.position):
		book_pressed.emit()
		get_viewport().set_input_as_handled()
		return
	if HERO_RECT.grow(3).has_point(event.position):
		status_pressed.emit()
		get_viewport().set_input_as_handled()
		return
	if PAUSE_RECT.grow(3).has_point(event.position):
		pause_pressed.emit()
		get_viewport().set_input_as_handled()
		return
	if GEAR_RECT.size.x > 0 and GEAR_RECT.grow(3).has_point(event.position):
		settings_pressed.emit()
		get_viewport().set_input_as_handled()
		return
	for i in 5:
		if slot_rect(i).grow(1).has_point(event.position):
			use_slot(i)
			get_viewport().set_input_as_handled()
			return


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
	# status panel: level badge, HP and EXP bars, gold under it (top-left, margin M)
	var o := Vector2(M, M)
	UIArt.plate(self, Rect2(o, Vector2(122, 31)))
	var lv := Rect2(o + Vector2(3, 3), Vector2(23, 25))
	UIArt.socket(self, lv, Color("231c38"))
	draw_rect(Rect2(lv.position.x + 1, lv.position.y + 1, lv.size.x - 2, 1), Color("e8b44a"))
	UIArt.tiny_centered(self, "LV", lv.get_center().x, lv.position.y + 4, Color("8f97b5"))
	PixelFont.draw_centered(self, str(Game.level), lv.get_center().x, lv.position.y + 13, 1, Color("ffd55a"))
	draw_texture(UIArt.icon("heart"), o + Vector2(30, 4))
	var hp_r := Rect2(o + Vector2(40, 4), Vector2(78, 7))
	UIArt.bar(self, hp_r, float(Game.hp) / Game.max_hp, Color("6cc04a") if Game.poison > 0.0 else Color("d8394c"))
	var hpt := "%d/%d" % [Game.hp, Game.max_hp]
	UIArt.tiny(self, hpt, Vector2(hp_r.end.x - UIArt.tiny_width(hpt) - 2, hp_r.position.y + 1), Color.WHITE)
	draw_texture(UIArt.icon("star"), o + Vector2(30, 15))
	var xp_r := Rect2(o + Vector2(40, 16), Vector2(78, 3))
	UIArt.bar(self, xp_r, float(Game.xp) / Game.exp_needed(), Color("5ac8f0"))
	UIArt.tiny(self, "EXP", Vector2(xp_r.position.x, o.y + 22), Color("6f7898"))
	var xpt := "%d/%d" % [Game.xp, Game.exp_needed()]
	UIArt.tiny(self, xpt, Vector2(xp_r.end.x - UIArt.tiny_width(xpt), o.y + 22), Color("9fd8f0"))
	draw_texture(_gold_icon, Vector2(M, 40))
	PixelFont.draw(self, str(Game.gold), Vector2(M + 15, 42), 1, Color("ffd55a"))
	var bx := float(M)
	for k in Game.buffs:
		var bf: Dictionary = Game.buffs[k]
		UIArt.socket(self, Rect2(bx, 54, 20, 20), Color(0.06, 0.05, 0.1, 0.8))
		draw_texture(ItemDB.icon(bf.item), Vector2(bx + 2, 56))
		if int(bf.stacks) > 1:
			UIArt.tiny(self, "X%d" % bf.stacks, Vector2(bx + 11, 55), Color("ffd55a"))
		var secs := int(ceil(bf.time))
		UIArt.tiny_centered(self, "%d:%02d" % [secs / 60, secs % 60], bx + 10, 76, Color("9fe0ff") if bf.time > 30.0 else Color("ff9aa6"))
		bx += 24
	if not Game.meal.is_empty():
		UIArt.socket(self, Rect2(bx, 54, 20, 20), Color(0.08, 0.1, 0.05, 0.8))
		draw_texture(ItemDB.icon(Game.meal.item), Vector2(bx + 2, 56))
		var ms := int(ceil(Game.meal.time))
		UIArt.tiny_centered(self, "%d:%02d" % [ms / 60, ms % 60], bx + 10, 76, Color("8fe08a") if Game.meal.time > 30.0 else Color("ff9aa6"))
		bx += 24
	if Game.poison > 0.0:
		UIArt.tiny(self, "POISON %d" % ceili(Game.poison), Vector2(bx + 2, 60), Color("8fe060"))
	# quest tracker: up to two quests, under the buffs
	var qy := 84.0 if (not Game.buffs.is_empty() or not Game.meal.is_empty()) else 58.0
	for i in mini(2, Game.quests.size()):
		var q: Dictionary = Game.quests[i]
		var p := QuestDB.progress(q)
		var done: bool = p[0] >= p[1]
		var line := "%s %d/%d" % [q.title, p[0], p[1]] if not done else "%s  DONE" % q.title
		UIArt.tiny(self, ("> " if not done else "* ") + line, Vector2(M, qy), Color("ffd55a") if done else Color("c9b0ff"))
		qy += 9

	# floor + theme, top right (margin M)
	var ft := "FLOOR %d" % Game.floor_num
	var th: String = MobDB.theme(Game.floor_num).name
	if Game.floor_num == 0:
		ft = "HOME"
		th = "DEEPEST FLOOR %d" % Game.deepest
	elif Game.floor_num < 0:
		ft = "ASHFORD"
		th = "DAY %d" % Game.day
	var fc := Color("e6eaf6")
	if Game.special != "":
		ft = Game.SPECIAL[Game.special].name
		th = "DROPS x%d   FROM FLOOR %d" % [Game.SPECIAL[Game.special].drops, Game.special_from]
		fc = Color("ff6a7a") if Game.special == "red" else Color("c08cff")
	PixelFont.draw(self, ft, Vector2(VIEW.x - M - PixelFont.width(ft, 1), M + 2), 1, fc)
	UIArt.tiny(self, th, Vector2(VIEW.x - M - UIArt.tiny_width(th), M + 13), Color("8f97b5"))
	# bag and settings buttons
	for b in [[BAG_RECT, _bag_icon, "BAG"], [PAUSE_RECT, UIArt.icon("pause"), "MENU"], [HERO_RECT, UIArt.icon("hero"), "HERO"], [BOOK_RECT, ItemDB.icon("book_fire"), "BOOK"]]:
		var r: Rect2 = b[0]
		UIArt.plate(self, r)
		draw_texture(b[1], r.position + Vector2(3, 3))
		UIArt.tiny_centered(self, b[2], r.get_center().x, r.end.y + 2, Color("8f97b5"))
		if b[2] == "HERO" and Game.points > 0 and fmod(_blink, 1.0) < 0.7:
			draw_rect(Rect2(r.end.x - 6, r.position.y - 2, 8, 8), Color("0a0810"))
			draw_rect(Rect2(r.end.x - 5, r.position.y - 1, 6, 6), Color("e8475a"))
			UIArt.tiny(self, "!", Vector2(r.end.x - 4, r.position.y), Color.WHITE, false)
	# shortcut bar
	var q := quickbar_rect()
	UIArt.plate(self, q.grow(3))
	for i in 5:
		var r := slot_rect(i)
		UIArt.socket(self, r, Color(0.05, 0.04, 0.08, 0.9).lerp(Color("e8b44a"), _slot_flash[i] * 2.0))
		var id: String = Game.shortcuts[i]
		if id != "":
			var n := int(Game.bag.get(id, 0))
			draw_texture(ItemDB.icon(id), r.position + Vector2(2, 2), Color.WHITE if n > 0 else Color(1, 1, 1, 0.3))
			var t := str(n)
			UIArt.tiny(self, t, r.end - Vector2(UIArt.tiny_width(t) + 1, 6), Color.WHITE if n > 0 else Color("8a90ae"))
			var heals: bool = ItemDB.get_item(id).has("heal") or ItemDB.get_item(id).has("meal")
			if heals and Game.heal_cd > 0.0 and Game.floor_num > 0:
				var k := Game.heal_cd / Game.HEAL_CD
				draw_rect(Rect2(r.position.x + 1, r.position.y + 1 + (r.size.y - 2) * (1.0 - k), r.size.x - 2, (r.size.y - 2) * k), Color(0.02, 0.01, 0.05, 0.7))
				UIArt.tiny_centered(self, "%.1f" % Game.heal_cd, r.get_center().x, r.position.y + 7, Color("ffd55a"))
		else:
			UIArt.tiny_centered(self, "+", r.get_center().x, r.position.y + 7, Color(1, 1, 1, 0.14), false)
		UIArt.tiny(self, str(i + 1), r.position + Vector2(2, 2), Color(0.75, 0.78, 0.9, 0.7))

	# kill chain, top centre
	if Game.chain >= 2:
		var cy := 30.0 if (boss and boss.is_alive()) else 8.0
		var ct := "x%d CHAIN" % Game.chain
		var hot := Color("ffd55a") if Game.chain < 10 else Color("ff8a4a")
		var pop := 1 if Game.chain >= 10 else 1
		PixelFont.draw_centered(self, ct, VIEW.x / 2, cy, pop, hot)
		UIArt.tiny_centered(self, "+%d%% EXP AND GOLD" % int(round((Game.chain_mult() - 1.0) * 100)), VIEW.x / 2, cy + 11, Color("c9b0ff"))
		var bw := 60.0
		_bar(Rect2(VIEW.x / 2 - bw / 2, cy + 19, bw, 2), Game.chain_t / Game.CHAIN_TIME, hot)
	# floor challenge, right side under the buttons
	if level and level.has_method("challenge_line"):
		var cl: String = level.challenge_line()
		if cl != "":
			var col := Color("8fe08a") if cl.ends_with("CLEAR!") else (Color("ff8a96") if cl.ends_with("FAILED") else Color("ffd55a"))
			UIArt.tiny(self, cl, Vector2(VIEW.x - M - UIArt.tiny_width(cl), 62), col)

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
		var info := "YOU FELL ON FLOOR %d" % death_info.get("floor", 0)
		PixelFont.draw_centered(self, info, VIEW.x / 2, 118, 1, Color("c9d1e8"))
		var lost := "YOUR LEVEL, SKILLS AND OLDER ITEMS ARE SAFE"
		if death_info.get("special", false):
			lost = "THE LOOT FROM THIS DUNGEON IS LOST"
		elif int(death_info.get("gold", 0)) > 0 or int(death_info.get("items", 0)) > 0:
			lost = "THIS FLOOR'S LOOT AND %d GOLD WAIT AT YOUR GRAVE" % int(death_info.get("gold", 0))
		PixelFont.draw_centered(self, lost, VIEW.x / 2, 132, 1, Color("c9b0ff"))
		PixelFont.draw_centered(self, ("RISE AGAIN ON FLOOR %d" % Game.floor_num) if Game.floor_num > 0 else "WAKE UP AT HOME", VIEW.x / 2, 150, 1, Color("ffd55a"))
		if fmod(_blink, 1.0) < 0.65:
			PixelFont.draw_centered(self, "TAP OR PRESS ENTER" if TouchControls.wanted() else "PRESS ENTER", VIEW.x / 2, 172, 1, Color.WHITE)
		draw_set_transform(Vector2.ZERO)

	if fade > 0.0:
		draw_rect(Rect2(Vector2.ZERO, VIEW), Color(0.03, 0.02, 0.05, fade))
