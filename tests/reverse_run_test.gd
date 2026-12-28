extends SceneTree
func _initialize(): run.call_deferred()
func run():
	change_scene_to_file("res://scenes/mire.tscn")
	await scene_changed
	var a=current_scene
	a.set_physics_process(false)
	a._entrance(a.INTRO_TIME)
	for seed_id in [17,3958737829,5]:
		var m=a.Path
		m.generate(seed_id)
		m.backward=false
		a.road_samples.clear()
		a.route=0
		a._restock()
		a.progress=TAU-0.4
		a.turn_lock=0
		a.lane=1
		a.travel_lane=1
		a.target=1
		a.player.position=a._point(a.progress,1)
		var laps=a.player.count_circle
		var reached=false
		var back=false
		var switched=false
		for i in 12000:
			if not back and a.return_arm>=0:
				a.lane=a.return_dir+1
				a.travel_lane=a.lane
				a.target=a.lane
				a.player.position=a._point(a.progress,a.lane)
				a._shift(a.return_dir)
				back=true
			if reached and not switched and a.return_arm>=0 and a.turn_lock<=0:
				a._shift(a.return_dir)
				switched=a.exit_pressed
			var p=a.player.position
			a.threats.clear()
			a._tick(1.0/60)
			a._advance(1.0/60)
			assert(a.player.position.distance_to(p)<10,str("jump ",a.progress))
			if m.backward and a.player.count_circle>laps: reached=true
			if switched and not a.connector and not m.backward: break
		assert(reached and switched and not m.backward,str("failed ",seed_id," ",a.progress))
		await process_frame
	print("PASS complete reverse circuits and forward re-entry")
	quit()
