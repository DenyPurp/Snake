extends SceneTree

# godot --headless --fixed-fps 60 --script tests/rings_test.gd -- --ui-test
func _initialize():
	run.call_deferred()

func key(code: Key):
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	current_scene._input(event)

func run():
	assert("--ui-test" in OS.get_cmdline_user_args())
	change_scene_to_file("res://scenes/mire.tscn")
	await scene_changed
	var arena = current_scene
	var snake = arena.player
	arena.set_physics_process(false)
	key(KEY_D)
	assert(arena.intro and arena.target==1)
	for i in 254: arena._physics_process(1.0/60)
	assert(not arena.intro)
	key(KEY_D)
	for i in 20:
		arena._advance(1.0/60)
	assert(arena.lane == 2)
	key(KEY_D)
	assert(arena.target == 2)
	key(KEY_A)
	key(KEY_A)
	for i in 40:
		arena._advance(1.0/60)
	assert(arena.lane == 0)
	assert(absf(snake.position.length()-(arena.RADIUS-arena.WIDTH))<0.01)
	key(KEY_LEFT)
	assert(arena.target == 0)
	key(KEY_RIGHT)
	for i in 20:
		arena._advance(1.0/60)
	assert(arena.lane == 1)
	arena.met_keeper = true
	# Grow to the size cap without opening a level-up during the collision test.
	for i in 10:
		snake.grow()
		arena._advance(1.0/60)
	await process_frame
	assert(arena.body_size == 1.5)
	for i in 3700:
		arena._advance(1.0/60)
	assert(snake.count_circle==1)
	var camera := arena.get_node("Camera2D") as Camera2D
	assert(camera.ignore_rotation)
	assert(camera.rotation==0)
	var pos: Vector2 = snake.position
	for link in snake.segments:
		assert(absf(pos.distance_to(link.position)-snake.segment_distance)<1)
		pos = link.position
	arena.chests.clear()
	arena.charms.clear()
	arena.spikes.assign([pos])
	arena.beams.clear()
	arena.blades.clear()
	arena.clock = fposmod(2.8-pos.x*.02,3.8)
	assert(arena._phase(pos)>2.35)
	assert(arena._body_hit()=="")
	arena.spikes.clear()
	arena.blades.assign([pos])
	assert(arena._body_hit()=="Болотная пиявка")
	arena._award("shield")
	arena._award("shield")
	assert(arena.charges==2)
	arena._physics_process(1.0/60)
	assert(snake.is_alive and arena.shield and arena.charges==1)
	arena.grace = 0
	arena._physics_process(1.0/60)
	assert(snake.is_alive and not arena.shield)
	arena.grace = 0
	arena.blades.assign([snake.segments.back().position])
	arena._physics_process(1.0/60)
	assert(snake.is_alive and snake.segments.size()==12)
	arena.hit_index=-1
	arena._hurt("test")
	assert(not snake.is_alive)
	arena.progress = TAU-0.001
	arena._advance(1.0/60)
	assert(arena.charges==2 and arena.shield)
	print("PASS lanes, double tap, growth, lap, trail, cleared spikes, tail hit, shield, death")
	quit()
