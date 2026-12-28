extends SceneTree

func _initialize(): run.call_deferred()

func run():
	change_scene_to_file("res://scenes/mire.tscn")
	await scene_changed
	var a=current_scene
	a.set_physics_process(false)
	a._entrance(a.INTRO_TIME)
	a.active_seconds=180
	a.build.level=10
	a.build.xp=15
	a.build.items.shield=2
	a._check_gate()
	assert(is_equal_approx(a.threat(),0.72) and a.boss_left==6)
	a._check_gate()
	for i in 6:
		a._events(2.1)
		assert(a.strike==a.target)
		a.target=0 if a.target==1 else 1
		a.lane=a.target
		a.travel_lane=a.target
		a._events(2.4)
		assert(a.boss_left==5-i)
		await process_frame
	assert(a.gate)
	a._events(0.1)
	assert(a.portal_at>0)
	a.progress=a.portal_at+0.07
	a._events(0.1)
	assert(a.portal_at<0)
	a._events(11)
	assert(a.portal_at>0 and a.threat()>0.8)
	a.progress=a.portal_at
	a.player.position=a._point(a.progress,1)
	a._refresh_target()
	assert(a.actor=="Вихрь")
	await process_frame
	a._interact()
	assert(a.intro and a.region==2 and a.build.level==11 and a.build.xp==15 and a.build.count("shield")==2)
	assert(a.active_seconds==0 and is_equal_approx(a.threat(),0.1))
	await process_frame
	a._entrance(a.INTRO_TIME)
	a._advance(0.016)
	assert(not a.gate and a.boss_left==0)
	a.build.level=18
	a.threats.clear()
	a._add_threat(1.0,1,"crab")
	assert(a.threats[0].elite)
	a.build.level=20
	a._check_gate()
	assert(a.boss_left==6)
	print("PASS guardian, return portal, region, inventory, second guardian")
	quit()
