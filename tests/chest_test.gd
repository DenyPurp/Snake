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
	assert(arena.gate and b.available("salt"))
	arena.cast("step")
	assert(arena.turn_rate()>1 and b.cooldown.step>0)
	arena._tick(5.0)
	assert(not arena.effect("step"))
	for id in ["ward","clock","magnet","faith","speed"]:
		assert(b.equip(id))
	assert(not b.equip("ember","step"))
	arena._gain(50)
	await process_frame
	await process_frame
	var choice=arena.get_child(-1)
	assert(paused and choice.options.has("ember"))
	await shot("levelup")
	choice.choose(choice.options.find("ember"))
	choice.choose(1)
	assert(not paused and b.skills.size()==6 and b.rank("ember"))
	arena.progress=8.45*TAU/arena.SECTORS
	arena.cast("ember")
	assert(arena.shortcut)
	for i in 540: arena._advance(1.0/60)
	assert(not arena.shortcut)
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
	arena._next_location()
	await scene_changed
	await process_frame
	assert(current_scene.temple and current_scene.outer()==3)
	assert(current_scene.player.segments.size()==10 and current_scene.build==b)
	current_scene._entrance(current_scene.INTRO_TIME)
	for j in 10: await physics_frame
	await shot("temple")
	arena=current_scene
	arena.progress=8.45*TAU/arena.SECTORS
	b.cooldown["ember"]=0
	arena.cast("ember")
	assert(arena.shortcut)
	for j in 340:
		await physics_frame
		if paused: break
	assert(paused and b.seen.has("wall"))
	await shot("wall_note")
	arena.note_panel.queue_free()
	arena.finish_encounter()
	for j in 330:
		await physics_frame
		if not arena.shortcut: break
	assert(not arena.shortcut and not arena._notes().has("wall"))
	var fresh=preload("res://scripts/progression.gd").new()
	assert(fresh.items.is_empty() and fresh.skills.size()==1 and fresh.seen.has("ember") and fresh.seen.has("wall"))
	print("PASS menu, settings, codex, cooldown, skill swap, item limits, shield, secret path, temple, reset")
	quit()
