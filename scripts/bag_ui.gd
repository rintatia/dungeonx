extends Node2D
## Unlimited bag. Opens over the game (game pauses), tabs per category,
## item details, and "PAKAI" for food and potions.

var VIEW := Vector2(480, 288)
var PANEL := Rect2(20, 18, 440, 254)
var GRID_POS := Vector2(30, 56)
const CELL := 22
const COLS := 12
const ROWS := 9
const TABS := [
	["SEMUA", []], ["MATERIAL", ["material", "core"]], ["BIJIH", ["ore"]],
	["MAKANAN", ["food"]], ["POTION", ["potion"]], ["LAINNYA", ["key", "book"]],
]

var level: Node
var open := false
var tab := 0
var sel := 0
var scroll := 0
var items: Array[String] = []
var _use_rect := Rect2()
var _close_rect := Rect2()
var _tab_rects: Array[Rect2] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = 200
	visible = false


func toggle() -> void:
	if open:
		close()
	else:
		show_bag()


func _layout() -> void:
	VIEW = get_viewport_rect().size
	PANEL = Rect2(((VIEW - Vector2(440, 254)) / 2.0).floor(), Vector2(440, 254))
	GRID_POS = PANEL.position + Vector2(10, 38)
	_close_rect = Rect2(PANEL.end.x - 18, PANEL.position.y + 4, 14, 12)


func show_bag() -> void:
	_layout()
	open = true
	visible = true
	Engine.time_scale = 1.0
	get_tree().paused = true
	_refresh()


func close() -> void:
	open = false
	visible = false
	get_tree().paused = false


func _refresh() -> void:
	items.clear()
	var cats: Array = TABS[tab][1]
	var ids := Game.bag.keys()
	ids.sort_custom(func(a, b):
		var ia := ItemDB.get_item(a)
		var ib := ItemDB.get_item(b)
		if ia.cat != ib.cat:
			return ia.cat < ib.cat
		if ia.rarity != ib.rarity:
			return ia.rarity > ib.rarity
		return ia.name < ib.name)
	for id in ids:
		if cats.is_empty() or cats.has(ItemDB.get_item(id).cat):
			items.append(id)
	sel = clampi(sel, 0, maxi(0, items.size() - 1))
	_keep_visible()
	queue_redraw()


func _keep_visible() -> void:
	var row := sel / COLS
	if row < scroll:
		scroll = row
	elif row >= scroll + ROWS:
		scroll = row - ROWS + 1


func _input(event: InputEvent) -> void:
	if not open:
		return
	if event.is_action_pressed("bag") or event.is_action_pressed("cancel"):
		close()
		get_viewport().set_input_as_handled()
		return
	var moved := false
	if event.is_action_pressed("move_right"):
		sel += 1
		moved = true
	elif event.is_action_pressed("move_left"):
		sel -= 1
		moved = true
	elif event.is_action_pressed("move_down"):
		sel += COLS
		moved = true
	elif event.is_action_pressed("move_up"):
		sel -= COLS
		moved = true
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_Q, KEY_R]:
		tab = (tab + (1 if event.physical_keycode == KEY_R else TABS.size() - 1)) % TABS.size()
		sel = 0
		scroll = 0
		_refresh()
	elif event.is_action_pressed("confirm") or event.is_action_pressed("interact") or event.is_action_pressed("attack"):
		_use_selected()
	elif event is InputEventMouseButton and event.pressed:
		_click(event.position)
	if moved:
		sel = clampi(sel, 0, maxi(0, items.size() - 1))
		_keep_visible()
		queue_redraw()
	get_viewport().set_input_as_handled()


func _click(p: Vector2) -> void:
	if _close_rect.grow(4).has_point(p) or not PANEL.has_point(p):
		close()
		return
	for i in _tab_rects.size():
		if _tab_rects[i].has_point(p):
			tab = i
			sel = 0
			scroll = 0
			_refresh()
			return
	if _use_rect.size.x > 0 and _use_rect.grow(2).has_point(p):
		_use_selected()
		return
	var g := p - GRID_POS
	if g.x >= 0 and g.y >= 0 and g.x < COLS * CELL and g.y < ROWS * CELL:
		var i := int(g.y / CELL + scroll) * COLS + int(g.x / CELL)
		if i < items.size():
			sel = i
			queue_redraw()


func _use_selected() -> void:
	if items.is_empty():
		return
	var id := items[sel]
	var it := ItemDB.get_item(id)
	if not it.has("heal") or not (it.cat in ["food", "potion"]):
		return
	if Game.hp >= Game.max_hp:
		level.toast("HP SUDAH PENUH")
		return
	Game.remove_item(id)
	Game.hp = mini(Game.max_hp, Game.hp + int(it.heal))
	level.toast("%s  +%d HP" % [it.name, it.heal])
	_refresh()


static func _wrap(text: String, max_chars: int) -> Array[String]:
	var out: Array[String] = []
	var line := ""
	for w in text.split(" "):
		if line.length() + w.length() + 1 > max_chars and line != "":
			out.append(line)
			line = w
		else:
			line = w if line == "" else line + " " + w
	if line != "":
		out.append(line)
	return out


func _draw() -> void:
	if not open:
		return
	draw_rect(Rect2(Vector2.ZERO, VIEW), Color(0.02, 0.01, 0.04, 0.6))
	draw_rect(PANEL, Color("15121f"))
	draw_rect(PANEL, Color("4a4068"), false, 1.0)
	draw_rect(PANEL.grow(-2), Color("2a2440"), false, 1.0)
	PixelFont.draw(self, "TAS", PANEL.position + Vector2(10, 8), 2, Color("ffd55a"))
	PixelFont.draw(self, "%d JENIS   %dG" % [Game.bag.size(), Game.gold], PANEL.position + Vector2(40, 11), 1, Color("8f97b5"))
	PixelFont.draw(self, "X", _close_rect.position + Vector2(4, 3), 1, Color("ff8a96"))
	draw_rect(_close_rect, Color("ff8a96"), false, 1.0)

	# tabs
	_tab_rects.clear()
	var x := GRID_POS.x
	for i in TABS.size():
		var label: String = TABS[i][0]
		var r := Rect2(x, PANEL.position.y + 22, PixelFont.width(label) + 8, 11)
		_tab_rects.append(r)
		draw_rect(r, Color("3a3258") if i == tab else Color("1e1a2c"))
		PixelFont.draw(self, label, r.position + Vector2(4, 3), 1, Color.WHITE if i == tab else Color("8f97b5"))
		x += r.size.x + 3
	if not TouchControls.wanted():
		PixelFont.draw(self, "Q/R GANTI TAB", Vector2(PANEL.end.x - 8 - PixelFont.width("Q/R GANTI TAB"), PANEL.position.y + 25), 1, Color("4f5470"), false)

	# grid
	for row in ROWS:
		for col in COLS:
			var i := (row + scroll) * COLS + col
			var cr := Rect2(GRID_POS + Vector2(col * CELL, row * CELL), Vector2(CELL - 2, CELL - 2))
			draw_rect(cr, Color("1e1a2c"))
			if i >= items.size():
				continue
			var id := items[i]
			var it := ItemDB.get_item(id)
			var rc: Color = ItemDB.RARITY_COLORS[it.rarity]
			draw_rect(cr, Color(rc, 0.35), false, 1.0)
			draw_texture(ItemDB.icon(id), cr.position + Vector2(2, 2))
			var n := int(Game.bag[id])
			if n > 1:
				var t := str(n)
				PixelFont.draw(self, t, cr.end - Vector2(PixelFont.width(t) + 1, 6), 1, Color.WHITE)
			if i == sel:
				draw_rect(cr.grow(1), Color("ffd55a"), false, 1.0)
	if items.is_empty():
		PixelFont.draw_centered(self, "KOSONG", GRID_POS.x + COLS * CELL / 2.0, GRID_POS.y + 80, 1, Color("6c7391"))

	# details
	var dx := GRID_POS.x + COLS * CELL + 10
	var dw := PANEL.end.x - dx - 10
	draw_rect(Rect2(dx - 4, GRID_POS.y, dw + 8, ROWS * CELL - 2), Color("1a1626"))
	_use_rect = Rect2()
	if items.is_empty():
		return
	var id := items[sel]
	var it := ItemDB.get_item(id)
	var rc: Color = ItemDB.RARITY_COLORS[it.rarity]
	var icon := ItemDB.icon(id)
	draw_texture_rect(icon, Rect2(dx, GRID_POS.y + 6, 32, 32), false)
	var y := GRID_POS.y + 44
	for line in PixelFont.wrap(it.name, dw):
		PixelFont.draw(self, line, Vector2(dx, y), 1, rc)
		y += 8
	PixelFont.draw(self, ItemDB.RARITY_NAMES[it.rarity], Vector2(dx, y), 1, Color(rc, 0.75))
	y += 8
	PixelFont.draw(self, ItemDB.CATEGORIES.get(it.cat, ""), Vector2(dx, y), 1, Color("8f97b5"))
	y += 8
	PixelFont.draw(self, "JUMLAH %d" % int(Game.bag[id]), Vector2(dx, y), 1, Color("c9d1e8"))
	y += 12
	for line in PixelFont.wrap(it.desc, dw):
		PixelFont.draw(self, line, Vector2(dx, y), 1, Color("c9d1e8"))
		y += 8
	y += 4
	PixelFont.draw(self, "JUAL DI GUILD: %dG" % ItemDB.sell_price(id), Vector2(dx, y), 1, Color("ffd55a"))
	if it.has("heal") and it.cat in ["food", "potion"]:
		_use_rect = Rect2(dx, GRID_POS.y + ROWS * CELL - 22, dw, 14)
		draw_rect(_use_rect, Color("3a6a3e"))
		PixelFont.draw_centered(self, "PAKAI  +%d HP" % it.heal, _use_rect.position.x + dw / 2.0, _use_rect.position.y + 5, 1, Color.WHITE)
