extends SceneTree
func _initialize(): run.call_deferred()
func shot(key):
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.godot/"+key+".png")
func run():
	ProjectSettings.set_setting("game/story_enabled",true)
	assert("--ui-test" in OS.get_cmdline_user_args())
	change_scene_to_file("res://scenes/mire.tscn")
	await scene_changed
	var a=current_scene
	a.set_physics_process(false)
	a._entrance(a.INTRO_TIME)
	assert(a.player.segments.size()==2)
	a._shift(1)
	for i in 20: a._physics_process(1.0/60)
	a._shift(-1)
	assert(a.lane==2 and a.target==2 and a.turn_lock>0)
	for i in 61: a._physics_process(1.0/60)
	a._shift(-1)
	assert(a.target==1)
	for i in 20: a._physics_process(1.0/60)
	a.actor="Жаба"
	a._interact()
	await shot("frog")
	a.encounter.finish(false)
	assert(a.chase==30)
	a.chase=0
	a._poison()
	a._poison()
	a._toxin_tick(100)
	assert(a.toxin==2)
	a._poison()
	for i in 3: a._toxin_tick(10)
	assert(a.player.segments.size()==2 and a.toxin==0 and a.player.is_alive)
	for j in 9:
		a._gain(a.build.needed())
		await process_frame
		await process_frame
		if a.build.level%5==0:
			assert(paused)
			a.get_children().filter(func(node): return node.has_method("choose"))[0].choose(0)
			await process_frame
		assert(not paused)
		if a.build.level==6:
			a.actor="Жаба"
			a._interact()
			a.encounter.finish(false)
			assert(a.chase==0)
	assert(a.gate and a.build.level==10 and a.player.segments.size()==11 and a.chests.is_empty())
	a._poison()
	a._poison()
	a._poison()
	a._toxin_tick(10)
	assert(a.player.segments.size()==10 and a.toxin==2 and a.poison_time>0)
	a.flood_in=3.0
	a._events(0.1)
	assert(a.flooded!=1)
	a.flooded=0
	a.flood_in=-1
	a.actor="Трон"
	a._interact()
	var maze=a.encounter
	assert(maze.wet)
	maze.set_process(false)
	for tick in 108: maze._process(1.0/60)
	await shot("under")
	for i in 1400:
		if maze.ended: break
		maze._process(1.0/60)
	assert(maze.depth==4)
	if a.encounter:
		a.encounter.queue_free()
		a.finish_encounter()
	a.build.items["salt"]=2
	a.actor="Проводник"
	a._interact()
	a.encounter.finish(true)
	for i in 260: a._physics_process(1.0/60)
	a.get_node("Camera2D").reset_physics_interpolation()
	a.get_node("Camera2D").force_update_scroll()
	for i in 4: await physics_frame
	await shot("whirl")
	for i in 42:
		a._physics_process(1.0/60)
		if a.returning: break
	assert(a.returning and paused and current_scene==a)
	await shot("complete")
	a._leave_swamp("res://scenes/mire.tscn")
	await scene_changed
	assert(not paused and current_scene.build.level==1)
	print("PASS swamp, whirl, victory, restart")
	quit()
