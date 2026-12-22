extends Node2D
## Builds and runs one dungeon floor: tiles, props, traps, enemies, lights, HUD.
## Every floor is generated from Game.floor_seed(), so floors never run out.

const T := 16
const ATLAS := "res://assets/tiles/dungeon_atlas.png"
const LIQUIDS := ["water", "lava", "blood", "void", "ice", "slime"]   # rows of liquids.png
const CLIFF_STYLES := []      # rock styles now stand as real walls too
const OPEN_STYLES := ["forest", "swamp"]       # no stone walls: no torches or shields
const FACE_ROW := 1
const VOID_ROW := 2

const PlayerScript := preload("res://scripts/player.gd")
const MobScript := preload("res://scripts/mob.gd")
const NodeScript := preload("res://scripts/gather_node.gd")
const CircleScript := preload("res://scripts/magic_circle.gd")
const BagScript := preload("res://scripts/bag_ui.gd")
const TelegraphScript := preload("res://scripts/telegraph.gd")
const BreakableScript := preload("res://scripts/breakable.gd")
const ChestScript := preload("res://scripts/chest.gd")
const PickupScript := preload("res://scripts/pickup.gd")
const TrapScript := preload("res://scripts/spike_trap.gd")
## hazards per theme (spikes, gas, arrows, boulder, fire)
const THEME_TRAPS := {
	"crypt": ["spikes", "arrows"], "sewer": ["gas", "spikes"], "frost": ["arrows", "boulder"], "forge": ["fire", "spikes"],
	"void": ["arrows", "gas"], "grove": ["gas", "boulder"], "sunken": ["arrows", "spikes"], "bones": ["boulder", "spikes"],
	"hive": ["gas", "fire"], "manor": ["arrows", "spikes"], "crystal": ["boulder", "arrows"], "ashen": ["fire", "boulder"],
	"moat": ["spikes", "gas"], "thorn": ["gas", "arrows"], "storm": ["arrows", "boulder"], "shore": ["boulder", "gas"],
	"gold": ["arrows", "spikes", "boulder"], "glacier": ["boulder", "arrows"], "inferno": ["fire", "gas"],
	"throne": ["arrows", "fire", "boulder", "spikes"],
}
const FlickerScript := preload("res://scripts/flicker_light.gd")
const FloatTextScript := preload("res://scripts/float_text.gd")
const HudScript := preload("res://scripts/hud.gd")
const PondScript := preload("res://scripts/pond.gd")
const FishingScript := preload("res://scripts/fishing.gd")
const TouchScript := preload("res://scripts/touch_controls.gd")
const SettingsScript := preload("res://scripts/settings_ui.gd")
const PauseScript := preload("res://scripts/pause_ui.gd")
const StatusScript := preload("res://scripts/status_ui.gd")
const BookScript := preload("res://scripts/book_ui.gd")
const StationScript := preload("res://scripts/station.gd")
const CraftScript := preload("res://scripts/craft_ui.gd")
const FloorUIScript := preload("res://scripts/floor_ui.gd")
const TownUIScript := preload("res://scripts/town_ui.gd")
const NpcScript := preload("res://scripts/npc.gd")

var gen := DungeonGen.new()
var rng := RandomNumberGenerator.new()
var floor_layer: TileMapLayer
var wall_layer: TileMapLayer
var liquid_layer: TileMapLayer
var terrain_layer: TileMapLayer
var bridge_layer: TileMapLayer
var style := "dungeon"
var cliff := false
var floor_decor: Node2D
var entities: Node2D
var player: CharacterBody2D
var hud: Node2D
var exit_pos := Vector2.ZERO
var exit_circle: Node2D
var entry_circle: Node2D
var entry_pos := Vector2.ZERO
var _exit_armed := true
var _entry_armed := true
var floor_detail: Node2D
var theme: Dictionary
var boss: Node2D
var bag: Node2D
var used := {}                 # Vector2i -> true where a prop, trap or exit sits
var settings_ui: Node2D
var skills: SkillCaster
var pause_ui: Node2D
var _solid := {}               # Vector2i -> true where something blocks walking
var wall_decor: Node2D
var _leaving := false
var home := false             # floor 0: the house
var town := false             # floor -1: the town
var town_ui: Node2D
var craft_ui: Node2D
var floor_ui: Node2D
var status_ui: Node2D
var _tapped := false


func _unhandled_input(event: InputEvent) -> void:
	if hud and hud.dead and event is InputEventMouseButton and event.pressed:
		_tapped = true


func _ready() -> void:
	home = Game.floor_num == 0 and Game.special == ""
	town = Game.floor_num < 0 and Game.special == ""
	Game.begin_floor()
	theme = MobDB.theme(Game.floor_num)
	Audio.music(theme.get("music", theme.id) if Game.special == "" else ("hive" if Game.special == "red" else "abyss"))
	style = theme.get("style", "dungeon")
	cliff = style in CLIFF_STYLES
	gen.generate(Game.floor_num, Game.floor_seed(), theme.get("layout", "rooms"), theme.get("pools", false) and theme.get("liquid", "") != "")
	rng.seed = Game.floor_seed() ^ 0x5eed

	var cm := CanvasModulate.new()
	cm.color = theme.dark
	if Game.special != "":
		cm.color = theme.dark.lerp(Game.SPECIAL[Game.special].tint, 0.55)
	add_child(cm)

	var ts := _make_tileset()
	floor_layer = TileMapLayer.new()
	floor_layer.tile_set = ts
	floor_layer.modulate = theme.floor_tint
	add_child(floor_layer)
	terrain_layer = TileMapLayer.new()
	terrain_layer.tile_set = ts
	add_child(terrain_layer)
	floor_detail = Node2D.new()
	floor_detail.modulate = theme.floor_tint
	add_child(floor_detail)
	liquid_layer = TileMapLayer.new()
	liquid_layer.tile_set = ts
	add_child(liquid_layer)
	bridge_layer = TileMapLayer.new()
	bridge_layer.tile_set = ts
	add_child(bridge_layer)
	floor_decor = Node2D.new()
	add_child(floor_decor)
	wall_layer = TileMapLayer.new()
	wall_layer.tile_set = ts
	wall_layer.modulate = theme.wall_tint
	add_child(wall_layer)
	wall_decor = Node2D.new()
	add_child(wall_decor)
	entities = Node2D.new()
	entities.y_sort_enabled = true
	add_child(entities)
	_paint_tiles()
	_paint_terrain()
	var shore := Node2D.new()
	shore.draw.connect(_draw_shore.bind(shore))
	floor_decor.add_child(shore)

	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	hud = HudScript.new()
	hud.level = self
	layer.add_child(hud)
	var touch := TouchScript.new()
	layer.add_child(touch)
	bag = BagScript.new()
	bag.level = self
	layer.add_child(bag)
	hud.bag_pressed.connect(bag.toggle)
	settings_ui = SettingsScript.new()
	layer.add_child(settings_ui)
	hud.settings_pressed.connect(func():
		bag.close()
		touch.release_all()
		settings_ui.show_menu())
	skills = SkillCaster.new()
	skills.setup(self)
	add_child(skills)
	TouchControls.caster = skills
	pause_ui = PauseScript.new()
	layer.add_child(pause_ui)
	hud.pause_pressed.connect(func():
		touch.release_all()
		pause_ui.pause())
	pause_ui.settings_wanted.connect(func(): hud.settings_pressed.emit())
	var book_ui := BookScript.new()
	layer.add_child(book_ui)
	hud.book_pressed.connect(func():
		bag.close()
		touch.release_all()
		book_ui.show_book())
	if "--book" in OS.get_cmdline_user_args():
		Game.skills_known = ["fireball", "frost_nova", "gale_blade", "soul_drain"]
		Game.skill_slots = ["fireball", "frost_nova", "gale_blade"]
		book_ui.show_book.call_deferred()
	for ua in OS.get_cmdline_user_args():
		if ua.begins_with("--cast="):
			var cs := ua.trim_prefix("--cast=")
			Game.skills_known = SkillDB.SKILLS.keys()
			Game.skill_slots = [cs, "frost_nova", "gale_blade"] if cs != "frost_nova" else [cs, "fireball", "gale_blade"]
			var cast_at := 1.0
			for ub in OS.get_cmdline_user_args():
				if ub.begins_with("--castat="):
					cast_at = float(ub.trim_prefix("--castat="))
			get_tree().create_timer(cast_at).timeout.connect(func():
				var near = skills.nearest(player.global_position, 400.0)
				if near:
					player.global_position = near.global_position + Vector2(-34, 0)
					player.facing = "right"
					near.set_physics_process(false)
				skills.cast(0))
	if "--skills" in OS.get_cmdline_user_args():
		Game.skills_known = ["fireball", "frost_nova", "gale_blade", "holy_light"]
		Game.skill_slots = ["fireball", "frost_nova", "gale_blade"]
	status_ui = StatusScript.new()
	layer.add_child(status_ui)
	craft_ui = CraftScript.new()
	layer.add_child(craft_ui)
	town_ui = TownUIScript.new()
	town_ui.level = self
	layer.add_child(town_ui)
	floor_ui = FloorUIScript.new()
	layer.add_child(floor_ui)
	floor_ui.chosen.connect(func(f: int):
		Audio.play("portal", 0.0)
		_leaving = true
		player.set_physics_process(false)
		Game.go_down(f))
	pause_ui.home_wanted.connect(func():
		_leaving = true
		player.set_physics_process(false)
		Game.go_home())
	hud.status_pressed.connect(func():
		bag.close()
		touch.release_all()
		status_ui.show_status())
	if "--status" in OS.get_cmdline_user_args():
		Game.bonus.str = 3
		Game.bonus.luk = 2
		Game.points = 6
		Game.buffs = {"hp": {"stacks": 2, "amount": 10, "time": 512.0, "item": "elixir_life"}, "str": {"stacks": 1, "amount": 5, "time": 200.0, "item": "elixir_str"}}
		status_ui.show_status.call_deferred()

	_spawn_player()
	_place_exit()
	_place_wall_decor()
	if home:
		_build_home()
	elif town:
		_build_town()
	else:
		_place_floor_detail()
		_place_features()
		_place_details()
		_place_big_decor()
		_place_traps()
		_place_props()
		_place_nodes()
		_place_decor()
		_spawn_enemies()
		_make_challenge()
		_spawn_grave()
	_away_rewards.call_deferred()

	if "--overview" in OS.get_cmdline_user_args():
		var z := minf(480.0 / (gen.w * T), 288.0 / (gen.h * T))
		player.camera.zoom = Vector2(z, z)
		player.camera.position_smoothing_enabled = false
		player.camera.limit_right = 100000
		player.camera.limit_bottom = 100000
		player.camera.limit_left = -100000
		player.camera.limit_top = -100000
		player.camera.top_level = true
		player.camera.global_position = Vector2(gen.w * T, gen.h * T) / 2.0
		cm.color = Color(0.9, 0.9, 0.95)
	if town:
		hud.announce("ASHFORD", "GUILD, GROCER, TAVERN AND TRADER")
		var td := OS.get_cmdline_user_args()
		for m in ["guild", "shop", "tavern"]:
			if ("--ui_" + m) in td:
				town_ui.open_mode.call_deferred(m)
		if "--talk" in td:
			town_ui.talk.call_deferred("elder")
	elif home:
		hud.announce("HOME", "REST, COOK, BREW AND FORGE")
		if Game.deepest <= 1 and Game.level <= 1:
			hud.toast("WALK ONTO THE MAGIC CIRCLE UP NORTH TO ENTER THE DUNGEON", 4.0)
		var hd := OS.get_cmdline_user_args()
		for st in ["cook", "brew", "smith"]:
			if ("--" + st) in hd:
				craft_ui.show_station.call_deferred(st)
		if "--floors" in hd:
			floor_ui.show_floors.call_deferred()
		for rk in ["sleep", "sit"]:
			if ("--" + rk) in hd:
				var want := "bed" if rk == "sleep" else "sit"
				get_tree().create_timer(0.8).timeout.connect(func():
					for st in get_tree().get_nodes_in_group("station"):
						if st.kind == want:
							player.global_position = st.global_position + Vector2(0, 8)
							player.reset_physics_interpolation()
							use_station(want, st)
							break)
	else:
		hud.announce("FLOOR %d" % Game.floor_num, theme.name + ("   TIER %d" % MobDB.tier(Game.floor_num) if MobDB.tier(Game.floor_num) > 1 else ""))
	var dev := OS.get_cmdline_user_args()
	if "--paused" in dev:
		pause_ui.pause.call_deferred()
	if "--settings" in dev:
		settings_ui.show_menu.call_deferred()
	if "--mobs" in dev:   # every monster of this theme in a row, frozen (screenshots)
		var mobs: Array = theme.mobs
		for k in mobs.size():
			var m := _spawn_mob(mobs[k], "normal", player.global_position + Vector2(-60 + (k % 4) * 40, 30 + (k / 4) * 40))
			m.set_physics_process(false)
	if "--elite" in dev:
		var gs := ["elite", "champion", "normal"]
		for k in 3:
			var m := _spawn_mob(theme.mobs[k], gs[k], player.global_position + Vector2(-50 + k * 50, 36))
			m.set_physics_process(false)
	if "--openbag" in dev:
		for id in ["key_red", "key_black", "dragon_heart", "night_scepter", "tyrant_skull", "key_storm", "crypt_bone", "crypt_skull", "sewer_eye", "frost_hand", "forge_chain", "void_egg", "void_eye", "ore_iron", "ore_gold", "mushroom", "potion_small", "book_earth", "core_dark", "key_crypt", "fish_void"]:
			Game.add_item(id, randi_range(1, 12))
		bag.show_bag.call_deferred()
	if "--nearfeature" in dev:
		for n in floor_decor.get_children():
			if n.is_in_group("pond") or (n is Sprite2D and (n.texture as AtlasTexture) and (n.texture as AtlasTexture).atlas == SpriteLib.tex("res://assets/tiles/dais.png")):
				player.position = n.position + Vector2(8, 60)
				player.reset_physics_interpolation.call_deferred()
				for e in get_tree().get_nodes_in_group("enemy"):
					e.queue_free()
				break
	if "--nearboss" in dev and boss:
		player.position = boss.position + Vector2(-50, 40)
		player.reset_physics_interpolation.call_deferred()
	if _boss_floor():
		hud.toast("BOSS FLOOR: DEFEAT %s" % theme.boss_name, 3.0)
	if Game.special != "":
		hud.toast("%s: DROPS x%d. THE GUARDIAN HOLDS A MYTH ITEM" % [Game.SPECIAL[Game.special].name, Game.SPECIAL[Game.special].drops], 3.5)



# ---------------------------------------------------------------- tiles

func _make_tileset() -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(T, T)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, 1)
	ts.set_physics_layer_collision_mask(0, 0)
	var src := TileSetAtlasSource.new()
	src.texture = load(ATLAS if style == "dungeon" else "res://assets/tiles/atlas_%s.png" % style)
	src.texture_region_size = Vector2i(T, T)
	ts.add_source(src, 0)
	var square := PackedVector2Array([Vector2(-8, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-8, 8)])
	for x in 10:
		src.create_tile(Vector2i(x, 0))
	for y in range(1, 10):
		for x in 16:
			var c := Vector2i(x, y)
			src.create_tile(c)
			var td := src.get_tile_data(c, 0)
			td.add_collision_polygon(0)
			td.set_collision_polygon_points(0, 0, square)
	# liquids: source 1 blocks (the lake), source 2 is the same art without
	# collision (under bridges) plus the bridge planks
	var liq_tex: Texture2D = load("res://assets/tiles/liquids.png")
	for sid in [1, 2]:
		var ls := TileSetAtlasSource.new()
		ls.texture = liq_tex
		ls.texture_region_size = Vector2i(T, T)
		ts.add_source(ls, sid)
		for row in LIQUIDS.size():
			for col in [0, 4]:
				var c := Vector2i(col, row)
				ls.create_tile(c)
				ls.set_tile_animation_columns(c, 4)
				ls.set_tile_animation_frames_count(c, 4)
				for f in 4:
					ls.set_tile_animation_frame_duration(c, f, 0.28)
				if sid == 1:
					var td := ls.get_tile_data(c, 0)
					td.add_collision_polygon(0)
					td.set_collision_polygon_points(0, 0, square)
		if sid == 2:
			for bc in 4:
				ls.create_tile(Vector2i(bc, LIQUIDS.size()))
	# second ground (mud, moss, paths, ice...): 16 corner-blend tiles
	var tsrc := TileSetAtlasSource.new()
	tsrc.texture = load("res://assets/tiles/terrain_%s.png" % style)
	tsrc.texture_region_size = Vector2i(T, T)
	ts.add_source(tsrc, 3)
	for v in 3:
		for m in 16:
			tsrc.create_tile(Vector2i(m, v))
	return ts


func _paint_tiles() -> void:
	for y in gen.h:
		for x in gen.w:
			var c := Vector2i(x, y)
			var fv := 0
			var r := rng.randf()
			if r < 0.2:
				fv = rng.randi_range(1, 4)
			floor_layer.set_cell(c, 0, Vector2i(fv, 0))
			var lrow := maxi(0, LIQUIDS.find(theme.get("liquid", "water")))
			if gen.bridges.has(c):
				liquid_layer.set_cell(c, 2, Vector2i(4 if gen.is_floor(x, y - 1) and not gen.bridges.has(Vector2i(x, y - 1)) else 0, lrow))
				# a 2-wide wooden bridge: top/bottom (h) or left/right (v) half
				var bd: String = gen.bridges[c]
				var half := 0
				if bd == "h":
					half = 1 if gen.bridges.get(Vector2i(x, y - 1), "") == "h" else 0
				else:
					half = 3 if gen.bridges.get(Vector2i(x - 1, y), "") == "v" else 2
				bridge_layer.set_cell(c, 2, Vector2i(half, LIQUIDS.size()))
				continue
			if gen.is_floor(x, y):
				continue
			if gen.is_liquid(x, y):
				liquid_layer.set_cell(c, 1, Vector2i(4 if gen.is_floor(x, y - 1) else 0, lrow))
				continue
			wall_layer.set_cell(c, 0, _wall_tile(x, y))


## Patches of a second ground from value noise, plus a worn path along the
## shortest way from the entry to the exit. Corner-based autotile.
## Stone lips where water meets floor on the left, right and bottom (the top
## edge is in the bank tiles), so lakes read like the fishing pools.
func _draw_shore(n: Node2D) -> void:
	var line := Color("1d1c2b")
	var lip := Color("6e7894")
	var lip_hi := Color("9aa3bd")
	var solid := func(x: int, y: int) -> bool: return gen.is_floor(x, y) and not gen.bridges.has(Vector2i(x, y))
	for y in gen.h:
		for x in gen.w:
			if not gen.is_liquid(x, y) or gen.bridges.has(Vector2i(x, y)):
				continue
			var p := Vector2(x * T, y * T)
			if solid.call(x - 1, y):
				n.draw_rect(Rect2(p, Vector2(1, T)), lip)
				n.draw_rect(Rect2(p + Vector2(1, 0), Vector2(1, T)), line)
			if solid.call(x + 1, y):
				n.draw_rect(Rect2(p + Vector2(T - 1, 0), Vector2(1, T)), lip)
				n.draw_rect(Rect2(p + Vector2(T - 2, 0), Vector2(1, T)), line)
			if solid.call(x, y + 1):
				n.draw_rect(Rect2(p + Vector2(0, T - 2), Vector2(T, 1)), line)
				n.draw_rect(Rect2(p + Vector2(0, T - 1), Vector2(T, 1)), lip_hi)


func _paint_terrain() -> void:
	var W := gen.w + 1
	var H := gen.h + 1
	var vert := PackedByteArray()
	vert.resize(W * H)
	var sc := 5
	var lat := {}
	for y in H:
		for x in W:
			var gx := x / sc
			var gy := y / sc
			var fx := float(x % sc) / sc
			var fy := float(y % sc) / sc
			var v := 0.0
			for c in [[0, 0], [1, 0], [0, 1], [1, 1]]:
				var key := Vector2i(gx + c[0], gy + c[1])
				if not lat.has(key):
					lat[key] = rng.randf()
				v += lat[key] * (fx if c[0] else 1.0 - fx) * (fy if c[1] else 1.0 - fy)
			vert[y * W + x] = 1 if v > 0.64 else 0
	# the worn path: walk from the exit back to the start down the distance field
	var cur := DungeonGen.center(gen.exit_room)
	var guard := 0
	if gen.layout == "town":
		vert.fill(0)
		for c in gen.paths:
			for dx in [0, 1]:
				for dy in [0, 1]:
					vert[(c.y + dy) * W + c.x + dx] = 1
		guard = 99999
	while gen.dist.get(cur, 0) > 0 and guard < 2000:
		guard += 1
		for dx in [0, 1]:
			for dy in [0, 1]:
				vert[(cur.y + dy) * W + cur.x + dx] = 1
		var best := cur
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = cur + d
			if gen.dist.has(n) and gen.dist[n] < gen.dist.get(best, 99999):
				best = n
		if best == cur:
			break
		cur = best
	for y in gen.h:
		for x in gen.w:
			var c := Vector2i(x, y)
			if not gen.is_floor(x, y) or gen.bridges.has(c):
				continue
			var m := vert[y * W + x] | (vert[y * W + x + 1] << 1) | (vert[(y + 1) * W + x] << 2) | (vert[(y + 1) * W + x + 1] << 3)
			if m != 0:
				terrain_layer.set_cell(c, 3, Vector2i(m, rng.randi() % 3))


func _wall_tile(x: int, y: int) -> Vector2i:
	var f := gen.is_floor
	var side := (1 if f.call(x - 1, y) else 0) + (2 if f.call(x + 1, y) else 0)
	if cliff:
		# plateaus over a chasm: the rock face hangs below the floor edge
		if f.call(x, y - 1):
			return Vector2i(side, FACE_ROW)
		if f.call(x, y - 2):
			return Vector2i(4 + side, FACE_ROW)
		if f.call(x, y - 3):
			return Vector2i(8 + side, FACE_ROW)
		if f.call(x, y + 1):
			return Vector2i(12 + side, FACE_ROW)
	elif f.call(x, y + 1):
		return Vector2i(8 + side, FACE_ROW)
	if f.call(x, y + 2):
		return Vector2i(4 + side, FACE_ROW)
	if f.call(x, y + 3):
		return Vector2i(side, FACE_ROW)
	var n: bool = f.call(x, y - 1)
	var e: bool = f.call(x + 1, y)
	var w: bool = f.call(x - 1, y)
	var bits := (1 if n else 0) | (2 if e else 0) | (4 if w else 0)
	if f.call(x + 1, y - 1) and not n and not e:
		bits |= 8
	if f.call(x - 1, y - 1) and not n and not w:
		bits |= 16
	if f.call(x + 1, y + 1) and not e:
		bits |= 32
	if f.call(x - 1, y + 1) and not w:
		bits |= 64
	return Vector2i(bits % 16, VOID_ROW + bits / 16)


func cell_center(c: Vector2i) -> Vector2:
	return Vector2(c.x * T + T / 2.0, c.y * T + T / 2.0)


func to_cell(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / T), floori(p.y / T))


func has_los(a: Vector2, b: Vector2) -> bool:
	var steps := int(a.distance_to(b) / 6.0) + 1
	for i in steps + 1:
		var p := a.lerp(b, float(i) / steps) + Vector2(0, -4)
		if not gen.is_floor_v(to_cell(p)):
			return false
	return true


# ---------------------------------------------------------------- placement

func _spawn_player() -> void:
	exit_pos = _room_middle(gen.exit_room)
	entry_pos = _room_middle(gen.start_room)
	player = PlayerScript.new()
	player.setup(Game.hero, self)
	if home and Game.arrive_from == "town":
		player.position = Vector2(216, 392)
		_entry_armed = false
	elif Game.arrive_from == "below":
		player.position = exit_pos + Vector2(0, 2)
		_exit_armed = false
	else:
		player.position = entry_pos + Vector2(0, 2)
		_entry_armed = false
	entities.add_child(player)
	player.camera.limit_left = 0
	player.camera.limit_top = 0
	player.camera.limit_right = gen.w * T
	player.camera.limit_bottom = gen.h * T
	player.reset_physics_interpolation()
	player.died.connect(_on_player_died)
	var ec := to_cell(entry_pos)
	for dy in range(-2, 2):
		for dx in range(-2, 2):
			used[ec + Vector2i(dx, dy)] = true


## The exact middle of a room in pixels, so magic circles sit dead centre.
## Falls back to the middle of its centre cell when that spot is not open floor.
func _room_middle(r: Rect2i) -> Vector2:
	var p := (Vector2(r.position) + Vector2(r.size) / 2.0) * T
	for d in [Vector2(-10, -10), Vector2(10, -10), Vector2(-10, 10), Vector2(10, 10)]:
		if not gen.is_floor_v(to_cell(p + d)):
			return cell_center(DungeonGen.center(r))
	return p


func _place_exit() -> void:
	if town:
		exit_pos = Vector2(-9999, -9999)
		entry_pos = Vector2(-9999, -9999)
		return
	var c := DungeonGen.center(gen.exit_room)
	var locked := _boss_floor() and not Game.cleared.has(Game.floor_num)
	exit_circle = CircleScript.new()
	exit_circle.setup(theme.circle, locked, true)
	exit_circle.position = exit_pos
	floor_decor.add_child(exit_circle)
	for cy in range(to_cell(exit_pos).y - 2, to_cell(exit_pos).y + 2):
		for cx in range(to_cell(exit_pos).x - 2, to_cell(exit_pos).x + 2):
			used[Vector2i(cx, cy)] = true
	if home:
		entry_pos = Vector2(-9999, -9999)
		return
	# the circle you arrived through; it leads back up (on floor 1: home)
	entry_circle = CircleScript.new()
	entry_circle.setup(theme.circle.darkened(0.25), false, Game.floor_num >= 1)
	entry_circle.position = entry_pos
	floor_decor.add_child(entry_circle)


## Room features that make floors different from each other: still pools you
## can fish in, and raised platforms reached by a stair with a reward on top.
## Both get more common deeper down.
func _place_features() -> void:
	var f := Game.floor_num
	var rooms := gen.rooms.duplicate()
	_shuffle(rooms)
	for r in rooms:
		if r == gen.start_room or r == gen.exit_room or r.size.x < 7 or r.size.y < 6:
			continue
		var roll := rng.randf()
		if roll < 0.22 + 0.02 * mini(f, 15):
			_try_pond(r)
		elif roll < 0.40 + 0.03 * mini(f, 15):
			_try_dais(r)


func _area_free(a: Rect2i) -> bool:
	for y in range(a.position.y, a.end.y):
		for x in range(a.position.x, a.end.x):
			var c := Vector2i(x, y)
			if used.has(c) or _solid.has(c) or not gen.is_floor_v(c):
				return false
	return true


## Marks cells solid; undoes it if that would cut off any part of the floor.
func _block_area(cells: Array) -> bool:
	for c in cells:
		_solid[c] = true
	if _all_reachable():
		for c in cells:
			used[c] = true
		return true
	for c in cells:
		_solid.erase(c)
	return false


func _try_pond(r: Rect2i) -> void:
	for attempt in 6:
		var pw := rng.randi_range(3, mini(5, r.size.x - 3))
		var ph := rng.randi_range(2, mini(3, r.size.y - 4))
		var a := Rect2i(rng.randi_range(r.position.x + 1, r.end.x - 1 - pw), rng.randi_range(r.position.y + 2, r.end.y - 1 - ph), pw, ph)
		if not _area_free(a.grow(1)):
			continue
		var cells := []
		for y in range(a.position.y, a.end.y):
			for x in range(a.position.x, a.end.x):
				cells.append(Vector2i(x, y))
		if not _block_area(cells):
			continue
		for y in range(a.position.y - 1, a.end.y + 1):   # keep a walkable ring clear of props
			for x in range(a.position.x - 1, a.end.x + 1):
				used[Vector2i(x, y)] = true
		var pond := PondScript.new()
		pond.setup(a, self)
		floor_decor.add_child(pond)
		return


func _try_dais(r: Rect2i) -> void:
	var tex := SpriteLib.tex("res://assets/tiles/dais.png")
	for attempt in 6:
		var dw := rng.randi_range(4, mini(6, r.size.x - 2))
		var dh := rng.randi_range(3, mini(4, r.size.y - 3))   # top rows; +1 face row below
		var a := Rect2i(rng.randi_range(r.position.x + 1, r.end.x - 1 - dw), rng.randi_range(r.position.y + 1, r.end.y - 2 - dh), dw, dh + 1)
		if not _area_free(a) or not _area_free(Rect2i(a.position.x, a.end.y, a.size.x, 1)):
			continue
		var stair_x := a.position.x + rng.randi_range(1, dw - 2)
		var face_y := a.end.y - 1
		var solid := []
		for y in range(a.position.y, a.end.y):
			for x in range(a.position.x, a.end.x):
				var edge := x == a.position.x or x == a.end.x - 1 or y == a.position.y or y == face_y
				if edge and not (y == face_y and x == stair_x):
					solid.append(Vector2i(x, y))
		if not _block_area(solid):
			continue
		for y in range(a.position.y, a.end.y):
			for x in range(a.position.x, a.end.x):
				used[Vector2i(x, y)] = true
		used[Vector2i(stair_x, a.end.y)] = true        # keep the foot of the stair clear
		for y in range(a.position.y, a.end.y):
			for x in range(a.position.x, a.end.x):
				var src := Vector2i(1, 1)
				if y == face_y:
					src = Vector2i(3, 3) if x == stair_x else Vector2i(0 if x == a.position.x else (2 if x == a.end.x - 1 else 1), 3)
				else:
					src = Vector2i(0 if x == a.position.x else (2 if x == a.end.x - 1 else 1), 0 if y == a.position.y else (2 if y == face_y - 1 else 1))
				var s := Sprite2D.new()
				s.centered = false
				s.texture = SpriteLib.region_tex(tex, Rect2(src.x * T, src.y * T, T, T))
				s.position = Vector2(x * T, y * T)
				floor_decor.add_child(s)
		# the rim and the front face are solid: the only way up is the stair
		var body := StaticBody2D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		for c in solid:
			var cs := CollisionShape2D.new()
			var sh := RectangleShape2D.new()
			sh.size = Vector2(T, T)
			cs.shape = sh
			cs.position = Vector2(c.x * T + T / 2.0, c.y * T + T / 2.0)
			body.add_child(cs)
		floor_decor.add_child(body)
		# a reward on top: a chest or a crystal vein
		var top := Vector2i(a.position.x + 1 + rng.randi_range(0, dw - 3), a.position.y + 1 + rng.randi_range(0, maxi(0, dh - 3)))
		if top.x == stair_x and top.y == face_y - 1:
			top.x = a.position.x + 1 if stair_x != a.position.x + 1 else a.end.x - 2
		_solid[top] = true
		if not _all_reachable():
			_solid.erase(top)
			return
		if rng.randf() < 0.6:
			var ch := ChestScript.new()
			ch.setup(self)
			if Game.visited.has(Game.floor_num):
				ch.set_empty()
			ch.position = cell_center(top) + Vector2(0, 6)
			entities.add_child(ch)
		else:
			var pool: Array = theme.nodes
			var n := NodeScript.new()
			n.setup(pool[rng.randi() % pool.size()], self)
			n.position = cell_center(top) + Vector2(0, 6)
			entities.add_child(n)
		return


## Worn patches, cracks and framed slabs so the floor is not one flat colour.
func _place_floor_detail() -> void:
	if style != "dungeon":
		return
	var stamps: Dictionary = SpriteLib.atlas_data().get("stamps", {})
	if stamps.is_empty():
		return
	var tex := SpriteLib.tex("res://assets/sprites/floor_stamps.png")
	var taken := {}
	var groups := {
		"slab": ["slab_a", "slab_b", "slab_c", "slab_d"],
		"patch": ["patch_a", "patch_b", "patch_c"],
		"spot": ["spot_a", "spot_b", "spot_c", "spot_d"],
	}
	for r in gen.rooms:
		var plan := []
		for i in (2 if r.size.x * r.size.y >= 48 else 1):
			if rng.randf() < 0.85:
				plan.append("slab")
		for i in rng.randi_range(0, 1):
			plan.append("patch")
		for i in rng.randi_range(2, 4):
			plan.append("spot")
		for g in plan:
			var names: Array = groups[g]
			var n: String = names[rng.randi() % names.size()]
			var st: Dictionary = stamps[n]
			var w: int = st.w
			var h: int = st.h
			if w > r.size.x - 2 or h > r.size.y - 2:
				continue
			for attempt in 8:
				var o := Vector2i(rng.randi_range(r.position.x + 1, r.end.x - 1 - w), rng.randi_range(r.position.y + 1, r.end.y - 1 - h))
				var ok := true
				for yy in h:
					for xx in w:
						var cc := o + Vector2i(xx, yy)
						if taken.has(cc) or used.has(cc) or not gen.is_floor_v(cc):
							ok = false
				if not ok:
					continue
				for yy in h:
					for xx in w:
						taken[o + Vector2i(xx, yy)] = true
				var rc: Array = st.rect
				var s := Sprite2D.new()
				s.centered = false
				s.texture = SpriteLib.region_tex(tex, Rect2(rc[0], rc[1], rc[2], rc[3]))
				s.position = Vector2(o.x * T, o.y * T)
				floor_detail.add_child(s)
				break


func _place_wall_decor() -> void:
	var walls := not (cliff or style in OPEN_STYLES or town)
	for r in gen.rooms:
		var y := r.position.y - 1          # bottom face row of the north wall
		var lit := 0
		if walls:
			# torches in pairs, mirrored about the room's middle
			var mid := r.position.x + r.size.x / 2.0
			for off in [1.5, 4.5, 7.5]:
				if mid - off < r.position.x + 0.5:
					break
				var xl := int(floor(mid - off))
				var xr := int(ceil(mid + off)) - 1
				if _is_face_bottom(xl, y) and _is_face_bottom(xr, y):
					_add_torch(xl, y)
					_add_torch(xr, y)
					lit += 2
		if lit == 0 and not home and not town and r.size.x >= 4 and r.size.y >= 4:
			# no wall here (water, open ground): torches on stands at the two top corners
			for cx in [r.position.x + 1, r.end.x - 2]:
				var tc := Vector2i(cx, r.position.y + 1)
				if gen.is_floor_v(tc) and not used.has(tc):
					_add_stand_torch(tc)
		if not walls:
			continue
		# a shield or two between torches
		for i in rng.randi_range(0, 2):
			var sx := rng.randi_range(r.position.x, r.end.x - 1)
			if _is_face_bottom(sx, y) and not used.has(Vector2i(sx, y - 1)):
				var s := Sprite2D.new()
				s.texture = SpriteLib.prop("shield_a" if rng.randf() < 0.5 else "shield_b")
				s.position = Vector2(sx * T + 8, (y - 1) * T + 10)
				wall_decor.add_child(s)
				used[Vector2i(sx, y - 1)] = true
		if not home and r != gen.start_room and r != gen.exit_room and r.size.x >= 8 and r.size.y >= 6 and rng.randf() < 0.35:
			_add_brazier(DungeonGen.center(r))


func _is_face_bottom(x: int, y: int) -> bool:
	# a real wall face only: liquid is not a wall
	if x < 0 or y < 1 or x >= gen.w or y >= gen.h:
		return false
	return gen.grid[y * gen.w + x] == DungeonGen.WALL and gen.is_floor(x, y + 1) and gen.grid[(y - 1) * gen.w + x] == DungeonGen.WALL


## A torch on an iron stand, for rooms with no wall to hang one on.
func _add_stand_torch(c: Vector2i) -> void:
	var torch := Node2D.new()
	torch.position = cell_center(c) + Vector2(0, 6)
	var a := AnimatedSprite2D.new()
	a.sprite_frames = SpriteLib.strip("res://assets/sprites/torch_stand.png", 32, 64, 10)
	a.offset = Vector2(0, -32)
	a.play("default")
	a.frame = rng.randi_range(0, 5)
	torch.add_child(a)
	var l := SpriteLib.make_light(theme.torch, 88, 0.65)
	l.set_script(FlickerScript)
	l.position = Vector2(0, -40)
	torch.add_child(l)
	entities.add_child(torch)
	used[c] = true


func _add_torch(x: int, y: int) -> void:
	var torch := Node2D.new()
	torch.position = Vector2(x * T + 8, (y + 1) * T)   # feet on the wall base, for y-sorting
	var a := AnimatedSprite2D.new()
	a.sprite_frames = SpriteLib.strip("res://assets/sprites/torch.png", 32, 48, 10)
	a.offset = Vector2(0, -21)
	a.play("default")
	a.frame = rng.randi_range(0, 5)
	torch.add_child(a)
	var l := SpriteLib.make_light(theme.torch, 88, 0.65)
	l.set_script(FlickerScript)
	l.position = Vector2(0, -26)
	torch.add_child(l)
	entities.add_child(torch)
	used[Vector2i(x, y - 1)] = true


func _add_brazier(c: Vector2i) -> void:
	if used.has(c) or not gen.is_floor_v(c):
		return
	var b := StaticBody2D.new()
	b.collision_layer = 1
	b.position = cell_center(c) + Vector2(0, 6)
	var a := AnimatedSprite2D.new()
	a.sprite_frames = SpriteLib.strip("res://assets/sprites/brazier.png", 48, 48, 10)
	a.offset = Vector2(0, -15)
	a.play("default")
	b.add_child(a)
	var bcs := CollisionShape2D.new()
	var bsh := RectangleShape2D.new()
	bsh.size = Vector2(14, 6)
	bcs.shape = bsh
	bcs.position = Vector2(0, -3)
	b.add_child(bcs)
	var l := SpriteLib.make_light(theme.torch, 110, 0.75)
	l.set_script(FlickerScript)
	l.position = Vector2(0, -18)
	b.add_child(l)
	entities.add_child(b)
	used[c] = true


func poison_player(seconds: float) -> void:
	if player == null or not player.is_alive():
		return
	if Game.poison <= 0.0:
		hud.toast("POISONED! AN ANTIDOTE CURES IT")
	Game.poison = maxf(Game.poison, seconds)


func _place_traps() -> void:
	var kinds: Array = THEME_TRAPS.get(theme.id, ["spikes"])
	for r in gen.rooms:
		if r == gen.start_room or r == gen.exit_room:
			continue
		if rng.randf() > minf(0.4 + 0.02 * Game.floor_num, 0.85):
			continue
		match kinds[rng.randi() % kinds.size()]:
			"gas":
				_trap_cells(r, rng.randi_range(2, 3), func(c, i):
					var v := Hazards.GasVent.new()
					v.setup(self, i * 1.3)
					return v)
			"fire":
				_trap_cells(r, rng.randi_range(2, 4), func(c, i):
					var g := Hazards.FireGrate.new()
					g.setup(self, i * 0.5)
					return g)
			"arrows":
				_place_arrow_traps(r)
			"boulder":
				_place_boulder(r)
			_:
				_place_spike_row(r)


## Scatters n hazards made by make(cell, index) on free floor cells of r.
func _trap_cells(r: Rect2i, n: int, make: Callable) -> void:
	for i in n:
		var c := _free_cell_in(r)
		if c == Vector2i(-1, -1) or c == DungeonGen.center(r):
			continue
		var node: Node2D = make.call(c, i)
		node.position = cell_center(c)
		floor_decor.add_child(node)
		used[c] = true


## Slits in the north wall that shoot down the room.
func _place_arrow_traps(r: Rect2i) -> void:
	var y := r.position.y - 1
	var placed := 0
	for x in range(r.position.x + 1, r.end.x - 1, 3):
		if placed >= 3:
			break
		if gen.is_floor(x, y) or not gen.is_floor(x, y + 1) or cliff:
			continue
		var a := Hazards.ArrowTrap.new()
		a.setup(self, placed * 0.8)
		a.position = Vector2(x * T + 8, y * T + 8)
		wall_decor.add_child(a)
		placed += 1


## A pressure plate in the middle of a row; the boulder starts at the row's west end.
func _place_boulder(r: Rect2i) -> void:
	for attempt in 6:
		var y := r.position.y + rng.randi_range(1, r.size.y - 2)
		var x0 := r.position.x
		while gen.is_floor(x0 - 1, y):
			x0 -= 1
		var px := rng.randi_range(r.position.x + 2, r.end.x - 2)
		var c := Vector2i(px, y)
		if used.has(c) or not gen.is_floor_v(c) or px - x0 < 3:
			continue
		var plate := Hazards.BoulderPlate.new()
		plate.setup(self, cell_center(Vector2i(x0, y)) + Vector2(0, 6), Vector2.RIGHT)
		plate.position = cell_center(c)
		floor_decor.add_child(plate)
		used[c] = true
		return


func _place_spike_row(r: Rect2i) -> void:
	var cy := r.position.y + rng.randi_range(2, r.size.y - 3)
	var i := 0
	for x in range(r.position.x + 1, r.end.x - 1):
		var c := Vector2i(x, cy)
		if used.has(c) or not gen.is_floor_v(c):
			continue
		var trap := TrapScript.new()
		trap.setup(self, i * 0.18)
		trap.position = cell_center(c)
		floor_decor.add_child(trap)
		used[c] = true
		i += 1


func _place_props() -> void:
	var names := ["crate", "crate", "crate_big", "barrel", "barrel", "pot_blue", "pot_blue_s", "pot_brown", "pot_brown_s"]
	for r in gen.rooms:
		var spots: Array[Vector2i] = []
		for x in range(r.position.x, r.end.x):
			spots.append(Vector2i(x, r.position.y))
			spots.append(Vector2i(x, r.end.y - 1))
		for y in range(r.position.y + 1, r.end.y - 1):
			spots.append(Vector2i(r.position.x, y))
			spots.append(Vector2i(r.end.x - 1, y))
		_shuffle(spots)
		var want := rng.randi_range(2, 5) if r != gen.start_room else 2
		var chest_done := r == gen.start_room or rng.randf() > 0.5
		for c in spots:
			if want <= 0 and chest_done:
				break
			if not _wall_backed(c) or not _try_block(c):
				continue
			if not chest_done and c.y == r.position.y:
				var ch := ChestScript.new()
				ch.setup(self)
				if Game.visited.has(Game.floor_num):
					ch.set_empty()
				ch.position = cell_center(c) + Vector2(0, 6)
				entities.add_child(ch)
				chest_done = true
				continue
			if want <= 0:
				_unblock(c)
				continue
			var b := BreakableScript.new()
			b.setup(names[rng.randi() % names.size()], self)
			b.position = cell_center(c) + Vector2(0, 6)
			entities.add_child(b)
			want -= 1
		# loose gold
		if rng.randf() < 0.35:
			var g := _free_cell_in(r)
			if g != Vector2i(-1, -1):
				spawn_gold(cell_center(g), rng.randi_range(2, 5), false)


func _spawn_enemies() -> void:
	var f := Game.floor_num
	var boss_floor := _boss_floor()
	var champion_left := 1 if (f >= 2 and rng.randf() < 0.6) else 0
	var elite_p := minf(0.12 + 0.01 * f, 0.30)
	if Game.special != "":
		elite_p = Game.SPECIAL[Game.special].elite
		champion_left = 3
	var pool: Array = theme.mobs
	for r in gen.rooms:
		if r == gen.start_room:
			continue
		var count := rng.randi_range(1, 2) + mini(f / 2, 4)
		if r == gen.exit_room:
			count = 2 if boss_floor else count + 1
		for i in count:
			var c := _free_cell_in(r)
			if c == Vector2i(-1, -1):
				continue
			var grade := "normal"
			if champion_left > 0 and r != gen.exit_room and rng.randf() < 0.3:
				grade = "champion"
				champion_left -= 1
			elif rng.randf() < elite_p:
				grade = "elite"
			_spawn_mob(pool[rng.randi() % pool.size()], grade, cell_center(c) + Vector2(0, 4))
	if boss_floor and not Game.cleared.has(f):
		var r := gen.exit_room
		var bc := DungeonGen.center(r)
		var best := -1.0
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				var c := Vector2i(x, y)
				var d := cell_center(c).distance_to(exit_pos)
				if d > best and not used.has(c) and _open_cell(c, 3):
					best = d
					bc = c
		boss = _spawn_mob(theme.boss, "boss", cell_center(bc) + Vector2(0, 4), 3)
		boss.display_name = theme.boss_name
	if Game.special != "":
		# the guardian: a champion-grade boss body that always holds a Myth item
		var g := _spawn_mob(theme.boss, "champion", cell_center(DungeonGen.center(gen.exit_room)) + Vector2(0, 4), 3)
		g.display_name = "GUARDIAN"
		g.set_meta("guardian", true)
	for c in _mob_cells:
		_solid.erase(c)


func _spawn_mob(id: String, grade: String, pos: Vector2, clear_up := 1) -> Node2D:
	var m := MobScript.new()
	m.setup(id, grade, Game.floor_num, self, player)
	# the theme dresses its monsters: own name and colour
	m.display_name = theme.get("names", {}).get(id, m.display_name)
	var tint: Color = theme.get("tints", {}).get(id, Color.WHITE)
	if grade == "boss":
		tint = theme.get("boss_tint", Color.WHITE)
	m.spr.self_modulate = tint
	if Game.special != "":
		var k: float = Game.SPECIAL[Game.special].power
		m.max_hp = int(m.max_hp * k)
		m.hp = m.max_hp
		m.atk = int(m.atk * k)
	var c := _safe_cell(to_cell(pos), clear_up)
	_solid[c] = true          # one monster per cell at spawn
	_mob_cells.append(c)
	m.position = cell_center(c) + Vector2(0, 4)
	m.last_good = m.position
	entities.add_child(m)
	return m


var _mob_cells: Array[Vector2i] = []


func _place_nodes() -> void:
	var ids: Array = theme.nodes
	var want := rng.randi_range(2, 4)
	var rooms := gen.rooms.duplicate()
	_shuffle(rooms)
	for r in rooms:
		if want <= 0:
			break
		if r == gen.start_room:
			continue
		var c := Vector2i(rng.randi_range(r.position.x + 1, r.end.x - 2), rng.randi_range(r.position.y + 2, r.end.y - 2))
		if used.has(c) or not _open_cell(c, 2) or not _try_block(c):
			continue
		var n := NodeScript.new()
		n.setup(ids[rng.randi() % ids.size()], self)
		n.position = cell_center(c) + Vector2(0, 6)
		entities.add_child(n)
		want -= 1


## Small painted details on the floor (pebbles, cracks, moss, leaves, snow,
## embers, veins, rugs...), chosen by the map style, plus cobwebs in room
## corners and lights over glowing liquids.
func _place_details() -> void:
	var data := SpriteLib.atlas_data()
	var fam: String = data.get("decal_sets", {}).get(style, "stone")
	var rects: Array = data.get("decals", {}).get(fam, [])
	if not rects.is_empty():
		var tex := SpriteLib.tex("res://assets/sprites/decals_%s.png" % fam)
		var cells: Array = gen.dist.keys()
		var edge: Array = cells.filter(func(c: Vector2i) -> bool: return not gen.is_floor(c.x, c.y - 1) or not gen.is_floor(c.x - 1, c.y) or not gen.is_floor(c.x + 1, c.y))
		var want := cells.size() / 12
		for i in want:
			# rubble and growth gather at the foot of walls
			var c: Vector2i = edge[rng.randi() % edge.size()] if (not edge.is_empty() and rng.randf() < 0.45) else cells[rng.randi() % cells.size()]
			if gen.bridges.has(c):
				continue
			var k := rng.randi() % rects.size()
			var rc: Array = rects[k]
			if rc[2] > 16:           # big decal (rug): only in roomy spots, once per room at most
				continue
			var s := Sprite2D.new()
			s.texture = SpriteLib.region_tex(tex, Rect2(rc[0], rc[1], rc[2], rc[3]))
			s.position = cell_center(c) + Vector2(rng.randi_range(-3, 3), rng.randi_range(-3, 3))
			s.flip_h = rng.randf() < 0.5
			s.flip_v = fam in ["stone", "rock", "snow"] and rng.randf() < 0.5
			floor_detail.add_child(s)
		if fam == "manor":   # a rug in the middle of most rooms
			for r in gen.rooms:
				if r.size.x >= 6 and r.size.y >= 5 and rng.randf() < 0.75:
					var rc: Array = rects[0]
					var s := Sprite2D.new()
					s.texture = SpriteLib.region_tex(tex, Rect2(rc[0], rc[1], rc[2], rc[3]))
					s.position = _room_middle(r)      # under the magic circle when there is one
					floor_detail.add_child(s)
	# cobwebs where a room meets its north wall corners
	if not cliff and not style in OPEN_STYLES:
		for r in gen.rooms:
			for corner in [0, 1]:
				if rng.randf() > 0.55:
					continue
				var c := Vector2i(r.position.x if corner == 0 else r.end.x - 1, r.position.y)
				if not gen.is_floor_v(c) or gen.is_floor(c.x + (-1 if corner == 0 else 1), c.y) or gen.is_floor(c.x, c.y - 1):
					continue
				var web := Node2D.new()
				web.position = Vector2(c.x * T + (0 if corner == 0 else T), c.y * T)
				web.scale = Vector2(1 if corner == 0 else -1, 1)
				web.draw.connect(_draw_web.bind(web))
				floor_detail.add_child(web)
	# glowing liquids light their surroundings
	var glow := {"lava": Color(1.0, 0.5, 0.2), "void": Color(0.7, 0.4, 1.0), "slime": Color(0.5, 1.0, 0.4), "blood": Color(1.0, 0.25, 0.3)}
	var lq: String = theme.get("liquid", "")
	if glow.has(lq):
		var lit := {}
		for y in range(0, gen.h, 5):
			for x in range(0, gen.w, 5):
				var found := false
				for dy in 5:
					for dx in 5:
						if gen.is_liquid(x + dx, y + dy) and (gen.is_floor(x + dx, y + dy - 1) or gen.is_floor(x + dx, y + dy + 1)):
							found = true
				if found and rng.randf() < 0.6:
					var l := SpriteLib.make_light(glow[lq], 70, 0.55)
					l.position = Vector2(x * T + 40, y * T + 40)
					floor_detail.add_child(l)


func _draw_web(web: Node2D) -> void:
	var col := Color(0.85, 0.85, 0.9, 0.35)
	for k in 5:
		var a := k * PI / 8.0
		web.draw_line(Vector2.ZERO, Vector2(cos(a), sin(a)) * 13.0, col, 1.0)
	for rr in [4.0, 8.0, 12.0]:
		var pts := PackedVector2Array()
		for k in 5:
			var a := k * PI / 8.0
			pts.append(Vector2(cos(a), sin(a)) * rr)
		web.draw_polyline(pts, col, 1.0)


## Trees, ruins, huge crystals or flesh growths: solid at the base, y-sorted so
## the player walks behind them. Never placed where they would cut the floor.
func _place_big_decor() -> void:
	var set_id: String = theme.get("big", "")
	if set_id == "" or gen.rooms.size() < 3:
		return
	var rects: Array = SpriteLib.atlas_data().get("big", {}).get(set_id, [])
	if rects.is_empty():
		return
	var tex := SpriteLib.tex("res://assets/sprites/big_%s.png" % set_id)
	var want := rng.randi_range(4, 7) + gen.rooms.size() / 3
	var tries := 0
	while want > 0 and tries < 90:
		tries += 1
		var r: Rect2i = gen.rooms[rng.randi_range(1, gen.rooms.size() - 1)]
		if r == gen.exit_room or r.size.x < 6 or r.size.y < 5:
			continue
		var rc: Array = rects[rng.randi() % rects.size()]
		var fw := clampi(int(ceil(rc[2] / 16.0 * 0.55)), 1, 3)
		var c := Vector2i(rng.randi_range(r.position.x + 1, maxi(r.position.x + 1, r.end.x - 1 - fw)), rng.randi_range(r.position.y + 2, r.end.y - 2))
		var cells := []
		var ok := true
		for k in fw:
			var cc := c + Vector2i(k, 0)
			cells.append(cc)
			if used.has(cc) or _solid.has(cc) or not gen.is_floor_v(cc) or cc == DungeonGen.center(r):
				ok = false
		if not ok:
			continue
		for cc in cells:
			used[cc] = true
		var body := StaticBody2D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		body.position = Vector2(c.x * T + fw * T / 2.0, c.y * T + T - 2)
		var spr := Sprite2D.new()
		spr.texture = SpriteLib.region_tex(tex, Rect2(rc[0], rc[1], rc[2], rc[3]))
		spr.offset = Vector2(0, -rc[3] / 2.0 + 3)
		spr.flip_h = rng.randf() < 0.5
		body.add_child(spr)
		body.add_to_group("big_decor")
		# solid at the base: you can pass behind the top but not through the middle
		var cs := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = Vector2(clampf(rc[2] * 0.6, 10.0, fw * T - 2.0), 8.0)
		cs.shape = sh
		cs.position = Vector2(0, -3)
		body.add_child(cs)
		if set_id.begins_with("crystal"):
			var gl := SpriteLib.make_light(Color(0.6, 0.85, 1.0) if set_id == "crystal_big" else Color(0.75, 0.45, 1.0), 60, 0.5)
			gl.position = Vector2(0, -12)
			body.add_child(gl)
		entities.add_child(body)
		want -= 1


func _place_decor() -> void:
	var set_id: String = theme.get("decor", theme.id)
	var rects: Array = SpriteLib.atlas_data().decor.get(set_id, [])
	if rects.is_empty():
		return
	var tex := SpriteLib.tex("res://assets/sprites/decor_%s.png" % set_id)
	for i in rng.randi_range(14, 24) + gen.rooms.size() * 2:
		var r: Rect2i = gen.rooms[rng.randi() % gen.rooms.size()]
		var c := Vector2i(rng.randi_range(r.position.x, r.end.x - 1), rng.randi_range(r.position.y, r.end.y - 1))
		if used.has(c) or not gen.is_floor_v(c):
			continue
		var rc: Array = rects[rng.randi() % rects.size()]
		var s := Sprite2D.new()
		s.texture = SpriteLib.region_tex(tex, Rect2(rc[0], rc[1], rc[2], rc[3]))
		s.flip_h = rng.randf() < 0.5
		s.modulate = Color(0.85, 0.85, 0.9)
		var tall: bool = rc[3] >= 18 and rc[2] >= 12
		if tall:
			# a statue, urn or barrel: solid at its foot, sorted with the player;
			# kept off the room edge so it never plugs a doorway
			if r == gen.rooms[0] or c.x <= r.position.x or c.x >= r.end.x - 1 or c.y <= r.position.y or c.y >= r.end.y - 1 or _solid.has(c):
				continue
			var body := StaticBody2D.new()
			body.collision_layer = 1
			body.collision_mask = 0
			body.position = cell_center(c) + Vector2(rng.randi_range(-3, 3), 6)
			s.offset = Vector2(0, -rc[3] / 2.0 + 2)
			body.add_child(s)
			var cs := CollisionShape2D.new()
			var sh := RectangleShape2D.new()
			sh.size = Vector2(clampf(rc[2] * 0.6, 8.0, 14.0), 6.0)
			cs.shape = sh
			cs.position = Vector2(0, -2)
			body.add_child(cs)
			entities.add_child(body)
		else:
			s.position = cell_center(c) + Vector2(rng.randi_range(-4, 4), 8 - rc[3] / 2.0)
			floor_decor.add_child(s)
		used[c] = true


## Nearest open floor cell to c (BFS) with `clear_up` floor cells above it,
## so tall sprites never stand inside a wall or on a prop.
func _safe_cell(c: Vector2i, clear_up := 1) -> Vector2i:
	var q: Array[Vector2i] = [c]
	var seen := {c: true}
	var i := 0
	while i < q.size() and i < 4000:
		var cur := q[i]
		i += 1
		if _open_cell(cur, clear_up):
			return cur
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = cur + d
			if not seen.has(n) and gen.is_floor_v(n):
				seen[n] = true
				q.append(n)
	return c


func _open_cell(c: Vector2i, clear_up: int) -> bool:
	if _solid.has(c) or not gen.is_floor_v(c):
		return false
	for k in range(1, clear_up + 1):
		if not gen.is_floor(c.x, c.y - k):
			return false
	return gen.is_floor(c.x - 1, c.y) and gen.is_floor(c.x + 1, c.y)


func _wall_backed(c: Vector2i) -> bool:
	return not gen.is_floor(c.x, c.y - 1) or not gen.is_floor(c.x - 1, c.y) or not gen.is_floor(c.x + 1, c.y) or not gen.is_floor(c.x, c.y + 1)


func _free_cell_in(r: Rect2i) -> Vector2i:
	for i in 20:
		var c := Vector2i(rng.randi_range(r.position.x + 1, r.end.x - 2), rng.randi_range(r.position.y + 1, r.end.y - 2))
		if not used.has(c) and not _solid.has(c) and gen.is_floor_v(c):
			return c
	return Vector2i(-1, -1)


func _shuffle(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = a[i]
		a[i] = a[j]
		a[j] = tmp


## Blocks a cell for a prop only if every floor tile stays reachable.
func _try_block(c: Vector2i) -> bool:
	if used.has(c) or not gen.is_floor_v(c):
		return false
	_solid[c] = true
	if _all_reachable():
		used[c] = true
		return true
	_solid.erase(c)
	return false


func _block(c: Vector2i) -> void:
	used[c] = true
	_solid[c] = true


func _unblock(c: Vector2i) -> void:
	used.erase(c)
	_solid.erase(c)


func free_cell(p: Vector2) -> void:
	_solid.erase(to_cell(p - Vector2(0, 6)))


func _all_reachable() -> bool:
	var start := DungeonGen.center(gen.start_room)
	var seen := {start: true}
	var q: Array[Vector2i] = [start]
	var i := 0
	while i < q.size():
		var c := q[i]
		i += 1
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + d
			if seen.has(n) or _solid.has(n) or not gen.is_floor_v(n):
				continue
			seen[n] = true
			q.append(n)
	return seen.size() == gen.dist.size() - _solid.size()


# ---------------------------------------------------------------- gameplay hooks

func _process(delta: float) -> void:
	if _leaving or player == null:
		return
	Game.tick_buffs(delta)
	_floor_t += delta
	if not challenge.is_empty() and challenge.kind == "swift" and not challenge.done and not challenge.failed and _floor_t > challenge.n:
		challenge.failed = true
		hud.toast("CHALLENGE FAILED: OUT OF TIME")
	if not challenge.is_empty() and challenge.kind == "bounty" and not challenge.done and not challenge.failed and not is_instance_valid(challenge.get("target")):
		challenge.failed = true
	_grave_check()
	if Input.is_action_just_pressed("bag") and not hud.dead:
		bag.toggle()
	elif Input.is_action_just_pressed("cancel") and not hud.dead and not bag.open and not settings_ui.open:
		hud.settings_pressed.emit()
	var pp := player.global_position
	if not _exit_armed and pp.distance_to(exit_pos) > 26.0:
		_exit_armed = true
	if not _entry_armed and pp.distance_to(entry_pos) > 26.0:
		_entry_armed = true
	if _entry_armed and (Game.floor_num >= 1 or Game.special != "") and player.is_alive() and pp.distance_to(entry_pos + Vector2(0, 2)) < 10.0:
		_ascend()
		return
	if _exit_armed and player.is_alive() and pp.distance_to(exit_pos + Vector2(0, 2)) < 10.0:
		if home:
			_exit_armed = false
			player.velocity = Vector2.ZERO
			touch_release()
			floor_ui.show_floors()
		elif exit_circle.locked:
			if not _warned:
				_warned = true
				hud.toast("SEALED. DEFEAT %s FOR THE KEY" % theme.boss_name)
		else:
			_descend()
	elif _warned and player.global_position.distance_to(exit_pos) > 30.0:
		_warned = false
	if hud.dead and (Input.is_action_just_pressed("confirm") or _tapped):
		Engine.time_scale = 1.0
		_tapped = false
		hud.dead = false
		Game.goto_floor()


var _warned := false


func player_attack(center: Vector2, radius: float, damage: int, from: Vector2) -> void:
	damage = maxi(1, int(round(damage * randf_range(0.9, 1.1))))
	damage = int(round(damage * (1.0 + Game.dmg_bonus)))
	var is_crit := randf() < Game.crit
	if is_crit:
		damage = int(round(damage * 1.6))
	var hit := false
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.is_alive() and (e.global_position + Vector2(0, -5)).distance_to(center) < radius + 6.0:
			var el: String = Game.weapon.element
			if el != "":
				var em := SkillDB.element_mult(el, e.element)
				e.take_hit(maxi(1, int(round(damage * em))), from)
				if em > 1.0:
					float_text(e.global_position + Vector2(0, -34), "WEAK!", SkillDB.ELEMENT_COLORS[el])
			else:
				e.take_hit(damage, from)
			hit = true
	for b in get_tree().get_nodes_in_group("breakable"):
		if (b.global_position + Vector2(0, -6)).distance_to(center) < radius + 6.0:
			b.take_hit(damage, from)
			hit = true
	if hit and is_crit:
		float_text(center + Vector2(0, -20), "CRIT!", Color("ffd55a"))
	if hit:
		player.shake(2.0)
		Engine.time_scale = 0.05
		get_tree().create_timer(0.05, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)


# ---------------------------------------------------------------- home base

const HOME_DIR := "res://assets/home/"
const STATION_NAMES := {"cook": "KITCHEN", "brew": "CAULDRON", "smith": "ANVIL", "bed": "SLEEP", "wardrobe": "WARDROBE"}


func _home_tex(n: String) -> Texture2D:
	return SpriteLib.tex(HOME_DIR + n + ".png")


## A piece of furniture standing on the floor. pos = bottom centre in pixels,
## foot = the solid part at its base (Vector2.ZERO: you can walk over it).
func _furn(n: String, pos: Vector2, foot := Vector2.ZERO, flip := false) -> void:
	var tex := _home_tex(n)
	if foot == Vector2.ZERO:
		var s := Sprite2D.new()
		s.texture = tex
		s.flip_h = flip
		s.position = pos - Vector2(0, tex.get_height() / 2.0)
		floor_decor.add_child(s)
		return
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = pos
	var spr := Sprite2D.new()
	spr.texture = tex
	spr.flip_h = flip
	spr.offset = Vector2(0, -tex.get_height() / 2.0)
	body.add_child(spr)
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = foot
	cs.shape = sh
	cs.position = Vector2(0, -foot.y / 2.0)
	body.add_child(cs)
	entities.add_child(body)


func _station(kind: String, n: String, pos: Vector2, foot: Vector2) -> Node2D:
	var meta: Array = _home_meta().get(n, [1, 16])
	var st := StationScript.new()
	st.level = self
	st.setup(kind, STATION_NAMES[kind], _home_tex(n), int(meta[0]), int(meta[1]), foot)
	st.position = pos
	entities.add_child(st)
	if kind in ["cook", "smith"] or n == "furnace":
		var l := SpriteLib.make_light(Color(1.0, 0.6, 0.3), 90, 0.7)
		l.position = Vector2(0, -12)
		st.add_child(l)
	return st


var _hm := {}


func _home_meta() -> Dictionary:
	if _hm.is_empty():
		var f := FileAccess.open("res://assets/data/home.json", FileAccess.READ)
		if f:
			_hm = JSON.parse_string(f.get_as_text())
	return _hm


## Furnishes the house (see DungeonGen.HOME_*). Positions are in pixels:
## the bottom centre of each piece. Rooms are mirrored about their middles.
func _build_home() -> void:
	# hall (x 32-400, y 256-416): rug in the middle, shelves on the back wall,
	# a reading corner on the left, a dining table on the right, the front door
	_furn("rug_round", Vector2(216, 376))
	_furn("bookshelf", Vector2(60, 262), Vector2(24, 10))
	_furn("cabinets", Vector2(160, 252), Vector2(24, 8))
	_furn("bookshelf", Vector2(256, 262), Vector2(24, 10))
	_furn("plant2", Vector2(380, 268), Vector2(10, 6))
	var arm := _furn_node("armchair", Vector2(56, 352), Vector2(16, 10))
	_seat(arm, Vector2(58, 353), "right", Vector2(0, -8))
	_furn("table", Vector2(86, 352), Vector2(22, 10))
	_furn("vase", Vector2(86, 338), Vector2(10, 6))
	_furn("table", Vector2(330, 352), Vector2(22, 10))
	_furn("jug", Vector2(330, 338), Vector2(8, 5))
	var c1 := _furn_node("chair_l", Vector2(308, 352), Vector2(10, 8))
	_seat(c1, Vector2(308, 353), "right", Vector2(1, -8))
	var c2 := _furn_node("chair_r", Vector2(352, 352), Vector2(10, 8))
	_seat(c2, Vector2(352, 353), "left", Vector2(-1, -8))
	_furn("plant", Vector2(44, 414), Vector2(10, 6))
	_furn("plant", Vector2(388, 414), Vector2(10, 6))
	_furn("rug_runner", Vector2(216, 418))
	_door_station("town", "OUT TO TOWN", Vector2(216, 410))
	# bedroom (x 32-192, y 64-208)
	_furn("rug_square", Vector2(112, 188))
	_furn("bed", Vector2(52, 114), Vector2(22, 32))
	var bed := _door_station("bed", "SLEEP", Vector2(52, 122))
	bed.set_meta("seat", Vector2(52, 104))
	bed.set_meta("face", "down")
	bed.set_meta("cover", [_home_tex("bed"), Rect2(0, 19, 23, 20), Vector2(52 - 11.5, 114 - 20)])
	_station("wardrobe", "wardrobe", Vector2(92, 94), Vector2(18, 10))
	_furn("drawer", Vector2(122, 88), Vector2(12, 8))
	_furn("barrel_cabinet", Vector2(168, 94), Vector2(30, 10))
	_furn("plant2", Vector2(44, 204), Vector2(10, 6))
	_furn("plant", Vector2(180, 204), Vector2(10, 6))
	# dungeon circle room (x 240-400): the circle sits dead centre; mirrored braziers
	_add_brazier(Vector2i(16, 5))
	_add_brazier(Vector2i(23, 5))
	_furn("plant", Vector2(256, 204), Vector2(10, 6))
	_furn("plant", Vector2(384, 204), Vector2(10, 6))
	_furn("rug_runner", Vector2(320, 210))
	# kitchen (x 448-608, y 64-208): hearth, pantry, cauldron, potion table
	_station("cook", "stove", Vector2(478, 110), Vector2(30, 14))
	_furn("herbs", Vector2(514, 70))
	_furn("pantry", Vector2(548, 118), Vector2(48, 12))
	_furn("potion_table", Vector2(592, 104), Vector2(24, 10))
	_station("brew", "cauldron", Vector2(592, 184), Vector2(22, 10))
	_furn("table", Vector2(490, 176), Vector2(22, 10))
	_furn("jug", Vector2(490, 162), Vector2(8, 5))
	_furn("sacks", Vector2(464, 204), Vector2(14, 8))
	# forge (x 448-608, y 256-416): sword rack, furnace, anvil in the middle
	_furn("rack_swords", Vector2(478, 290), Vector2(32, 8))
	_station("smith", "furnace", Vector2(586, 298), Vector2(28, 14))
	_station("smith", "anvil", Vector2(540, 376), Vector2(24, 10))
	_furn("rack", Vector2(596, 366), Vector2(22, 8))
	_furn("barrel", Vector2(596, 414), Vector2(14, 10))
	_furn("sacks", Vector2(466, 414), Vector2(14, 8))


## Like _furn, but returns the body (for seats).
func _furn_node(n: String, pos: Vector2, foot: Vector2) -> Node2D:
	_furn(n, pos, foot)
	return entities.get_child(entities.get_child_count() - 1)


## Makes a chair a place to sit: OPEN near it and the hero sits down.
func _seat(chair: Node2D, seat: Vector2, face: String, nudge: Vector2) -> void:
	var st := _door_station("sit", "SIT", chair.position + Vector2(0, 6))
	st.set_meta("seat", seat + nudge + Vector2(0, 8))
	st.set_meta("face", face)


func _door_station(kind: String, label: String, pos: Vector2) -> Node2D:
	var st := StationScript.new()
	st.level = self
	st.setup(kind, label, null, 1, 16, Vector2.ZERO)
	st.position = pos
	entities.add_child(st)
	return st


func _rest_at(st: Node2D, mode: String) -> void:
	var cover: Node2D = null
	if st.has_meta("cover"):
		var cv: Array = st.get_meta("cover")
		var s := Sprite2D.new()
		s.texture = SpriteLib.region_tex(cv[0], cv[1])
		s.centered = false
		s.position = cv[2]
		s.z_index = 2
		cover = s
	player.rest(mode, st.get_meta("seat"), st.get_meta("face"), cover)


# ---------------------------------------------------------------- town

const TOWN_DIR := "res://assets/town/"


func _tprop(n: String, pos: Vector2, foot := Vector2.ZERO, flip := false) -> Node2D:
	var tex := SpriteLib.tex(TOWN_DIR + n + ".png")
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = pos
	var spr := Sprite2D.new()
	spr.texture = tex
	spr.flip_h = flip
	spr.offset = Vector2(0, -tex.get_height() / 2.0)
	body.add_child(spr)
	if foot != Vector2.ZERO:
		var cs := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = foot
		cs.shape = sh
		cs.position = Vector2(0, -foot.y / 2.0)
		body.add_child(cs)
	entities.add_child(body)
	return body


func _door(kind: String, label: String, pos: Vector2) -> void:
	var st := StationScript.new()
	st.level = self
	st.setup(kind, label, null, 1, 16, Vector2.ZERO)
	st.position = pos
	entities.add_child(st)


func _npc(id: String, pos: Vector2, stroll := 0.0) -> void:
	var n := NpcScript.new()
	n.setup(id, self, stroll)
	n.position = pos
	entities.add_child(n)


## Ashford. Doors sit 30 px right of each building's centre, on its bottom edge.
func _build_town() -> void:
	var houses := [["home", Vector2(196, 236), "YOUR HOUSE", "home_door"], ["guild", Vector2(484, 236), "ADVENTURERS GUILD", "guild"],
		["shop", Vector2(772, 236), "GROCER", "shop"], ["tavern", Vector2(330, 548), "THE RUSTY MUG", "tavern"]]
	for h in houses:
		var hb := _tprop("house_" + h[0], h[1], Vector2(126, 44))
		var smoke := AnimatedSprite2D.new()
		smoke.sprite_frames = SpriteLib.strip(TOWN_DIR + "smoke.png", 48, 48, 7)
		smoke.position = Vector2(-27, -122)
		smoke.play("default")
		smoke.frame = rng.randi_range(0, 5)
		hb.add_child(smoke)
		_door(h[3], h[2], h[1] + Vector2(29, 6))
	var b := _tprop("board", Vector2(572, 250), Vector2(26, 6))
	_door("board", "GUILD JOBS", Vector2(572, 254))
	_tprop("stall", Vector2(640, 512), Vector2(50, 14))
	# plaza: the well, lamps around it
	_tprop("well", Vector2(480, 392), Vector2(30, 14))
	for lp in [Vector2(410, 330), Vector2(554, 330), Vector2(410, 440), Vector2(554, 440), Vector2(150, 300), Vector2(860, 300), Vector2(300, 440), Vector2(660, 440)]:
		var l := _tprop("lamp", lp, Vector2(6, 4))
		var gl := SpriteLib.make_light(Color(1.0, 0.8, 0.45), 104, 0.95)
		gl.position = Vector2(0, -30)
		l.add_child(gl)
	# garden by your house
	_tprop("scarecrow", Vector2(96, 360), Vector2(10, 6))
	for fx in [60, 92, 124]:
		_tprop("fence", Vector2(fx, 420), Vector2(30, 6))
	_tprop("tree_apple", Vector2(150, 420), Vector2(14, 8))
	# tavern yard
	_tprop("crates", Vector2(420, 560), Vector2(22, 10))
	_tprop("log", Vector2(232, 560), Vector2(14, 8))
	_tprop("crate", Vector2(446, 556), Vector2(12, 8))
	# trees and rocks round the edge, flowers in the grass
	var trees := ["tree_big", "tree_round", "tree_tall", "tree_small", "tree_young", "tree_apple"]
	var spots := [Vector2(84, 120), Vector2(340, 100), Vector2(620, 96), Vector2(860, 110), Vector2(70, 560), Vector2(140, 600),
		Vector2(520, 610), Vector2(760, 600), Vector2(860, 520), Vector2(880, 410), Vector2(700, 380), Vector2(250, 384)]
	for i in spots.size():
		_tprop(trees[i % trees.size()], spots[i], Vector2(14, 8), i % 2 == 1)
	for rp in [[Vector2(820, 430), "rock_big"], [Vector2(600, 600), "rock"], [Vector2(70, 250), "stones"], [Vector2(890, 200), "stump"]]:
		_tprop(rp[1], rp[0], Vector2(20, 8))
	for i in 26:
		var c := Vector2i(rng.randi_range(4, 53), rng.randi_range(4, 37))
		if gen.paths.has(c):
			continue
		var f := Sprite2D.new()
		f.texture = SpriteLib.tex(TOWN_DIR + ["flowers", "flowers2", "flower", "grass"][i % 4] + ".png")
		f.position = cell_center(c)
		floor_decor.add_child(f)
	for bp in [[Vector2(110, 470), "bush"], [Vector2(900, 330), "bush_flower"], [Vector2(380, 150), "bush_round"], [Vector2(690, 150), "bush_pine"], [Vector2(250, 610), "bush2"]]:
		_tprop(bp[1], bp[0], Vector2(18, 8))
	# people
	_npc("elder", Vector2(450, 410))
	_npc("guild", Vector2(540, 262))
	_npc("shop", Vector2(830, 262))
	_npc("tavern", Vector2(390, 574))
	_npc("merchant", Vector2(640, 532))
	_npc("mira", Vector2(700, 300), 30.0)
	_npc("brann", Vector2(260, 300), 30.0)
	_npc("lio", Vector2(560, 470), 24.0)


func use_station(kind: String, node: Node2D = null) -> void:
	touch_release()
	bag.close()
	match kind:
		"sit":
			if node:
				_rest_at(node, "sit")
		"cook", "brew", "smith":
			craft_ui.show_station(kind)
		"bed":
			Game.new_day()
			Game.hp = Game.max_hp
			Game.poison = 0.0
			Game.save()
			Audio.play("sleep", 0.0)
			hud.toast("A NEW DAY. HP FULL, GAME SAVED. NEW JOBS AND TRADES IN TOWN")
			hud.queue_redraw()
			if node and node.has_meta("seat"):
				_rest_at(node, "sleep")
		"wardrobe":
			status_ui.show_status()
		"town":
			_leaving = true
			player.set_physics_process(false)
			Game.go_town()
		"home_door":
			_leaving = true
			player.set_physics_process(false)
			Game.go_home_door()
		"guild", "shop", "tavern":
			town_ui.open_mode(kind)
		"board":
			town_ui.open_mode("guild")
		_:
			if kind.begins_with("npc:"):
				town_ui.talk(kind.trim_prefix("npc:"))


func touch_release() -> void:
	for t in get_tree().get_nodes_in_group("touch"):
		t.release_all()


func try_interact(p: Node2D) -> void:
	var st_best: Node2D = null
	var st_d := 30.0
	for s in get_tree().get_nodes_in_group("station"):
		var d := (s.global_position as Vector2).distance_to(p.global_position)
		if d < st_d:
			st_d = d
			st_best = s
	if st_best:
		use_station(st_best.kind, st_best)
		return
	var best: Node2D = null
	var best_d := 26.0
	for c in get_tree().get_nodes_in_group("chest"):
		var d := (c.global_position as Vector2).distance_to(p.global_position)
		if d < best_d:
			best_d = d
			best = c
	if best:
		best.open()
		return
	for pd in get_tree().get_nodes_in_group("pond"):
		if pd.distance_to(p.global_position) < 14.0:
			if pd.fish_left <= 0:
				hud.toast("NO MORE FISH IN THIS POOL")
				return
			p.start_fishing()
			var f := FishingScript.new()
			add_child(f)
			f.start(self, p, pd)
			Audio.play("fish_cast")
			return


## Offline: what the town gathered for you while the game was closed.
func _away_rewards() -> void:
	var a: Dictionary = Game.claim_away()
	if a.is_empty():
		return
	var names: Array[String] = []
	for k in a.items:
		names.append("%d %s" % [int(a.items[k]), ItemDB.get_item(k).name])
	hud.announce("WELCOME BACK", "AWAY %dH: +%d GOLD" % [int(a.hours), int(a.gold)], 3.0)
	hud.toast("YOUR HELPERS GATHERED: " + ", ".join(names.slice(0, 3)), 5.0)


# ---------------------------------------------------------------- grave

var grave_node: Node2D


func _spawn_grave() -> void:
	if Game.grave.is_empty() or int(Game.grave.get("floor", -99)) != Game.floor_num or Game.special != "":
		return
	var p := Vector2(float(Game.grave.x), float(Game.grave.y))
	if not gen.is_floor_v(to_cell(p)):
		p = cell_center(_safe_cell(to_cell(p)))
	grave_node = Node2D.new()
	grave_node.position = p
	grave_node.z_index = 0
	var t0 := [0.0]
	grave_node.draw.connect(func():
		var g := grave_node
		g.draw_rect(Rect2(-6, -14, 12, 14), Color("1d1c2b"))
		g.draw_rect(Rect2(-5, -13, 10, 13), Color("8a88a0"))
		g.draw_rect(Rect2(-4, -15, 8, 2), Color("8a88a0"))
		g.draw_rect(Rect2(-1, -11, 2, 7), Color("4a4860"))
		g.draw_rect(Rect2(-3, -9, 6, 2), Color("4a4860"))
		var bob := sin(t0[0] * 3.0) * 2.0
		g.draw_circle(Vector2(0, -22 + bob), 3.0, Color(0.7, 0.5, 1.0, 0.7))
		g.draw_circle(Vector2(0, -22 + bob), 1.5, Color(1, 0.9, 1.0)))
	grave_node.set_process(true)
	var tick := Timer.new()
	tick.wait_time = 0.05
	tick.autostart = true
	tick.timeout.connect(func():
		t0[0] += 0.05
		grave_node.queue_redraw())
	grave_node.add_child(tick)
	var l := SpriteLib.make_light(Color(0.7, 0.5, 1.0), 60, 0.8)
	l.position = Vector2(0, -16)
	grave_node.add_child(l)
	entities.add_child(grave_node)
	hud.toast("YOUR GRAVE IS ON THIS FLOOR. GET YOUR LOOT BACK!", 4.0)


func _grave_check() -> void:
	if grave_node == null or not is_instance_valid(grave_node) or not player.is_alive():
		return
	if player.global_position.distance_to(grave_node.position) > 14.0:
		return
	var g: Dictionary = Game.grave
	var items: Dictionary = g.get("items", {})
	for k in items:
		Game.add_item(k, int(items[k]))
	Game.add_gold(int(g.get("gold", 0)))
	Game.grave = {}
	grave_node.queue_free()
	grave_node = null
	Audio.play("level_up", 0.0)
	hud.announce("LOOT RECOVERED", "+%d GOLD AND %d KINDS OF ITEMS" % [int(g.get("gold", 0)), items.size()], 2.2)
	Game.save()


## A one-time hint, the first time something happens.
func tip(key: String, text: String) -> void:
	if Game.tips_seen.has(key) or "--selftest" in OS.get_cmdline_user_args():
		return
	Game.tips_seen[key] = true
	hud.toast(text, 4.5)


# ---------------------------------------------------------------- floor challenge

## One small goal per dungeon floor (not boss floors), paid at once in gold,
## EXP and an item: SLAYER (defeat N), UNTOUCHED (reach the exit taking at most
## 2 hits), SWIFT (reach the exit in time), BOUNTY (defeat the marked monster).
var challenge := {}
var _floor_t := 0.0


func _make_challenge() -> void:
	if home or town or Game.special != "" or _boss_floor() or Game.floor_num <= 0:
		return
	var kinds := ["slayer", "untouched", "swift", "bounty"]
	var k: String = kinds[rng.randi() % kinds.size()]
	var mobs := get_tree().get_nodes_in_group("enemy")
	if k == "bounty" and mobs.is_empty():
		k = "slayer"
	challenge = {"kind": k, "done": false, "failed": false, "got": 0}
	match k:
		"slayer":
			challenge.n = clampi(mobs.size() * 2 / 3, 5, 30)
			challenge.text = "SLAYER"
		"untouched":
			challenge.n = 2
			challenge.text = "UNTOUCHED"
		"swift":
			challenge.n = 60 + gen.rooms.size() * 10
			challenge.text = "SWIFT"
		"bounty":
			var target: Node2D = mobs[rng.randi() % mobs.size()]
			challenge.target = target
			challenge.text = "BOUNTY"
			var mark := Node2D.new()
			mark.name = "Bounty"
			mark.z_index = 41
			mark.position = Vector2(0, -40 * target._scale)
			mark.draw.connect(func():
				mark.draw_colored_polygon(PackedVector2Array([Vector2(-4, -6), Vector2(4, -6), Vector2(0, 0)]), Color("ffd55a"))
				mark.draw_polyline(PackedVector2Array([Vector2(-4, -6), Vector2(4, -6), Vector2(0, 0), Vector2(-4, -6)]), Color("4a2a10"), 1.0))
			target.add_child(mark)


func challenge_line() -> String:
	if challenge.is_empty():
		return ""
	if challenge.done:
		return "CHALLENGE CLEAR!"
	if challenge.failed:
		return "CHALLENGE FAILED"
	match str(challenge.kind):
		"slayer":
			return "SLAYER: DEFEAT %d  (%d/%d)" % [challenge.n, challenge.got, challenge.n]
		"untouched":
			return "UNTOUCHED: REACH THE EXIT, HIT %d/%d" % [challenge.got, challenge.n]
		"swift":
			return "SWIFT: REACH THE EXIT  %ds" % maxi(0, int(challenge.n - _floor_t))
		"bounty":
			return "BOUNTY: DEFEAT THE MARKED MONSTER"
	return ""


func _challenge_kill(m: Node2D) -> void:
	if challenge.is_empty() or challenge.done or challenge.failed:
		return
	if challenge.kind == "slayer":
		challenge.got += 1
		if challenge.got >= challenge.n:
			_challenge_win()
	elif challenge.kind == "bounty" and challenge.get("target") == m:
		_challenge_win()


func _challenge_exit() -> void:
	if challenge.is_empty() or challenge.done or challenge.failed:
		return
	if challenge.kind == "untouched" or (challenge.kind == "swift" and _floor_t <= challenge.n):
		_challenge_win()


func _challenge_win() -> void:
	challenge.done = true
	var f := maxi(1, Game.floor_num)
	var g := 15 + f * 6
	var xp := 25 + f * 9
	Game.add_gold(g)
	var ups := Game.add_exp(xp)
	var pool := ItemDB.floor_pool(f, ["ore", "food"])
	var prize: String = "core_" + SkillDB.ELEMENTS[rng.randi() % 4] if rng.randf() < 0.35 or pool.is_empty() else pool[rng.randi() % pool.size()]
	Game.add_item(prize, 1 if prize.begins_with("core") else 3)
	hud.announce("CHALLENGE CLEAR!", "+%d GOLD  +%d EXP  +%s" % [g, xp, ItemDB.get_item(prize).name], 2.6)
	Audio.play("level_up", 0.0)
	if ups > 0:
		hud.toast("LEVEL %d!" % Game.level)


func on_player_hurt() -> void:
	if not challenge.is_empty() and challenge.kind == "untouched" and not challenge.done and not challenge.failed:
		challenge.got += 1
		if challenge.got > challenge.n:
			challenge.failed = true
			hud.toast("CHALLENGE FAILED: TOO MANY HITS")
	hud.queue_redraw()
	hud.hurt_flash = 1.0


func spawn_gold(p: Vector2, amount: int, scatter := true) -> void:
	var piles := clampi(int(ceil(amount / 4.0)), 1, 6)
	var left := amount
	for i in piles:
		var v := left if i == piles - 1 else maxi(1, amount / piles)
		left -= v
		_spawn_pickup("gold", v, p, scatter)


func spawn_heart(p: Vector2) -> void:
	_spawn_pickup("heart", 10, p, true)


func spawn_item(p: Vector2, id: String, n := 1) -> void:
	_spawn_pickup("item", n, p, true, id)


func _spawn_pickup(kind: String, v: int, p: Vector2, scatter: bool, id := "") -> void:
	var pk := PickupScript.new()
	pk.setup(kind, v, self, id)
	pk.position = p
	entities.add_child.call_deferred(pk)
	if scatter:
		var target := p + Vector2(randf_range(-16, 16), randf_range(-8, 12))
		if not gen.is_floor_v(to_cell(target)):
			target = p
		var t := pk.create_tween()
		t.tween_property(pk, "position", target, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## Mob drops: its own table, floor ores and ingredients, element cores for
## elite and above, and for a boss the floor key plus an element book.
func on_mob_killed(m: Node2D) -> void:
	Game.kills += 1
	Game.on_kill(m)
	Game.chain_kill()
	_challenge_kill(m)
	var g: Dictionary = m.gdata
	var cm := Game.chain_mult()
	var gain := int(round(m.info.exp * g.exp * (1.0 + 0.04 * (Game.floor_num - 1)) * cm))
	if Game.chain == 5:
		tip("chain", "KILL CHAIN! KEEP KILLING WITHIN 5 SECONDS FOR MORE EXP AND GOLD")
	float_text(m.global_position + Vector2(0, -30), "+%d EXP" % gain, Color("9fe0ff"))
	var ups := Game.add_exp(gain)
	if ups > 0:
		Audio.play("level_up", 0.0)
		hud.announce("LEVEL %d" % Game.level, "+%d STAT POINTS. OPEN HERO TO SPEND THEM" % (Game.STAT_POINTS * ups))
		float_text(player.global_position + Vector2(0, -34), "LEVEL UP!", Color("ffd55a"))
	var gr: Array = m.info.gold
	var mult := 1
	if Game.special != "":
		mult = Game.SPECIAL[Game.special].drops
	spawn_gold(m.global_position, int(randi_range(gr[0], gr[1]) * g.exp * MobDB.power(Game.floor_num) ** 0.5 * cm) * mult)
	var own: Array = theme.loot.get(m.type_id, [theme.loot.values()[0][0], 0.5])
	if Game.special != "":
		var myth_p: float = Game.SPECIAL[Game.special].myth * g.exp
		if m.has_meta("guardian") or randf() < myth_p:
			spawn_item(m.global_position, ItemDB.MYTH[randi() % ItemDB.MYTH.size()])
			hud.announce("MYTH ITEM!", "", 1.6)
	var luck_k := 1.0 + Game.luck * 0.02
	for roll in g.rolls * mult:
		if randf() < own[1] * luck_k:
			spawn_item(m.global_position, own[0])
		if randf() < 0.18:
			var pool := ItemDB.floor_pool(Game.floor_num, ["ore", "food"])
			if not pool.is_empty():
				spawn_item(m.global_position, pool[randi() % pool.size()])
	if randf() < g.rare * 0.35:
		spawn_item(m.global_position, "core_" + m.element)
	if randf() < 0.05:
		spawn_heart(m.global_position)
	var elixir_p: float = float({"champion": 0.25, "elite": 0.08, "normal": 0.01}.get(m.grade, 0.0)) * mult * luck_k
	if randf() < elixir_p:
		spawn_item(m.global_position, ItemDB.ELIXIRS[randi() % ItemDB.ELIXIRS.size()])
	var stat_p: float = float({"champion": 0.15, "elite": 0.03}.get(m.grade, 0.0)) * mult * luck_k
	if randf() < stat_p:
		spawn_item(m.global_position, ItemDB.STAT_POTIONS[randi() % ItemDB.STAT_POTIONS.size()])
	if m.is_boss():
		spawn_item(m.global_position, theme.key)
		spawn_item(m.global_position, theme.trophy)
		if randf() < 0.4:
			spawn_item(m.global_position, ItemDB.STAT_POTIONS[randi() % ItemDB.STAT_POTIONS.size()])
		# rare chance at a dungeon key: red 12%, black 4%
		var roll := randf()
		if roll < 0.04:
			spawn_item(m.global_position, "key_black")
		elif roll < 0.16:
			spawn_item(m.global_position, "key_red")
		spawn_item(m.global_position, MobDB.boss_book(Game.floor_num))
		spawn_item(m.global_position, "potion_big")
		hud.boss = null
		Audio.music(theme.get("music", theme.id), 2.0)
		hud.announce("%s DEFEATED" % m.display_name, "TAKE THE KEY TO BREAK THE SEAL")
		player.shake(6.0)


func on_mob_engaged(m: Node2D) -> void:
	if m.is_boss():
		hud.boss = m
		hud.toast(m.display_name)
		Audio.play("boss_roar", 0.0)
		Audio.music("boss", 0.6)


## Called by a pickup when the boss key is collected.
func on_key_collected(id: String) -> void:
	if id == theme.key and exit_circle.locked:
		Game.remove_item(id)
		exit_circle.unlock()
		_exit_armed = player.global_position.distance_to(exit_pos) > 26.0  # step off and back on to go down
		hud.announce("SEAL BROKEN", "THE CIRCLE NOW LEADS TO FLOOR %d" % (Game.floor_num + 1))


func telegraph(p: Vector2, radius: float, time: float, by: Node = null) -> Node2D:
	var t := TelegraphScript.new()
	t.owner_mob = by
	t.radius = radius
	t.time = time
	t.position = p
	floor_decor.add_child(t)
	return t


var _fx_info := {}


## One-shot effect from assets/fx (CraftPix explosion pack). "bottom" effects
## stand on p; the others are centred on it.
func fx(name: String, p: Vector2, scale_k := 1.0, tint := Color(1, 1, 1)) -> void:
	if _fx_info.is_empty():
		var f := FileAccess.open("res://assets/data/fx.json", FileAccess.READ)
		if f == null:
			return
		_fx_info = JSON.parse_string(f.get_as_text())
	if not _fx_info.has(name):
		return
	var d: Dictionary = _fx_info[name]
	var size := int(d.size)
	var a := AnimatedSprite2D.new()
	a.sprite_frames = SpriteLib.strip("res://assets/fx/%s.png" % name, size, size, 20.0, false)
	a.position = p
	a.scale = Vector2(scale_k, scale_k)
	a.modulate = tint
	a.z_index = 6
	if d.anchor == "bottom":
		a.offset = Vector2(0, -size / 2.0 + 2)
	a.animation_finished.connect(a.queue_free)
	entities.add_child(a)
	a.play("default")


func spawn_debris(p: Vector2, color: Color) -> void:
	var parts := CPUParticles2D.new()
	parts.position = p
	parts.amount = 14
	parts.one_shot = true
	parts.explosiveness = 1.0
	parts.lifetime = 0.5
	parts.direction = Vector2.UP
	parts.spread = 80.0
	parts.initial_velocity_min = 30.0
	parts.initial_velocity_max = 70.0
	parts.gravity = Vector2(0, 220)
	parts.scale_amount_min = 1.0
	parts.scale_amount_max = 2.0
	parts.color = color
	parts.emitting = true
	entities.add_child(parts)
	get_tree().create_timer(1.0).timeout.connect(parts.queue_free)


func float_text(p: Vector2, text: String, color: Color) -> void:
	var ft := FloatTextScript.new()
	ft.text = text
	ft.color = color
	ft.position = p
	add_child(ft)


func toast(text: String) -> void:
	hud.toast(text)


func _boss_floor() -> bool:
	return MobDB.is_boss_floor(Game.floor_num) and Game.special == ""


func _ascend() -> void:
	Audio.play("portal", 0.0)
	_leaving = true
	if Game.special != "":
		player.set_physics_process(false)
		Game.leave_special()
		return
	player.set_physics_process(false)
	Game.prev_floor()


func _descend() -> void:
	_challenge_exit()
	Audio.play("portal", 0.0)
	_leaving = true
	if Game.special != "":
		player.set_physics_process(false)
		Game.leave_special()
		return
	player.set_physics_process(false)
	Game.next_floor()


func _on_player_died() -> void:
	var lost_g := int(Game.gold * Game.GRAVE_GOLD) if Game.special == "" else 0
	hud.death_info = {"floor": Game.floor_num, "gold": lost_g, "items": Game.floor_loot.size(), "special": Game.special != ""}
	Audio.play("death", 0.0)
	Audio.music("", 1.5)
	Game.on_death(player.global_position)
	await get_tree().create_timer(1.2).timeout
	hud.dead = true
