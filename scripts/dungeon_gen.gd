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
var pillars: Array[Rect2i] = []   # wall columns left standing inside big rooms
var rng := RandomNumberGenerator.new()


func generate(floor_num: int, seed_value: int) -> void:
	rng.seed = seed_value
	# deeper floors: bigger maps, more rooms, more loops, odd-shaped rooms, pillars
	var growth := mini(floor_num - 1, 16)
	w = 52 + growth * 3
	h = 42 + growth * 2
	grid.resize(w * h)
	grid.fill(WALL)
	rooms.clear()

	pillars.clear()
	var target := 7 + mini(floor_num, 12)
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
	for i in range(1, rooms.size()):
		var best := 0
		var best_d := INF
		for j in i:
			var d := Vector2(center(rooms[i])).distance_squared_to(Vector2(center(rooms[j])))
			if d < best_d:
				best_d = d
				best = j
		_corridor(center(rooms[i]), center(rooms[best]))
	for k in 2 + mini(floor_num / 2, 8):  # loops: more of them deeper down
		var a := rng.randi_range(0, rooms.size() - 1)
		var b := rng.randi_range(0, rooms.size() - 1)
		if a != b:
			_corridor(center(rooms[a]), center(rooms[b]))

	_thin_walls()
	# stone pillars (2 wide, 4 tall) in big rooms, more often deeper down
	var pillar_p := minf(0.15 + 0.04 * floor_num, 0.7)
	for r: Rect2i in rooms.slice(1):
		if r.size.x >= 8 and r.size.y >= 8 and rng.randf() < pillar_p:
			var px := r.position.x + rng.randi_range(2, r.size.x - 4)
			var py := r.position.y + 1
			var pr := Rect2i(px, py, 2, 4)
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
