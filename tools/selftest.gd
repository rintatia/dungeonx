extends Node
const MobScript := preload("res://scripts/mob.gd")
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
	var bad := 0
	for e in mobs:
		var c: Vector2i = lvl.to_cell(e.global_position)
		if not lvl.gen.is_floor_v(c):
			bad += 1
			_check("all mobs stand on open floor", bad == 0)
	bad = 0
	for n in tree.get_nodes_in_group("breakable"):
		if n.get_script() == preload("res://scripts/gather_node.gd"):
			var c: Vector2i = lvl.to_cell(n.global_position - Vector2(0, 6))
			if not (lvl.gen.is_floor(c.x, c.y - 1) and lvl.gen.is_floor(c.x, c.y - 2)):
				bad += 1
	_check("crystals clear of walls", bad == 0)
	# big objects are solid at the base (rocks, trees, ruins)
	bad = 0
	for n in tree.get_nodes_in_group("big_decor"):
		var has := false
		for ch in n.get_children():
			if ch is CollisionShape2D:
				has = true
		if not has:
			bad += 1
	_check("big decor is solid", bad == 0)
	_check("camera follows without smoothing", not p.camera.position_smoothing_enabled)
	_check("floor has detail stamps", lvl.floor_detail.get_child_count() > 3)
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
		tree.current_scene.player_attack(c.global_position + Vector2(0, -6), 20.0, 5, p.global_position)
		await tree.create_timer(0.2).timeout
		_check("sword does not open a chest", not c.opened)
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

	# back up through the arrival circle
	await tree.create_timer(0.8).timeout
	var l2 = tree.current_scene
	l2.player.invuln = 99.0
	l2.player.global_position = l2.entry_pos + Vector2(0, 40)
	await tree.create_timer(0.3).timeout
	l2.player.global_position = l2.entry_pos + Vector2(0, 2)
	await tree.create_timer(0.75).timeout
	var l1 = tree.current_scene
	_check("arrival circle leads back to floor 1", Game.floor_num == 1 and l1 != l2)
	while not l1.is_node_ready() or l1.player == null:
		await tree.process_frame
		l1 = tree.current_scene
	_check("came out at the exit circle", l1.player.global_position.distance_to(l1.exit_pos) < 12.0)
	for e in tree.get_nodes_in_group("enemy"):
		e.set_physics_process(false)
	var open_chests := tree.get_nodes_in_group("chest").size()
	_check("chests empty on revisit", open_chests == 0)
	l1.player.invuln = 99.0
	await tree.create_timer(0.4).timeout
	_check("no bounce back while standing on circle", Game.floor_num == 1)

	# boss floor
	Game.floor_num = 3
	Game.arrive_from = "above"
	tree.change_scene_to_file("res://scenes/main.tscn")
	await tree.create_timer(0.8).timeout
	var b = tree.current_scene
	for e in tree.get_nodes_in_group("enemy"):
		if not e.is_boss():
			e.set_physics_process(false)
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
	b.player.global_position = b.cell_center(DungeonGen.center(b.gen.rooms[1]))
	await tree.create_timer(0.2).timeout
	b.player.global_position = b.exit_pos + Vector2(0, 2)
	await tree.create_timer(1.2).timeout
	_check("checkpoint after boss", Game.floor_num == 4 and Game.checkpoint == 4)

	# death on floor 4 -> back to floor 4 checkpoint, floor loot lost
	await tree.create_timer(0.6).timeout
	var d = tree.current_scene
	var gold_before := int(Game.bag.get("ore_gold", 0))
	Game.add_item("ore_gold", 3)
	var keep := int(Game.bag.get("book_earth", 0))
	d.player.invuln = 0.0
	d.player.take_damage(9999, d.player.global_position + Vector2(5, 0))
	await tree.create_timer(1.6).timeout
	_check("death screen", d.hud.dead)
	_check("floor loot goes to the grave", int(Game.bag.get("ore_gold", 0)) == gold_before and int(Game.grave.get("items", {}).get("ore_gold", 0)) >= 3 and int(Game.grave.floor) == 4)
	_check("older items kept", int(Game.bag.get("book_earth", 0)) == keep)
	_check("respawn one floor up", Game.floor_num == 3 and Game.arrive_from == "below")

	# shortcut bar
	await tree.create_timer(1.2).timeout
	var sl = tree.current_scene
	# the grave gives it all back
	var og := int(Game.bag.get("ore_gold", 0))
	Game.grave.floor = Game.floor_num
	Game.grave.x = sl.player.global_position.x + 40
	Game.grave.y = sl.player.global_position.y
	sl.player.state = "move"
	sl._spawn_grave()
	sl.player.global_position = sl.grave_node.position
	sl._grave_check()
	_check("grave returns the loot", int(Game.bag.get("ore_gold", 0)) >= og + 3 and Game.grave.is_empty())
	# kill chain
	Game.chain = 0
	Game.chain_kill()
	Game.chain_kill()
	Game.chain_kill()
	_check("kill chain raises rewards", Game.chain == 3 and is_equal_approx(Game.chain_mult(), 1.15))
	Game.chain_hit()
	_check("a hit halves the chain", Game.chain == 1)
	Game.tick_buffs(Game.CHAIN_TIME + 0.1)
	_check("chain runs out", Game.chain == 0)
	# healing has a cooldown in the dungeon
	Game.add_item("potion_small", 3)
	Game.hp = 1
	Game.heal_cd = 0.0
	Game.use_item("potion_small")
	_check("second potion must wait", Game.use_item("potion_small").begins_with("WAIT"))
	Game.HEAL_CD = 0.0
	Game.heal_cd = 0.0
	# dodge roll makes you untouchable
	sl.player.state = "move"
	sl.player.invuln = 0.0
	sl.player._dodge(Vector2.RIGHT)
	var hp_d := Game.hp
	sl.player.take_damage(5, sl.player.global_position)
	_check("dodge roll dodges", Game.hp == hp_d and sl.player.dodge_cd > 0.0)
	await tree.create_timer(0.5).timeout
	sl.player.state = "move"
	_check("a floor challenge is set", not sl.challenge.is_empty() or sl._boss_floor())
	Game.add_item("potion_small", 1)
	Game.set_shortcut(0, "potion_small")
	_check("shortcut set", Game.shortcuts[0] == "potion_small")
	Game.hp = 3
	var n0 := int(Game.bag.get("potion_small", 0))
	sl.hud.use_slot(0)
	_check("shortcut uses item", Game.hp > 3 and int(Game.bag.get("potion_small", 0)) == n0 - 1)
	Game.set_shortcut(0, "potion_small")
	_check("same slot again clears it", Game.shortcuts[0] == "")
	Game.set_shortcut(1, "ore_gold")
	_check("ores cannot be used", Game.use_item("ore_gold") == "CANNOT USE THIS")

	# bag search
	sl.bag.show_bag()
	sl.bag.tab = 0
	sl.bag.search.text = "POTION"
	sl.bag.search.text_changed.emit("POTION")
	var only_potions := true
	for id in sl.bag.items:
		if not (ItemDB.get_item(id).name as String).contains("POTION"):
			only_potions = false
	_check("bag search filters by name", only_potions and sl.bag.items.size() > 0)
	sl.bag.search.text_changed.emit("")
	sl.bag.close()

	# ponds and fishing, raised platforms: look through deeper floors for them
	var found_pond := false
	var found_dais := false
	var solid_dais := false
	for fl in [5, 8, 11]:
		Game.floor_num = fl
		Game.arrive_from = "above"
		tree.change_scene_to_file("res://scenes/main.tscn")
		await tree.create_timer(0.8).timeout
		var fx = tree.current_scene
		for e in tree.get_nodes_in_group("enemy"):
			e.set_physics_process(false)
		var ponds := tree.get_nodes_in_group("pond")
		if ponds.size() > 0 and not found_pond:
			found_pond = true
			var pd = ponds[0]
			fx.player.invuln = 99.0
			fx.player.global_position = pd.edge_point(pd.global_position) + Vector2(0, pd.size.y + 6)
			var fish_before := 0
			for id in Game.bag:
				if (id as String).begins_with("fish_"):
					fish_before += int(Game.bag[id])
			fx.try_interact(fx.player)
			_check("fishing starts at a pool", fx.player.state == "fishing")
			var fishing: Node = null
			for c in fx.get_children():
				if c.get_script() == preload("res://scripts/fishing.gd"):
					fishing = c
			if fishing:
				fishing.timer = 0.05
				await tree.create_timer(0.35).timeout
				_check("fish bites", fishing.state == "bite")
				fishing._catch()
				await tree.create_timer(1.0).timeout
				var fish_after := 0
				for id in Game.bag:
					if (id as String).begins_with("fish_"):
						fish_after += int(Game.bag[id])
				_check("fish caught", fish_after > fish_before)
		for n in fx.floor_decor.get_children():
			if n is Sprite2D and n.texture is AtlasTexture and (n.texture as AtlasTexture).atlas == SpriteLib.tex("res://assets/tiles/dais.png"):
				found_dais = true
				break
		for n in fx.floor_decor.get_children():
			if n is StaticBody2D and n.get_child_count() > 4:
				# walk the player straight into the rim: it must stop outside
				var cs: CollisionShape2D = n.get_child(0)
				var target: Vector2 = cs.position
				fx.player.global_position = target + Vector2(0, -40)
				await tree.physics_frame
				for k in 40:
					fx.player.velocity = Vector2(0, 90)
					fx.player.move_and_slide()
					await tree.physics_frame
				_check("floor %d: platform rim blocks walking" % fl, fx.player.global_position.y < target.y - 4)
				solid_dais = true
				break
		var stuck := 0
		for e in tree.get_nodes_in_group("enemy"):
			if not fx.gen.is_floor_v(fx.to_cell(e.global_position)):
				stuck += 1
		_check("floor %d: mobs on open floor" % fl, stuck == 0)
		_check("floor %d: exit on floor" % fl, fx.gen.is_floor_v(fx.to_cell(fx.exit_pos)))
	_check("some floor has a pool", found_pond)
	_check("some floor has a raised platform", found_dais)
	_check("platforms are solid", solid_dais)

	# a graded mob loses its aura and badge when it dies
	var em = tree.current_scene._spawn_mob(tree.current_scene.theme.mobs[0], "elite", tree.current_scene.player.global_position + Vector2(60, 0))
	await tree.process_frame
	em.take_hit(99999, em.global_position)
	await tree.process_frame
	_check("dead elite keeps no grade colour", (em.spr.material as ShaderMaterial).get_shader_parameter("outline").a == 0.0 and not em.has_node("GradeTag"))

	# all 20 themes generate a sound map: rooms, everything reachable, exit away from start
	for k in MobDB.THEMES.size():
		var th: Dictionary = MobDB.THEMES[k]
		for sd in [3, 77]:
			var fl: int = k * 3 + 1 + (int(sd) % 3)
			var g := DungeonGen.new()
			g.generate(fl, int(sd) * 1000 + fl, th.layout, th.pools and th.liquid != "")
			var floors := 0
			var liquid := 0
			for i in g.grid.size():
				floors += 1 if g.grid[i] == DungeonGen.FLOOR else 0
				liquid += 1 if g.grid[i] == DungeonGen.LIQUID else 0
			var ok: bool = g.rooms.size() >= 3 and g.dist.size() == floors and g.start_room != g.exit_room
			if th.layout == "islands":
				ok = ok and liquid > 200 and g.bridges.size() > 10
			_check("theme %s (%s) floor %d map ok" % [th.id, th.layout, fl], ok)

	# every theme has its own drops, and every item its own icon
	var seen := {}
	var unique := true
	var combos := {}
	for t in MobDB.THEMES:   # materials, trophy and key are unique per theme; ores and foods mix
		var ids: Array = [t.trophy, t.key]
		var combo: Array = t.nodes + t.foods
		combo.sort()
		if combos.has(str(combo)):
			unique = false
		combos[str(combo)] = true
		for k in t.loot:
			# forage (food) and monster parts marked shared go everywhere; theme materials are unique
			var it: Dictionary = ItemDB.get_item(t.loot[k][0])
			if not ids.has(t.loot[k][0]) and it.get("cat", "") != "food" and not it.get("shared", false):
				ids.append(t.loot[k][0])
		for id in ids:
			if seen.has(id) or not ItemDB.ITEMS.has(id):
				unique = false
			seen[id] = true
		_check("theme %s mobs all have loot" % t.id, t.mobs.all(func(m): return t.loot.has(m)))
	_check("theme drops never repeat", unique)
	unique = true
	var icons := {}
	for id in ItemDB.ITEMS:
		var ic: String = ItemDB.ITEMS[id].icon
		if icons.has(ic):
			unique = false
		icons[ic] = true
	_check("every item has its own icon", unique)
	Game.bag = {"gel_green": 2}
	Game.save()
	Game.load_save()
	_check("old items migrate", Game.bag.get("sewer_spawn", 0) == 2)

	# hazards: every trap kind spawns and does its job
	var hz = tree.current_scene
	var pl = hz.player
	Game.hp = Game.max_hp
	hz.poison_player(3.0)
	var hp_before := Game.hp
	await tree.create_timer(1.3).timeout
	_check("poison hurts over time", Game.hp < hp_before and Game.hp >= 1)
	Game.add_item("antidote")
	Game.use_item("antidote")
	_check("antidote cures poison", Game.poison == 0.0)
	Game.hp = Game.max_hp
	pl.invuln = 0.0
	var fg = Hazards.FireGrate.new()
	fg.setup(hz, 0.0)
	fg.position = pl.global_position + Vector2(0, 2)
	hz.floor_decor.add_child(fg)
	fg._t = 2.5
	await tree.create_timer(0.2).timeout
	_check("fire grate burns", Game.hp < Game.max_hp)
	fg.queue_free()
	Game.hp = Game.max_hp
	pl.invuln = 0.0
	var bd = Hazards.Boulder.new()
	bd.level = hz
	bd.dir = Vector2.RIGHT
	bd.position = pl.global_position + Vector2(-30, 0)
	hz.entities.add_child(bd)
	await tree.create_timer(0.5).timeout
	_check("boulder hits", Game.hp < Game.max_hp)
	Game.hp = Game.max_hp
	pl.invuln = 0.0
	var ar = Hazards.Arrow.new()
	ar.level = hz
	ar.position = pl.global_position + Vector2(0, -16)
	hz.entities.add_child(ar)
	await tree.create_timer(0.5).timeout
	_check("arrow hits", Game.hp < Game.max_hp)
	Game.hp = Game.max_hp
	var kinds := {}
	for t in hz.THEME_TRAPS.values():
		for k in t:
			kinds[k] = true
	_check("five hazard kinds in use", kinds.size() == 5)

	# balance: a level-4 hero on floor 3 survives several boss slams and needs
	# ~20+ hits for the boss; a normal monster takes 2-5 hits
	var keep_lv := Game.level
	var keep_floor := Game.floor_num
	Game.level = 4
	var bs = MobScript.new()
	bs.setup(MobDB.THEMES[0].boss, "boss", 3, tree.current_scene, tree.current_scene.player)
	var slams := float(Game.max_hp) / Game.reduce_damage(int(bs.atk * 1.3))
	var boss_hits := float(bs.max_hp) / Game.attack
	_check("floor 3 boss: hero survives 4+ slams (%.1f)" % slams, slams >= 4.0)
	_check("floor 3 boss: 15-35 hits to beat (%.0f)" % boss_hits, boss_hits >= 15.0 and boss_hits <= 35.0)
	var nm = MobScript.new()
	nm.setup("orc1", "normal", 3, tree.current_scene, tree.current_scene.player)
	_check("floor 3 orc: 2-5 hits (%.1f)" % (float(nm.max_hp) / Game.attack), float(nm.max_hp) / Game.attack >= 2.0 and float(nm.max_hp) / Game.attack <= 5.0)
	bs.free()
	nm.free()
	Game.level = keep_lv
	Game.floor_num = keep_floor

	# stats: permanent potion, timed elixir stacking to x2
	var str_base := Game.stat("str")
	Game.add_item("potion_might")
	Game.use_item("potion_might")
	_check("stat potion adds STR for good", Game.stat("str") == str_base + 1)
	var pts_before := Game.points
	Game.add_exp(Game.exp_needed())
	_check("level up gives 4 stat points", Game.points == pts_before + 4)
	var atk_before := Game.attack
	for i in 4:
		Game.spend_point("str")
	_check("spending STR raises ATK", Game.attack > atk_before and Game.points == pts_before)
	var vit_hp := Game.max_hp
	var vit_def := Game.defense
	Game.points += 3
	for i in 3:
		Game.spend_point("vit")
	_check("VIT raises max HP and DEF", Game.max_hp == vit_hp + 9 and Game.defense >= vit_def + 1)
	var hp_base := Game.max_hp
	Game.add_item("elixir_life", 3)
	Game.use_item("elixir_life")
	Game.use_item("elixir_life")
	_check("two elixirs: +20 HP for 10 min", Game.max_hp == hp_base + 20 and absf(Game.buffs.hp.time - 600.0) < 1.0)
	_check("third elixir refused", Game.use_item("elixir_life").begins_with("ALREADY") and Game.bag.get("elixir_life", 0) == 1)
	Game.tick_buffs(601.0)
	_check("elixir wears off", Game.max_hp == hp_base and Game.hp <= Game.max_hp)
	_check("defence cuts damage", Game.reduce_damage(100) < 100)

	# skills: books teach in order, slots fill, every skill does its job
	var sk = tree.current_scene
	Game.skills_known = []
	Game.skill_slots = ["", "", ""]
	Game.add_item("book_fire", 3)
	Game.use_item("book_fire")
	_check("first fire book teaches FIREBALL into slot 1", Game.skills_known == ["fireball"] and Game.skill_slots[0] == "fireball")
	Game.use_item("book_fire")
	_check("second copy teaches FLAME PILLAR", Game.skills_known.has("flame_pillar") and Game.skill_slots[1] == "flame_pillar")
	_check("third copy: nothing left to learn", Game.use_item("book_fire").begins_with("YOU KNOW") and Game.bag.get("book_fire", 0) == 1)
	_check("weak element hits harder", SkillDB.element_mult("fire", "wind") == 1.5 and SkillDB.element_mult("water", "fire") == 1.5 and SkillDB.element_mult("fire", "water") == 0.75 and SkillDB.element_mult("light", "dark") == 1.5)
	Game.skills_known = SkillDB.SKILLS.keys()
	var spl = sk.player
	var spl_home: Vector2 = spl.global_position
	var sk_order: Array = SkillDB.SKILLS.keys()
	sk_order.erase("wind_dash")
	sk_order.append("wind_dash")
	for sid in sk_order:
		Game.skill_slots = [sid, "", ""]
		sk.skills.cd.clear()
		for e in tree.get_nodes_in_group("enemy"):
			e.queue_free()
		await tree.process_frame
		spl.facing = "right"
		spl.global_position = spl_home
		spl.state = "move"
		Game.hp = Game.max_hp / 2
		Game.poison = 0.0
		spl.invuln = 5.0
		var tm = MobScript.new()
		tm.setup("slime1", "elite", Game.floor_num, sk, spl)
		tm.position = spl.global_position + Vector2(26, 0)
		tm.set_physics_process(false)
		sk.entities.add_child(tm)
		await tree.process_frame
		var hp_m: int = tm.hp
		var hp_p := Game.hp
		var pos_p: Vector2 = spl.global_position
		var ok_cast: bool = sk.skills.cast(0)
		await tree.create_timer(0.9).timeout
		var did := false
		var mob_hurt: bool = not is_instance_valid(tm) or tm.hp < hp_m
		match sid:
			"healing_rain":
				did = Game.hp > hp_p
			"earth_shield":
				did = spl.shield_t > 0.0
			"wind_dash":
				did = spl.global_position.distance_to(pos_p) > 30.0
			"holy_light", "soul_drain":
				did = mob_hurt and Game.hp > hp_p
			"frost_nova":
				did = mob_hurt and (not is_instance_valid(tm) or tm.slow_t > 0.0)
			_:
				did = mob_hurt
		_check("skill %s works" % sid, ok_cast and did and sk.skills.cd.has(sid))
		if is_instance_valid(tm):
			tm.queue_free()
	Game.skill_slots = ["", "", ""]
	spl.invuln = 0.0
	spl.global_position = spl_home
	await tree.create_timer(0.3).timeout

	# red dungeon: the key opens it, mobs are tougher, the guardian drops a Myth item,
	# leaving returns to the floor the key was used on
	for _w in 60:
		if not Game.curtain.busy:
			break
		await tree.create_timer(0.1).timeout
	await tree.create_timer(0.5).timeout
	var from_floor := Game.floor_num
	Game.add_item("key_red")
	var old_scene = tree.current_scene
	_check("red key enters", Game.enter_special("key_red") == "")
	for _w in 40:
		await tree.create_timer(0.1).timeout
		if tree.current_scene != old_scene and tree.current_scene != null and tree.get_nodes_in_group("enemy").size() > 0:
			break
	await tree.create_timer(0.3).timeout
	var sp = tree.current_scene
	_check("inside the red dungeon", Game.special == "red" and not Game.has_item("key_red"))
	var guardian = null
	for e in tree.get_nodes_in_group("enemy"):
		if e.has_meta("guardian"):
			guardian = e
	_check("red dungeon has a guardian", guardian != null)
	if guardian:
		guardian.take_hit(9999999, guardian.global_position)
		await tree.create_timer(0.4).timeout
		var myth := false
		for n in sp.entities.get_children():
			if n.get("item_id") != null and ItemDB.MYTH.has(n.item_id):
				myth = true
		_check("guardian drops a myth item", myth)
	sp._descend()
	await tree.create_timer(1.6).timeout
	_check("leaving returns to the floor", Game.special == "" and Game.floor_num == from_floor)

	# ---- phase 4: home base, cooking, brewing, smithing
	_check("floor 0 is home, never a boss floor", MobDB.theme(0).id == "home" and not MobDB.is_boss_floor(0))
	for _w in 40:
		if not Game.curtain.busy:
			break
		await tree.create_timer(0.1).timeout
	Game.go_home()
	var hs0 = tree.current_scene
	for _w in 50:
		await tree.create_timer(0.1).timeout
		if tree.current_scene != hs0 and tree.current_scene != null and tree.current_scene.get("home") == true and tree.current_scene.player != null:
			break
	await tree.create_timer(0.4).timeout
	var hm = tree.current_scene
	_check("go home reaches the house", Game.floor_num == 0 and hm.home)
	_check("no monsters at home", tree.get_nodes_in_group("enemy").is_empty())
	var skinds := {}
	for st in tree.get_nodes_in_group("station"):
		skinds[st.kind] = true
	_check("home has bed, wardrobe, kitchen, cauldron, anvil", skinds.has("bed") and skinds.has("wardrobe") and skinds.has("cook") and skinds.has("brew") and skinds.has("smith"))
	Game.hp = 1
	hm.use_station("bed")
	_check("bed heals fully", Game.hp == Game.max_hp)
	# cook a dish and eat it
	Game.add_item("mushroom", 2)
	Game.add_item("mushroom_brown", 1)
	var soup := CraftDB.recipe_for("dish_mushroom_soup")
	var vit0 := Game.stat("vit")
	_check("can cook mushroom soup", CraftDB.can_make(soup))
	CraftDB.make(soup)
	_check("cooking makes the dish and uses the ingredients", Game.has_item("dish_mushroom_soup") and not Game.has_item("mushroom_brown") and Game.bag.get("mushroom", 0) == 0)
	Game.use_item("dish_mushroom_soup")
	_check("eating sets a meal bonus", not Game.meal.is_empty() and Game.stat("vit") == vit0 + 2)
	Game.tick_buffs(16.0 * 60.0)
	_check("meal wears off", Game.meal.is_empty() and Game.stat("vit") == vit0)
	# brew
	Game.add_item("mushroom", 2)
	Game.add_item("lemon", 1)
	var sp0 := int(Game.bag.get("potion_small", 0))
	CraftDB.make(CraftDB.recipe_for("potion_small"))
	_check("brewing makes 2+ small potions", int(Game.bag.get("potion_small", 0)) >= sp0 + 2)
	_check("cannot brew without ingredients", CraftDB.make(CraftDB.recipe_for("potion_big")) == "NOT ENOUGH INGREDIENTS")
	# smith: forge, refine, element
	Game.weapon = {"tier": 0, "plus": 0, "element": ""}
	var atk0 := Game.attack
	Game.add_item("ore_iron", 5)
	Game.add_item("crypt_bone", 3)
	Game.gold += 20
	_check("forge iron sword", CraftDB.forge(1).begins_with("FORGED") and Game.weapon.tier == 1 and Game.attack == atk0 + 2)
	Game.add_item("ore_iron", 2)
	Game.gold += 10
	_check("refine to +1 (sure at low levels)", CraftDB.refine().begins_with("SUCCESS") and Game.weapon.plus == 1 and Game.attack == atk0 + 3)
	Game.bag["core_fire"] = 2
	_check("fire element forging", CraftDB.infuse("fire").begins_with("YOUR SWORD") and Game.weapon.element == "fire" and not Game.has_item("core_fire"))
	_check("cannot forge a worse sword", CraftDB.forge(1) != "" and Game.weapon.tier == 1)
	# save keeps sword and meal
	Game.add_item("dish_grilled_fish", 1)
	Game.use_item("dish_grilled_fish")
	Game.save()
	Game.weapon = {"tier": 0, "plus": 0, "element": ""}
	Game.meal = {}
	Game.load_save()
	_check("save keeps sword and meal", Game.weapon.tier == 1 and Game.weapon.plus == 1 and Game.weapon.element == "fire" and Game.meal.get("item", "") == "dish_grilled_fish")
	# the magic circle opens the floor choice; floor 1 + after each cleared boss + deepest
	Game.cleared[3] = true
	Game.deepest = maxi(Game.deepest, 5)
	var ch: Array[int] = hm.floor_ui.choices()
	_check("floor choices", ch.has(1) and ch.has(4) and ch.has(Game.deepest))
	hm.player.global_position = hm.exit_pos + Vector2(0, 40)
	await tree.create_timer(0.3).timeout
	hm.player.global_position = hm.exit_pos + Vector2(0, 2)
	await tree.create_timer(0.3).timeout
	_check("home circle opens the floor choice", hm.floor_ui.open)
	hm.floor_ui.sel = 0
	hm.floor_ui._go_down()
	for _w in 50:
		await tree.create_timer(0.1).timeout
		if tree.current_scene != hm and tree.current_scene != null and tree.current_scene.get("player") != null:
			break
	await tree.create_timer(0.4).timeout
	var f1 = tree.current_scene
	_check("circle takes you down to floor 1", Game.floor_num == 1 and f1 != hm)
	f1.player.invuln = 99.0
	f1.player.global_position = f1.entry_pos + Vector2(0, 40)
	await tree.create_timer(0.3).timeout
	f1.player.global_position = f1.entry_pos + Vector2(0, 2)
	for _w in 50:
		await tree.create_timer(0.1).timeout
		if tree.current_scene != f1 and tree.current_scene != null and tree.current_scene.get("player") != null:
			break
	await tree.create_timer(0.4).timeout
	_check("floor 1 arrival circle leads home", Game.floor_num == 0 and tree.current_scene.home)

	# ---- phase 5: town, quests, guild, shop, tavern
	_check("floor -1 is the town", MobDB.theme(-1).id == "town" and not MobDB.is_boss_floor(-1))
	for _w in 60:
		if not Game.curtain.busy:
			break
		await tree.create_timer(0.1).timeout
	await tree.create_timer(0.3).timeout
	var hm2 = tree.current_scene
	hm2.use_station("town")
	for _w in 50:
		await tree.create_timer(0.1).timeout
		if tree.current_scene != hm2 and tree.current_scene != null and tree.current_scene.get("town") == true and tree.current_scene.player != null:
			break
	await tree.create_timer(0.4).timeout
	var tw = tree.current_scene
	_check("front door leads to town", Game.floor_num == -1 and tw.town)
	_check("eight people in town", tree.get_nodes_in_group("npc").size() == 8)
	var tk := {}
	for st in tree.get_nodes_in_group("station"):
		tk[st.kind] = true
	_check("town doors: guild, grocer, tavern, home, board", tk.has("guild") and tk.has("shop") and tk.has("tavern") and tk.has("home_door") and tk.has("board"))
	_check("no monsters in town", tree.get_nodes_in_group("enemy").is_empty())
	# story
	Game.quests = []
	Game.story = 0
	var so := QuestDB.story_offer()
	_check("elder offers the first story quest", so.get("title", "") == "FIRST STEPS")
	_check("accept story quest", Game.accept_quest(so) == "" and QuestDB.story_offer().is_empty())
	Game.deepest = maxi(Game.deepest, 2)
	var g0 := Game.gold
	_check("story quest done and paid", QuestDB.is_done(Game.quests[0]) and Game.turn_in(so.key).ends_with("SMALL POTION") and Game.gold == g0 + 50 and Game.story == 1)
	# shop and selling
	Game.gold = 100
	var ps := int(Game.bag.get("potion_small", 0))
	Game.buy("potion_small")
	_check("grocer sells potions", Game.gold == 80 and int(Game.bag.get("potion_small", 0)) == ps + 1)
	_check("cannot buy without gold", Game.buy("pumpkin", 99) == "NOT ENOUGH GOLD")
	Game.bag.erase("crypt_bone")
	Game.add_item("crypt_bone", 5)
	_check("guild buys items", Game.sell("crypt_bone", 5) == 15 and Game.gold == 95 and not Game.has_item("crypt_bone"))
	# guild jobs and rank
	Game.board_day = 0
	Game.ensure_board()
	_check("guild board has jobs", Game.guild_board.size() >= 2)
	var kq := {"key": "test_kill", "src": "guild", "giver": "guild", "title": "TEST", "type": "kill", "n": 2, "min_floor": 1, "got": 0, "reward": {"gold": 10, "points": 70}}
	Game.accept_quest(kq)
	var fake = MobScript.new()
	var keep_fl5 := Game.floor_num
	Game.floor_num = 4
	Game.on_kill(fake)
	Game.on_kill(fake)
	Game.floor_num = keep_fl5
	fake.free()
	var gq := Game.gold
	var rank0 := Game.guild_rank
	_check("kills count for guild jobs", QuestDB.is_done(Game.quests[Game.quests.size() - 1]))
	Game.turn_in("test_kill")
	_check("guild points raise rank and pay the rank reward", Game.guild_points >= 70 and Game.guild_rank == rank0 + 1 and Game.gold == gq + 10 + 200)
	# locked recipe, learned from a tavern request
	var skewer := CraftDB.recipe_for("dish_chili_skewer")
	Game.recipes.erase("dish_chili_skewer")
	Game.add_item("fish_moss", 1)
	Game.add_item("chili", 6)
	_check("locked recipe cannot be cooked", CraftDB.make(skewer).begins_with("YOU DO NOT KNOW"))
	var req := {}
	for r in QuestDB.REQUESTS:
		if r.key == "r_chili":
			req = r.duplicate(true)
	req.src = "req"
	Game.accept_quest(req)
	_check("tavern request learned the recipe", Game.turn_in("r_chili").find("RECIPE") >= 0 and Game.recipes.has("dish_chili_skewer") and Game.requests_done.has("r_chili"))
	_check("now it cooks", CraftDB.make(skewer).begins_with("CHILI FISH SKEWER"))
	# the trader
	Game.barter_day = 0
	Game.ensure_board()
	var bo: Dictionary = Game.barter[0]
	var give_id: String = bo.give.keys()[0]
	var get_id: String = bo.get.keys()[0]
	Game.add_item(give_id, int(bo.give[give_id]))
	var had := int(Game.bag.get(get_id, 0))
	_check("trader deal", Game.do_barter(0) == "TRADED" and int(Game.bag.get(get_id, 0)) == had + 1 and Game.barter[0].done)
	var d0 := Game.day
	Game.new_day()
	Game.ensure_board()
	_check("sleeping brings a new day and new deals", Game.day == d0 + 1 and Game.board_day == Game.day and not Game.barter[0].done)
	# save keeps it all
	Game.save()
	var qs := Game.quests.size()
	var pts := Game.guild_points
	Game.quests = []
	Game.guild_points = 0
	Game.load_save()
	_check("save keeps quests, points, recipes", Game.quests.size() == qs and Game.guild_points == pts and Game.recipes.has("dish_chili_skewer"))
	# back home through your own door
	for _w in 60:
		if not Game.curtain.busy:
			break
		await tree.create_timer(0.1).timeout
	tw.use_station("home_door")
	for _w in 50:
		await tree.create_timer(0.1).timeout
		if tree.current_scene != tw and tree.current_scene != null and tree.current_scene.get("home") == true and tree.current_scene.player != null:
			break
	await tree.create_timer(0.4).timeout
	_check("your door leads home", Game.floor_num == 0 and tree.current_scene.home)

	# save code round trip (survives uninstall)
	Game.save()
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
