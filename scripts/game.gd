extends Node
## Global run state (autoload "Game"). Survives scene changes between floors.

const HEROES := ["male", "female"]

var hero := "male"
var floor_num := 1
var gold := 0
var max_hp := 6          # 2 HP per heart
var hp := 6
var kills := 0
var run_seed := 0


func _ready() -> void:
	randomize()
	_setup_input()
	new_run()
	_dev_args()


## Dev helper: godot -- --floor=3 --seed=42 --shot=res://shot.png
## jumps straight into a floor and saves a screenshot after a moment.
func _dev_args() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	if args.is_empty():
		return
	if args.has("seed"):
		run_seed = int(args["seed"])
	if args.has("hero"):
		hero = args["hero"]
	if args.has("floor"):
		floor_num = int(args["floor"])
		get_tree().change_scene_to_file.call_deferred("res://scenes/main.tscn")
	if args.has("selftest"):
		var t: Node = load("res://tools/selftest.gd").new()
		add_child(t)
		t.run(get_tree())
		return
	if args.has("shot"):
		var wait := float(args.get("wait", "1.5"))
		await get_tree().create_timer(wait).timeout
		var img := get_viewport().get_texture().get_image()
		img.save_png(args["shot"])
		get_tree().quit()


func new_run() -> void:
	floor_num = 1
	gold = 0
	max_hp = 6
	hp = max_hp
	kills = 0
	run_seed = randi()


## Same seed + floor always builds the same floor, so a run can be replayed.
func floor_seed() -> int:
	return hash("%d:%d" % [run_seed, floor_num])


func start_run() -> void:
	new_run()
	get_tree().change_scene_to_file("res://scenes/main.tscn")


func next_floor() -> void:
	floor_num += 1
	get_tree().change_scene_to_file("res://scenes/main.tscn")


func to_title() -> void:
	get_tree().change_scene_to_file("res://scenes/title.tscn")


func _setup_input() -> void:
	_bind("move_left", [KEY_A, KEY_LEFT], [JOY_BUTTON_DPAD_LEFT])
	_bind("move_right", [KEY_D, KEY_RIGHT], [JOY_BUTTON_DPAD_RIGHT])
	_bind("move_up", [KEY_W, KEY_UP], [JOY_BUTTON_DPAD_UP])
	_bind("move_down", [KEY_S, KEY_DOWN], [JOY_BUTTON_DPAD_DOWN])
	_bind("attack", [KEY_J, KEY_SPACE], [JOY_BUTTON_X])
	_bind("interact", [KEY_E, KEY_K], [JOY_BUTTON_A])
	_bind("run", [KEY_SHIFT], [JOY_BUTTON_RIGHT_SHOULDER])
	_bind("confirm", [KEY_ENTER, KEY_KP_ENTER], [JOY_BUTTON_START, JOY_BUTTON_A])
	_axis("move_left", JOY_AXIS_LEFT_X, -1.0)
	_axis("move_right", JOY_AXIS_LEFT_X, 1.0)
	_axis("move_up", JOY_AXIS_LEFT_Y, -1.0)
	_axis("move_down", JOY_AXIS_LEFT_Y, 1.0)


func _bind(action: String, keys: Array, buttons: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.25)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)
	for b in buttons:
		var jb := InputEventJoypadButton.new()
		jb.button_index = b
		InputMap.action_add_event(action, jb)


func _axis(action: String, axis: JoyAxis, value: float) -> void:
	var ev := InputEventJoypadMotion.new()
	ev.axis = axis
	ev.axis_value = value
	InputMap.action_add_event(action, ev)
