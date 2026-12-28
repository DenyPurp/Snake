extends SceneTree
func _initialize(): run.call_deferred()
func run():
	ProjectSettings.set_setting("game/story_enabled",true)
	assert("--ui-test" in OS.get_cmdline_user_args())
	change_scene_to_file("res://scenes/mire.tscn")
	await scene_changed
	var a=current_scene
	a.set_physics_process(false)
	a.gate=true
	var lost=0
	for wet in [false,true]:
		for mask in 16:
			a.flood_in=-10 if wet else 120
			a.actor="Трон"
			a._interact()
			var tree=a.encounter
			tree.set_process(false)
			a.hint_time=0
			for i in 1500:
				if tree.ended: break
				if tree.x<5 and tree.depth<4:
					var direction=(mask>>(3-tree.depth))&1
					var e=InputEventKey.new()
					e.keycode=KEY_RIGHT if direction else KEY_LEFT
					e.pressed=true
					tree._input(e)
				tree._process(1.0/60)
			assert(tree.ended)
			if a.hint_time>0:
				assert(wet)
				lost+=1
			else:
				assert(tree.path==mask and tree.depth==4)
			if a.encounter:
				a.encounter.queue_free()
				a.finish_encounter()
			a.build.xp=0
			await process_frame
	assert(lost>0 and lost<16)
	print("PASS 16 dry routes + 16 flood routes, timeouts ",lost)
	quit()
