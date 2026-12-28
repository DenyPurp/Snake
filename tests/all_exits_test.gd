extends SceneTree
func _initialize(): run.call_deferred()

func run():
	change_scene_to_file("res://scenes/mire.tscn")
	await scene_changed
	var a=current_scene
	a.set_physics_process(false)
	a._entrance(a.INTRO_TIME)
	var m=a.Path
	var total=0
	var min_frames=1000
	var chains=0
	var failures=[]
	for seed_id in range(20):
		m.generate(seed_id if seed_id<19 else 3673071780)
		a.road_samples.clear()
		# Expected key relative to heading, independent of production routing.
		for pair in [[m.SOUTH,0,-1],[m.REEDS,0,1],[m.REEDS,1,-1],[m.NORTH,2,-1],[m.NORTH,3,-1],[m.ISLAND,0,-1],[m.ISLAND,1,1],[m.CUT,6,1],[m.CUT,7,-1]]:
			var fork=pair[0]
			if not m.is_fork(fork,pair[1]): continue
			var chain=fork==m.ISLAND and m.has_cut(pair[1])
			for mode in (3 if chain else 2):
				a.route=pair[1]
				a.progress=fork-0.01
				a._restock()
				a.travel_lane=1+pair[2]
				a.target=int(a.travel_lane)
				a.lane=a.target
				a.turn_lock=0
				a.player.position=a._point(a.progress,a.lane)
				var prior=chains
				var frames=0
				var took=false
				for tick in 420:
					a._tick(1.0/60)
					a._advance(1.0/60)
					if a.junction==fork and a.exit_ready:
						assert(a.available_exit()==pair[2])
						frames+=1
						if mode==0 or (mode==2 and a.slip_index<40): continue
						var expected=a.slip_route
						a._shift(pair[2])
						assert(a.exit_pressed)
						a._advance(1.0/60)
						assert(a.route==expected and a.connector)
						took=true
						if mode==1: break
					if mode==0 and frames and a.junction<0: break
					if mode==2 and took and not a.connector:
						if a.progress>m.CUT and a.junction<0: break
						a._shift(-pair[2])
						if a.exit_pressed:
							a._advance(1.0/60)
							assert(a.route>=12)
							chains+=1
							took=false
							break
				assert(frames>0)
				if mode==0: min_frames=mini(min_frames,frames)
				if mode==1:
					assert(took)
					total+=1
				if mode==2 and chains==prior: failures.append([seed_id,pair[1],a.turn_lock,a.lane])
			await process_frame
	print("STATS exits ",total," shortest window ",min_frames/60.0," chains ",chains," failures ",failures)
	assert(failures.is_empty())
	print("PASS all exits")
	quit()
