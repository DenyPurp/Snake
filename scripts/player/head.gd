extends CharacterBody2D

const STEP_TIME := 0.16
const START_LENGTH := 3

@export var segment_scene: PackedScene
@export var game_over_ui_scene: PackedScene

var map: Node2D
var segments: Array[Node2D] = []
var body_cells: Array[Vector2i] = []
var prev_cell: Vector2i = Vector2i.ZERO
var pending_turn: int = 0
var step_timer: float = 0.0
var is_alive: bool = true
var grow_pending: int = 0
var food_cell: Vector2i = Vector2i(9999, 9999)
var note_cell: Vector2i = Vector2i(9999, 9999)
var note_present: bool = false


func _ready() -> void:
	add_to_group("player")
	map = get_parent().get_node("InfinityMap")
	_place_start()


func bind_pickups(next_food: Vector2i, next_note: Vector2i, has_note: bool) -> void:
	food_cell = next_food
	note_cell = next_note
	note_present = has_note


func set_food_cell(next_food: Vector2i) -> void:
	food_cell = next_food


func get_length() -> int:
	return body_cells.size()


func request_turn(turn: int) -> void:
	pending_turn = turn


func _unhandled_input(event: InputEvent) -> void:
	if not is_alive or get_tree().paused:
		return
	if event.is_action_pressed("ui_left"):
		pending_turn = -1
	elif event.is_action_pressed("ui_right"):
		pending_turn = 1


func _physics_process(delta: float) -> void:
	if not is_alive or get_tree().paused:
		return
	step_timer += delta
	if step_timer >= STEP_TIME:
		step_timer -= STEP_TIME
		step_once()


func step_once() -> void:
	if not is_alive or body_cells.is_empty():
		return

	var head_cell: Vector2i = body_cells[0]
	var next_cell := _choose_next_cell(head_cell, prev_cell, pending_turn)
	pending_turn = 0

	if next_cell == head_cell:
		game_over()
		return

	var will_grow := grow_pending > 0 or next_cell == food_cell
	if _hits_tail(next_cell, will_grow):
		game_over()
		return

	prev_cell = head_cell
	body_cells.insert(0, next_cell)
	if will_grow:
		if grow_pending > 0:
			grow_pending -= 1
	else:
		body_cells.pop_back()

	_sync_visuals()
	_collect_pickups(next_cell)


func grow() -> void:
	grow_pending += 1


func game_over() -> void:
	if not is_alive:
		return
	is_alive = false
	velocity = Vector2.ZERO
	if game_over_ui_scene and get_tree().current_scene:
		var game_over_ui = game_over_ui_scene.instantiate()
		get_tree().current_scene.add_child(game_over_ui)
		game_over_ui.show_game_over()


func _place_start() -> void:
	var head_cell: Vector2i = map.start_head_cell()
	prev_cell = map.start_prev_cell()
	body_cells = [head_cell, prev_cell]
	var cursor := prev_cell
	var ahead := head_cell
	for _i in range(START_LENGTH - 2):
		var back := _only_other_neighbor(cursor, ahead)
		body_cells.append(back)
		ahead = cursor
		cursor = back
	_ensure_segments()
	_sync_visuals()


func _only_other_neighbor(cell: Vector2i, known: Vector2i) -> Vector2i:
	for nxt in map.get_neighbors(cell):
		if nxt != known:
			return nxt
	return cell


func _choose_next_cell(cell: Vector2i, came_from: Vector2i, turn: int) -> Vector2i:
	var exits: Array[Vector2i] = []
	for nxt in map.get_neighbors(cell):
		if nxt != came_from:
			exits.append(nxt)
	if exits.is_empty():
		return cell
	if exits.size() == 1:
		return exits[0]

	var heading := Vector2(cell - came_from)
	var best := exits[0]
	var best_score := -INF
	for exit_cell in exits:
		var direction := Vector2(exit_cell - cell)
		var cross := heading.x * direction.y - heading.y * direction.x
		var dot := heading.dot(direction)
		var score := dot
		if turn < 0:
			score = -cross * 10.0 + dot
		elif turn > 0:
			score = cross * 10.0 + dot
		if score > best_score:
			best_score = score
			best = exit_cell
	return best


func _hits_tail(next_cell: Vector2i, will_grow: bool) -> bool:
	var limit := body_cells.size()
	if not will_grow and limit > 0:
		limit -= 1
	for i in range(limit):
		if body_cells[i] == next_cell:
			return true
	return false


func _ensure_segments() -> void:
	while segments.size() < body_cells.size() - 1:
		_add_segment_node()


func _add_segment_node() -> void:
	if segment_scene == null:
		return
	var segment := segment_scene.instantiate() as Node2D
	add_child(segment)
	segments.append(segment)


func _sync_visuals() -> void:
	_ensure_segments()
	global_position = map.cell_to_world(body_cells[0])
	var heading := body_cells[0] - prev_cell
	rotation = Vector2(heading).angle()
	for i in range(segments.size()):
		var cell_index := i + 1
		if cell_index >= body_cells.size():
			segments[i].visible = false
			continue
		segments[i].visible = true
		segments[i].global_position = map.cell_to_world(body_cells[cell_index])


func _collect_pickups(cell: Vector2i) -> void:
	if cell == food_cell:
		food_cell = Vector2i(9999, 9999)
		var level := get_parent()
		if level.has_method("on_food_eaten"):
			level.on_food_eaten()
	if note_present and cell == note_cell:
		note_present = false
		var level_note := get_parent()
		if level_note.has_method("on_note_collected"):
			level_note.on_note_collected()
	if cell == map.CENTER:
		var level_center := get_parent()
		if level_center.has_method("on_center_passed"):
			level_center.on_center_passed()
