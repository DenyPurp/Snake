extends SceneTree
func _initialize(): run.call_deferred()
func run():
	change_scene_to_file("res://scenes/mire.tscn")
	await scene_changed
	var a=current_scene
	a.set_physics_process(false)
	a._entrance(a.INTRO_TIME)
	var m=a.Path
	var moves=0
	var short=INF
	for level in 15:
		a.build.level=level+1
		assert(a._travel_speed()==mini(164,128+level*4))
	a.build.level=1
	for seed_id in range(20):
		m.generate(seed_id if seed_id<19 else 3958737829)
		a.road_samples.clear()
		for back in [false,true]:
			var forks=[[0.0,0],[m.BACK_DELTA,0],[m.BACK_DELTA,1],[m.BACK_RETURN,0],[m.BACK_RETURN,1],[m.BACK_JOIN,0],[m.BACK_JOIN,1],[m.BACK_HUB,2]] if back else [[m.SOUTH,0],[m.REEDS,0],[m.REEDS,1],[m.NORTH,2],[m.ISLAND,0],[m.ISLAND,1],[m.CUT,6],[m.CUT,7]]
			for entry in forks:
				var fork=entry[0]
				var pair=m.arms(fork,entry[1],back)
				if pair.is_empty(): continue
				for arm in 3:
					m.backward=back if arm==2 else not back
					a.route=entry[1] if arm==2 else pair[arm]
					a.turn_lock=0
					a.connector=null
					a.junction=-1
					a.return_arm=-1
					a.exit_pressed=false
					a.threats.clear()
					var valid=[]
					if arm==2:
						a.progress=fork
						a._open_exit(fork)
						for i in 420:
							a.progress=fork+i*0.001
							a._check_exit()
							if a.junction<0: break
							if a.exit_ready: valid.append(a.progress)
					else:
						for i in range(400,0,-2):
							a.progress=TAU-fork-i*0.001
							a._scan_merge()
							if a.return_arm>=0 and a.return_node==fork: valid.append(a.progress)
					assert(valid.size()>1,str("missing ",entry," ",arm," ",seed_id))
					short=minf(short,m.center(valid.front(),a.route).distance_to(m.center(valid.back(),a.route))/a._travel_speed())
					a.progress=valid[valid.size()/2]
					if arm==2:
						a._open_exit(fork)
						a._check_exit()
						a.lane=a._exit_lane(fork)
					else:
						a._scan_merge()
						a.lane=1+a.return_dir
					a.target=a.lane
					a.travel_lane=a.lane
					a.player.position=a._point(a.progress,a.lane)
					assert(a.available_exit()!=0)
					var dir=a.available_exit()
					var expected=pair[1-arm] if arm!=2 else pair[1]
					a.turn_lock=0.1
					a._shift(dir)
					assert(not a.exit_pressed)
					a.turn_lock=0
					a._shift(dir)
					assert(a.exit_pressed)
					a._advance(0.016)
					assert(m.backward==back and m.center(a.progress,a.route).distance_to(m.center(a.progress,expected))<0.1,str("wrong arm ",entry," ",arm))
					assert(a.connector)
					assert((a._point(a.progress,2)-a._point(a.progress,0)).dot(-m.tangent(a.progress,a.route).orthogonal())>0)
					if seed_id==17 or seed_id==19:
						for j in 240:
							var p=a.player.position
							a._tick(1.0/60)
							a._advance(1.0/60)
							assert(a.player.position.distance_to(p)<3)
							if not a.connector: break
						assert(not a.connector)
					moves+=1
					a._restock()
				await process_frame
	print("PASS directional approaches ",moves," shortest window ",short)
	quit()
