extends SceneTree
func _initialize():
	run.call_deferred()
func run():
	assert("--ui-test" in OS.get_cmdline_user_args())
	change_scene_to_file("res://scenes/mire.tscn")
	await scene_changed
	var arena = current_scene
	arena._entrance(arena.INTRO_TIME)
	arena.grace = 0
	for i in 180:
		await physics_frame
		if i in [8,78,155]:
			await RenderingServer.frame_post_draw
			var frame = root.get_texture().get_image()
			var known = preload("res://scripts/palette.gd").SWATCHES.split(" ")
			for y in range(0,frame.get_height(),5):
				for x in range(0,frame.get_width(),5):
					assert(frame.get_pixel(x,y).to_html(false) in known)
			frame.save_png("res://.godot/mire%d.png"%i)
	assert(arena.player.is_alive)
	print("PASS mire")
	quit()
