extends Node2D
## Every window in town: the guild (jobs, quests, selling), the grocer
## (buying, selling), the tavern (requests, the trader, rumours) and talking
## to people. Pauses the game while open.

const SIZE := Vector2(440, 232)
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
const ROWS := 9

const TABS := {
	"guild": ["JOBS", "MY QUESTS", "SELL"],
	"shop": ["BUY", "SELL"],
	"tavern": ["REQUESTS", "TRADER", "MY QUESTS", "RUMOURS"],
}
const TITLES := {"guild": "ADVENTURERS GUILD", "shop": "PIP'S GROCERY", "tavern": "THE RUSTY MUG"}

const LINES := {
	"guild": "JOBS ON THE BOARD, COIN FOR WHAT YOU BRING. RANK UP AND THE PAY GOES UP.",
	"shop": "FRESH FOOD AND POTIONS. EVERYTHING ELSE, SELL TO THE GUILD.",
	"tavern": "SIT, DRINK. THE BOARD BY THE DOOR HAS REQUESTS FROM TOWNSFOLK.",
	"merchant": "I TRADE THINGS FOR THINGS. NEW DEALS EVERY MORNING.",
	"mira": "MY ELIXIRS NEED STRANGE THINGS. LOOK FOR MY NOTES AT THE TAVERN.",
	"brann": "I FORGED SWORDS BEFORE YOU WERE BORN. BRING ME GOOD METAL.",
	"lio": "THE POOLS DOWN THERE HAVE FISH NO ONE HAS EVER EATEN.",
}

var level: Node
var open := false
var mode := "guild"
var tab := 0
var talk_id := ""
var VIEW := Vector2(480, 270)
var panel := Rect2()
var sel := 0
var scroll := 0
var rows: Array = []
var msg := ""
var msg_t := 0.0
var _close := Rect2()
var _tabs: Array[Rect2] = []
var _row_rects: Array[Rect2] = []
var _buttons: Array = []
var _drag_y := -1.0
var _drag_moved := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	z_index = 120


func open_mode(m: String, t := 0) -> void:
	Game.ensure_board()
	mode = m
	tab = t
	talk_id = ""
	_open()


func talk(id: String) -> void:
	Game.ensure_board()
	mode = "talk"
	talk_id = id
	_open()


func _open() -> void:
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


func _tab_name() -> String:
	if mode == "talk":
		return ""
	return TABS[mode][tab]


func _build_rows() -> void:
	rows.clear()
	match _tab_name():
		"JOBS":
			rows = Game.guild_board.duplicate()
		"MY QUESTS":
			rows = Game.quests.duplicate()
		"SELL":
			var ids := Game.bag.keys()
			ids.sort_custom(func(a, b):
				var ca: String = ItemDB.get_item(a).get("cat", "")
				var cb: String = ItemDB.get_item(b).get("cat", "")
				return ca < cb if ca != cb else ItemDB.get_item(a).name < ItemDB.get_item(b).name)
			rows = ids
		"BUY":
			rows = QuestDB.SHOP.duplicate()
		"REQUESTS":
			rows = QuestDB.request_offers()
		"TRADER":
			rows = Game.barter.duplicate()
		"RUMOURS":
			var r := RandomNumberGenerator.new()
			r.seed = hash("rumour:%d" % Game.day)
			var pool := QuestDB.RUMORS.duplicate()
			for i in 3:
				rows.append(pool.pop_at(r.randi() % pool.size()))
	sel = clampi(sel, 0, maxi(0, rows.size() - 1))
	scroll = clampi(scroll, 0, maxi(0, rows.size() - ROWS))


func _say(s: String, good := true) -> void:
	msg = s
	msg_t = 3.5
	Audio.play("craft_ok" if good else "denied", 0.0)
	_build_rows()


func _process(delta: float) -> void:
	VIEW = get_viewport_rect().size
	panel = Rect2(((VIEW - SIZE) / 2.0).floor(), SIZE)
	if mode == "talk":
		panel = Rect2(floorf((VIEW.x - 400) / 2.0), VIEW.y - 128, 400, 116)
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
			KEY_ESCAPE, KEY_BACKSPACE:
				close()
			KEY_UP, KEY_W:
				_select(sel - 1)
			KEY_DOWN, KEY_S:
				_select(sel + 1)
			KEY_LEFT, KEY_Q:
				if mode != "talk":
					_set_tab((tab + TABS[mode].size() - 1) % TABS[mode].size())
			KEY_RIGHT, KEY_R:
				if mode != "talk":
					_set_tab((tab + 1) % TABS[mode].size())
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E:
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
			if _close.grow(6).has_point(event.position) or not panel.grow(4).has_point(event.position):
				close()
				return
			for i in _tabs.size():
				if _tabs[i].grow(1).has_point(event.position):
					_set_tab(i)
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


func _set_tab(i: int) -> void:
	tab = i
	sel = 0
	scroll = 0
	msg = ""
	_build_rows()
	Audio.play("ui_click", 0.0)


func _scroll_by(n: int) -> void:
	scroll = clampi(scroll + n, 0, maxi(0, rows.size() - ROWS))


func _select(i: int) -> void:
	if rows.is_empty():
		return
	sel = clampi(i, 0, rows.size() - 1)
	if sel < scroll:
		scroll = sel
	elif sel >= scroll + ROWS:
		scroll = sel - ROWS + 1


func _frame(r: Rect2, fill: Color) -> void:
	draw_rect(r, C_EDGE)
	draw_rect(r.grow(-1), fill)
	draw_rect(Rect2(r.position + Vector2(1, 1), Vector2(r.size.x - 2, 1)), C_HI)
	draw_rect(Rect2(r.position + Vector2(1, r.size.y - 2), Vector2(r.size.x - 2, 1)), C_LO)


func _button(r: Rect2, text: String, enabled: bool, fill: Color, action: Callable) -> void:
	_frame(r, fill if enabled else Color("2a2832"))
	PixelFont.draw_centered(self, text, r.get_center().x, r.position.y + (r.size.y - 7) / 2.0, 1, Color.WHITE if enabled else C_MUTED)
	if enabled:
		_buttons.append([r, action])


func _wrap(text: String, x: float, y: float, w: float, col: Color, tiny := false, max_lines := 6) -> float:
	var lines := PixelFont.wrap(text, w)
	for i in mini(lines.size(), max_lines):
		if tiny:
			UIArt.tiny(self, lines[i], Vector2(x, y), col)
			y += 8
		else:
			PixelFont.draw(self, lines[i], Vector2(x, y), 1, col)
			y += 11
	return y


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	if not open:
		return
	_buttons.clear()
	draw_rect(Rect2(Vector2.ZERO, VIEW), Color(0.02, 0.01, 0.04, 0.6 if mode == "talk" else 0.72))
	UIArt.plate(self, panel, C_BG, Color("4a4068"))
	UIArt.plate(self, panel.grow(-3), C_BG, Color("2e2846"))
	UIArt.plate(self, _close, Color("3a1a24"))
	PixelFont.draw_centered(self, "X", _close.get_center().x, _close.position.y + 5, 1, Color("ff9aa6"), false)
	if mode == "talk":
		_draw_talk()
		return
	PixelFont.draw(self, TITLES[mode], panel.position + Vector2(10, 10), 1, C_GOLD)
	var g := "%d G" % Game.gold
	PixelFont.draw(self, g, Vector2(_close.position.x - 8 - PixelFont.width(g), panel.position.y + 10), 1, C_GOLD)
	if mode == "guild":
		var ri := QuestDB.rank_index(Game.guild_points)
		var nx := ""
		if ri + 1 < QuestDB.RANKS.size():
			nx = "  NEXT %d" % int(QuestDB.RANKS[ri + 1].points)
		UIArt.tiny(self, "RANK %s  %d PTS%s" % [QuestDB.RANKS[ri].name, Game.guild_points, nx], panel.position + Vector2(18 + PixelFont.width(TITLES[mode]), 11), C_MUTED)
	# tabs
	_tabs.clear()
	var tx := panel.position.x + 10
	for i in TABS[mode].size():
		var name: String = TABS[mode][i]
		var r := Rect2(tx, panel.position.y + 24, PixelFont.width(name) + 14, 14)
		_tabs.append(r)
		_frame(r, Color("3a3058") if i == tab else Color("1c1828"))
		PixelFont.draw_centered(self, name, r.get_center().x, r.position.y + 4, 1, Color.WHITE if i == tab else C_MUTED, false)
		tx += r.size.x + 3
	_draw_list()
	var dx := panel.position.x + 172
	var d := Rect2(dx, panel.position.y + 44, panel.end.x - dx - 10, panel.size.y - 66)
	if rows.is_empty():
		var empty := {"JOBS": "NO JOBS LEFT TODAY. SLEEP AT HOME FOR NEW ONES.", "MY QUESTS": "NO QUESTS. TAKE ONE FROM THE GUILD, THE TAVERN OR ELDER MAREN.",
			"SELL": "YOUR BAG IS EMPTY.", "REQUESTS": "NO REQUESTS RIGHT NOW. GO DEEPER AND MORE WILL BE PINNED UP.", "TRADER": "NO DEALS.", "BUY": ""}
		_wrap(empty.get(_tab_name(), ""), d.position.x, d.position.y + 4, d.size.x, C_MUTED)
	else:
		match _tab_name():
			"JOBS", "REQUESTS":
				_draw_offer(d)
			"MY QUESTS":
				_draw_mine(d)
			"SELL":
				_draw_sell(d)
			"BUY":
				_draw_buy(d)
			"TRADER":
				_draw_trade(d)
			"RUMOURS":
				_wrap("\"" + str(rows[sel]) + "\"", d.position.x, d.position.y + 4, d.size.x, C_TEXT)
	var foot := "QUESTS %d/%d" % [Game.quests.size(), QuestDB.MAX_ACTIVE]
	if msg_t > 0.0:
		UIArt.tiny_centered(self, msg, panel.get_center().x, panel.end.y - 13, Color(1, 1, 1, minf(1.0, msg_t)))
	else:
		UIArt.tiny_centered(self, foot + "    DAY %d" % Game.day, panel.get_center().x, panel.end.y - 13, Color("5a6080"))


func _row_info(row) -> Array:
	# [icon, text, note, bright]
	match _tab_name():
		"JOBS", "REQUESTS":
			return [_quest_icon(row), row.title, _short_reward(row.reward), true]
		"MY QUESTS":
			var p := QuestDB.progress(row)
			var done := QuestDB.is_done(row)
			return [_quest_icon(row), row.title, "DONE" if done else "%d/%d" % [p[0], p[1]], done]
		"SELL":
			return [ItemDB.icon(row), ItemDB.get_item(row).name, "x%d" % int(Game.bag[row]), true]
		"BUY":
			return [ItemDB.icon(row), ItemDB.get_item(row).name, "%dG" % QuestDB.shop_price(row), Game.gold >= QuestDB.shop_price(row)]
		"TRADER":
			var gid: String = row.get.keys()[0]
			return [ItemDB.icon(gid), ItemDB.get_item(gid).name, "SOLD" if row.done else "", not row.done]
		"RUMOURS":
			return [null, str(row).substr(0, 18) + "...", "", true]
	return [null, "", "", true]


func _quest_icon(q: Dictionary) -> Texture2D:
	match str(q.type):
		"bring":
			return ItemDB.icon(q.target)
		"boss", "reach":
			return ItemDB.icon("key_crypt")
		"cook":
			return ItemDB.icon("dish_mushroom_soup")
		"forge":
			return ItemDB.icon_named("sword_iron")
	return ItemDB.icon_named("sword_iron")


func _short_reward(r: Dictionary) -> String:
	if int(r.get("gold", 0)) > 0:
		return "%dG" % int(r.gold)
	return ""


func _draw_list() -> void:
	_row_rects.clear()
	var lx := panel.position.x + 10
	var y := panel.position.y + 44
	for i in range(scroll, mini(rows.size(), scroll + ROWS)):
		var r := Rect2(lx, y, 154, ROW - 1)
		_row_rects.append(r)
		var info := _row_info(rows[i])
		if i == sel:
			draw_rect(r, Color(0.9, 0.7, 0.3, 0.14))
			draw_rect(Rect2(r.position, Vector2(2, r.size.y)), C_GOLD)
		var tx := lx + 5
		if info[0]:
			draw_texture(info[0], Vector2(lx + 4, y - 1), Color.WHITE if info[3] else Color(0.5, 0.5, 0.6))
			tx = lx + 22
		var note: String = info[2]
		var maxw := 154 - (tx - lx) - UIArt.tiny_width(note) - 6
		var shown: String = info[1]
		while PixelFont.width(shown) > maxw and shown.length() > 3:
			shown = shown.substr(0, shown.length() - 1)
		PixelFont.draw(self, shown, Vector2(tx, y + 3), 1, C_TEXT if info[3] else Color("6a7090"), info[3])
		UIArt.tiny(self, note, Vector2(r.end.x - UIArt.tiny_width(note) - 3, y + 5), C_OK if info[3] else Color("5a6080"))
		y += ROW
	var track := Rect2(lx + 157, panel.position.y + 44, 2, ROWS * ROW)
	draw_rect(track, Color("221d32"))
	if rows.size() > ROWS:
		var k := float(ROWS) / rows.size()
		var t := float(scroll) / (rows.size() - ROWS)
		draw_rect(Rect2(track.position.x, track.position.y + (track.size.y - track.size.y * k) * t, 2, track.size.y * k), C_GOLD)


func _quest_head(q: Dictionary, d: Rect2) -> float:
	var giver: String = QuestDB.NPCS.get(q.get("giver", ""), {}).get("name", "")
	PixelFont.draw(self, q.title, d.position, 1, C_GOLD)
	UIArt.tiny(self, giver, d.position + Vector2(0, 12), C_MUTED)
	var y := _wrap(str(q.get("text", "")), d.position.x, d.position.y + 22, d.size.x, C_TEXT, true, 3)
	y += 3
	PixelFont.draw(self, QuestDB.goal_text(q), Vector2(d.position.x, y), 1, Color("c9b0ff"))
	y += 13
	y = _wrap("REWARD: " + QuestDB.reward_text(q.reward), d.position.x, y, d.size.x, C_OK, true, 3)
	return y


func _draw_offer(d: Rect2) -> void:
	var q: Dictionary = rows[sel]
	_quest_head(q, d)
	var by := d.end.y - 20
	_button(Rect2(d.position.x, by, d.size.x, 20), "ACCEPT", true, Color("2f6a3a"), func():
		var err := Game.accept_quest(q)
		_say("ACCEPTED: " + q.title if err == "" else err, err == ""))


func _draw_mine(d: Rect2) -> void:
	var q: Dictionary = rows[sel]
	var y := _quest_head(q, d)
	var p := QuestDB.progress(q)
	UIArt.bar(self, Rect2(d.position.x, y + 2, d.size.x, 4), float(p[0]) / maxf(1.0, p[1]), C_OK)
	UIArt.tiny(self, "%d / %d" % [p[0], p[1]], Vector2(d.position.x, y + 9), C_MUTED)
	var by := d.end.y - 20
	var done := QuestDB.is_done(q)
	_button(Rect2(d.position.x, by, d.size.x * 0.62, 20), "TURN IN", done, Color("2f6a3a"), func():
		var m := Game.turn_in(q.key)
		_say(m, true))
	var can_drop: bool = q.src != "story"
	_button(Rect2(d.position.x + d.size.x * 0.62 + 4, by, d.size.x * 0.38 - 4, 20), "DROP", can_drop, Color("5a2a34"), func():
		Game.abandon_quest(q.key)
		_say("DROPPED " + q.title, false))


func _quest_items() -> Dictionary:
	var keep := {}
	for q in Game.quests:
		if q.type == "bring":
			keep[q.target] = true
	return keep


func _draw_sell(d: Rect2) -> void:
	var id: String = rows[sel]
	var it := ItemDB.get_item(id)
	var have := int(Game.bag.get(id, 0))
	var price := ItemDB.sell_price(id)
	var ib := Rect2(d.position, Vector2(36, 36))
	UIArt.socket(self, ib, Color("110e18"))
	draw_texture_rect(ItemDB.icon(id), Rect2(ib.position + Vector2(2, 2), Vector2(32, 32)), false)
	PixelFont.draw(self, it.name, d.position + Vector2(44, 3), 1, ItemDB.RARITY_COLORS[int(it.get("rarity", 0))])
	PixelFont.draw(self, "%d G EACH   YOU HAVE %d" % [price, have], d.position + Vector2(44, 16), 1, C_TEXT)
	if _quest_items().has(id):
		UIArt.tiny(self, "A QUEST NEEDS THIS", d.position + Vector2(44, 29), Color("ffd55a"))
	_wrap(str(it.get("desc", "")), d.position.x, d.position.y + 44, d.size.x, C_MUTED, true, 3)
	var by := d.end.y - 44
	_button(Rect2(d.position.x, by, d.size.x / 2 - 2, 20), "SELL 1  +%dG" % price, have > 0, Color("6a5a2a"), func():
		var g := Game.sell(id, 1)
		Audio.play("coin", 0.0)
		_say("+%d G" % g))
	_button(Rect2(d.position.x + d.size.x / 2 + 2, by, d.size.x / 2 - 2, 20), "SELL ALL  +%dG" % (price * have), have > 1, Color("6a5a2a"), func():
		var g := Game.sell(id, have)
		Audio.play("coin", 0.0)
		_say("+%d G" % g))
	# bulk: every monster material, except what quests need and boss trophies
	var keep := _quest_items()
	var total := 0
	for k in Game.bag:
		var ik := ItemDB.get_item(k)
		if ik.get("cat", "") == "material" and int(ik.get("rarity", 0)) < 3 and not keep.has(k):
			total += ItemDB.sell_price(k) * int(Game.bag[k])
	_button(Rect2(d.position.x, by + 24, d.size.x, 20), "SELL ALL COMMON MATERIALS  +%dG" % total, total > 0, Color("4a4a2a"), func():
		var g2 := 0
		for k in Game.bag.keys():
			var ik2 := ItemDB.get_item(k)
			if ik2.get("cat", "") == "material" and int(ik2.get("rarity", 0)) < 3 and not keep.has(k):
				g2 += Game.sell(k, int(Game.bag[k]))
		Audio.play("coin", 0.0)
		_say("SOLD THEM ALL. +%d G" % g2))


func _draw_buy(d: Rect2) -> void:
	var id: String = rows[sel]
	var it := ItemDB.get_item(id)
	var price := QuestDB.shop_price(id)
	var ib := Rect2(d.position, Vector2(36, 36))
	UIArt.socket(self, ib, Color("110e18"))
	draw_texture_rect(ItemDB.icon(id), Rect2(ib.position + Vector2(2, 2), Vector2(32, 32)), false)
	PixelFont.draw(self, it.name, d.position + Vector2(44, 3), 1, C_TEXT)
	PixelFont.draw(self, "%d G   YOU HAVE %d" % [price, int(Game.bag.get(id, 0))], d.position + Vector2(44, 16), 1, C_GOLD)
	_wrap(str(it.get("desc", "")), d.position.x, d.position.y + 44, d.size.x, C_MUTED, true, 3)
	var by := d.end.y - 20
	_button(Rect2(d.position.x, by, d.size.x / 2 - 2, 20), "BUY 1", Game.gold >= price, Color("2f4f6a"), func():
		_say(Game.buy(id, 1)))
	_button(Rect2(d.position.x + d.size.x / 2 + 2, by, d.size.x / 2 - 2, 20), "BUY 5  %dG" % (price * 5), Game.gold >= price * 5, Color("2f4f6a"), func():
		_say(Game.buy(id, 5)))


func _draw_trade(d: Rect2) -> void:
	var b: Dictionary = rows[sel]
	var gid: String = b.give.keys()[0]
	var tid: String = b.get.keys()[0]
	PixelFont.draw(self, "ZAFIR THE TRADER", d.position, 1, C_GOLD)
	UIArt.tiny(self, "\"A FAIR DEAL, FRIEND. ONLY TODAY.\"", d.position + Vector2(0, 12), C_MUTED)
	var y := d.position.y + 30
	PixelFont.draw(self, "YOU GIVE", Vector2(d.position.x, y), 1, C_MUTED)
	var have := int(Game.bag.get(gid, 0))
	draw_texture(ItemDB.icon(gid), Vector2(d.position.x, y + 10))
	PixelFont.draw(self, "%d %s" % [int(b.give[gid]), ItemDB.get_item(gid).name], Vector2(d.position.x + 19, y + 14), 1, C_TEXT)
	UIArt.tiny(self, "YOU HAVE %d" % have, Vector2(d.position.x + 19, y + 25), C_OK if have >= int(b.give[gid]) else C_BAD)
	y += 40
	PixelFont.draw(self, "YOU GET", Vector2(d.position.x, y), 1, C_MUTED)
	draw_texture(ItemDB.icon(tid), Vector2(d.position.x, y + 10))
	PixelFont.draw(self, "%d %s" % [int(b.get[tid]), ItemDB.get_item(tid).name], Vector2(d.position.x + 19, y + 14), 1, ItemDB.RARITY_COLORS[int(ItemDB.get_item(tid).get("rarity", 0))])
	var by := d.end.y - 20
	var ok: bool = not b.done and have >= int(b.give[gid])
	_button(Rect2(d.position.x, by, d.size.x, 20), "SOLD OUT" if b.done else "TRADE", ok, Color("5a3a6a"), func():
		var i := Game.barter.find(b)
		_say(Game.do_barter(i)))


# ---------------------------------------------------------------- talking

func _draw_talk() -> void:
	var d: Dictionary = QuestDB.NPCS[talk_id]
	var pr := Rect2(panel.position + Vector2(10, 10), Vector2(44, 44))
	UIArt.socket(self, pr, Color("110e18"))
	var fr: Texture2D = SpriteLib.npc_frames(d.look).get_frame_texture("idle_down", 0)
	var rg := (fr as AtlasTexture).region
	draw_texture_rect_region(fr.atlas, pr.grow(-2), Rect2(rg.position + Vector2(12, 12), Vector2(40, 40)))
	PixelFont.draw(self, d.name, panel.position + Vector2(62, 10), 1, C_GOLD)
	var text := ""
	var x := panel.position.x + 62
	var w := panel.size.x - 72
	var by := panel.end.y - 28
	var bx := x
	# a finished quest for this person comes first
	for q in Game.quests:
		if q.get("giver", "") == talk_id and QuestDB.is_done(q):
			text = "YOU DID IT! \"%s\" IS DONE. HERE IS WHAT I PROMISED." % q.title
			_wrap(text, x, panel.position.y + 24, w, C_TEXT)
			_button(Rect2(bx, by, 120, 18), "TURN IN", true, Color("2f6a3a"), func():
				var m := Game.turn_in(q.key)
				_say(m, true))
			return
	if talk_id == "elder":
		var offer := QuestDB.story_offer()
		var running := {}
		for q in Game.quests:
			if q.src == "story":
				running = q
		if not running.is_empty():
			var p := QuestDB.progress(running)
			text = "\"%s\": %s. (%d/%d)" % [running.title, QuestDB.goal_text(running), p[0], p[1]]
		elif not offer.is_empty():
			text = offer.text
			_wrap(text, x, panel.position.y + 24, w, C_TEXT, false, 4)
			UIArt.tiny(self, "REWARD: " + QuestDB.reward_text(offer.reward), Vector2(x, by - 10), C_OK)
			_button(Rect2(bx, by, 110, 18), "ACCEPT", true, Color("2f6a3a"), func():
				var err := Game.accept_quest(offer)
				_say("ACCEPTED: " + offer.title if err == "" else err, err == ""))
			_button(Rect2(bx + 116, by, 80, 18), "LATER", true, Color("2a2832"), func(): close())
			return
		else:
			text = "YOU HAVE DONE ALL I COULD ASK. ASHFORD IS SAFE BECAUSE OF YOU."
	else:
		text = LINES.get(talk_id, "...")
		var place := {"guild": ["GUILD", "guild", 0], "shop": ["SHOP", "shop", 0], "tavern": ["TAVERN", "tavern", 0], "merchant": ["TRADE", "tavern", 1]}
		if place.has(talk_id):
			var pl: Array = place[talk_id]
			_button(Rect2(bx, by, 110, 18), pl[0], true, Color("2f4f6a"), func():
				open_mode(pl[1], pl[2]))
	_wrap(text, x, panel.position.y + 24, w, C_TEXT, false, 4)
	if msg_t > 0.0:
		UIArt.tiny(self, msg, Vector2(x, by - 10), Color(1, 1, 1, minf(1.0, msg_t)))
