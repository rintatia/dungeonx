extends Node2D
## Unlimited bag. Opens over the game (game pauses): category tabs with icons,
## a grid of large item slots tinted by rarity, and a detail panel with
## description, value and a "USE" button for food and potions.

const SIZE := Vector2(456, 250)
const CELL := 24
const COLS := 10
const ROWS := 7
const TABS := [
	["ALL", [], "bag"], ["MATERIAL", ["material", "core"], "crypt_bone"], ["ORES", ["ore"], "ore_gold"],
	["FOOD", ["food", "dish"], "mushroom"], ["POTION", ["potion"], "potion_small"], ["OTHER", ["key", "book"], "key_crypt"],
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
var _bag_icon: Texture2D
var _slots: Array[Rect2] = []
var _coin: AtlasTexture
var search: LineEdit
var query := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = 200
	visible = false
	_bag_icon = PixelFont.bag_texture()
	_coin = SpriteLib.prop("gold_m")
	search = LineEdit.new()
	search.placeholder_text = "SEARCH ITEMS"
	search.add_theme_font_override("font", PixelFont.font())
	search.add_theme_font_size_override("font_size", PixelFont.BASE)
	search.add_theme_color_override("font_color", C_TEXT)
	search.add_theme_color_override("font_placeholder_color", Color("5c6280"))
	search.add_theme_color_override("caret_color", C_GOLD)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("0f0c18")
	sb.border_color = C_HI
	sb.set_border_width_all(1)
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	search.add_theme_stylebox_override("normal", sb)
	var sf := sb.duplicate()
	sf.border_color = C_GOLD
	search.add_theme_stylebox_override("focus", sf)
	search.clear_button_enabled = false
	search.size = Vector2(150, 15)
	search.text_changed.connect(func(t):
		query = t.strip_edges().to_upper()
		sel = 0
		scroll = 0
		_refresh())
	search.text_submitted.connect(func(_t): search.release_focus())
	add_child(search)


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
	search.size = Vector2(150, 15)
	search.position = Vector2(roundf(panel.get_center().x - search.size.x / 2.0), panel.position.y + 7)


func show_bag() -> void:
	_layout()
	Audio.play("ui_open", 0.0)
	open = true
	visible = true
	Engine.time_scale = 1.0
	get_tree().paused = true
	_refresh()


func close() -> void:
	search.release_focus()
	if open:
		Audio.play("ui_close", 0.0)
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
		var it := ItemDB.get_item(id)
		if (cats.is_empty() or cats.has(it.cat)) and (query == "" or (it.name as String).contains(query)):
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
	# typing in the search box: let the text field have the keys
	if search.has_focus():
		if event.is_action_pressed("cancel"):
			search.release_focus()
			get_viewport().set_input_as_handled()
		elif event is InputEventMouseButton and event.pressed and not search.get_global_rect().has_point(event.position):
			search.release_focus()
		return
	if event is InputEventMouseButton and search.get_global_rect().grow(2).has_point(event.position):
		return   # the text field takes the tap and opens the keyboard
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
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode >= KEY_1 and event.physical_keycode <= KEY_5:
		if not items.is_empty() and Game.can_shortcut(items[sel]):
			Game.set_shortcut(event.physical_keycode - KEY_1, items[sel])
			queue_redraw()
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
	Audio.play("ui_click", 0.0)
	if _close.grow(6).has_point(p) or not panel.has_point(p):
		close()
		return
	for i in _tabs.size():
		if _tabs[i].grow(1).has_point(p):
			_set_tab(i)
			return
	for i in _slots.size():
		if _slots[i].grow(1).has_point(p) and not items.is_empty() and Game.can_shortcut(items[sel]):
			Game.set_shortcut(i, items[sel])
			queue_redraw()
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
	if ItemDB.get_item(id).has("stat") or ItemDB.get_item(id).has("buff") or ItemDB.get_item(id).cat == "book":
		level.toast(Game.use_item(id))
		_refresh()
		return
	if ItemDB.get_item(id).has("special"):
		var err := Game.enter_special(id)
		if err != "":
			level.toast(err)
		else:
			close()
		return
	if not Game.can_shortcut(id):
		return
	level.toast(Game.use_item(id))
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
	PixelFont.draw(self, "BAG", hp + Vector2(20, 2), 1, C_GOLD)
	PixelFont.draw(self, "%d TYPES" % Game.bag.size(), hp + Vector2(52, 2), 1, C_MUTED)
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
		var tw := floorf((panel.size.x - 24 - 3 * (TABS.size() - 1)) / TABS.size())
		var r := Rect2(x, ty, tw, 20)
		_tabs.append(r)
		var on := i == tab
		_frame(r, Color("3a3058") if on else Color("221d32"), not on)
		var lw := 16 + 4 + PixelFont.width(label)
		var lx := roundf(r.get_center().x - lw / 2.0)
		draw_texture(_tab_icon(i), Vector2(lx, r.position.y + 2))
		PixelFont.draw(self, label, Vector2(lx + 20, r.position.y + 7), 1, Color.WHITE if on else C_MUTED, on)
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
			draw_texture(ItemDB.icon(id), cr.position + Vector2(3, 2))
			if it.rarity > 0:
				draw_rect(Rect2(cr.position + Vector2(1, 1), Vector2(2, 2)), rc)
			var n := int(Game.bag[id])
			if n > 1:
				var t := str(n)
				UIArt.tiny(self, t, cr.end - Vector2(UIArt.tiny_width(t) + 1, 6), Color.WHITE)
			if i == sel:
				draw_rect(cr.grow(1), C_GOLD, false, 1.0)
				draw_rect(cr.grow(2), Color(C_GOLD, 0.35), false, 1.0)
	if items.is_empty():
		PixelFont.draw_centered(self, "NO ITEMS YET" if query == "" else "NOTHING MATCHES", grid_pos.x + COLS * CELL / 2.0, grid_pos.y + ROWS * CELL / 2.0 - 4, 1, C_MUTED)
	if _max_scroll() > 0:
		var info := "%d/%d" % [scroll + 1, _max_scroll() + 1]
		PixelFont.draw(self, info, Vector2(grid_pos.x, panel.end.y - 15), 1, C_MUTED)
		_frame(_up, Color("2a2440"))
		_frame(_down, Color("2a2440"))
		draw_colored_polygon(PackedVector2Array([_up.get_center() + Vector2(-3, 2), _up.get_center() + Vector2(3, 2), _up.get_center() + Vector2(0, -2)]), C_TEXT)
		draw_colored_polygon(PackedVector2Array([_down.get_center() + Vector2(-3, -2), _down.get_center() + Vector2(3, -2), _down.get_center() + Vector2(0, 2)]), C_TEXT)
	elif not TouchControls.wanted():
		PixelFont.draw(self, "Q / R  SWITCH TAB", Vector2(grid_pos.x, panel.end.y - 15), 1, Color("4f5470"), false)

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
	PixelFont.draw(self, "%s x%d" % [ItemDB.CATEGORIES.get(it.cat, ""), int(Game.bag[id])], Vector2(p.x, y), 1, C_MUTED)
	var price := "%dG" % ItemDB.sell_price(id)
	var px := detail.end.x - 8 - PixelFont.width(price)
	PixelFont.draw(self, price, Vector2(px, y), 1, C_GOLD)
	draw_texture(_coin, Vector2(px - 13, y))
	y += PixelFont.LINE + 2
	draw_rect(Rect2(p.x, y, detail.size.x - 16, 1), C_HI)
	y += 6
	for line in PixelFont.wrap(it.desc, detail.size.x - 16):
		PixelFont.draw(self, line, Vector2(p.x, y), 1, C_TEXT)
		y += PixelFont.LINE
	_slots.clear()
	if Game.can_shortcut(id):
		var sy := detail.end.y - 52
		PixelFont.draw(self, "SHORTCUT", Vector2(p.x, sy + 6), 1, C_MUTED, false)
		var sx := detail.end.x - 8 - (5 * 20 - 2)
		for i in 5:
			var r := Rect2(sx + i * 20, sy, 18, 18)
			_slots.append(r)
			var here: String = Game.shortcuts[i]
			_frame(r, Color("3a3058") if here == id else Color("15121e"), here == id)
			if here != "":
				draw_texture(ItemDB.icon(here), r.position + Vector2(1, 1), Color.WHITE if here == id else Color(1, 1, 1, 0.45))
			else:
				PixelFont.draw_centered(self, str(i + 1), r.get_center().x, r.position.y + 5, 1, Color("4f5470"), false)
			if here == id:
				draw_rect(r.grow(1), C_GOLD, false, 1.0)
	if it.has("special"):
		_use = Rect2(detail.position.x + 6, detail.end.y - 26, detail.size.x - 12, 20)
		var can_go := Game.special == ""
		_frame(_use, Color("7a1e2c") if it.special == "red" else Color("3a2058"))
		PixelFont.draw_centered(self, "ENTER %s" % Game.SPECIAL[it.special].name if can_go else "ALREADY INSIDE", _use.get_center().x, _use.position.y + 6, 1, Color.WHITE if can_go else C_MUTED)
	elif it.cat == "book":
		_use = Rect2(detail.position.x + 6, detail.end.y - 26, detail.size.x - 12, 20)
		var el: String = id.trim_prefix("book_")
		var next := ""
		for s in SkillDB.of_element(el):
			if not Game.skills_known.has(s):
				next = s
				break
		_frame(_use, Color("4a2f6a") if next != "" else Color("2a2f2c"))
		PixelFont.draw_centered(self, ("READ: LEARN %s" % SkillDB.SKILLS[next].name) if next != "" else "ALL LEARNED. SELL IT", _use.get_center().x, _use.position.y + 6, 1, Color.WHITE if next != "" else C_MUTED)
	elif it.has("buff"):
		_use = Rect2(detail.position.x + 6, detail.end.y - 26, detail.size.x - 12, 20)
		var st: int = int(Game.buffs.get(it.buff, {}).get("stacks", 0))
		var can_b := st < Game.BUFF_MAX
		_frame(_use, Color("1f5a6a") if can_b else Color("2a2f2c"))
		PixelFont.draw_centered(self, ("DRINK  x%d" % (st + 1)) if can_b else "MAX x%d ACTIVE" % Game.BUFF_MAX, _use.get_center().x, _use.position.y + 6, 1, Color.WHITE if can_b else C_MUTED)
	elif it.has("stat"):
		_use = Rect2(detail.position.x + 6, detail.end.y - 26, detail.size.x - 12, 20)
		_frame(_use, Color("5a3a7a"))
		PixelFont.draw_centered(self, "DRINK  +%d %s" % [it.amount, Game.STAT_NAMES[it.stat]], _use.get_center().x, _use.position.y + 6, 1, Color.WHITE)
	elif Game.can_shortcut(id):
		_use = Rect2(detail.position.x + 6, detail.end.y - 26, detail.size.x - 12, 20)
		var can := Game.hp < Game.max_hp
		_frame(_use, Color("2f6b3a") if can else Color("2a2f2c"))
		PixelFont.draw_centered(self, "USE  +%d HP" % it.heal, _use.get_center().x, _use.position.y + 6, 1, Color.WHITE if can else C_MUTED)
