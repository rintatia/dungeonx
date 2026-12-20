extends CanvasLayer
## Full-screen loading curtain used for every scene change: fades to dark,
## shows a turning magic circle with what is loading, switches scene while
## covered (so level generation never shows as a frozen frame), fades back.

const TIPS := [
	"TIP: SALIN KODE SAVE SETELAH MENGALAHKAN BOS",
	"TIP: LINGKARAN SIHIR KEDATANGAN MEMBAWAMU NAIK SATU FLOOR",
	"TIP: KRISTAL BISA DITAMBANG DENGAN PEDANG",
	"TIP: ELITE BERGARIS BIRU, CHAMPION BERGARIS EMAS",
	"TIP: MAKANAN DAN POTION BISA DIPAKAI DARI TAS",
	"TIP: BOS SELALU MENJATUHKAN KUNCI DAN BUKU ELEMEN",
]

var alpha := 0.0
var label := ""
var tip := ""
var busy := false
var _draw_node: Node2D
var _circle: AnimatedSprite2D


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_draw_node = Node2D.new()
	_draw_node.draw.connect(_paint)
	add_child(_draw_node)
	_circle = AnimatedSprite2D.new()
	_circle.sprite_frames = SpriteLib.magic_circle(Color("8f6cff"))
	_circle.play("default")
	_circle.scale = Vector2(2, 2)
	add_child(_circle)
	_set_alpha(0.0)


func _set_alpha(a: float) -> void:
	alpha = a
	visible = a > 0.001
	_circle.modulate.a = a
	_draw_node.queue_redraw()


func go(path: String, text: String) -> void:
	if busy:
		return
	busy = true
	label = text
	tip = TIPS[randi() % TIPS.size()]
	var t := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	t.tween_method(_set_alpha, alpha, 1.0, 0.22)
	await t.finished
	await get_tree().process_frame
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(0.25, true, false, true).timeout
	var t2 := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	t2.tween_method(_set_alpha, 1.0, 0.0, 0.35)
	await t2.finished
	busy = false


func _process(_delta: float) -> void:
	if visible:
		var vs := get_viewport().get_visible_rect().size
		_circle.position = (vs / 2.0 + Vector2(0, -12)).floor()
		_draw_node.queue_redraw()


func _paint() -> void:
	var vs := get_viewport().get_visible_rect().size
	_draw_node.draw_rect(Rect2(Vector2.ZERO, vs), Color(0.055, 0.047, 0.08, alpha))
	if alpha < 0.05:
		return
	var dots := ".".repeat(int(Time.get_ticks_msec() / 300) % 4)
	PixelFont.draw_centered(_draw_node, label + dots, vs.x / 2, vs.y / 2 + 30, 1, Color(0.95, 0.92, 1.0, alpha))
	PixelFont.draw_centered(_draw_node, tip, vs.x / 2, vs.y - 24, 1, Color(0.55, 0.58, 0.72, alpha))
