extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	assert("--ui-test" in OS.get_cmdline_user_args())
	change_scene_to_file("res://scenes/rings.tscn")
	await scene_changed
	var arena = current_scene
	var chest_total := 0
	var fruit_total := 0
	for seed_id in 100:
		arena.rng.seed = seed_id
		arena._layout()
		arena._restock()
		assert(arena.charms.is_empty())
		var loot = arena.charms.duplicate()
		loot.append_array(arena.chests)
		for fruit in get_nodes_in_group("food"):
			if not fruit.is_queued_for_deletion():
				loot.append(fruit.position)
		var count: int = loot.size()-arena.charms.size()-arena.chests.size()
		assert(count>=9 and count<=12 and arena.chests.size() in [2,3])
		chest_total += arena.chests.size()
		fruit_total += count
		for i in loot.size():
			assert(loot[i].distance_to(arena.keeper_pos)>130)
			for j in i:
				assert(loot[i].distance_to(loot[j])>130)
			for center in arena.spikes+arena.blades+arena.beams:
				assert(loot[i].distance_to(center)>80)
		var lane := 1
		for i in arena.safe_lanes.size():
			assert(absi(lane-arena.safe_lanes[i])<=1)
			lane = arena.safe_lanes[i]
			var safe: Vector2 = arena._point((i+1)*TAU/arena.SECTORS,lane)
			for center in arena.spikes+arena.blades+arena.beams:
				assert(safe.distance_to(center)>40)
			for center in arena.blades+arena.beams:
				assert(safe.distance_to(center)>75)
	print("100 layouts: ",fruit_total," fruit, ",chest_total," chests")
	arena.build.seen.thunder=true
	arena.build.seen.ford=true
	for tick in 5800:
		await physics_frame
		if arena.choosing:
			var choice=arena.get_child(-1)
			if choice.has_method("choose"): choice.choose(0)
			continue
		if arena.encounter:
			var event=arena.encounter
			if event.has_method("_take"):
				event.spin.kill()
				event._land()
				event._take()
			else:
				event.index=event.LINES.size()-1
				event._line()
				event._leave()
		if arena.intro:
			continue
		var section := maxi(0,int(arena.progress*arena.SECTORS/TAU-0.29))
		var goal: int = arena.safe_lanes[section] if section<arena.safe_lanes.size() else 1
		if arena.lane!=goal and arena.target==arena.lane:
			arena._shift(signi(goal-arena.lane))
		if not arena.player.is_alive:
			print("Died ",arena.cause," ",arena.progress," lane ",arena.lane," goal ",goal," section ",section," angles ",arena.safe_lanes)
		assert(arena.player.is_alive)
		if arena.player.count_circle>0:
			break
	print("angle ",arena.progress," paused ",paused," clock ",arena.clock)
	assert(arena.player.count_circle==1)
	assert(arena.build.xp>=30 or arena.build.level>1)
	print("PASS complete lap, collected ",arena.build.xp/10," fruit")
	quit()
