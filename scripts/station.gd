extends StaticBody2D
## A piece of home furniture you can use with OPEN: kitchen, cauldron, anvil,
## bed, wardrobe. Shows its name and the OPEN prompt when the hero is close.

const REACH := 30.0

var kind := ""
var label := ""
var level: Node
var _near := false
var _spr: Sprite2D
var _frames := 1
var _t := 0.0
var _tag: Node2D


## tex: a strip of frames, each fw wide. foot: width of the solid base in px.
func setup(p_kind: String, p_label: String, tex: Texture2D, frames: int, fw: int, foot: Vector2) -> void:
	kind = p_kind
	label = p_label
	_frames = frames
	collision_layer = 1
	collision_mask = 0
	add_to_group("station")
	if tex:
		_spr = Sprite2D.new()
		_spr.texture = tex
		_spr.hframes = frames
		_spr.centered = true
		_spr.offset = Vector2(0, -tex.get_height() / 2.0 + 2)
		add_child(_spr)
	if foot != Vector2.ZERO:
		var cs := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = foot
		cs.shape = sh
		cs.position = Vector2(0, -foot.y / 2.0)
		add_child(cs)
	_tag = Node2D.new()
	_tag.z_index = 60
	_tag.draw.connect(_draw_tag)
	add_child(_tag)


func _process(delta: float) -> void:
	if _frames > 1 and _spr:
		_t += delta
		_spr.frame = int(_t * 7.0) % _frames
	var p = level.player if level else null
	var near: bool = p != null and is_instance_valid(p) and p.state != "rest" and p.global_position.distance_to(global_position) < REACH
	if near != _near:
		_near = near
		_tag.queue_redraw()


func _draw_tag() -> void:
	if not _near:
		return
	var top := -(_spr.texture.get_height() + 8.0) if _spr else -44.0
	var w := PixelFont.width(label) + 22.0
	var r := Rect2(-w / 2.0, top - 4, w, 12)
	_tag.draw_rect(r, Color(0.07, 0.05, 0.1, 0.85))
	_tag.draw_rect(r, Color("e8b44a"), false, 1.0)
	UIArt.tiny(_tag, "OPEN", Vector2(r.position.x + 3, r.position.y + 4), Color("e8b44a"))
	PixelFont.draw(_tag, label, Vector2(r.position.x + 20, r.position.y + 2), 1, Color.WHITE)
