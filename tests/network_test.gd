extends SceneTree
func _initialize(): run.call_deferred()
func shot(a,name):
	if DisplayServer.get_name()=="headless": return
	a.ink.queue_redraw()
	a.relic_bar.queue_redraw()
	a.get_node("Camera2D").reset_physics_interpolation()
	a.get_node("Camera2D").force_update_scroll()
	for i in 4: await physics_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.godot/"+name+".png")
func run():
	assert("--ui-test" in OS.get_cmdline_user_args())
	change_scene_to_file("res://scenes/mire.tscn")
	await scene_changed
	var a=current_scene
	a.set_physics_process(false)
	if "--junctions" in OS.get_cmdline_user_args():
		for i in 252:
			a._entrance(1.0/60)
			if i in [68,152,214]: await shot(a,"swim"+str(i))
		assert(not a.intro and a.player.position.distance_to(a._point(0,1))<0.1)
	else: a._entrance(a.INTRO_TIME)
	var atlas=load("res://sprites/mire.png").get_image()
	var crops=[a.Path.Base.center(a.Path.SOUTH)+Vector2.UP*112,a.Path.Base.center(a.Path.REEDS)+Vector2.UP*106,a.Path.Base.center(a.Path.JOIN)+Vector2.UP*115,a.Path.Base.center(a.Path.NORTH,2)+Vector2.UP*123,a.Path.Base.center(0)+Vector2.DOWN*140]
	for i in crops.size():
		var crop=atlas.get_region(Rect2i(Vector2i(crops[i])+Vector2i(1778,1838),Vector2i(540,420)))
		crop.save_png("res://.godot/fork%d.png"%i)
	atlas.resize(900,900,Image.INTERPOLATE_LANCZOS)
	atlas.save_png("res://.godot/swamp_atlas.png")
	if "--junctions" in OS.get_cmdline_user_args():
		for pair in [[a.Path.SOUTH,0],[a.Path.REEDS,0],[a.Path.NORTH,2],[a.Path.ISLAND,0],[a.Path.CUT,6]]:
			a.progress=pair[0]-0.025
			a.route=pair[1]
			a.player.position=a._point(a.progress,1)
			a.player.rotation=a.Path.tangent(a.progress,a.route).angle()
			a._follow()
			assert(is_equal_approx(a._view_zoom(),1.4))
			a._events(0.01)
			await shot(a,"junction_"+str(pair[0]))
		quit()
		return
	var camera_low=INF
	var camera_high=0.0
	var low=INF
	var high=0.0
	for route in a.Path.ROUTES.size():
		var plan=a.Path.ROUTES[route]
		if not plan[1] and not a.Path.is_fork(a.Path.REEDS,route): continue
		if route>=a.Path.BANKS and not a.Path.is_fork(a.Path.ISLAND,route): continue
		if route>=2*a.Path.BANKS and not a.Path.has_cut(route): continue
		for sample in 2048:
			var angle=sample*TAU/2048
			var axis=a.Path.tangent(angle,route).normalized()
			for road in 3:
				var p=a.Path.point(angle,road,route)
				assert(absf(p.x)<2450 and absf(p.y)<2450)
				var step=a.Path.point(angle+0.001,road,route)-p
				assert(step.dot(axis)>0,str("lane folds back ",route," ",angle," ",road))
		a.progress=0
		a.route=0
		a.target=1
		a.lane=1
		a.travel_lane=1
		a.turn_lock=0
		a._restock()
		a.threats.clear()
		a.flood_in=300
		a.player.position=a._point(0,1)
		a._follow()
		var laps=a.player.count_circle
		var stage=0
		var ticks=0
		while a.player.count_circle==laps:
			var fork=a._upcoming()
			if a.junction>=0: fork=a.junction
			if fork>0 and fork-a.progress<0.41:
				var dir=plan[0]
				if fork==a.Path.REEDS and plan[1]: dir=-dir
				if fork==a.Path.NORTH: dir=plan[2]
				if fork==a.Path.ISLAND: dir=-plan[2] if route>=a.Path.BANKS else plan[2]
				if fork==a.Path.CUT: dir=plan[2] if route>=2*a.Path.BANKS else -plan[2]
				# Enter late enough to land on the inside lane for the immediate cut.
				var align_cut=route>=2*a.Path.BANKS and a.junction==a.Path.ISLAND and a.slip_index<40
				if a.lane!=dir+1 or (not align_cut and a.junction>=0 and a.lane==a._exit_lane(fork)): a._shift(dir)
			var cam=a.get_node('Camera2D').position
			var before=a.player.position
			var steady=a.target==a.lane
			a._tick(1.0/60)
			a._advance(1.0/60)
			assert(a.player.position.distance_to(before)<9,str(route," step ",a.progress," ",before.distance_to(a.player.position)))
			var pos=a.get_node('Camera2D').position
			var rate=cam.distance_to(pos)*60/a.pace
			camera_low=minf(camera_low,rate)
			camera_high=maxf(camera_high,rate)
			assert(pos.distance_to(a.player.position)<110)
			if steady:
				var v=before.distance_to(a.player.position)*60/a.pace
				low=minf(low,v)
				high=maxf(high,v)
			ticks+=1
			assert(ticks<8500)
			if route==6 and stage==0 and a.progress>4.12:
				await shot(a,"island")
				stage+=1
			if route==1 and stage==0 and a.progress>0.67:
				assert(is_equal_approx(a.get_node("Camera2D").zoom.x,1.4))
				await shot(a,"fork_close")
				stage+=1
			if route==0 and stage<3 and a.progress>[0.53,0.72,1.67][stage]:
				assert(is_equal_approx(a.get_node("Camera2D").zoom.x,1.4))
				await shot(a,"network"+str(stage))
				stage+=1
		assert(a.route==route,str("expected ",route," got ",a.route))
		await process_frame
	print("STATS camera ratio ",camera_low," to ",camera_high)
	assert(camera_low>0.999 and camera_high<1.026)
	print("STATS speed ratio ",low," to ",high)
	assert(low>0.99 and high<1.01)
	# Pickups on previous runs may have grown the snake.
	while a.player.segments.size()>2: a.player.segments.pop_back().queue_free()
	for size in [2,6,10]:
		while a.player.segments.size()<size: a.player.add_segment()
		var expected=lerpf(1.4,0.68,(size-2)/8.0)
		for mark in [a.Path.SOUTH,a.Path.REEDS,a.Path.NORTH,a.Path.ISLAND,a.Path.CUT]:
			for offset in [-0.2,0.0,0.15]:
				a.progress=mark+offset
				a._tick(4.0)
				a._follow()
				assert(is_equal_approx(a.get_node("Camera2D").zoom.x,expected))
	var camera=a.get_node("Camera2D")
	camera.position=a.player.position
	for heading in [Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT]:
		for i in 90: a._frame_vertical(heading,1.0/60)
		assert(absf(camera.offset.y-heading.y*34)<0.2)
		assert(camera.offset.x==0)
	print("PASS vertical framing and horizontal reset")
	print("PASS size-only camera before, at and after forks")
	print("PASS available swamp routes, continuous lane travel, merges and restock")
	quit()
