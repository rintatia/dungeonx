extends Node2D
## Builds and runs one dungeon floor: tiles, props, traps, enemies, lights, HUD.
## Every floor is generated from Game.floor_seed(), so floors never run out.

const T := 16
const ATLAS := "res://assets/tiles/dungeon_atlas.png"
const FACE_ROW := 1
const VOID_ROW := 2
const DARKNESS := Color(0.30, 0.28, 0.42)

const PlayerScript := preload("res://scripts/player.gd")
const SlimeScript := preload("res://scripts/slime.gd")
const BreakableScript := preload("res://scripts/breakable.gd")
const ChestScript := preload("res://scripts/chest.gd")
const PickupScript := preload("res://scripts/pickup.gd")
const TrapScript := preload("res://scripts/spike_trap.gd")
const FlickerScript := preload("res://scripts/flicker_light.gd")
const FloatTextScript := preload("res://scripts/float_text.gd")
const HudScript := preload("res://scripts/hud.gd")
const TouchScript := preload("res://scripts/touch_controls.gd")

var gen := DungeonGen.new()
var rng := RandomNumberGenerator.new()
var floor_layer: TileMapLayer
var wall_layer: TileMapLayer
var floor_decor: Node2D
var entities: Node2D
var player: CharacterBody2D
var hud: Node2D
var exit_pos := Vector2.ZERO
var used := {}                 # Vector2i -> true where a prop, trap or exit sits
var _solid := {}               # Vector2i -> true where something blocks walking
var wall_decor: Node2D
var _leaving := false
var _hitstop := 0.0
var _tapped := false


func _unhandled_input(event: InputEvent) -> void:
	if hud and hud.dead and event is InputEventMouseButton and event.pressed:
		_tapped = true


func _ready() -> void:
	gen.generate(Game.floor_num, Game.floor_seed())
	rng.seed = Game.floor_seed() ^ 0x5eed

	var cm := CanvasModulate.new()
	cm.color = DARKNESS
	add_child(cm)

	var ts := _make_tileset()
	floor_layer = TileMapLayer.new()
	floor_layer.tile_set = ts
	add_child(floor_layer)
	floor_decor = Node2D.new()
	add_child(floor_decor)
	wall_layer = TileMapLayer.new()
	wall_layer.tile_set = ts
	add_child(wall_layer)
	wall_decor = Node2D.new()
	add_child(wall_decor)
	entities = Node2D.new()
	entities.y_sort_enabled = true
	add_child(entities)
	_paint_tiles()

	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	hud = HudScript.new()
	layer.add_child(hud)
	var touch := TouchScript.new()
	layer.add_child(touch)

	_spawn_player()
	_place_exit()
	_place_wall_decor()
	_place_traps()
	_place_props()
	_spawn_enemies()

	if "--overview" in OS.get_cmdline_user_args():
		var z := minf(480.0 / (gen.w * T), 270.0 / (gen.h * T))
		player.camera.zoom = Vector2(z, z)
		player.camera.position_smoothing_enabled = false
		player.camera.limit_right = 100000
		player.camera.limit_bottom = 100000
		player.camera.limit_left = -100000
		player.camera.limit_top = -100000
		player.camera.top_level = true
		player.camera.global_position = Vector2(gen.w * T, gen.h * T) / 2.0
		cm.color = Color(0.9, 0.9, 0.95)
	hud.announce("FLOOR %d" % Game.floor_num)
	hud.fade = 1.0
	create_tween().tween_property(hud, "fade", 0.0, 0.5)


# ---------------------------------------------------------------- tiles

func _make_tileset() -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(T, T)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, 1)
	ts.set_physics_layer_collision_mask(0, 0)
	var src := TileSetAtlasSource.new()
	src.texture = load(ATLAS)
	src.texture_region_size = Vector2i(T, T)
	ts.add_source(src, 0)
	var square := PackedVector2Array([Vector2(-8, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-8, 8)])
	for x in 10:
		src.create_tile(Vector2i(x, 0))
	for y in range(1, 10):
		for x in (12 if y == FACE_ROW else 16):
			var c := Vector2i(x, y)
			src.create_tile(c)
			var td := src.get_tile_data(c, 0)
			td.add_collision_polygon(0)
			td.set_collision_polygon_points(0, 0, square)
	return ts


func _paint_tiles() -> void:
	for y in gen.h:
		for x in gen.w:
			var c := Vector2i(x, y)
			var fv := 0
			var r := rng.randf()
			if r < 0.08:
				fv = rng.randi_range(1, 4)
			floor_layer.set_cell(c, 0, Vector2i(fv, 0))
			if gen.is_floor(x, y):
				continue
			wall_layer.set_cell(c, 0, _wall_tile(x, y))


func _wall_tile(x: int, y: int) -> Vector2i:
	var f := gen.is_floor
	var side := (1 if f.call(x - 1, y) else 0) + (2 if f.call(x + 1, y) else 0)
	if f.call(x, y + 1):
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
	player = PlayerScript.new()
	player.setup(Game.hero, self)
	player.position = cell_center(DungeonGen.center(gen.start_room)) + Vector2(0, 6)
	entities.add_child(player)
	player.camera.limit_left = 0
	player.camera.limit_top = 0
	player.camera.limit_right = gen.w * T
	player.camera.limit_bottom = gen.h * T
	player.camera.reset_smoothing()
	player.died.connect(_on_player_died)
	# keep the start area clear
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			used[DungeonGen.center(gen.start_room) + Vector2i(dx, dy)] = true


func _place_exit() -> void:
	var c := DungeonGen.center(gen.exit_room)
	exit_pos = Vector2(c.x * T + T, c.y * T + T)  # 2x2 tile area
	var s := Sprite2D.new()
	s.texture = SpriteLib.prop("stairs_down")
	s.position = exit_pos
	floor_decor.add_child(s)
	var l := SpriteLib.make_light(Color(0.45, 0.6, 1.0), 70, 0.9)
	l.position = exit_pos
	floor_decor.add_child(l)
	var t := create_tween().set_loops()
	t.tween_property(l, "energy", 0.5, 1.2)
	t.tween_property(l, "energy", 0.9, 1.2)
	for dy in range(-1, 3):
		for dx in range(-1, 3):
			used[c + Vector2i(dx, dy)] = true


func _place_wall_decor() -> void:
	for r in gen.rooms:
		var y := r.position.y - 1          # bottom face row of the north wall
		var x := r.position.x + rng.randi_range(1, 2)
		while x < r.end.x - 1:
			if _is_face_bottom(x, y):
				_add_torch(x, y)
			x += rng.randi_range(3, 5)
		# a shield or two between torches
		for i in rng.randi_range(0, 2):
			var sx := rng.randi_range(r.position.x, r.end.x - 1)
			if _is_face_bottom(sx, y) and not used.has(Vector2i(sx, y - 1)):
				var s := Sprite2D.new()
				s.texture = SpriteLib.prop("shield_a" if rng.randf() < 0.5 else "shield_b")
				s.position = Vector2(sx * T + 8, (y - 1) * T + 10)
				wall_decor.add_child(s)
				used[Vector2i(sx, y - 1)] = true
		if r != gen.start_room and r != gen.exit_room and r.size.x >= 8 and r.size.y >= 6 and rng.randf() < 0.35:
			_add_brazier(DungeonGen.center(r) + Vector2i(rng.randi_range(-2, 2), 0))


func _is_face_bottom(x: int, y: int) -> bool:
	return not gen.is_floor(x, y) and gen.is_floor(x, y + 1) and not gen.is_floor(x, y - 1)


func _add_torch(x: int, y: int) -> void:
	var torch := Node2D.new()
	torch.position = Vector2(x * T + 8, (y + 1) * T)   # feet on the wall base, for y-sorting
	var a := AnimatedSprite2D.new()
	a.sprite_frames = SpriteLib.strip("res://assets/sprites/torch.png", 32, 48, 10)
	a.offset = Vector2(0, -21)
	a.play("default")
	a.frame = rng.randi_range(0, 5)
	torch.add_child(a)
	var l := SpriteLib.make_light(Color(1.0, 0.66, 0.38), 88, 0.65)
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
	var col := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(18, 8)
	col.shape = sh
	col.position = Vector2(0, -3)
	b.add_child(col)
	var l := SpriteLib.make_light(Color(1.0, 0.62, 0.34), 110, 0.75)
	l.set_script(FlickerScript)
	l.position = Vector2(0, -18)
	b.add_child(l)
	entities.add_child(b)
	_block(c)


func _place_traps() -> void:
	for r in gen.rooms:
		if r == gen.start_room or r == gen.exit_room:
			continue
		if rng.randf() > 0.4 + 0.03 * Game.floor_num:
			continue
		var cy := r.position.y + rng.randi_range(2, r.size.y - 3)
		var i := 0
		for x in range(r.position.x + 1, r.end.x - 1):
			var c := Vector2i(x, cy)
			if used.has(c):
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
	for r in gen.rooms:
		if r == gen.start_room:
			continue
		var count := rng.randi_range(1, 2) + mini(Game.floor_num / 2, 4)
		if r == gen.exit_room:
			count += 1
		for i in count:
			var c := _free_cell_in(r)
			if c == Vector2i(-1, -1):
				continue
			var s := SlimeScript.new()
			s.setup(_pick_slime(r == gen.exit_room and i == 0), Game.floor_num, self, player)
			s.position = cell_center(c) + Vector2(0, 4)
			entities.add_child(s)


func _pick_slime(elite: bool) -> int:
	var f := Game.floor_num
	if elite:
		return 3 if f >= 3 else 2
	var roll := rng.randf()
	var p3 := clampf((f - 2) * 0.07, 0.0, 0.35)
	var p2 := clampf(0.15 + (f - 1) * 0.08, 0.0, 0.5)
	if roll < p3:
		return 3
	if roll < p3 + p2:
		return 2
	return 1


func _wall_backed(c: Vector2i) -> bool:
	return not gen.is_floor(c.x, c.y - 1) or not gen.is_floor(c.x - 1, c.y) or not gen.is_floor(c.x + 1, c.y) or not gen.is_floor(c.x, c.y + 1)


func _free_cell_in(r: Rect2i) -> Vector2i:
	for i in 20:
		var c := Vector2i(rng.randi_range(r.position.x + 1, r.end.x - 2), rng.randi_range(r.position.y + 1, r.end.y - 2))
		if not used.has(c):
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
	if _hitstop > 0.0:
		_hitstop -= delta / maxf(Engine.time_scale, 0.01)
		if _hitstop <= 0.0:
			Engine.time_scale = 1.0
	if _leaving or player == null:
		return
	if player.is_alive() and player.global_position.distance_to(exit_pos + Vector2(0, 2)) < 9.0:
		_descend()
	if hud.dead and (Input.is_action_just_pressed("confirm") or _tapped):
		Engine.time_scale = 1.0
		Game.to_title()


func player_attack(center: Vector2, radius: float, damage: int, from: Vector2) -> void:
	var hit := false
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.is_alive() and (e.global_position + Vector2(0, -5)).distance_to(center) < radius + 6.0:
			e.take_hit(damage, from)
			hit = true
	for b in get_tree().get_nodes_in_group("breakable"):
		if (b.global_position + Vector2(0, -6)).distance_to(center) < radius + 6.0:
			b.take_hit(damage, from)
			hit = true
	if hit:
		player.shake(2.0)
		_hitstop = 0.05
		Engine.time_scale = 0.05


func try_interact(p: Node2D) -> void:
	var best: Node2D = null
	var best_d := 26.0
	for c in get_tree().get_nodes_in_group("chest"):
		var d := (c.global_position as Vector2).distance_to(p.global_position)
		if d < best_d:
			best_d = d
			best = c
	if best:
		best.open()


func on_player_hurt() -> void:
	hud.queue_redraw()


func spawn_gold(p: Vector2, amount: int, scatter := true) -> void:
	var piles := clampi(int(ceil(amount / 3.0)), 1, 6)
	var left := amount
	for i in piles:
		var v := left if i == piles - 1 else maxi(1, amount / piles)
		left -= v
		_spawn_pickup("gold", v, p, scatter)


func spawn_heart(p: Vector2) -> void:
	_spawn_pickup("heart", 2, p, true)


func _spawn_pickup(kind: String, v: int, p: Vector2, scatter: bool) -> void:
	var pk := PickupScript.new()
	pk.setup(kind, v, self)
	pk.position = p
	entities.add_child.call_deferred(pk)
	if scatter:
		var target := p + Vector2(randf_range(-14, 14), randf_range(-6, 10))
		if not gen.is_floor_v(to_cell(target)):
			target = p
		var t := pk.create_tween()
		t.tween_property(pk, "position", target, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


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


func _descend() -> void:
	_leaving = true
	player.set_physics_process(false)
	var t := create_tween()
	t.tween_property(hud, "fade", 1.0, 0.45)
	t.tween_callback(Game.next_floor)


func _on_player_died() -> void:
	await get_tree().create_timer(1.2).timeout
	hud.dead = true
