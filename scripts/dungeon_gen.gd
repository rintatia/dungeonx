class_name DungeonGen
extends RefCounted
## Procedural floor layout on a tile grid. Deterministic for a given seed, and
## grows with the floor number so the dungeon can go on forever.
## Layouts: rooms (rooms + corridors), caves (organic blobs and tunnels),
## halls (few huge pillared halls), maze (narrow passages with a few rooms),
## islands (rooms in a lake of liquid, joined by bridges).

const WALL := 0
const FLOOR := 1
const LIQUID := 2

var w := 0
var h := 0
var grid := PackedByteArray()
var rooms: Array[Rect2i] = []
var start_room := Rect2i()
var exit_room := Rect2i()
var dist := {}            # Vector2i -> steps from the start room centre
var pillars: Array[Rect2i] = []   # wall columns left standing inside big rooms
var bridges := {}         # Vector2i -> "h" or "v": floor cells over liquid
var layout := "rooms"
var rng := RandomNumberGenerator.new()


func generate(floor_num: int, seed_value: int, layout_id := "rooms", pools := false) -> void:
	rng.seed = seed_value
	layout = layout_id
	if layout == "home":
		_gen_home()
		return
	if layout == "town":
		_gen_town()
		return
	var growth := mini(floor_num - 1, 16)
	w = 52 + growth * 3
	h = 42 + growth * 2
	grid.resize(w * h)
	grid.fill(WALL)
	rooms.clear()
	pillars.clear()
	bridges.clear()
	match layout:
		"caves":
			_gen_caves(floor_num)
		"halls":
			_gen_halls(floor_num)
		"maze":
			_gen_maze(floor_num)
		"islands":
			_gen_islands(floor_num)
		_:
			_gen_rooms(floor_num)
	_thin_walls()
	if layout == "rooms" or layout == "halls":
		_add_pillars(floor_num)
	start_room = rooms[0]
	_compute_dist(center(start_room))
	if pools and layout != "islands":
		_add_pools(floor_num)
	var far := -1
	for r in rooms:
		var d: int = dist.get(center(r), -1)
		if d > far:
			far = d
			exit_room = r


# ---------------------------------------------------------------- layouts

## The town: one big clearing ringed by forest. Buildings are props on top.
## paths = cells painted as dirt road.
var paths := {}


func _gen_town() -> void:
	w = 58
	h = 42
	grid.resize(w * h)
	grid.fill(WALL)
	rooms.clear()
	pillars.clear()
	bridges.clear()
	paths.clear()
	var town := Rect2i(3, 3, 52, 36)
	_carve_rect(town)
	rooms.append(Rect2i(12, 15, 2, 2))     # in front of your house door
	rooms.append(town)
	# roads: the main street, a lane to every door, the plaza, the lane south
	for r in [Rect2i(4, 16, 50, 2), Rect2i(12, 14, 2, 3), Rect2i(30, 14, 2, 3), Rect2i(48, 14, 2, 3),
			Rect2i(26, 20, 8, 7), Rect2i(29, 17, 2, 4), Rect2i(19, 26, 2, 7), Rect2i(19, 26, 21, 2), Rect2i(38, 26, 2, 6)]:
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				paths[Vector2i(x, y)] = true
	start_room = rooms[0]
	exit_room = rooms[0]
	_compute_dist(center(start_room))


## The home base: one house. Top row: bedroom, dungeon circle room (exit),
## kitchen, with doors between them. Bottom row: the hall (start, front door
## to town) and the forge. Interior walls are 3 tiles thick so faces draw.
const HOME_BED := Rect2i(2, 4, 10, 9)
const HOME_PORTAL := Rect2i(15, 4, 10, 9)
const HOME_KITCHEN := Rect2i(28, 4, 10, 9)
const HOME_HALL := Rect2i(2, 16, 23, 10)
const HOME_FORGE := Rect2i(28, 16, 10, 10)


func _gen_home() -> void:
	w = 40
	h = 29
	grid.resize(w * h)
	grid.fill(WALL)
	rooms.clear()
	pillars.clear()
	bridges.clear()
	for r in [HOME_HALL, HOME_PORTAL, HOME_BED, HOME_KITCHEN, HOME_FORGE]:
		rooms.append(r)
		_carve_rect(r)
	for d in [Rect2i(6, 13, 2, 3), Rect2i(19, 13, 2, 3), Rect2i(32, 13, 2, 3),    # down into hall / forge
			Rect2i(12, 8, 3, 2), Rect2i(25, 8, 3, 2), Rect2i(25, 20, 3, 2)]:          # side doors
		_carve_rect(d)
	start_room = HOME_HALL
	exit_room = HOME_PORTAL
	_compute_dist(center(start_room))


func _place_rooms(target: int, min_s: Vector2i, max_s: Vector2i, gap: int) -> void:
	var tries := 0
	while rooms.size() < target and tries < 800:
		tries += 1
		var rw := rng.randi_range(min_s.x, max_s.x)
		var rh := rng.randi_range(min_s.y, max_s.y)
		if rw >= w - 8 or rh >= h - 10:
			continue
		var r := Rect2i(rng.randi_range(3, w - rw - 3), rng.randi_range(6, h - rh - 4), rw, rh)
		var ok := true
		for o in rooms:
			if r.grow(gap).intersects(o):
				ok = false
				break
		if ok:
			rooms.append(r)


func _connect_rooms(loops: int, width := 2) -> void:
	for i in range(1, rooms.size()):
		var best := 0
		var best_d := INF
		for j in i:
			var d := Vector2(center(rooms[i])).distance_squared_to(Vector2(center(rooms[j])))
			if d < best_d:
				best_d = d
				best = j
		_corridor(center(rooms[i]), center(rooms[best]), width)
	for k in loops:
		var a := rng.randi_range(0, rooms.size() - 1)
		var b := rng.randi_range(0, rooms.size() - 1)
		if a != b:
			_corridor(center(rooms[a]), center(rooms[b]), width)


func _gen_rooms(floor_num: int) -> void:
	_place_rooms(7 + mini(floor_num, 12), Vector2i(6, 5), Vector2i(11, 8), 4)
	var odd_p := minf(0.08 * floor_num, 0.65)
	for r in rooms:
		_carve_rect(r)
		if rng.randf() < odd_p:   # L / T shaped room: a wing joined to one side
			var ww := rng.randi_range(3, maxi(3, r.size.x - 2))
			var wh := rng.randi_range(3, 5)
			var wing := Rect2i(r.position.x + rng.randi_range(0, r.size.x - ww), r.end.y - 1, ww, wh)
			if rng.randf() < 0.5:
				wing = Rect2i(r.end.x - 1, r.position.y + rng.randi_range(0, maxi(0, r.size.y - wh)), wh + 1, mini(wh, r.size.y))
			if wing.end.x < w - 3 and wing.end.y < h - 4:
				_carve_rect(wing)
	_connect_rooms(2 + mini(floor_num / 2, 8))


## Organic caves: blob rooms, wandering tunnels, then smoothing.
func _gen_caves(floor_num: int) -> void:
	_place_rooms(6 + mini(floor_num / 2, 8), Vector2i(7, 6), Vector2i(12, 9), 4)
	for r in rooms:
		var c := Vector2(r.position) + Vector2(r.size) / 2.0
		for y in range(r.position.y - 1, r.end.y + 1):
			for x in range(r.position.x - 1, r.end.x + 1):
				var d := Vector2((x + 0.5 - c.x) / (r.size.x / 2.0 + 0.6), (y + 0.5 - c.y) / (r.size.y / 2.0 + 0.6))
				if d.length() < 1.0 + rng.randf_range(-0.15, 0.2):
					_put(x, y, FLOOR)
		_carve_rect(r.grow(-1))
	for i in range(1, rooms.size()):
		_tunnel(center(rooms[i]), center(rooms[rng.randi_range(0, i - 1)]))
	for k in 2 + mini(floor_num / 3, 5):
		_tunnel(center(rooms[rng.randi() % rooms.size()]), center(rooms[rng.randi() % rooms.size()]))
	for pass_i in 2:
		var next := grid.duplicate()
		for y in range(2, h - 2):
			for x in range(2, w - 2):
				var n := 0
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						if (dx != 0 or dy != 0) and is_floor(x + dx, y + dy):
							n += 1
				if n >= 6:
					next[y * w + x] = FLOOR
				elif n <= 2:
					next[y * w + x] = WALL
		grid = next
	for r in rooms:
		_carve_rect(r.grow(-1))
	rooms.assign(rooms.map(func(r: Rect2i) -> Rect2i: return r.grow(-1)))
	_reconnect()


## Wandering 2-3 wide tunnel from a to b.
func _tunnel(a: Vector2i, b: Vector2i) -> void:
	var p := Vector2(a)
	var steps := 0
	while p.distance_to(Vector2(b)) > 1.5 and steps < 600:
		steps += 1
		var dir := (Vector2(b) - p).normalized()
		dir = dir.rotated(rng.randf_range(-0.9, 0.9))
		p += dir
		var cx := int(p.x)
		var cy := int(p.y)
		for dy in range(0, 2):
			for dx in range(0, 2):
				_put(cx + dx, cy + dy, FLOOR)
		if rng.randf() < 0.3:
			_put(cx - 1, cy, FLOOR)


## Few very large halls with rows of pillars, joined by wide passages.
func _gen_halls(floor_num: int) -> void:
	_place_rooms(4 + mini(floor_num / 5, 4), Vector2i(12, 9), Vector2i(19, 13), 5)
	if rooms.size() < 3:
		_place_rooms(5, Vector2i(8, 7), Vector2i(12, 9), 4)
	for r in rooms:
		_carve_rect(r)
	_connect_rooms(1 + mini(floor_num / 6, 3), 3)


## Narrow maze passages (2 wide) with a handful of rooms cut into it.
func _gen_maze(floor_num: int) -> void:
	var cw := (w - 6) / 4
	var ch := (h - 9) / 6
	var seen := {}
	var stack: Array[Vector2i] = [Vector2i(0, 0)]
	seen[Vector2i(0, 0)] = true
	_carve_rect(_maze_cell(Vector2i(0, 0)))
	while not stack.is_empty():
		var c: Vector2i = stack.back()
		var opts: Array[Vector2i] = []
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + d
			if n.x >= 0 and n.y >= 0 and n.x < cw and n.y < ch and not seen.has(n):
				opts.append(n)
		if opts.is_empty():
			stack.pop_back()
			continue
		var n := opts[rng.randi() % opts.size()]
		seen[n] = true
		_carve_rect(_maze_cell(n))
		_carve_rect(_maze_cell(c).merge(_maze_cell(n)))
		stack.append(n)
	# a few extra openings so it is not one long path
	for k in 6 + floor_num / 3:
		var c := Vector2i(rng.randi_range(0, cw - 2), rng.randi_range(0, ch - 1))
		var d := Vector2i.RIGHT if rng.randf() < 0.6 or c.y >= ch - 1 else Vector2i.DOWN
		_carve_rect(_maze_cell(c).merge(_maze_cell(c + d)))
	_place_rooms(4 + mini(floor_num / 4, 4), Vector2i(6, 6), Vector2i(9, 7), 3)
	for r in rooms:
		_carve_rect(r)


func _maze_cell(c: Vector2i) -> Rect2i:
	return Rect2i(3 + c.x * 4, 6 + c.y * 6, 2, 2)


## Rooms are islands in a lake; corridors over the liquid become bridges.
func _gen_islands(floor_num: int) -> void:
	for y in range(3, h - 3):
		for x in range(3, w - 3):
			grid[y * w + x] = LIQUID
	_place_rooms(6 + mini(floor_num / 2, 8), Vector2i(6, 5), Vector2i(11, 8), 5)
	for r in rooms:
		_carve_rect(r)
	_connect_rooms(1 + mini(floor_num / 4, 4))


# ---------------------------------------------------------------- details

func _add_pillars(floor_num: int) -> void:
	var pillar_p := minf(0.15 + 0.04 * floor_num, 0.7) if layout == "rooms" else 1.0
	for r: Rect2i in rooms.slice(1):
		if r.size.x < 8 or r.size.y < 8 or rng.randf() >= pillar_p:
			continue
		var xs: Array[int] = [r.position.x + rng.randi_range(2, r.size.x - 4)]
		if layout == "halls":   # a whole row of columns along the hall
			xs.clear()
			var x := r.position.x + 2
			while x < r.end.x - 3:
				xs.append(x)
				x += 5
		for px in xs:
			var pr := Rect2i(px, r.position.y + 1, 2, 4)
			var ok := not pr.grow(2).has_point(center(r))
			for y in range(pr.position.y - 1, pr.end.y + 2):
				for x in range(pr.position.x - 1, pr.end.x + 1):
					if not is_floor(x, y):
						ok = false
			if ok:
				for y in range(pr.position.y, pr.end.y):
					for x in range(pr.position.x, pr.end.x):
						grid[y * w + x] = WALL
				pillars.append(pr)


## Small liquid pools inside rooms, kept only if every floor cell stays reachable.
func _add_pools(floor_num: int) -> void:
	var want := 2 + mini(floor_num / 6, 4)
	for r: Rect2i in rooms.slice(1):
		if want <= 0:
			break
		if r.size.x < 7 or r.size.y < 6 or rng.randf() < 0.4:
			continue
		var pw := rng.randi_range(2, mini(5, r.size.x - 4))
		var ph := rng.randi_range(2, mini(3, r.size.y - 4))
		var pr := Rect2i(r.position.x + rng.randi_range(2, r.size.x - pw - 2), r.position.y + rng.randi_range(2, r.size.y - ph - 2), pw, ph)
		if pr.has_point(center(r)):
			continue
		var cells: Array[Vector2i] = []
		for y in range(pr.position.y, pr.end.y):
			for x in range(pr.position.x, pr.end.x):
				if is_floor(x, y):
					cells.append(Vector2i(x, y))
		var before := dist.size()
		for c in cells:
			grid[c.y * w + c.x] = LIQUID
		_compute_dist(center(start_room))
		if dist.size() != before - cells.size():
			for c in cells:
				grid[c.y * w + c.x] = FLOOR
			_compute_dist(center(start_room))
		else:
			want -= 1


## Any floor region the start cannot reach gets a straight passage to it.
func _reconnect() -> void:
	for pass_i in 4:
		_compute_dist(center(rooms[0]))
		var lost := false
		for y in h:
			for x in w:
				if is_floor(x, y) and not dist.has(Vector2i(x, y)):
					_corridor(Vector2i(x, y), center(rooms[0]))
					lost = true
					break
			if lost:
				break
		if not lost:
			return


static func center(r: Rect2i) -> Vector2i:
	return r.position + r.size / 2


func is_floor(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < w and y < h and grid[y * w + x] == FLOOR


func is_floor_v(c: Vector2i) -> bool:
	return is_floor(c.x, c.y)


func is_liquid(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < w and y < h and grid[y * w + x] == LIQUID


func _put(x: int, y: int, v: int) -> void:
	if x >= 1 and y >= 1 and x < w - 1 and y < h - 1:
		if v == FLOOR and grid[y * w + x] == LIQUID:
			bridges[Vector2i(x, y)] = _dir
		grid[y * w + x] = v


func _carve_rect(r: Rect2i) -> void:
	var keep := _dir
	_dir = ""
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if x >= 1 and y >= 1 and x < w - 1 and y < h - 1:
				bridges.erase(Vector2i(x, y))
				grid[y * w + x] = FLOOR
	_dir = keep


var _dir := ""


func _corridor(a: Vector2i, b: Vector2i, width := 2) -> void:
	if rng.randf() < 0.5:
		_h_line(a.x, b.x, a.y, width)
		_v_line(a.y, b.y, b.x, width)
	else:
		_v_line(a.y, b.y, a.x, width)
		_h_line(a.x, b.x, b.y, width)


func _h_line(x0: int, x1: int, y: int, width := 2) -> void:
	_dir = "h"
	for x in range(mini(x0, x1), maxi(x0, x1) + width):
		for k in width:
			_put(x, y + k, FLOOR)
	_dir = ""


func _v_line(y0: int, y1: int, x: int, width := 2) -> void:
	_dir = "v"
	for y in range(mini(y0, y1), maxi(y0, y1) + width):
		for k in width:
			_put(x + k, y, FLOOR)
	_dir = ""


## A wall that faces south is drawn 3 tiles tall (top, middle, bottom). Any wall
## thinner than that between two floors would look broken, so open it up.
func _thin_walls() -> void:
	var changed := true
	while changed:
		changed = false
		for y in range(1, h - 1):
			for x in range(w):
				if grid[y * w + x] != WALL or not is_floor(x, y + 1):
					continue
				for k in range(1, 4):
					if y - k < 0:
						break
					if is_floor(x, y - k):
						for m in k:
							_put(x, y - m, FLOOR)
						changed = true
						break
				if grid[y * w + x] == WALL:
					# a wall touching liquid above it has no room for a face either
					for k in range(1, 4):
						if is_liquid(x, y - k):
							for m in k:
								_put(x, y - m, FLOOR)
							changed = true
							break


func _compute_dist(from: Vector2i) -> void:
	dist.clear()
	dist[from] = 0
	var q: Array[Vector2i] = [from]
	var i := 0
	while i < q.size():
		var c := q[i]
		i += 1
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + d
			if is_floor_v(n) and not dist.has(n):
				dist[n] = dist[c] + 1
				q.append(n)
