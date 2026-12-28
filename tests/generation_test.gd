extends SceneTree
const Map=preload("res://scripts/marsh_map.gd")

func _initialize(): run.call_deferred()

func run():
	var m=Map.new()
	var last=-1
	var start=Time.get_ticks_usec()
	for i in 1000:
		m.start()
		assert(m.mask!=last)
		last=m.mask
	print("STATS 1000 map selections in us ",Time.get_ticks_usec()-start)
	change_scene_to_file("res://scenes/mire.tscn")
	await scene_changed
	var a=current_scene
	a.set_physics_process(false)
	a._entrance(a.INTRO_TIME)
	for i in Map.MASKS.size():
		a.Path.generate(i)
		m.generate(i)
		a.route=0
		a._restock()
		assert(a.Path.point(3.43,2,2)==m.point(3.43,2,2))
		var routes={}
		for choices in 32:
			a.route=0
			for fork in [Map.SOUTH,Map.REEDS,Map.NORTH,Map.ISLAND,Map.CUT]:
				if fork==Map.CUT and not m.is_fork(fork,a.route): continue
				if fork==Map.NORTH and not Map.ROUTES[a.route][1]: continue
				if m.is_fork(fork,a.route):
					var main=a._middle_right(fork)
					for lane in 3:
						a.target=lane
						assert(a._right(fork)==main)
				a.target=2 if choices & (1<<[Map.SOUTH,Map.REEDS,Map.NORTH,Map.ISLAND,Map.CUT].find(fork)) else 0
				var take=m.is_fork(fork,a.route) and a.target==a._exit_lane(fork)
				var next=a._next_route(fork,not a._middle_right(fork) if take else a._middle_right(fork))
				for lane in 3:
					assert(m.point(fork,lane,a.route).distance_to(m.point(fork,lane,next))<1.0)
				a.route=next
			routes[a.route]=true
		for r in Map.ROUTES.size():
			var valid=(Map.ROUTES[r][1] or m.is_fork(Map.REEDS,r)) and (r<Map.BANKS or m.is_fork(Map.ISLAND,r))
			if r>=2*Map.BANKS: valid=valid and m.has_cut(r)
			assert(routes.has(r)==valid)
		if i in [5,6,9,10] and DisplayServer.get_name()!="headless":
			a.Path.configure(a.get_node("TempleFloor"))
			a.get_node("TempleFloor").material.set_shader_parameter("mist",0.0)
			a.ink.hide()
			a.player.hide()
			a.relic_bar.hide()
			var camera=a.get_node("Camera2D")
			camera.zoom=Vector2.ONE*0.076
			camera.position=Vector2.ZERO
			camera.reset_physics_interpolation()
			camera.force_update_scroll()
			for j in 4: await physics_frame
			await RenderingServer.frame_post_draw
			var im=root.get_texture().get_image()
			var size=im.get_height()
			im.get_region(Rect2i((im.get_width()-size)/2,0,size,size)).save_png("res://.godot/map%d.png"%i)
	var prior=a.Path.mask
	for iteration in 4:
		change_scene_to_file("res://scenes/mire.tscn")
		await scene_changed
		a=current_scene
		if iteration>0: assert(prior!=a.Path.mask)
		prior=a.Path.mask
		var pause=preload("res://scenes/ui/pause_menu.tscn").instantiate()
		a.add_child(pause)
		assert(paused)
		pause._resume()
	print("PASS map selection, all 19 layouts, reachability, continuous junctions, restock")
	quit()
