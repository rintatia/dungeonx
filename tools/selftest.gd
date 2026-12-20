extends Node
## Smoke test, run with:  godot -- --floor=1 --selftest
## Drives the real player through attack, chest, pickup, trap, stairs and death,
## printing PASS/FAIL lines. Used by CI-style checks, not shipped gameplay.

var fails := 0


func run(tree: SceneTree) -> void:
	await tree.create_timer(0.6).timeout
	var lvl = tree.current_scene
	var p = lvl.player
	_check("level built", lvl.gen.rooms.size() >= 5)
	_check("player spawned on floor", lvl.gen.is_floor_v(lvl.to_cell(p.global_position)))

	# attack a slime
	var slimes = tree.get_nodes_in_group("enemy")
	_check("slimes spawned", slimes.size() > 0)
	var s = slimes[0]
	s.set_physics_process(false)
	p.global_position = s.global_position + Vector2(-14, 0)
	p.facing = "right"
	var hp_before: int = s.hp
	Input.action_press("attack")
	await tree.physics_frame
	await tree.physics_frame
	Input.action_release("attack")
	await tree.create_timer(0.5).timeout
	_check("sword hits slime", s.hp < hp_before)
	while is_instance_valid(s) and s.is_alive():
		p.state = "move"
		Input.action_press("attack")
		await tree.physics_frame
		await tree.physics_frame
		Input.action_release("attack")
		await tree.create_timer(0.45).timeout
	_check("slime dies", not is_instance_valid(s) or not s.is_alive())
	await tree.create_timer(1.0).timeout
	_check("gold collected", Game.gold > 0)

	# chest
	var chests = tree.get_nodes_in_group("chest")
	if chests.size() > 0:
		var c = chests[0]
		p.global_position = c.global_position + Vector2(0, 14)
		await tree.physics_frame
		Input.action_press("interact")
		await tree.physics_frame
		await tree.physics_frame
		Input.action_release("interact")
		await tree.create_timer(0.3).timeout
		_check("chest opens", c.opened)

	# trap damage
	for e in tree.get_nodes_in_group("enemy"):
		e.set_physics_process(false)
	var trap: Node2D = null
	for n in lvl.floor_decor.get_children():
		if n.get_script() == preload("res://scripts/spike_trap.gd"):
			trap = n
			break
	if trap:
		p.invuln = 0.0
		var hp0 := Game.hp
		p.global_position = trap.global_position
		p.set_physics_process(false)
		await tree.create_timer(2.8).timeout
		p.set_physics_process(true)
		_check("spikes hurt", Game.hp < hp0)

	# stairs -> next floor
	Game.hp = Game.max_hp
	p.invuln = 5.0
	p.global_position = lvl.exit_pos + Vector2(0, 2)
	await tree.create_timer(1.2).timeout
	_check("descended to floor 2", Game.floor_num == 2 and tree.current_scene != lvl)
	await tree.create_timer(0.6).timeout
	var lvl2 = tree.current_scene
	_check("floor 2 built", lvl2.has_method("player_attack") and lvl2.gen.rooms.size() >= 5)

	# death
	var p2 = lvl2.player
	p2.invuln = 0.0
	p2.take_damage(99, p2.global_position + Vector2(5, 0))
	await tree.create_timer(1.6).timeout
	_check("death screen", lvl2.hud.dead)
	print("SELFTEST DONE fails=%d" % fails)
	tree.quit(1 if fails > 0 else 0)


func _check(name: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + name)
	if not ok:
		fails += 1
