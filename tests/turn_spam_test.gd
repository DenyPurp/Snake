extends SceneTree
func _initialize(): run.call_deferred()

func run():
	change_scene_to_file("res://scenes/mire.tscn")
	await scene_changed
	var a=current_scene
	a.set_physics_process(false)
	a._entrance(a.INTRO_TIME)
	a.Path.generate(17)
	var keys=[]
	for code in [KEY_A,KEY_D,KEY_LEFT,KEY_RIGHT]:
		var e=InputEventKey.new()
		e.pressed=true
		e.keycode=code
		e.physical_keycode=code
		keys.append(e)
	a.progress=a.Path.SOUTH+0.07
	a.lane=0
	a.target=0
	a.travel_lane=0
	a.player.position=a._point(a.progress,0)
	a._open_exit(a.Path.SOUTH)
	a._check_exit()
	assert(a.exit_ready)
	a.turn_lock=0.8
	for i in 200: a._input(keys[1])
	assert(a.target==0 and not a.exit_pressed)
	keys[0].echo=true
	a._input(keys[0])
	assert(not a.exit_pressed)
	keys[0].echo=false
	for i in 200: a._input(keys[i%4])
	assert(not a.exit_pressed and a.connector==null and a.turn_lock>0)
	a.turn_lock=0
	a._input(keys[0])
	assert(a.exit_pressed)
	a._advance(1.0/60)
	assert(a.connector!=null)
	var presses=0
	for tick in 5400:
		a.grace=10
		a.threats.clear()
		var old=a.player.position
		var locked=a.turn_lock>0 or a.target!=a.lane or a.connector!=null
		var before=[a.lane,a.target,a.route,a.slide,a.turn_lock,a.junction]
		for i in 12:
			a._input(keys[(i+int(tick/48))%4])
			presses+=1
		if locked: assert(before==[a.lane,a.target,a.route,a.slide,a.turn_lock,a.junction])
		a._tick(1.0/60)
		a._advance(1.0/60)
		assert(old.distance_to(a.player.position)>0.01,"stalled at tick "+str(tick))
		assert(not paused and not a.choosing)
	assert(a.player.count_circle>0)
	print("PASS ",presses," turn inputs, no blocked-state changes or stalled movement")
	quit()
