extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	ProjectSettings.set_setting("game/story_enabled",true)
	assert("--ui-test" in OS.get_cmdline_user_args())
	change_scene_to_file("res://scenes/mire.tscn")
	await scene_changed
	var a=current_scene
	a.set_physics_process(false)
	a._entrance(a.INTRO_TIME)
	for i in 3: a.player.add_segment()
	a.build.seen.erase("ford")
	a.quest=1
	a.wisp=true
	a._restock()
	var obj=[[a.HUT,2,"Хижина"],[a.spider,0,"Собирательница имён"],[a.THRONE,2,"Жаба"],[a.WISP,1,"Блуждающий огонь"],[1.37,1,"Записка"],[a.quest_point,1,"Бирка"]]
	assert(not a.chests.is_empty())
	for p in a.chests:
		var spot=a.chest_spots[p]
		obj.append([spot.x,int(spot.y),"Сундук"])
	obj.append([a.GUIDE,1,"Проводник"])
	obj.append([a.THRONE,2,"Трон"])
	for spec in obj:
		a.gate=spec[2] in ["Трон","Проводник"]
		a.route=1 if spec[2] in ["Собирательница имён","Бирка"] else 0
		for road in 3:
			a.lane=road
			a.target=road
			var center=a._point(spec[0],road)
			var direction=a.Path.tangent(spec[0],a.route).normalized()
			for offset in [-130,-50,0,35]:
				a.player.position=center+direction*offset
				a._refresh_target()
				assert((a.actor==spec[2])==(road==spec[1] and offset in [-50,0]),str(spec,road,offset,a.actor))
			a.player.position=center
			a.target=(road+1)%3
			a._refresh_target()
			assert(a.actor=="")
	a.gate=false
	var chest=a.chests[0]
	a.lane=int(a.chest_spots[chest].y)
	a.target=a.lane
	a.player.position=chest
	a._refresh_target()
	assert(a.actor=="Сундук" and not paused)
	a._interact()
	assert(not chest in a.chests and paused and not a.actor)
	print("PASS interaction distances on all lanes, transitions and chest")
	quit()
