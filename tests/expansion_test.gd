extends SceneTree
func _initialize(): run.call_deferred()
func shot(key):
	for i in 4: await physics_frame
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
	a.actor="Собирательница имён"
	a._interact()
	await shot("spider")
	a.encounter.finish(false)
	assert(a.quest==1)
	if a.encounter:
		a.encounter.queue_free()
		a.finish_encounter()
	a.route=1
	a.player.position=a._point(a.quest_point,1)
	a._refresh_target()
	assert(a.actor=="Бирка")
	a._interact()
	assert(a.quest==2)
	a.actor="Собирательница имён"
	a._interact()
	a.encounter.finish(false)
	assert(a.quest==3 and a.charges==2)
	a.progress=a.WISP
	a.wisp_prize=true
	a.actor="Блуждающий огонь"
	a._interact()
	a.progress+=0.4
	a._explore(0.01)
	assert(a.shortcut and a.build.count("coin")==1)
	a.progress+=0.31
	a._explore(0.01)
	assert(not a.shortcut)
	for i in 3: a.player.add_segment()
	a._resize_body()
	a.route=0
	a.item_timer=0
	a.progress=a.HUT-0.18
	a.target=2
	a.lane=2
	a.travel_lane=2
	a.threats.clear()
	for i in 300:
		a._advance(1.0/60)
		if a.actor=="Хижина": break
	a.get_node("Camera2D").zoom=Vector2.ONE*1.13
	a.ink.queue_redraw()
	a.relic_bar.queue_redraw()
	a.get_node("Camera2D").reset_physics_interpolation()
	a.get_node("Camera2D").force_update_scroll()
	await shot("hut")
	assert(a.actor=="Хижина")
	var entry=a.player.position
	a.target=1
	a._refresh_target()
	assert(a.actor=="")
	a.target=2
	a.player.position=a._point(a.HUT+0.04,2)
	a._refresh_target()
	assert(a.actor=="")
	a.player.position=entry
	a._refresh_target()
	assert(a.actor=="Хижина")
	a.toxin=2
	a._interact()
	a.encounter.finish(false)
	assert(a.inside and a.toxin==0)
	if a.encounter:
		a.encounter.queue_free()
		a.finish_encounter()
	assert(a.get_tree().current_scene==a and a.outer()==2)
	print("PASS spider, wisp, hut")
	quit()
