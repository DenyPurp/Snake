extends SceneTree

func _check_segment_gaps(head: Node, failures: PackedStringArray, label: String) -> void:
	var spacing: float = head.segment_spacing()
	var sprite_size: float = 16.0 * float(head.body_width())
	var points: Array = head.body_points()
	if points.size() < 2:
		failures.append("%s snake has no segments to space" % label)
		return
	var previous: Vector2 = points[0]
	for i in range(1, points.size()):
		var gap: float = previous.distance_to(points[i])
		if gap + 0.35 < sprite_size:
			failures.append("%s segments overlap: gap %s size %s" % [label, str(gap), str(sprite_size)])
			return
		if absf(gap - spacing) > 0.6:
			failures.append("%s segment spacing is %s, expected %s" % [label, str(gap), str(spacing)])
			return
		previous = points[i]


func _initialize() -> void:
	var failures: PackedStringArray = []
	var cooldown_value := 0.0
	var map_scene: Node2D = load("res://scripts/infinity_map.gd").new()
	map_scene.build()
	if map_scene.map_bounds.size.x < 2400.0 or map_scene.map_bounds.size.y < 2400.0:
		failures.append("map is not larger: %s" % str(map_scene.map_bounds.size))
	if map_scene.HALF_WIDTH < 80.0:
		failures.append("track is not wider")
	if map_scene.start_position != map_scene.finish_position:
		failures.append("start and end are not the same place")
	if not map_scene.is_on_track(map_scene.start_position):
		failures.append("start is off the track")
	if not map_scene.is_on_track(map_scene.note_position):
		failures.append("note is off the track")
	if map_scene.is_on_track(Vector2.ZERO):
		failures.append("circle hole should not be track")
	for i in range(16):
		var sample: Vector2 = Vector2.RIGHT.rotated(TAU * float(i) / 16.0) * map_scene.RADIUS
		if not map_scene.is_on_track(sample):
			failures.append("circle sample off track")
			break
	map_scene.free()

	var packed: PackedScene = load("res://scenes/level.tscn")
	var level: Node = packed.instantiate()
	root.add_child(level)
	await process_frame
	await process_frame

	var head: Node = level.get_node("HeadSnake")
	var camera: Camera2D = level.get_node("Camera2D")
	if head.get_length() != 3:
		failures.append("start length is %s" % str(head.get_length()))
	if camera.zoom.x < 2.0:
		failures.append("camera is not zoomed in")
	if camera.zoom.x >= 2.4:
		failures.append("camera was not pulled back")
	var view := root.get_viewport().get_visible_rect().size / camera.zoom
	var bounds: Rect2 = level.get_node("InfinityMap").map_bounds
	if view.x >= bounds.size.x or view.y >= bounds.size.y:
		failures.append("camera still shows the whole map")
	if camera.global_position.distance_to(head.global_position) > 8.0:
		failures.append("camera is not attached to the snake")
	if level.get_node_or_null("Vignette/Shade") == null:
		failures.append("dungeon corner shading is missing")
	var backdrop := level.get_node_or_null("Backdrop/ColorRect") as ColorRect
	if backdrop == null:
		failures.append("map background is missing")
	else:
		var bg: Color = backdrop.color
		if bg.r <= bg.g or bg.g <= bg.b:
			failures.append("background is not brown: %s" % str(bg))
		if bg.r > 0.28 or (bg.r + bg.g + bg.b) / 3.0 > 0.22:
			failures.append("background is too bright: %s" % str(bg))
	if absf(head.body_width() - 1.0) > 0.001:
		failures.append("start snake width changed")
	_check_segment_gaps(head, failures, "start")
	var lap_label: Label = level.get_node_or_null("UI/LapLabel")
	if lap_label == null or not lap_label.visible or not lap_label.text.contains("0"):
		failures.append("lap counter is missing at the start")
	if level.spike_traps.size() != 10:
		failures.append("start spike count is %s" % str(level.spike_traps.size()))
	var start_colors := {"red": 0, "yellow": 0, "green": 0}
	for food in level.foods:
		var start_kind := str(food.get_meta("kind"))
		if start_colors.has(start_kind):
			start_colors[start_kind] += 1
	if start_colors["red"] != 10 or start_colors["yellow"] != 10 or start_colors["green"] != 10:
		failures.append("start apples are not 10 of each color: %s" % str(start_colors))

	var start_pos: Vector2 = head.global_position
	var start_rot: float = head.rotation
	head.steer(0.0)
	if head.BASE_SPEED >= 150.0:
		failures.append("snake is not slower than the old speed")
	head.move_step(0.05)
	if head.global_position.distance_to(start_pos) <= 0.01:
		failures.append("snake movement is not continuous")
	head.move_step(0.2)
	var forward := Vector2.RIGHT.rotated(start_rot)
	if (head.global_position - start_pos).dot(forward) <= 0.0:
		failures.append("snake did not move forward")

	var before_left: float = head.rotation
	head.steer(-1.0)
	head.move_step(0.2)
	if head.rotation >= before_left:
		failures.append("left steer did not turn the snake")
	var before_right: float = head.rotation
	head.steer(1.0)
	head.move_step(0.2)
	if head.rotation <= before_right:
		failures.append("right steer did not turn the snake")
	await process_frame
	await process_frame
	if camera.global_position.distance_to(head.global_position) > 4.0:
		failures.append("camera did not follow the snake")

	for _grow in range(6):
		head.grow()
	_check_segment_gaps(head, failures, "grown")
	head.set_space_held(true)
	for _boost_step in range(24):
		head.move_step(0.05)
	_check_segment_gaps(head, failures, "boost")
	head.set_space_held(false)
	head.advance_boost(0.0)
	head.apply_slow()
	for _slow_step in range(24):
		head.move_step(0.05)
	_check_segment_gaps(head, failures, "slow")
	head.slow_time_left = 0.0
	head.space_boosting = false
	head.boost_time_left = 0.0
	head.cooldown_left = 0.0
	head.space_held = false

	var length_before_boost: int = head.get_length()
	head.set_space_held(true)
	if not head.is_boosting():
		failures.append("holding space did not start boost")
	if head.current_speed() <= head.BASE_SPEED:
		failures.append("boost did not raise speed")
	if head.current_turn_speed() <= head.BASE_TURN_SPEED:
		failures.append("boost did not sharpen turning")
	head.advance_boost(4.0)
	if not head.is_boosting():
		failures.append("boost ended while space was held")
	head.set_space_held(false)
	head.advance_boost(0.0)
	if head.is_boosting():
		failures.append("boost continued after space was released")
	if head.get_length() != length_before_boost:
		failures.append("boost removed segments")
	if absf(head.BOOST_COOLDOWN - 5.0) > 0.001:
		failures.append("cooldown is not 5 seconds")
	head.set_space_held(true)
	if head.is_boosting():
		failures.append("boost restarted during cooldown")
	head.set_space_held(false)
	head.advance_boost(4.9)
	head.set_space_held(true)
	if head.is_boosting():
		failures.append("boost available before cooldown finished")
	head.set_space_held(false)
	head.advance_boost(0.2)
	head.set_space_held(true)
	if not head.is_boosting():
		failures.append("boost stayed locked after 5 second cooldown")
	head.set_space_held(false)
	head.advance_boost(0.0)

	var progress_before: float = head.snake_progress
	var position_before: Vector2 = head.global_position
	head.rotation += PI
	head.move_step(0.2)
	if head.snake_progress + 0.01 < progress_before:
		failures.append("snake traveled backward")
	if head.global_position.distance_to(position_before) > 1.0:
		failures.append("backward move was not blocked")
	head.rotation -= PI

	var map_node: Node = level.get_node("InfinityMap")
	if map_node.ATLAS == null:
		failures.append("map texture atlas missing")
	head.global_position = Vector2(map_node.RADIUS + map_node.HALF_WIDTH + 8.0, 0.0)
	head.move_step(0.016)
	if head.is_alive:
		failures.append("map wall collision did not kill")
	# Restore a live snake for the remaining checks.
	head.is_alive = true
	head.global_position = map_node.start_position
	head.snake_progress = 0.0
	map_node.wall_progress = 20.0
	head.move_step(0.016)
	if head.is_alive:
		failures.append("chasing wall did not kill")
	head.is_alive = true
	head.global_position = map_node.start_position
	head.snake_progress = 0.0
	map_node.wall_progress = -map_node.WALL_GAP

	var red := Node2D.new()
	red.set_meta("kind", "red")
	var yellow := Node2D.new()
	yellow.set_meta("kind", "yellow")
	var green := Node2D.new()
	green.set_meta("kind", "green")
	level.add_child(red)
	level.add_child(yellow)
	level.add_child(green)

	var grown_from: int = head.get_length()
	var speed_before_grow: float = head.current_speed()
	head._apply_food(red)
	if head.get_length() != grown_from + 1:
		failures.append("red apple did not add a segment")
	if head.current_speed() >= speed_before_grow:
		failures.append("speed did not drop after growing")
	elif absf(head.current_speed() - speed_before_grow * 0.99) > 0.05:
		failures.append("speed drop after growing is not 1 percent")
	var speed_before_yellow: float = head.current_speed()
	head._apply_food(yellow)
	if head.is_boosting():
		failures.append("yellow apple started a boost")
	if head.current_speed() >= speed_before_yellow:
		failures.append("yellow apple did not slow the snake")
	var shrunk_from: int = head.get_length()
	head._apply_food(green)
	if head.get_length() != shrunk_from - 1:
		failures.append("green apple did not remove a segment")

	var apple_count: int = level.foods.size()
	if apple_count <= 3:
		failures.append("apple count did not increase: %s" % str(apple_count))
	var kinds := {}
	for food in level.foods:
		kinds[str(food.get_meta("kind"))] = true
		if not level.get_node("InfinityMap").is_on_track(food.global_position):
			failures.append("apple spawned off the track")
			break
		for spikes_node in level.spike_traps:
			if spikes_node and food.global_position.distance_to(spikes_node.global_position) < 36.0:
				failures.append("apple spawned on the spikes")
				break
	if not kinds.has("red") or not kinds.has("yellow") or not kinds.has("green"):
		failures.append("level is missing one of the three apples")
	for food in level.foods:
		var kind := str(food.get_meta("kind"))
		var sprite := food.get_node_or_null("Sprite2D") as Sprite2D
		if kind == "yellow" and (sprite == null or sprite.texture == null or not str(sprite.texture.resource_path).ends_with("food_yellow.tres")):
			failures.append("yellow apple is not using the yellow texture")
		if kind == "green" and (sprite == null or sprite.texture == null or not str(sprite.texture.resource_path).ends_with("food_green.tres")):
			failures.append("green apple is not using the green texture")

	var spikes: Node = level.get_node_or_null("Spikes")
	var spike_shape := spikes.get_node_or_null("Area2D/CollisionShape2D") as CollisionShape2D if spikes else null
	if spikes == null or spike_shape == null or spike_shape.shape == null:
		failures.append("spike trap is missing its collision scene")
	elif not level.get_node("InfinityMap").is_on_track(spikes.global_position):
		failures.append("spike trap is off the track")

	var count_before_eat: int = level.foods.size()
	var known_ids := {}
	for food in level.foods:
		known_ids[food.get_instance_id()] = true
	var eaten: Node2D = level.foods[0]
	var eaten_id := eaten.get_instance_id()
	var eaten_kind := str(eaten.get_meta("kind"))
	var eaten_position: Vector2 = eaten.global_position
	level.on_food_eaten(eaten)
	await process_frame
	if is_instance_id_valid(eaten_id):
		failures.append("collected apple did not disappear")
	if level.foods.size() != count_before_eat:
		failures.append("apple count changed after pickup")
	var replacement: Node2D = null
	for food in level.foods:
		if str(food.get_meta("kind")) == eaten_kind and not known_ids.has(food.get_instance_id()):
			replacement = food
	if replacement == null:
		failures.append("apple did not respawn")
	elif replacement.global_position.distance_to(eaten_position) < 40.0:
		failures.append("apple respawned at the collected place")
	elif not level.get_node("InfinityMap").is_on_track(replacement.global_position):
		failures.append("respawned apple is off the map")

	var laps_before: int = level.lap_count
	var spikes_before: int = level.spike_traps.size()
	head.snake_progress = TAU * float(map_node.RADIUS) + 1.0
	level.sync_laps()
	if level.lap_count <= laps_before:
		failures.append("lap count did not increase")
	if lap_label and not lap_label.text.contains(str(level.lap_count)):
		failures.append("lap counter did not show the new lap")
	if level.spike_traps.size() <= spikes_before:
		failures.append("spike count did not grow after a lap")
	for trap in level.spike_traps:
		if trap == null or not level.get_node("InfinityMap").is_on_track(trap.global_position):
			failures.append("a spike trap is off the track")
			break
	head.snake_progress = 0.0

	var labels := level.find_children("*", "Label", true, false)
	for label in labels:
		if str(label.text).contains("Круги") or str(label.text).contains("Loop"):
			failures.append("loop number is shown")

	var state := root.get_node_or_null("GameState")
	if state == null:
		failures.append("GameState autoload missing")
	else:
		state.clear_memory_for_tests()
		level.on_note_collected()
		if not state.note_collected:
			failures.append("note was not stored")
		level.on_center_passed()
		if not level.get_node("UI/ResultLabel").visible:
			failures.append("result text missing after condition")
		state.load_memory()
		if not state.note_collected:
			failures.append("note did not persist")

	if head.segments.size() < 2:
		head.grow()
	head.segments[1].global_position = head.global_position
	head._check_tail()
	if head.is_alive:
		failures.append("tail collision did not kill")
	cooldown_value = head.BOOST_COOLDOWN

	level.queue_free()
	await process_frame
	if state:
		state.note_collected = true
		state.save_memory()
	var reloaded: Node = packed.instantiate()
	root.add_child(reloaded)
	await process_frame
	await process_frame
	if reloaded.get_node("HeadSnake").get_length() != 3:
		failures.append("length did not reset after reload")
	if reloaded.lap_count != 0 or reloaded.spike_traps.size() != 10:
		failures.append("laps or spikes did not reset after reload")
	if reloaded.get_node("Note").visible:
		failures.append("collected note pickup was shown again")
	if state:
		state.clear_memory_for_tests()

	if failures.is_empty():
		print("VERIFY_OK cooldown=", cooldown_value)
		quit(0)
	else:
		for item in failures:
			print("VERIFY_FAIL: ", item)
		quit(1)
