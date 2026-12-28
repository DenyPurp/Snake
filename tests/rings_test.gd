extends SceneTree
func _initialize(): run.call_deferred()

func run():
	assert("--ui-test" in OS.get_cmdline_user_args())
	change_scene_to_file("res://scenes/mire.tscn")
	await scene_changed
	var arena=current_scene
	var snake=arena.player
	arena.set_physics_process(false)
	for i in 254: arena._physics_process(1.0/60)
	assert(not arena.intro and snake.segments.size()==2)
	for lap in 7:
		snake.count_circle=lap
		for j in 15:
			arena._layout()
			for h in arena.threats:
				for other in arena.threats:
					if h.a==other.a: continue
					assert(arena._point(h.a,1).distance_to(arena._point(other.a,1))>=324)
	arena.threats.clear()
	arena._shift(1)
	for i in 30: arena._physics_process(1.0/60)
	assert(arena.lane==2)
	arena._shift(-1)
	assert(arena.target==2)
	arena._award("shield")
	arena._award("shield")
	arena.hit_index=-1
	arena._hurt("test")
	assert(snake.is_alive and arena.shield and arena.charges==1)
	arena._hurt("test")
	assert(snake.is_alive and not arena.shield)
	snake.add_segment()
	await process_frame
	arena.hit_index=1
	arena._hurt("test")
	assert(snake.is_alive and snake.segments.size()==2)
	arena.progress=TAU-0.0001
	arena._advance(1.0/60)
	assert(arena.charges==2)
	arena.flood_in=0.005
	arena.flooded=2
	arena._events(0.01)
	assert(not snake.is_alive and arena.cause=="Затопление")
	print("PASS 105 layouts, protection, segment loss, lethal flood")
	quit()
