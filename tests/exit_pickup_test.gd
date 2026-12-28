extends SceneTree
func _initialize(): run.call_deferred()
func run():
	change_scene_to_file("res://scenes/mire.tscn")
	await scene_changed
	var a=current_scene
	a.set_physics_process(false)
	a._entrance(a.INTRO_TIME)
	a.Path.generate(17)
	for trial in 20:
		a.build.level=1
		a.build.xp=0
		a.route=0
		a._restock()
		await process_frame
		var fruits=a.fruit_spots.keys()
		fruits.shuffle()
		for i in 8: fruits[i]._on_body_entered(a.player)
		await process_frame
		await process_frame
		a.progress=a.Path.SOUTH-0.035
		a.lane=1
		a.travel_lane=1
		a.target=1
		a.turn_lock=0
		a.player.position=a._point(a.progress,1)
		print("STATS exit ",trial)
		var press=InputEventKey.new()
		press.physical_keycode=KEY_A
		press.keycode=KEY_A
		press.pressed=true
		root.push_input(press)
		press.pressed=false
		root.push_input(press)
		for tick in 44:
			a._tick(1.0/60)
			a._advance(1.0/60)
		assert(a.lane==0 and a.exit_ready and a.turn_lock>0 and not a.exit_pressed)
		press.pressed=true
		root.push_input(press)
		press.pressed=false
		root.push_input(press)
		assert(not a.exit_pressed)
		for tick in 10:
			a._tick(1.0/60)
			a._advance(1.0/60)
		assert(a.turn_lock==0 and a.exit_ready and not a.exit_pressed)
		press.pressed=true
		root.push_input(press)
		press.pressed=false
		root.push_input(press)
		assert(a.exit_pressed)
		a._advance(1.0/60)
		assert(a.connector!=null)
		for frame in 100:
			a._tick(1.0/60)
			a._advance(1.0/60)
			if frame%25==0:
				a.ink.queue_redraw()
				await process_frame
		assert(not a.connector and a.route==1)
	print("PASS exits after pickup")
	quit()
