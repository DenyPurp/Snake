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
	assert("--ui-test" in OS.get_cmdline_user_args())
	change_scene_to_file("res://scenes/mire.tscn")
	await scene_changed
	var arena=current_scene
	arena._entrance(arena.INTRO_TIME)
	assert(arena.keeper_pos.y<0)
	arena.build.seen.erase("candle")
	arena.progress=15.5*TAU/arena.SECTORS
	arena.lane=arena.outer()
	arena.target=arena.lane
	arena.radius=arena._point(0,arena.lane).y
	arena._shift(1)
	assert(arena.secret)
	for j in 650:
		await physics_frame
		if arena.section()>18.65: break
	assert(arena.player.is_alive)
	arena._shift(1)
	for i in 340:
		await physics_frame
		if i==126: await shot("road_keeper")
		if paused: break
	assert(paused and arena.met_keeper)
	var screen=arena.encounter
	var before=arena.progress
	var time=arena.clock
	for i in 24: await process_frame
	await shot("keeper")
	assert(screen.get_children().filter(func(n): return n is Sprite2D).size()==1)
	for i in screen.LINES.size()-1:
		await click_at(Vector2(255,230))
		assert(screen.index==i+1)
	await click_at(Vector2(255,230))
	assert(paused and arena.progress==before and arena.clock==time)
	await shot("farewell")
	await click_at(Vector2(512,284))
	assert(paused and arena.build.seen.has("candle"))
	await click_at(Vector2(320,231))
	assert(not paused and not arena.encounter)
	for i in 5: await physics_frame
	assert(not paused and arena.progress>before)
	for j in 500:
		await physics_frame
		if arena.section()>21 and arena.lane==arena.outer()+2: arena._shift(-1)
		if arena.section()>21.1: break
	arena.grace=10
	for j in 500:
		await physics_frame
		if not arena.secret: break
	assert(not arena.secret and arena.lane==arena.outer())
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
	print("PASS NPC collision, click, pause, final button, reel, skip, claim")
	quit()
