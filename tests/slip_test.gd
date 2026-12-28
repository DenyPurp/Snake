extends SceneTree
func _initialize(): run.call_deferred()

func run():
	change_scene_to_file("res://scenes/mire.tscn")
	await scene_changed
	var a=current_scene
	a.set_physics_process(false)
	a._entrance(a.INTRO_TIME)
	a.Path.generate(17)
	var m=a.Path
	var chosen={}
	for pair in [[m.SOUTH,0],[m.REEDS,0],[m.REEDS,1],[m.NORTH,2],[m.NORTH,3],[m.ISLAND,0],[m.ISLAND,1],[m.CUT,6],[m.CUT,7]]:
		var fork=pair[0]
		var width=0
		for mode in 4:
			a.route=pair[1]
			a.progress=fork
			a.turn_lock=0
			a.connector=null
			a.lane=a._exit_lane(fork)
			a.target=a.lane
			a.travel_lane=a.lane
			var dir=a.lane-1
			a._shift(dir)
			assert(a.junction<0)
			a._open_exit(fork)
			var main=a.route
			var side=a.slip_route
			var ticks=0
			while a.junction>=0:
				a.player.position=a._point(a.progress,a.lane)
				a._check_exit()
				if a.junction<0: break
				if a.exit_ready:
					ticks+=1
					if mode==1 or (mode==2 and ticks==width) or (mode==3 and ticks==int(width/2)):
						var nearest=-1
						var best=INF
						for r in 3:
							for t in a.slip_samples:
								var dist=a.player.position.distance_to(m.point(t,r,side))
								if dist<best:
									best=dist
									nearest=r
						a.turn_lock=0.98
						a._shift(dir)
						assert(not a.exit_pressed)
						a.turn_lock=0
						a._shift(dir)
						assert(a.exit_pressed)
						a._advance(1.0/60)
						assert(a.connector and a.route==side)
						assert(a.lane==nearest and a.target==nearest)
						chosen[a.lane]=true
						break
				a.progress+=0.001
				assert(a.progress<fork+0.65)
			if mode==0:
				assert(ticks>0 and a.route==main)
				width=ticks
				a._shift(dir)
				assert(not a.connector and not a.exit_pressed)
			else: assert(a.route==side)
	print("STATS lane choices ",chosen)
	assert(chosen.size()==3)
	print("PASS 9 junctions early, straight, first and last valid input, late")
	quit()
