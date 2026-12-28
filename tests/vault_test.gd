extends SceneTree
func _initialize(): run.call_deferred()
func shot(key):
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.godot/"+key+".png")
func check_text(card,caption):
	await process_frame
	await process_frame
	var scroll=card.get_node("ReadingArea")
	var body=scroll.get_child(0)
	assert(body.text==caption and body.size.x<=scroll.size.x and body.size.y<=scroll.size.y)
	assert(body.get_visible_line_count()==body.get_line_count())
	assert(card.get_global_rect().encloses(body.get_global_rect()))
func run():
	ProjectSettings.set_setting("game/story_enabled",true)
	assert("--ui-test" in OS.get_cmdline_user_args())
	change_scene_to_file("res://scenes/mire.tscn")
	await scene_changed
	var a=current_scene
	a.set_physics_process(false)
	var notes=a.build.NOTES
	for id in notes:
		a.read_note(id)
		await check_text(a.note_panel.find_child("ReadingArea",true,false).get_parent(),notes[id][1])
		if id=="hut": await shot("note_fix")
		a.note_panel.queue_free()
		a.finish_encounter()
		await process_frame
	a.actor="Трон"
	a._interact()
	var maze=a.encounter
	maze.set_process(false)
	for i in 612:
		maze._process(1.0/60)
		if i in [92,186,225,400,480,552]: await shot("vault%d"%i)
	paused=false
	change_scene_to_file("res://scenes/ui/main_menu.tscn")
	await scene_changed
	for id in notes:
		current_scene.profile.seen[id]=true
		current_scene._codex(0,id)
		await check_text(current_scene.sheet,notes[id][1])
		if id=="hut": await shot("codex_fix")
	print("PASS six notes in both layouts and vault preview")
	quit()
