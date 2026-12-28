extends SceneTree

func _initialize(): run.call_deferred()

func run():
	assert("--ui-test" in OS.get_cmdline_user_args())
	change_scene_to_file("res://scenes/mire.tscn")
	await scene_changed
	var a=current_scene
	a.set_physics_process(false)
	a._entrance(a.INTRO_TIME)
	assert(not a.build.story and not a.wisp and a._notes().is_empty())
	assert(a.build.available("blood") and a.build.available("bounty"))
	for mark in [a.HUT,a.THRONE,a.GUIDE,a.spider,a.WISP,1.37]:
		for i in 3:
			a.lane=i
			a.target=i
			a.player.position=a._point(mark,i)
			a._refresh_target()
			assert(a.actor in ["","Сундук"])
	a.build.level=1
	a._check_gate()
	assert(not a.gate and not a.chests.is_empty() and is_inf(a.flood_in))
	var xp=a.build.xp
	a._collect()
	assert(a.build.xp==xp+10)
	var p=a.chests[0]
	a.player.position=p
	a.lane=int(a.chest_spots[p].y)
	a.target=a.lane
	a._refresh_target()
	assert(a.actor=="Сундук")
	a._interact()
	assert(paused and a.encounter!=null)
	a.encounter.queue_free()
	a.finish_encounter("shield")
	assert(a.charges>0)
	a.active_seconds=0
	a.route=0
	a.progress=0
	a.player.count_circle=99
	assert(a._danger_scale()==0)
	a.build.items.shield=1
	a.charges=0
	a.shield_timer=59.99
	a._advance(0.02)
	assert(a.charges==1)
	for stage in 7:
		a.active_seconds=stage*100.0
		a.build.level=1+stage
		var total=0
		for r in 12:
			a.route=r
			a.threats.clear()
			a._populate(0,a.Path.SOUTH)
			a._populate(a.Path.SOUTH,a.Path.REEDS)
			a._populate(a.Path.REEDS,a.Path.NORTH)
			a._populate(a.Path.NORTH,a.Path.ISLAND)
			var rows={}
			for h in a.threats:
				if not rows.has(h.a): rows[h.a]=[]
				rows[h.a].append(h.lane)
				assert(rows[h.a].size()<3)
				assert(1 not in rows[h.a] or rows[h.a].size()==1)
			total+=a.threats.size()
		print("STATS ",stage*100," seconds threats ",total)
	assert(a.run_time()=="10:00")
	a.threats.clear()
	a.player.add_segment()
	a.player.segments.back().position=a._point(1.0,1)
	a._add_threat(1.0,1,"jaw")
	assert(a._body_hit()=="Болотная пасть" and a.hit_index>=0)
	print("PASS time, shield, safe lanes, tail, chest")
	quit()
