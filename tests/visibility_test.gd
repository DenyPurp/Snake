extends SceneTree
func _initialize(): run.call_deferred()
func run():
	change_scene_to_file("res://scenes/mire.tscn")
	await scene_changed
	var a=current_scene
	a.set_physics_process(false)
	a._entrance(a.INTRO_TIME)
	assert(a.build.SKILLS.size()==7 and a.build.ITEMS.size()==4)
	for zoom in [1.4,0.68]:
		var cam=a.get_node("Camera2D")
		cam.zoom=Vector2.ONE*zoom
		cam.position=a.player.position
		cam.force_update_scroll()
		await process_frame
		a._restock()
		for h in a.threats: assert(a._outside(a._enemy_pos(h)))
		for c in a.chests: assert(a._outside(c))
		for fruit in a.fruit_spots: assert(a._outside(fruit.position))
		var n=a.threats.size()
		a._add_threat(0,1,"keeper")
		assert(n==a.threats.size())
		a._fruit_at(0,1)
		for fruit in a.fruit_spots: assert(a._outside(fruit.position))
		assert(a._outside(a._behind_camera()))
	a.player.add_segment()
	await process_frame
	a.hound_timer=0
	a._hound(0.01)
	assert(a.hound_state=="hunt" and a._outside(a.hound_pos))
	a.hound_pos=a.player.segments.back().position
	a._hound(0.01)
	assert(a.hound_state=="warn")
	var tip=a.player.segments.back()
	var start=tip.position
	a.grace=0
	for j in 70:
		tip.position=start+tip.transform.x*a.pace*(j+1)/60.0
		a._hound(1.0/60)
		if a.hound_state=="": break
	assert(a.player.segments.size()==2 and a.hound_state=="")
	a.threats=[{"p":a.player.position,"lane":1,"a":0,"kind":"keeper","used":false}]
	a.clock=0.1-fposmod(a.player.position.x*0.02,3.8)
	assert(a._body_hit()=="")
	a.clock+=1.5
	a.ink.queue_redraw()
	await process_frame
	assert(a._body_hit()=="Корневик")
	assert(a.build.SKILLS.step[2]==0.5)
	print("PASS spawn margins, cooldown, hound pursuit and root attack")
	quit()
