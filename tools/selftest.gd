extends Node
## Smoke test, run with:  godot --headless -- --floor=1 --selftest
## Drives the real player through combat, loot, bag, chest, traps, the exit
## circle, a boss floor (key + seal), death and the save file.

var fails := 0


func run(tree: SceneTree) -> void:
	await tree.create_timer(0.6).timeout
	var lvl = tree.current_scene
	var p = lvl.player
	_check("level built", lvl.gen.rooms.size() >= 5)
	_check("player on floor", lvl.gen.is_floor_v(lvl.to_cell(p.global_position)))

	var mobs = tree.get_nodes_in_group("enemy")
	_check("mobs spawned", mobs.size() > 0)
	var m = mobs[0]
	m.set_physics_process(false)
	p.global_position = m.global_position + Vector2(-14, 0)
	p.facing = "right"
	var hp0: int = m.hp
	await _swing(tree, p)
	_check("sword hits mob", m.hp < hp0)
	var xp0: int = Game.xp + Game.level * 1000
	var tries := 0
	while is_instance_valid(m) and m.is_alive() and tries < 40:
		p.global_position = m.global_position + Vector2(-14, 0)
		await _swing(tree, p)
		tries += 1
	_check("mob dies", not is_instance_valid(m) or not m.is_alive())
	_check("exp gained", Game.xp + Game.level * 1000 > xp0)
	await tree.create_timer(1.2).timeout
	_check("gold or items collected", Game.gold > 0 or Game.bag.size() > 0)

	for e in tree.get_nodes_in_group("enemy"):
		e.set_physics_process(false)
	await tree.create_timer(1.2).timeout
	var chests = tree.get_nodes_in_group("chest")
	if chests.size() > 0:
		var c = chests[0]
		p.global_position = c.global_position + Vector2(0, 14)
		await tree.physics_frame
		var ev := InputEventAction.new()
		ev.action = "interact"
		ev.pressed = true
		Input.parse_input_event(ev)
		await tree.physics_frame
		await tree.create_timer(0.1).timeout
		ev = ev.duplicate()
		ev.pressed = false
		Input.parse_input_event(ev)
		await tree.create_timer(0.3).timeout
		_check("chest opens", c.opened)

	# bag: add a potion, open, use, close
	Game.bag.erase("potion_small")
	Game.add_item("potion_small", 2)
	Game.hp = 5
	lvl.bag.show_bag()
	_check("bag pauses game", tree.paused)
	lvl.bag.tab = 4
	lvl.bag._refresh()
	lvl.bag.sel = lvl.bag.items.find("potion_small")
	lvl.bag._use_selected()
	_check("potion heals from bag", Game.hp > 5 and int(Game.bag.get("potion_small", 0)) == 1)
	lvl.bag.close()
	_check("bag closes", not tree.paused)

	for e in tree.get_nodes_in_group("enemy"):
		e.set_physics_process(false)
	var trap: Node2D = null
	for n in lvl.floor_decor.get_children():
		if n.get_script() == preload("res://scripts/spike_trap.gd"):
			trap = n
			break
	if trap:
		p.invuln = 0.0
		Game.hp = Game.max_hp
		var h := Game.hp
		p.global_position = trap.global_position
		p.set_physics_process(false)
		await tree.create_timer(2.8).timeout
		p.set_physics_process(true)
		_check("spikes hurt", Game.hp < h)

	# exit circle -> floor 2
	Game.hp = Game.max_hp
	p.invuln = 5.0
	p.global_position = lvl.exit_pos + Vector2(0, 2)
	await tree.create_timer(1.2).timeout
	_check("circle leads to floor 2", Game.floor_num == 2 and tree.current_scene != lvl)
	_check("save written", Game.has_save())

	# boss floor
	Game.floor_num = 3
	tree.change_scene_to_file("res://scenes/main.tscn")
	await tree.create_timer(0.8).timeout
	var b = tree.current_scene
	_check("boss floor sealed", b.exit_circle.locked)
	_check("boss spawned", b.boss != null and b.boss.is_boss())
	b.player.invuln = 99.0
	b.player.global_position = b.exit_pos + Vector2(0, 2)
	await tree.create_timer(0.5).timeout
	_check("sealed circle does not let you through", Game.floor_num == 3)
	b.boss.hp = 1
	b.boss.take_hit(5, b.boss.global_position + Vector2(-10, 0))
	b.player.global_position = b.boss.global_position
	await tree.create_timer(1.5).timeout
	_check("boss book dropped", Game.has_item("book_earth"))
	_check("key opens the seal", not b.exit_circle.locked)
	b.player.global_position = b.exit_pos + Vector2(0, 2)
	await tree.create_timer(1.2).timeout
	_check("checkpoint after boss", Game.floor_num == 4 and Game.checkpoint == 4)

	# death on floor 4 -> back to floor 4 checkpoint, floor loot lost
	await tree.create_timer(0.6).timeout
	var d = tree.current_scene
	Game.add_item("ore_gold", 3)
	var keep := int(Game.bag.get("book_earth", 0))
	d.player.invuln = 0.0
	d.player.take_damage(9999, d.player.global_position + Vector2(5, 0))
	await tree.create_timer(1.6).timeout
	_check("death screen", d.hud.dead)
	_check("floor loot lost", not Game.has_item("ore_gold"))
	_check("older items kept", int(Game.bag.get("book_earth", 0)) == keep)
	_check("respawn at checkpoint", Game.floor_num == 4)
	# save code round trip (survives uninstall)
	var code := Game.export_code()
	var lv := Game.level
	var g := Game.gold
	_check("save code made", code.begins_with("DX1-"))
	Game.level = 1
	Game.gold = 0
	_check("save code restores", Game.import_code(code.substr(0, 20) + "\n" + code.substr(20)) == "" and Game.level == lv and Game.gold == g)
	_check("broken code refused", Game.import_code(code.substr(0, code.length() - 6)) != "")
	print("SELFTEST DONE fails=%d" % fails)
	tree.quit(1 if fails > 0 else 0)


func _swing(tree: SceneTree, p) -> void:
	p.state = "move"
	Input.action_press("attack")
	await tree.physics_frame
	await tree.physics_frame
	Input.action_release("attack")
	await tree.create_timer(0.45).timeout


func _check(name: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + name)
	if not ok:
		fails += 1
