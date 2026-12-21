extends Node2D
## Home crafting window for the kitchen (cook), the cauldron (brew) and the
## anvil (smith). Left: what can be made. Right: what it needs and the button.
## Pauses the game while open.

const SIZE := Vector2(430, 230)
const C_BG := Color("191524")
const C_EDGE := Color("0b0910")
const C_HI := Color("443a62")
const C_LO := Color("100d18")
const C_GOLD := Color("e8b44a")
const C_TEXT := Color("d8dcf0")
const C_MUTED := Color("8a90ae")
const C_OK := Color("8fe08a")
const C_BAD := Color("ff8a96")
const ROW := 16
const ROWS := 11

var open := false
var station := "cook"
var VIEW := Vector2(480, 270)
var panel := Rect2()
var sel := 0
var scroll := 0
var rows: Array = []          # recipes, or for smith: {"kind": "refine"|"element"|"forge", ...}
var msg := ""
var msg_t := 0.0
var _close := Rect2()
var _row_rects: Array[Rect2] = []
var _buttons: Array = []      # [Rect2, Callable]
var _drag_y := -1.0
var _drag_moved := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	z_index = 120


func show_station(st: String) -> void:
	station = st
	open = true
	visible = true
	sel = 0
	scroll = 0
	msg = ""
	_build_rows()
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


func _build_rows() -> void:
	rows.clear()
	if station == "smith":
		rows.append({"kind": "refine"})
		rows.append({"kind": "element"})
		for t in range(1, CraftDB.WEAPONS.size()):
			rows.append({"kind": "forge", "tier": t})
	else:
		rows = CraftDB.of_station(station)
	sel = clampi(sel, 0, rows.size() - 1)


func _say(s: String, good := true) -> void:
	msg = s
	msg_t = 3.0
	Audio.play("craft_ok" if good else "craft_fail", 0.0)


func _process(delta: float) -> void:
	VIEW = get_viewport_rect().size
	panel = Rect2(((VIEW - SIZE) / 2.0).floor(), SIZE)
	_close = Rect2(panel.end.x - 24, panel.position.y + 6, 16, 16)
	if msg_t > 0.0:
		msg_t -= delta
	if open:
		queue_redraw()


func _input(event: InputEvent) -> void:
	if not open:
		return
	get_viewport().set_input_as_handled()
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE, KEY_BACKSPACE, KEY_E:
				close()
			KEY_UP, KEY_W:
				_select(sel - 1)
			KEY_DOWN, KEY_S:
				_select(sel + 1)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				if not _buttons.is_empty():
					_buttons[0][1].call()
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			_scroll_by(-1)
			return
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			_scroll_by(1)
			return
		if event.pressed:
			_drag_y = event.position.y
			_drag_moved = false
			if _close.grow(6).has_point(event.position) or not panel.has_point(event.position):
				close()
				return
			for b in _buttons:
				if (b[0] as Rect2).grow(2).has_point(event.position):
					b[1].call()
					return
		else:
			if not _drag_moved:
				for i in _row_rects.size():
					if _row_rects[i].has_point(event.position):
						_select(scroll + i)
						Audio.play("ui_click", 0.0)
						break
			_drag_y = -1.0
	elif event is InputEventMouseMotion and _drag_y >= 0.0:
		var dy: float = event.position.y - _drag_y
		if absf(dy) >= ROW:
			_drag_moved = true
			_scroll_by(-int(dy / ROW))
			_drag_y = event.position.y


func _scroll_by(n: int) -> void:
	scroll = clampi(scroll + n, 0, maxi(0, rows.size() - ROWS))


func _select(i: int) -> void:
	sel = clampi(i, 0, rows.size() - 1)
	if sel < scroll:
		scroll = sel
	elif sel >= scroll + ROWS:
		scroll = sel - ROWS + 1


func _frame(r: Rect2, fill: Color, raised := true) -> void:
	draw_rect(r, C_EDGE)
	draw_rect(r.grow(-1), fill)
	var hi := C_HI if raised else C_LO
	var lo := C_LO if raised else C_HI
	draw_rect(Rect2(r.position + Vector2(1, 1), Vector2(r.size.x - 2, 1)), hi)
	draw_rect(Rect2(r.position + Vector2(1, r.size.y - 2), Vector2(r.size.x - 2, 1)), lo)


func _button(r: Rect2, text: String, enabled: bool, fill: Color, action: Callable) -> void:
	_frame(r, fill if enabled else Color("2a2832"))
	PixelFont.draw_centered(self, text, r.get_center().x, r.position.y + (r.size.y - 7) / 2.0, 1, Color.WHITE if enabled else C_MUTED)
	if enabled:
		_buttons.append([r, action])


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	if not open:
		return
	_buttons.clear()
	draw_rect(Rect2(Vector2.ZERO, VIEW), Color(0.02, 0.01, 0.04, 0.72))
	UIArt.plate(self, panel, C_BG, Color("4a4068"))
	UIArt.plate(self, panel.grow(-3), C_BG, Color("2e2846"))
	var st: Dictionary = CraftDB.STATIONS[station]
	var head := {"cook": "dish_mushroom_soup", "brew": "potion_small", "smith": ""}
	if station == "smith":
		draw_texture(ItemDB.icon_named("sword_iron"), panel.position + Vector2(10, 6))
	else:
		draw_texture(ItemDB.icon(head[station]), panel.position + Vector2(10, 6))
	PixelFont.draw(self, st.name, panel.position + Vector2(30, 10), 1, C_GOLD)
	var tip := ""
	if station == "smith":
		tip = "STR %d: REFINING +%d%% MORE LIKELY" % [Game.stat("str"), int(minf(0.005 * Game.stat("str"), 0.2) * 100)]
	else:
		tip = "INT %d: %d%% CHANCE OF ONE EXTRA" % [Game.stat("int"), int(CraftDB.bonus_chance() * 100)]
	UIArt.tiny(self, tip, panel.position + Vector2(36 + PixelFont.width(st.name), 11), C_MUTED)
	PixelFont.draw(self, "%d G" % Game.gold, Vector2(_close.position.x - 8 - PixelFont.width("%d G" % Game.gold), panel.position.y + 10), 1, C_GOLD)
	UIArt.plate(self, _close, Color("3a1a24"))
	PixelFont.draw_centered(self, "X", _close.get_center().x, _close.position.y + 5, 1, Color("ff9aa6"), false)

	_draw_list()
	var dx := panel.position.x + 168
	var detail := Rect2(dx, panel.position.y + 28, panel.end.x - dx - 10, panel.size.y - 52)
	if station == "smith":
		_draw_smith(detail)
	else:
		_draw_recipe(detail)
	if msg_t > 0.0:
		UIArt.tiny_centered(self, msg, panel.get_center().x, panel.end.y - 14, Color(1, 1, 1, minf(1.0, msg_t)))
	else:
		UIArt.tiny_centered(self, "TAP A ROW, THEN THE BUTTON. DRAG THE LIST TO SCROLL.", panel.get_center().x, panel.end.y - 14, Color("5a6080"))


func _draw_list() -> void:
	_row_rects.clear()
	var lx := panel.position.x + 10
	var y := panel.position.y + 28
	for i in range(scroll, mini(rows.size(), scroll + ROWS)):
		var r := Rect2(lx, y, 150, ROW - 1)
		_row_rects.append(r)
		var row: Dictionary = rows[i]
		var icon: Texture2D
		var name := ""
		var ready := false
		var note := ""
		if station == "smith":
			match row.kind:
				"refine":
					icon = ItemDB.icon_named(CraftDB.WEAPONS[int(Game.weapon.tier)].icon)
					name = "REFINE"
					ready = int(Game.weapon.plus) < CraftDB.MAX_PLUS
					note = "+%d" % int(Game.weapon.plus)
				"element":
					icon = ItemDB.icon("core_fire")
					name = "ELEMENT"
					note = SkillDB.ELEMENT_NAMES.get(Game.weapon.element, "NONE")
					ready = true
				_:
					var w: Dictionary = CraftDB.WEAPONS[row.tier]
					icon = ItemDB.icon_named(w.icon)
					name = w.name
					ready = CraftDB.can_forge(row.tier)
					if int(row.tier) <= int(Game.weapon.tier):
						note = "OWNED" if int(row.tier) == int(Game.weapon.tier) else "-"
					else:
						note = "F%d" % int(w.floor)
		else:
			icon = ItemDB.icon(row.out)
			name = ItemDB.get_item(row.out).name
			var n := CraftDB.max_batches(row)
			ready = n > 0
			note = "x%d" % n if n > 0 else ""
			if not CraftDB.known(row):
				ready = false
				note = "LOCKED"
		if i == sel:
			draw_rect(r, Color(0.9, 0.7, 0.3, 0.14))
			draw_rect(Rect2(r.position, Vector2(2, r.size.y)), C_GOLD)
		draw_texture(icon, Vector2(lx + 4, y - 1), Color.WHITE if ready else Color(0.5, 0.5, 0.6))
		var maxw := 150 - 26 - UIArt.tiny_width(note) - 6
		var shown := name
		while PixelFont.width(shown) > maxw and shown.length() > 3:
			shown = shown.substr(0, shown.length() - 1)
		PixelFont.draw(self, shown, Vector2(lx + 22, y + 3), 1, C_TEXT if ready else Color("6a7090"), ready)
		UIArt.tiny(self, note, Vector2(r.end.x - UIArt.tiny_width(note) - 3, y + 5), C_OK if ready else Color("5a6080"))
		y += ROW
	# scroll bar
	var track := Rect2(lx + 153, panel.position.y + 28, 2, ROWS * ROW)
	draw_rect(track, Color("221d32"))
	if rows.size() > ROWS:
		var k := float(ROWS) / rows.size()
		var t := float(scroll) / (rows.size() - ROWS)
		draw_rect(Rect2(track.position.x, track.position.y + (track.size.y - track.size.y * k) * t, 2, track.size.y * k), C_GOLD)


func _need_lines(need: Dictionary, x: float, y: float, times := 1) -> float:
	for k in need:
		var have := int(Game.bag.get(k, 0))
		var want := int(need[k]) * times
		var known := have > 0 or Game.crafted.has(k)
		draw_texture(ItemDB.icon(k), Vector2(x, y - 4), Color.WHITE if have > 0 else Color(0.45, 0.45, 0.55))
		var nm: String = ItemDB.get_item(k).name if known or have > 0 else ItemDB.get_item(k).name
		PixelFont.draw(self, nm, Vector2(x + 19, y), 1, C_TEXT if have >= want else C_MUTED)
		var cnt := "%d/%d" % [have, want]
		PixelFont.draw(self, cnt, Vector2(panel.end.x - 14 - PixelFont.width(cnt), y), 1, C_OK if have >= want else C_BAD)
		y += 15
	return y


func _draw_recipe(d: Rect2) -> void:
	if rows.is_empty():
		return
	var r: Dictionary = rows[sel]
	var it := ItemDB.get_item(r.out)
	if not CraftDB.known(r):
		var lb := Rect2(d.position, Vector2(36, 36))
		UIArt.socket(self, lb, Color("110e18"))
		draw_texture_rect(ItemDB.icon(r.out), Rect2(lb.position + Vector2(2, 2), Vector2(32, 32)), false, Color(0.25, 0.25, 0.32))
		PixelFont.draw(self, it.name, d.position + Vector2(44, 3), 1, C_MUTED)
		PixelFont.draw(self, "RECIPE NOT LEARNED", d.position + Vector2(44, 16), 1, C_BAD)
		var yy := d.position.y + 48
		for ln in PixelFont.wrap("LEARN IT FROM: " + QuestDB.recipe_source(r.out), d.size.x):
			PixelFont.draw(self, ln, Vector2(d.position.x, yy), 1, Color("b8a070"))
			yy += 12
		return
	var ib := Rect2(d.position, Vector2(36, 36))
	UIArt.socket(self, ib, Color("110e18"))
	draw_texture_rect(ItemDB.icon(r.out), Rect2(ib.position + Vector2(2, 2), Vector2(32, 32)), false)
	var rc: Color = ItemDB.RARITY_COLORS[int(it.get("rarity", 0))]
	PixelFont.draw(self, it.name, d.position + Vector2(44, 3), 1, rc)
	var made := "MAKES %d" % int(r.n)
	if Game.has_item(r.out):
		made += "   YOU HAVE %d" % int(Game.bag[r.out])
	UIArt.tiny(self, made, d.position + Vector2(44, 15), C_MUTED)
	var y := d.position.y + 24
	var lines := PixelFont.wrap(str(it.desc), d.size.x - 44)
	for i in mini(2, lines.size()):
		UIArt.tiny(self, lines[i], Vector2(d.position.x + 44, y), C_TEXT)
		y += 7
	y = maxf(y, d.position.y + 44)
	PixelFont.draw(self, "NEEDS", Vector2(d.position.x, y), 1, C_MUTED)
	y = _need_lines(r.need, d.position.x, y + 14)
	var n := CraftDB.max_batches(r)
	var verb: String = CraftDB.STATIONS[station].verb
	var by := d.end.y - 20
	_button(Rect2(d.position.x, by, 110, 20), verb, n > 0, Color("2f6a3a"), func():
		var m := CraftDB.make(r)
		Audio.play(station, 0.0)
		_say(m, true))
	_button(Rect2(d.position.x + 116, by, d.size.x - 116, 20), "%s ALL (%d)" % [verb, n], n > 1, Color("2f4f6a"), func():
		var got := 0
		var bonus := 0
		for i in n:
			if not CraftDB.can_make(r):
				break
			var before := int(Game.bag.get(r.out, 0))
			CraftDB.make(r)
			var add := int(Game.bag.get(r.out, 0)) - before
			got += add
			bonus += add - int(r.n)
		Audio.play(station, 0.0)
		_say("%s x%d%s" % [it.name, got, ("  (INT BONUS +%d)" % bonus) if bonus > 0 else ""], true))


func _draw_smith(d: Rect2) -> void:
	var w: Dictionary = Game.weapon
	var cur: Dictionary = CraftDB.WEAPONS[int(w.tier)]
	# current sword
	var ib := Rect2(d.position, Vector2(36, 36))
	UIArt.socket(self, ib, Color("110e18"))
	draw_texture_rect(ItemDB.icon_named(cur.icon), Rect2(ib.position + Vector2(2, 2), Vector2(32, 32)), false)
	PixelFont.draw(self, CraftDB.weapon_name(w), d.position + Vector2(44, 3), 1, C_GOLD)
	var el: String = w.element
	var line := "ATK +%d" % CraftDB.weapon_atk(int(w.tier), int(w.plus))
	PixelFont.draw(self, line, d.position + Vector2(44, 15), 1, C_TEXT)
	if el != "":
		PixelFont.draw(self, SkillDB.ELEMENT_NAMES[el], d.position + Vector2(50 + PixelFont.width(line), 15), 1, SkillDB.ELEMENT_COLORS[el])
	UIArt.tiny(self, "YOUR SWORD. ATTACK NOW %d" % Game.attack, d.position + Vector2(44, 28), C_MUTED)
	var y := d.position.y + 46
	draw_rect(Rect2(d.position.x, y - 4, d.size.x, 1), Color("2e2846"))
	var row: Dictionary = rows[sel]
	var by := d.end.y - 20
	match row.kind:
		"refine":
			if int(w.plus) >= CraftDB.MAX_PLUS:
				PixelFont.draw(self, "FULLY REFINED (+%d)" % CraftDB.MAX_PLUS, Vector2(d.position.x, y + 4), 1, C_OK)
				return
			var c := CraftDB.refine_cost(w)
			PixelFont.draw(self, "REFINE TO +%d" % (int(w.plus) + 1), Vector2(d.position.x, y + 2), 1, C_TEXT)
			var gain := CraftDB.weapon_atk(int(w.tier), int(w.plus) + 1) - CraftDB.weapon_atk(int(w.tier), int(w.plus))
			UIArt.tiny(self, "ATK +%d MORE.  CHANCE %d%%.  FAILING LOSES ONLY THE MATERIALS" % [gain, int(CraftDB.refine_chance(w) * 100)], Vector2(d.position.x, y + 14), C_MUTED)
			y = _need_lines({c.item: c.n}, d.position.x, y + 28)
			var cost := "%d G" % c.gold
			PixelFont.draw(self, "GOLD", Vector2(d.position.x + 19, y), 1, C_TEXT)
			PixelFont.draw(self, cost, Vector2(panel.end.x - 14 - PixelFont.width(cost), y), 1, C_OK if Game.gold >= int(c.gold) else C_BAD)
			var can: bool = Game.gold >= int(c.gold) and int(Game.bag.get(c.item, 0)) >= int(c.n)
			_button(Rect2(d.position.x, by, d.size.x, 20), "REFINE", can, Color("6a4a2a"), func():
				var m := CraftDB.refine()
				Audio.play("anvil", 0.0)
				_say(m, m.begins_with("SUCCESS")))
		"element":
			PixelFont.draw(self, "ELEMENT FORGING", Vector2(d.position.x, y + 2), 1, C_TEXT)
			UIArt.tiny(self, "%d CORES OF ONE ELEMENT. YOUR SWORD HITS WITH IT:" % CraftDB.INFUSE_CORES, Vector2(d.position.x, y + 14), C_MUTED)
			UIArt.tiny(self, "X1.5 ON WEAK MONSTERS, X0.75 ON RESISTANT ONES.", Vector2(d.position.x, y + 22), C_MUTED)
			var bw := floorf((d.size.x - 10) / 3.0)
			for i in SkillDB.ELEMENTS.size():
				var e: String = SkillDB.ELEMENTS[i]
				var r := Rect2(d.position.x + (i % 3) * (bw + 5), y + 34 + (i / 3) * 26, bw, 22)
				var have := int(Game.bag.get("core_" + e, 0))
				var on: bool = Game.weapon.element == e
				var ok: bool = have >= CraftDB.INFUSE_CORES and not on
				_frame(r, Color("3a3058") if on else (Color("221d32") if ok else Color("1a1722")))
				draw_texture(ItemDB.icon("core_" + e), r.position + Vector2(3, 3), Color.WHITE if have > 0 else Color(0.4, 0.4, 0.5))
				PixelFont.draw(self, SkillDB.ELEMENT_NAMES[e], r.position + Vector2(21, 3), 1, SkillDB.ELEMENT_COLORS[e] if ok or on else Color("5a6080"))
				UIArt.tiny(self, "ON" if on else "%d/%d" % [have, CraftDB.INFUSE_CORES], r.position + Vector2(21, 13), C_OK if ok or on else C_BAD)
				if ok:
					_buttons.append([r, func():
						var m := CraftDB.infuse(e)
						Audio.play("anvil", 0.0)
						_say(m, true)])
		_:
			var t := int(row.tier)
			var nw: Dictionary = CraftDB.WEAPONS[t]
			draw_texture(ItemDB.icon_named(nw.icon), Vector2(d.position.x, y - 2))
			PixelFont.draw(self, nw.name, Vector2(d.position.x + 19, y + 2), 1, C_TEXT)
			var dd := CraftDB.weapon_atk(t, 0) - CraftDB.weapon_atk(int(w.tier), int(w.plus))
			UIArt.tiny(self, "ATK +%d  (%s%d VS NOW)  MATERIALS FROM FLOOR %d+" % [CraftDB.weapon_atk(t, 0), "+" if dd >= 0 else "", dd, int(nw.floor)], Vector2(d.position.x, y + 15), C_MUTED)
			y = _need_lines(nw.need, d.position.x, y + 28)
			var cost := "%d G" % int(nw.gold)
			PixelFont.draw(self, "GOLD", Vector2(d.position.x + 19, y), 1, C_TEXT)
			PixelFont.draw(self, cost, Vector2(panel.end.x - 14 - PixelFont.width(cost), y), 1, C_OK if Game.gold >= int(nw.gold) else C_BAD)
			var label := "FORGE"
			if t <= int(w.tier):
				label = "ALREADY BETTER" if t < int(w.tier) else "THIS IS YOUR SWORD"
			_button(Rect2(d.position.x, by, d.size.x, 20), label, CraftDB.can_forge(t), Color("6a4a2a"), func():
				var m := CraftDB.forge(t)
				Audio.play("anvil", 0.0)
				_say(m, m.begins_with("FORGED")))
			if t > int(w.tier):
				UIArt.tiny(self, "THE NEW SWORD REPLACES YOURS (REFINE AND ELEMENT START OVER)", Vector2(d.position.x, by - 9), Color("b8a070"))
