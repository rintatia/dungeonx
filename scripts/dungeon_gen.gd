class_name DungeonGen
extends RefCounted
## Procedural floor layout: rooms joined by 2-wide corridors on a tile grid.
## Deterministic for a given seed, and grows with the floor number so the
## dungeon can go on forever.

const WALL := 0
const FLOOR := 1

var w := 0
var h := 0
var grid := PackedByteArray()
var rooms: Array[Rect2i] = []
var start_room := Rect2i()
var exit_room := Rect2i()
var dist := {}            # Vector2i -> steps from the start room centre
var rng := RandomNumberGenerator.new()


func generate(floor_num: int, seed_value: int) -> void:
	rng.seed = seed_value
	var growth := mini(floor_num - 1, 10)
	w = 52 + growth * 3
	h = 42 + growth * 2
	grid.resize(w * h)
	grid.fill(WALL)
	rooms.clear()

	var target := 7 + mini(floor_num, 8)
	var tries := 0
	while rooms.size() < target and tries < 600:
		tries += 1
		var rw := rng.randi_range(6, 11)
		var rh := rng.randi_range(5, 8)
		var r := Rect2i(rng.randi_range(3, w - rw - 3), rng.randi_range(6, h - rh - 4), rw, rh)
		var ok := true
		for o in rooms:
			if r.grow(4).intersects(o):
				ok = false
				break
		if ok:
			rooms.append(r)

	for r in rooms:
		_carve_rect(r)
	for i in range(1, rooms.size()):
		var best := 0
		var best_d := INF
		for j in i:
			var d := Vector2(center(rooms[i])).distance_squared_to(Vector2(center(rooms[j])))
			if d < best_d:
				best_d = d
				best = j
		_corridor(center(rooms[i]), center(rooms[best]))
	for k in 2:  # a couple of loops so the map is not a pure tree
		var a := rng.randi_range(0, rooms.size() - 1)
		var b := rng.randi_range(0, rooms.size() - 1)
		if a != b:
			_corridor(center(rooms[a]), center(rooms[b]))

	_thin_walls()
	start_room = rooms[0]
	_compute_dist(center(start_room))
	var far := -1
	for r in rooms:
		var d: int = dist.get(center(r), -1)
		if d > far:
			far = d
			exit_room = r


static func center(r: Rect2i) -> Vector2i:
	return r.position + r.size / 2


func is_floor(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < w and y < h and grid[y * w + x] == FLOOR


func is_floor_v(c: Vector2i) -> bool:
	return is_floor(c.x, c.y)


func _put(x: int, y: int, v: int) -> void:
	if x >= 1 and y >= 1 and x < w - 1 and y < h - 1:
		grid[y * w + x] = v


func _carve_rect(r: Rect2i) -> void:
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			_put(x, y, FLOOR)


func _corridor(a: Vector2i, b: Vector2i) -> void:
	if rng.randf() < 0.5:
		_h_line(a.x, b.x, a.y)
		_v_line(a.y, b.y, b.x)
	else:
		_v_line(a.y, b.y, a.x)
		_h_line(a.x, b.x, b.y)


func _h_line(x0: int, x1: int, y: int) -> void:
	for x in range(mini(x0, x1), maxi(x0, x1) + 2):
		_put(x, y, FLOOR)
		_put(x, y + 1, FLOOR)


func _v_line(y0: int, y1: int, x: int) -> void:
	for y in range(mini(y0, y1), maxi(y0, y1) + 2):
		_put(x, y, FLOOR)
		_put(x + 1, y, FLOOR)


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
