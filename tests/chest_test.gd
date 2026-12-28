extends SceneTree

func _initialize():
	run.call_deferred()

func shot(key: String):
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/"+key+".png")

func run():
	assert("--ui-test" in OS.get_cmdline_user_args())
	var profile = preload("res://scripts/progression.gd").new()
	profile.fruits=0
	profile.seen={"step":true}
	profile.base="step"
	profile.save()
	change_scene_to_file("res://scenes/ui/main_menu.tscn")
	await scene_changed
	var menu=current_scene
	menu._settings()
	await process_frame
	await shot("settings")
	menu._codex(1)
	await process_frame
	await shot("codex")
	menu._close()
	menu.buttons.get_child(0).pressed.emit()
	await scene_changed
	var arena=current_scene
	var b=arena.build
	assert(b.skills.keys()==["step"] and b.items.is_empty())
	arena._entrance(arena.INTRO_TIME)
	arena.set_physics_process(false)
	assert(not b.available("salt"))
	for i in 7: arena.player.grow()
	await process_frame
	assert(not arena.gate and b.available("salt") and b.level==2 and arena.player.segments.size()==3)
	for id in ["ward","blood","magnet","faith","speed"]:
		assert(b.equip(id))
	assert(not b.equip("bounty","step"))
	arena._gain(110)
	await process_frame
	await process_frame
	var choice=arena.get_children().filter(func(node): return node.has_method("choose"))[0]
	assert(paused and choice.options.size()==3)
	await shot("levelup")
	choice.choose(0)
	if not choice.resolved:
		# Preserve blood and ward for the explicit replacement and damage checks below.
		choice.choose(4)
	assert(not paused and b.skills.size()==6 and b.rank("step")==1)
	assert(b.equip("bounty","blood"))
	arena.turn_lock=0.5
	arena.cast("bounty")
	assert(b.luck()==5 and arena.turn_lock==0.5)
	for id in b.ITEMS:
		for i in 4: arena._award(id)
		assert(b.count(id)==3)
	assert(b.reward()=="")
	arena.cast("ward")
	arena.hit_index=-1
	arena._hurt("test")
	assert(not arena.crown and arena.charges==3)
	arena.relic_bar.queue_redraw()
	await process_frame
	await shot("equipped")
	arena.relic_bar._toggle()
	await process_frame
	await shot("loadout")
	arena.relic_bar._toggle()
	var fresh=preload("res://scripts/progression.gd").new()
	assert(fresh.items.is_empty() and fresh.skills.size()==1 and fresh.seen.has("bounty"))
	print("PASS menu, settings, codex, cooldown, skill swap, item limits, shield, reset")
	quit()
