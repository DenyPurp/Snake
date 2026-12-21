extends SceneTree

func _initialize() -> void:
	var failures: PackedStringArray = []
	var map_scene: Node2D = load("res://scripts/infinity_map.gd").new()
	map_scene.build()

	if not map_scene.is_path_cell(Vector2i(0, 0)):
		failures.append("center missing")
	if map_scene.get_neighbors(Vector2i(0, 0)).size() != 4:
		failures.append("center is not 4-way")
	if map_scene.get_neighbors(Vector2i(-18, 0)).size() < 3:
		failures.append("left loop node missing branch")
	if map_scene.get_neighbors(Vector2i(18, 0)).size() < 3:
		failures.append("right loop node missing branch")
	if not map_scene.is_path_cell(map_scene.note_cell()):
		failures.append("note cell off path")
	if not map_scene.is_path_cell(map_scene.start_head_cell()):
		failures.append("start head off path")
	if not map_scene.is_path_cell(map_scene.start_prev_cell()):
		failures.append("start prev off path")

	var seen := {}
	var stack: Array[Vector2i] = [Vector2i(0, 0)]
	seen[Vector2i(0, 0)] = true
	while not stack.is_empty():
		var cell: Vector2i = stack.pop_back()
		for nxt in map_scene.get_neighbors(cell):
			if not seen.has(nxt):
				seen[nxt] = true
				stack.append(nxt)
	if seen.size() != map_scene.path_cells.size():
		failures.append("path is not connected")

	var left_extent := false
	var right_extent := false
	for cell in map_scene.path_cells:
		if cell.x <= -16:
			left_extent = true
		if cell.x >= 16:
			right_extent = true
		if map_scene.get_neighbors(cell).size() < 2:
			failures.append("dead end at %s" % str(cell))
	if not left_extent or not right_extent:
		failures.append("map lacks two side loops")

	map_scene.free()

	var packed: PackedScene = load("res://scenes/level.tscn")
	var level: Node = packed.instantiate()
	root.add_child(level)
	await process_frame
	await process_frame

	var head: Node = level.get_node("HeadSnake")
	if head.get_length() != 3:
		failures.append("start length is %s" % str(head.get_length()))
	if level.find_child("Label", true, false) != null:
		var labels := level.find_children("*", "Label", true, false)
		for label in labels:
			if str(label.text).contains("Круги") or str(label.text).contains("Loop"):
				failures.append("loop number is shown")

	var before: int = head.get_length()
	head.set_food_cell(head.body_cells[0])
	# Force a food cell onto the next step by placing food on the upcoming cell.
	var upcoming: Vector2i = head._choose_next_cell(head.body_cells[0], head.prev_cell, 0)
	head.set_food_cell(upcoming)
	head.step_once()
	if head.get_length() != before + 1:
		failures.append("food did not grow by 1, length %s" % str(head.get_length()))

	# Reverse is forbidden: from current heading, the came-from cell is never chosen.
	var reverse_target: Vector2i = head.prev_cell
	var chosen: Vector2i = head._choose_next_cell(head.body_cells[0], head.prev_cell, 0)
	if chosen == reverse_target:
		failures.append("snake reversed")

	# Straight cells ignore a turn and stay on the path.
	if not level.get_node("InfinityMap").is_path_cell(chosen):
		failures.append("left path")

	var center := Vector2i(0, 0)
	var came_from := Vector2i(0, -1)
	var left_exit: Vector2i = head._choose_next_cell(center, came_from, -1)
	var right_exit: Vector2i = head._choose_next_cell(center, came_from, 1)
	var straight_exit: Vector2i = head._choose_next_cell(center, came_from, 0)
	if left_exit == came_from or right_exit == came_from or straight_exit == came_from:
		failures.append("center choice reversed")
	if left_exit == right_exit:
		failures.append("left and right chose the same center branch")
	if straight_exit == left_exit or straight_exit == right_exit:
		failures.append("straight center branch was not distinct")

	var side := Vector2i(-18, 0)
	var side_came := Vector2i(-18, -1)
	var side_left: Vector2i = head._choose_next_cell(side, side_came, -1)
	var side_right: Vector2i = head._choose_next_cell(side, side_came, 1)
	if side_left == side_right:
		failures.append("side loop branches were not distinct")
	if side_left == side_came or side_right == side_came:
		failures.append("side loop choice reversed")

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

	# Tail collision kills. Put a body cell on the next step and keep the tail elsewhere.
	head.food_cell = Vector2i(9999, 9999)
	head.grow_pending = 0
	var crash_next: Vector2i = head._choose_next_cell(head.body_cells[0], head.prev_cell, 0)
	var crash_body: Array[Vector2i] = [head.body_cells[0], crash_next, Vector2i(head.body_cells[0].x, head.body_cells[0].y + 8)]
	head.body_cells = crash_body
	head.step_once()
	if head.is_alive:
		failures.append("tail collision did not kill")

	level.queue_free()
	await process_frame
	if state:
		state.note_collected = true
		state.save_memory()
	var reloaded: Node = packed.instantiate()
	root.add_child(reloaded)
	await process_frame
	await process_frame
	var head2: Node = reloaded.get_node("HeadSnake")
	if head2.get_length() != 3:
		failures.append("length did not reset after death reload")
	if reloaded.get_node("Note").visible:
		failures.append("collected note pickup was shown again")
	if not reloaded.get_node("UI/NoteLabel").visible:
		failures.append("persisted note text was not shown")
	if reloaded.get_node("UI/ResultLabel").visible:
		failures.append("result text appeared before the condition")
	if state:
		state.clear_memory_for_tests()

	if failures.is_empty():
		print("VERIFY_OK")
		quit(0)
	else:
		for item in failures:
			print("VERIFY_FAIL: ", item)
		quit(1)
