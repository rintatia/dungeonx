extends Node2D
## Unlimited bag. Opens over the game (game pauses): category tabs with icons,
## a grid of large item slots tinted by rarity, and a detail panel with
## description, value and a "PAKAI" button for food and potions.

const SIZE := Vector2(456, 250)
const CELL := 36
const COLS := 7
const ROWS := 5
const TABS := [
	["SEMUA", [], "bag"], ["MATERIAL", ["material", "core"], "gel_green"], ["BIJIH", ["ore"], "ore_gold"],
	["MAKANAN", ["food"], "mushroom"], ["POTION", ["potion"], "potion_small"], ["LAIN", ["key", "book"], "key_crypt"],
]
const C_BG := Color("191524")
const C_EDGE := Color("0b0910")
const C_HI := Color("443a62")
const C_LO := Color("100d18")
const C_GOLD := Color("e8b44a")
const C_TEXT := Color("d8dcf0")
const C_MUTED := Color("8a90ae")

var level: Node
var open := false
var tab := 0
var sel := 0
var scroll := 0
var items: Array[String] = []
var VIEW := Vector2(480, 288)
var panel := Rect2()
var grid_pos := Vector2.ZERO
var detail := Rect2()
var _close := Rect2()
var _use := Rect2()
var _up := Rect2()
var _down := Rect2()
var _tabs: Array[Rect2] = []
var _bag_icon: AtlasTexture
var _coin: AtlasTexture


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = 200
	visible = false
	_bag_icon = SpriteLib.prop("pot_brown_s")
	_coin = SpriteLib.prop("gold_m")


func toggle() -> void:
	if open:
		close()
	else:
		show_bag()


func _layout() -> void:
	VIEW = get_viewport_rect().size
	panel = Rect2(((VIEW - SIZE) / 2.0).floor(), SIZE)
	grid_pos = panel.position + Vector2(12, 56)
	var dx := grid_pos.x + COLS * CELL + 8
	detail = Rect2(dx, grid_pos.y, panel.end.x - 12 - dx, ROWS * CELL)
	_close = Rect2(panel.end.x - 24, panel.position.y + 6, 16, 16)
	_up = Rect2(grid_pos.x + COLS * CELL - 30, panel.end.y - 14, 14, 10)
	_down = Rect2(grid_pos.x + COLS * CELL - 14, panel.end.y - 14, 14, 10)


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


func _max_scroll() -> int:
	return maxi(0, int(ceil(items.size() / float(COLS))) - ROWS)


func _keep_visible() -> void:
	var row := sel / COLS
	if row < scroll:
		scroll = row
	elif row >= scroll + ROWS:
		scroll = row - ROWS + 1
	scroll = clampi(scroll, 0, _max_scroll())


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
		_set_tab((tab + (1 if event.physical_keycode == KEY_R else TABS.size() - 1)) % TABS.size())
	elif event.is_action_pressed("confirm") or event.is_action_pressed("interact") or event.is_action_pressed("attack"):
		_use_selected()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			scroll = mini(scroll + 1, _max_scroll())
			queue_redraw()
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			scroll = maxi(scroll - 1, 0)
			queue_redraw()
		else:
			_click(event.position)
	if moved:
		sel = clampi(sel, 0, maxi(0, items.size() - 1))
		_keep_visible()
		queue_redraw()
	get_viewport().set_input_as_handled()


func _set_tab(i: int) -> void:
	tab = i
	sel = 0
	scroll = 0
	_refresh()


func _click(p: Vector2) -> void:
	if _close.grow(6).has_point(p) or not panel.has_point(p):
		close()
		return
	for i in _tabs.size():
		if _tabs[i].grow(1).has_point(p):
			_set_tab(i)
			return
	if _use.size.x > 0 and _use.grow(2).has_point(p):
		_use_selected()
		return
	if _up.grow(4).has_point(p):
		scroll = maxi(scroll - 1, 0)
		queue_redraw()
		return
	if _down.grow(4).has_point(p):
		scroll = mini(scroll + 1, _max_scroll())
		queue_redraw()
		return
	var g := p - grid_pos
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


func _tab_icon(i: int) -> Texture2D:
	var key: String = TABS[i][2]
	return _bag_icon if key == "bag" else ItemDB.icon(key)


# ---------------------------------------------------------------- drawing

func _frame(r: Rect2, fill: Color, raised := true) -> void:
	draw_rect(r, C_EDGE)
	draw_rect(r.grow(-1), fill)
	var hi := C_HI if raised else C_LO
	var lo := C_LO if raised else C_HI
	draw_rect(Rect2(r.position + Vector2(1, 1), Vector2(r.size.x - 2, 1)), hi)
	draw_rect(Rect2(r.position + Vector2(1, 1), Vector2(1, r.size.y - 2)), hi)
	draw_rect(Rect2(r.position + Vector2(1, r.size.y - 2), Vector2(r.size.x - 2, 1)), lo)
	draw_rect(Rect2(r.position + Vector2(r.size.x - 2, 1), Vector2(1, r.size.y - 2)), lo)


func _studs(r: Rect2) -> void:
	for c in [r.position, Vector2(r.end.x - 4, r.position.y), Vector2(r.position.x, r.end.y - 4), r.end - Vector2(4, 4)]:
		draw_rect(Rect2(c, Vector2(4, 4)), C_EDGE)
		draw_rect(Rect2(c + Vector2(1, 1), Vector2(2, 2)), C_GOLD)


func _draw() -> void:
	if not open:
		return
	draw_rect(Rect2(Vector2.ZERO, VIEW), Color(0.02, 0.01, 0.04, 0.72))
	_frame(panel, C_BG)
	_frame(panel.grow(-3), C_BG)
	_studs(panel)

	# header
	var hp := panel.position + Vector2(12, 8)
	draw_texture(_bag_icon, hp + Vector2(0, -2))
	PixelFont.draw(self, "TAS", hp + Vector2(20, 2), 1, C_GOLD)
	PixelFont.draw(self, "%d JENIS ITEM" % Game.bag.size(), hp + Vector2(52, 2), 1, C_MUTED)
	var gtxt := str(Game.gold)
	var gx := _close.position.x - 10 - PixelFont.width(gtxt)
	PixelFont.draw(self, gtxt, Vector2(gx, hp.y + 2), 1, C_GOLD)
	draw_texture(_coin, Vector2(gx - 14, hp.y + 2))
	_frame(_close, Color("3a1a24"))
	PixelFont.draw(self, "X", _close.position + Vector2(5, 4), 1, Color("ff9aa6"), false)

	# tabs
	_tabs.clear()
	var x := grid_pos.x
	var ty := panel.position.y + 30
	for i in TABS.size():
		var label: String = TABS[i][0]
		var r := Rect2(x, ty, PixelFont.width(label) + 28, 20)
		_tabs.append(r)
		var on := i == tab
		_frame(r, Color("3a3058") if on else Color("221d32"), not on)
		draw_texture(_tab_icon(i), r.position + Vector2(4, 2))
		PixelFont.draw(self, label, r.position + Vector2(22, 6), 1, Color.WHITE if on else C_MUTED, on)
		if on:
			draw_rect(Rect2(r.position.x + 2, r.end.y - 2, r.size.x - 4, 1), C_GOLD)
		x += r.size.x + 3

	# grid
	for row in ROWS:
		for col in COLS:
			var i := (row + scroll) * COLS + col
			var cr := Rect2(grid_pos + Vector2(col * CELL, row * CELL), Vector2(CELL - 2, CELL - 2))
			if i >= items.size():
				_frame(cr, Color("15121e"), false)
				continue
			var id := items[i]
			var it := ItemDB.get_item(id)
			var rc: Color = ItemDB.RARITY_COLORS[it.rarity]
			_frame(cr, C_BG.lerp(rc, 0.12 + 0.04 * it.rarity), false)
			draw_texture_rect(ItemDB.icon(id), Rect2(cr.position + Vector2(1, 1), Vector2(32, 32)), false)
			if it.rarity > 0:
				draw_rect(Rect2(cr.position + Vector2(2, 2), Vector2(4, 4)), rc)
			var n := int(Game.bag[id])
			if n > 1:
				var t := str(n)
				PixelFont.draw(self, t, cr.end - Vector2(PixelFont.width(t) + 2, 10), 1, Color.WHITE)
			if i == sel:
				draw_rect(cr.grow(1), C_GOLD, false, 1.0)
				draw_rect(cr.grow(2), Color(C_GOLD, 0.35), false, 1.0)
	if items.is_empty():
		PixelFont.draw_centered(self, "BELUM ADA ITEM", grid_pos.x + COLS * CELL / 2.0, grid_pos.y + ROWS * CELL / 2.0 - 4, 1, C_MUTED)
	if _max_scroll() > 0:
		var info := "%d/%d" % [scroll + 1, _max_scroll() + 1]
		PixelFont.draw(self, info, Vector2(grid_pos.x, panel.end.y - 15), 1, C_MUTED)
		_frame(_up, Color("2a2440"))
		_frame(_down, Color("2a2440"))
		draw_colored_polygon(PackedVector2Array([_up.get_center() + Vector2(-3, 2), _up.get_center() + Vector2(3, 2), _up.get_center() + Vector2(0, -2)]), C_TEXT)
		draw_colored_polygon(PackedVector2Array([_down.get_center() + Vector2(-3, -2), _down.get_center() + Vector2(3, -2), _down.get_center() + Vector2(0, 2)]), C_TEXT)
	elif not TouchControls.wanted():
		PixelFont.draw(self, "Q / R  GANTI TAB", Vector2(grid_pos.x, panel.end.y - 15), 1, Color("4f5470"), false)

	_draw_detail()


func _draw_detail() -> void:
	_frame(detail, Color("15121e"), false)
	_use = Rect2()
	if items.is_empty():
		return
	var id := items[sel]
	var it := ItemDB.get_item(id)
	var rc: Color = ItemDB.RARITY_COLORS[it.rarity]
	var p := detail.position + Vector2(8, 8)
	var box := Rect2(p, Vector2(40, 40))
	_frame(box, C_BG.lerp(rc, 0.2), false)
	draw_texture_rect(ItemDB.icon(id), Rect2(box.position + Vector2(4, 4), Vector2(32, 32)), false)
	var tx := box.end.x + 6
	var tw := detail.end.x - 8 - tx
	var y := p.y + 2
	for line in PixelFont.wrap(it.name, tw):
		PixelFont.draw(self, line, Vector2(tx, y), 1, rc)
		y += PixelFont.LINE
	PixelFont.draw(self, ItemDB.RARITY_NAMES[it.rarity], Vector2(tx, y), 1, Color(rc, 0.7), false)
	y = maxf(y + PixelFont.LINE, box.end.y + 6)
	PixelFont.draw(self, "%s  x%d" % [ItemDB.CATEGORIES.get(it.cat, ""), int(Game.bag[id])], Vector2(p.x, y), 1, C_MUTED)
	y += PixelFont.LINE + 2
	draw_rect(Rect2(p.x, y, detail.size.x - 16, 1), C_HI)
	y += 6
	for line in PixelFont.wrap(it.desc, detail.size.x - 16):
		PixelFont.draw(self, line, Vector2(p.x, y), 1, C_TEXT)
		y += PixelFont.LINE
	y += 4
	draw_texture(_coin, Vector2(p.x, y))
	PixelFont.draw(self, "JUAL %dG" % ItemDB.sell_price(id), Vector2(p.x + 14, y), 1, C_GOLD)
	if it.has("heal") and it.cat in ["food", "potion"]:
		_use = Rect2(detail.position.x + 6, detail.end.y - 26, detail.size.x - 12, 20)
		var can := Game.hp < Game.max_hp
		_frame(_use, Color("2f6b3a") if can else Color("2a2f2c"))
		PixelFont.draw_centered(self, "PAKAI  +%d HP" % it.heal, _use.get_center().x, _use.position.y + 6, 1, Color.WHITE if can else C_MUTED)
