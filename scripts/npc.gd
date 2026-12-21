extends StaticBody2D
## A person in town. Stands about (sometimes strolls a few steps), turns to
## face you when you come close, and talks when you press OPEN.

const REACH := 30.0

var kind := ""          # "npc:<id>" so the level's interact finds it like a station
var npc_id := ""
var label := ""
var level: Node
var spr: AnimatedSprite2D
var home_pos := Vector2.ZERO
var stroll := 0.0         # how far it may wander (0 = stands still)
var _target := Vector2.ZERO
var _wait := 2.0
var _near := false
var _tag: Node2D
var _facing := "down"
var _shape: CollisionShape2D


func setup(id: String, p_level: Node, p_stroll := 0.0) -> void:
	npc_id = id
	kind = "npc:" + id
	level = p_level
	stroll = p_stroll
	var d: Dictionary = QuestDB.NPCS[id]
	label = d.name
	add_to_group("station")
	add_to_group("npc")
	collision_layer = 1
	collision_mask = 0
	spr = AnimatedSprite2D.new()
	spr.sprite_frames = SpriteLib.npc_frames(d.look)
	spr.offset = Vector2(0, -22)
	add_child(spr)
	spr.play("idle_down")
	_shape = CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(10, 6)
	_shape.shape = sh
	_shape.position = Vector2(0, -3)
	add_child(_shape)
	_tag = Node2D.new()
	_tag.z_index = 60
	_tag.draw.connect(_draw_tag)
	add_child(_tag)


func _ready() -> void:
	home_pos = position
	_target = position


func _process(delta: float) -> void:
	var p = level.player if level else null
	var near: bool = p != null and is_instance_valid(p) and p.global_position.distance_to(global_position) < REACH
	_near = near
	_tag.queue_redraw()
	if near or _busy():
		if near:
			var v: Vector2 = p.global_position - global_position
			_face(v)
		spr.play("idle_" + _facing)
		return
	if stroll <= 0.0:
		return
	if position.distance_to(_target) > 1.5:
		var v2 := (_target - position).normalized()
		position += v2 * 18.0 * delta
		_face(v2)
		spr.play("walk_" + _facing)
	else:
		spr.play("idle_" + _facing)
		_wait -= delta
		if _wait <= 0.0:
			_wait = randf_range(2.0, 5.0)
			_target = home_pos + Vector2(randf_range(-stroll, stroll), randf_range(-stroll * 0.5, stroll * 0.5))


func _busy() -> bool:
	return get_tree().paused


func _face(v: Vector2) -> void:
	if absf(v.x) > absf(v.y):
		_facing = "right" if v.x > 0 else "left"
	else:
		_facing = "down" if v.y > 0 else "up"


func has_news() -> bool:
	# a ! over people with something for you
	if npc_id == "elder":
		if not QuestDB.story_offer().is_empty():
			return true
	for q in Game.quests:
		if q.get("giver", "") == npc_id and QuestDB.is_done(q):
			return true
	return false


func _draw_tag() -> void:
	if has_news() and not _near:
		_tag.draw_rect(Rect2(-3, -52, 6, 10), Color(0.07, 0.05, 0.1, 0.85))
		PixelFont.draw_centered(_tag, "!", 0, -51, 1, Color("ffd55a"), false)
	if not _near:
		return
	var w := PixelFont.width(label) + 22.0
	var r := Rect2(-w / 2.0, -58, w, 12)
	_tag.draw_rect(r, Color(0.07, 0.05, 0.1, 0.85))
	_tag.draw_rect(r, Color("8fe08a"), false, 1.0)
	UIArt.tiny(_tag, "TALK", Vector2(r.position.x + 3, r.position.y + 4), Color("8fe08a"))
	PixelFont.draw(_tag, label, Vector2(r.position.x + 20, r.position.y + 2), 1, Color.WHITE)
