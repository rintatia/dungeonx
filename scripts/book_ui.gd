extends Node2D
## Book Guide: every element skill, how to learn it (which book, which floors
## drop it), what it does, and the three skill slots. Also the element chart.
## Opened from the BOOK button on the HUD or B. Pauses the game while open.

const SIZE := Vector2(400, 226)
const C_BG := Color("191524")
const C_GOLD := Color("e8b44a")
const C_TEXT := Color("d8dcf0")
const C_MUTED := Color("8a90ae")

var open := false
var VIEW := Vector2(480, 270)
var panel := Rect2()
var _close := Rect2()
var sel := 0
var order: Array = []
var _rows: Array[Rect2] = []
var _slots: Array[Rect2] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	z_index = 120
	for el in SkillDB.ELEMENTS:
		order += SkillDB.of_element(el)


func show_book() -> void:
	open = true
	visible = true
	Audio.play("ui_open", 0.0)
	get_tree().paused = true


func close() -> void:
	if not open:
		return
	open = false
	visible = false
	Game.save()
	Audio.play("ui_close", 0.0)
	get_tree().paused = false


func _process(_delta: float) -> void:
	VIEW = get_viewport_rect().size
	panel = Rect2(((VIEW - SIZE) / 2.0).floor(), SIZE)
	_close = Rect2(panel.end.x - 24, panel.position.y + 6, 16, 16)
	if open:
		queue_redraw()


func _input(event: InputEvent) -> void:
	if not open:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_B and not get_tree().paused:
			show_book()
			get_viewport().set_input_as_handled()
		return
	get_viewport().set_input_as_handled()
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_B, KEY_ESCAPE, KEY_BACKSPACE:
				close()
			KEY_UP, KEY_W:
				sel = (sel + order.size() - 1) % order.size()
			KEY_DOWN, KEY_S:
				sel = (sel + 1) % order.size()
			KEY_1, KEY_2, KEY_3:
				_equip(event.keycode - KEY_1)
	elif event is InputEventMouseButton and event.pressed:
		if _close.grow(6).has_point(event.position) or not panel.has_point(event.position):
			close()
			return
		for i in _rows.size():
			if _rows[i].has_point(event.position):
				sel = i
				Audio.play("ui_click", 0.0)
				return
		for i in _slots.size():
			if _slots[i].grow(2).has_point(event.position):
				_equip(i)
				return


func _equip(slot: int) -> void:
	var s: String = order[sel]
	if not Game.skills_known.has(s):
		Audio.play("denied", 0.0)
		return
	Game.set_skill_slot(slot, s)
	Audio.play("ui_click", 0.0)


func _draw() -> void:
	if not open:
		return
	draw_rect(Rect2(Vector2.ZERO, VIEW), Color(0.02, 0.01, 0.04, 0.72))
	UIArt.plate(self, panel, C_BG, Color("4a4068"))
	UIArt.plate(self, panel.grow(-3), C_BG, Color("2e2846"))
	draw_texture(ItemDB.icon("book_fire"), panel.position + Vector2(10, 5))
	PixelFont.draw(self, "BOOK GUIDE", panel.position + Vector2(30, 10), 1, C_GOLD)
	var known := Game.skills_known.size()
	UIArt.tiny(self, "%d / %d SKILLS LEARNED" % [known, order.size()], panel.position + Vector2(104, 11), C_MUTED)
	UIArt.plate(self, _close, Color("3a1a24"))
	PixelFont.draw_centered(self, "X", _close.get_center().x, _close.position.y + 5, 1, Color("ff9aa6"), false)

	# skill list
	_rows.clear()
	var lx := panel.position.x + 10
	var y := panel.position.y + 28
	for i in order.size():
		var s: String = order[i]
		var sd: Dictionary = SkillDB.SKILLS[s]
		var have := Game.skills_known.has(s)
		var r := Rect2(lx, y, 130, 15)
		_rows.append(r)
		if i == sel:
			draw_rect(r, Color(0.9, 0.7, 0.3, 0.13))
			draw_rect(Rect2(r.position, Vector2(2, r.size.y)), C_GOLD)
		var ec: Color = SkillDB.ELEMENT_COLORS[sd.element]
		draw_rect(Rect2(lx + 5, y + 5, 4, 4), ec if have else ec.darkened(0.6))
		PixelFont.draw(self, sd.name, Vector2(lx + 13, y + 4), 1, C_TEXT if have else Color("5a6080"), have)
		var slot := Game.skill_slots.find(s)
		if slot >= 0:
			UIArt.tiny(self, str(slot + 1), Vector2(r.end.x - 8, y + 5), C_GOLD)
		elif not have:
			UIArt.tiny(self, "LOCKED", Vector2(r.end.x - 26, y + 5), Color("4f5470"))
		y += 15
	draw_rect(Rect2(lx + 136, panel.position.y + 28, 1, 150), Color("2e2846"))

	# details of the selected skill
	var s2: String = order[sel]
	var sd2: Dictionary = SkillDB.SKILLS[s2]
	var have2 := Game.skills_known.has(s2)
	var dx := lx + 146
	var dy := panel.position.y + 28
	var ib := Rect2(dx, dy, 36, 36)
	UIArt.socket(self, ib, Color("110e18"))
	draw_texture_rect(ItemDB.icon_named("skill_" + s2), Rect2(ib.position + Vector2(2, 2), Vector2(32, 32)), false, Color.WHITE if have2 else Color(0.35, 0.35, 0.45))
	PixelFont.draw(self, sd2.name, Vector2(dx + 44, dy + 2), 1, C_TEXT)
	var ec2: Color = SkillDB.ELEMENT_COLORS[sd2.element]
	PixelFont.draw(self, SkillDB.ELEMENT_NAMES[sd2.element], Vector2(dx + 44, dy + 14), 1, ec2)
	var stat_line := "COOLDOWN %ss" % str(sd2.cd)
	if sd2.power > 0.0:
		stat_line += "   %d%% MATK (%d)" % [int(sd2.power * 100), int(Game.matk * sd2.power)]
	UIArt.tiny(self, stat_line, Vector2(dx + 44, dy + 27), C_MUTED)
	dy += 44
	for line in PixelFont.wrap(sd2.desc.to_upper(), panel.end.x - dx - 12):
		PixelFont.draw(self, line, Vector2(dx, dy), 1, C_TEXT)
		dy += 11
	dy += 3
	var nth := "FIRST" if sd2.order == 1 else "SECOND"
	var how := "READ A %s %s BOOK. FROM: %s" % [nth, SkillDB.ELEMENT_NAMES[sd2.element], ", ".join(SkillDB.book_sources(sd2.element).slice(0, 4))]
	for line in PixelFont.wrap(how, panel.end.x - dx - 12):
		UIArt.tiny(self, line, Vector2(dx, dy), Color("b8a070"))
		dy += 8
	# slots
	_slots.clear()
	var sy := panel.position.y + 150
	PixelFont.draw(self, "SLOTS", Vector2(dx, sy + 4), 1, C_MUTED)
	for i in 3:
		var r := Rect2(dx + 40 + i * 64, sy, 58, 18)
		_slots.append(r)
		var here: String = Game.skill_slots[i]
		var on := here == s2
		UIArt.plate(self, r, Color("3a3058") if on else Color("221d32"), C_GOLD if on else Color("4a4068"))
		if here != "":
			draw_texture(ItemDB.icon_named("skill_" + here), r.position + Vector2(2, 1))
		UIArt.tiny(self, "SLOT %d" % (i + 1), Vector2(r.position.x + 22, r.position.y + 7), Color.WHITE if on else C_MUTED)
	if not have2:
		UIArt.tiny(self, "LEARN IT FIRST", Vector2(dx + 40, sy + 22), Color("ff9aa6"))
	else:
		UIArt.tiny(self, "TAP A SLOT TO PUT IT THERE, TAP AGAIN TO CLEAR", Vector2(dx + 40, sy + 22), C_MUTED)

	# element chart
	var cy := panel.end.y - 26
	draw_rect(Rect2(panel.position.x + 10, cy - 6, panel.size.x - 20, 1), Color("2e2846"))
	var parts := [["FIRE", "fire"], [" > ", ""], ["WIND", "wind"], [" > ", ""], ["EARTH", "earth"], [" > ", ""], ["WATER", "water"], [" > ", ""], ["FIRE", "fire"], ["    ", ""], ["LIGHT", "light"], [" <> ", ""], ["DARK", "dark"]]
	var total := 0
	for p in parts:
		total += PixelFont.width(p[0]) + 1
	var cx := panel.get_center().x - total / 2.0
	for p in parts:
		var col: Color = SkillDB.ELEMENT_COLORS.get(p[1], C_MUTED)
		PixelFont.draw(self, p[0], Vector2(cx, cy), 1, col)
		cx += PixelFont.width(p[0]) + 1
	UIArt.tiny_centered(self, "STRONG HITS X1.5, RESISTED X0.75. EVERY MONSTER HAS AN ELEMENT.", panel.get_center().x, cy + 12, C_MUTED)
