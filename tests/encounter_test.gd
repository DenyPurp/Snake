extends SceneTree
func _initialize():
	run.call_deferred()

func click_at(pos: Vector2):
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = pos
		event.pressed = pressed
		root.push_input(event,true)
		await process_frame

func shot(key: String):
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/"+key+".png")

func run():
	ProjectSettings.set_setting("game/story_enabled",true)
	assert("--ui-test" in OS.get_cmdline_user_args())
	change_scene_to_file("res://scenes/mire.tscn")
	await scene_changed
	var arena=current_scene
	arena._entrance(arena.INTRO_TIME)
	arena.route=1
	arena.progress=arena.spider
	arena.lane=0
	arena.target=0
	arena.travel_lane=0
	arena.build.seen.erase("candle")
	arena._physics_process(1.0/60)
	assert(not paused and arena.actor=="Собирательница имён")
	arena._interact()
	assert(paused)
	await shot("spider")
	var before=arena.progress
	await click_at(Vector2(320,282))
	assert(paused and arena.build.seen.has("candle"))
	await click_at(Vector2(320,231))
	assert(not paused and not arena.encounter)
	for i in 5: await physics_frame
	assert(arena.progress>before)
	arena._open_chest()
	var roll=arena.encounter
	var prize=roll.reward
	for i in 160: await process_frame
	assert(roll.landed and paused)
	await shot("prize")
	await click_at(Vector2(320,238))
	assert(not paused and arena.build.count(prize)==1)
	arena._open_chest()
	roll=arena.encounter
	await click_at(Vector2(320,238))
	assert(paused and roll.landed)
	await click_at(Vector2(320,238))
	assert(not paused)
	print("PASS NPC interaction, click, pause, final button, reel, skip, claim")
	quit()
