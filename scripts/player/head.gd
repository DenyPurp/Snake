extends CharacterBody2D

const START_LENGTH := 3
const SEGMENT_DISTANCE := 16.0
const BASE_SPEED := 80.0
const BOOST_SPEED := 160.0
const BASE_TURN_SPEED := 1.6
const BOOST_TURN_SPEED := 3.0
const MOVE_INTERVAL := 0.12
const SLOW_FACTOR := 0.55
const SLOW_DURATION := 3.0
const BOOST_DURATION := 3.0
const BOOST_COOLDOWN := 5.0
const PICKUP_RADIUS := 14.0
const TAIL_RADIUS := 10.0
const APPLES := {
	"red": preload("res://scripts/food/red_apple.gd"),
	"yellow": preload("res://scripts/food/yellow_apple.gd"),
	"green": preload("res://scripts/food/green_apple.gd"),
}

@export var segment_scene: PackedScene
@export var game_over_ui_scene: PackedScene

var map: Node2D
var segments: Array[Node2D] = []
var trail: Array[Vector2] = []
var is_alive: bool = true
var steer_input: float = 0.0
var boost_time_left: float = 0.0
var slow_time_left: float = 0.0
var move_accum: float = 0.0
var cooldown_left: float = 0.0
var space_held: bool = false
var space_boosting: bool = false
var snake_progress: float = 0.0
var foods: Array[Node2D] = []
var note_position: Vector2 = Vector2(99999, 99999)
var note_present: bool = false


func _ready() -> void:
	add_to_group("player")
	map = get_parent().get_node("InfinityMap")
	_place_start()


func bind_pickups(next_foods: Array, next_note: Vector2, has_note: bool) -> void:
	foods.clear()
	for food in next_foods:
		foods.append(food)
	note_position = next_note
	note_present = has_note


func set_foods(next_foods: Array) -> void:
	foods.clear()
	for food in next_foods:
		foods.append(food)


func get_length() -> int:
	return segments.size() + 1


func is_boosting() -> bool:
	return space_boosting or boost_time_left > 0.0


func current_speed() -> float:
	var speed := BOOST_SPEED if is_boosting() else BASE_SPEED
	if slow_time_left > 0.0:
		speed *= SLOW_FACTOR
	return speed


func current_turn_speed() -> float:
	return BOOST_TURN_SPEED if is_boosting() else BASE_TURN_SPEED


func set_space_held(held: bool) -> void:
	space_held = held
	if space_held:
		try_start_boost()
	elif space_boosting:
		_end_space_boost()


func try_start_boost() -> bool:
	if not is_alive:
		return false
	if space_boosting or cooldown_left > 0.0:
		return false
	space_boosting = true
	return true


func apply_slow() -> void:
	if not is_alive:
		return
	slow_time_left = SLOW_DURATION


func advance_boost(delta: float) -> void:
	if space_held and not space_boosting and cooldown_left <= 0.0:
		try_start_boost()
	if not space_held and space_boosting:
		_end_space_boost()
	if slow_time_left > 0.0:
		slow_time_left = maxf(slow_time_left - delta, 0.0)
	if boost_time_left > 0.0:
		boost_time_left = maxf(boost_time_left - delta, 0.0)
		if boost_time_left == 0.0 and not space_boosting:
			cooldown_left = BOOST_COOLDOWN
	elif cooldown_left > 0.0 and not space_boosting:
		cooldown_left = maxf(cooldown_left - delta, 0.0)


func _end_space_boost() -> void:
	space_boosting = false
	if boost_time_left <= 0.0:
		cooldown_left = BOOST_COOLDOWN


func steer(direction: float) -> void:
	steer_input = clampf(direction, -1.0, 1.0)


func _unhandled_input(event: InputEvent) -> void:
	if not is_alive or get_tree().paused:
		return
	if event.is_action_pressed("boost"):
		set_space_held(true)
	elif event.is_action_released("boost"):
		set_space_held(false)


func _physics_process(delta: float) -> void:
	if not is_alive or get_tree().paused:
		return
	_read_steer()
	set_space_held(Input.is_action_pressed("boost"))
	advance_boost(delta)
	move_step(delta)


func move_step(delta: float) -> void:
	if not is_alive:
		return
	move_accum += delta
	while move_accum >= MOVE_INTERVAL and is_alive:
		move_accum -= MOVE_INTERVAL
		_take_move_step()
	map.advance_wall(delta)
	if is_alive and (map.hits_map_wall(global_position) or map.wall_catches(snake_progress)):
		game_over()


func _take_move_step() -> void:
	rotation += steer_input * current_turn_speed() * MOVE_INTERVAL
	var next_position := global_position + Vector2.RIGHT.rotated(rotation) * current_speed() * MOVE_INTERVAL
	var gained: float = map.progress_delta(global_position, next_position)
	if gained < 0.0:
		next_position = global_position
		gained = 0.0
	global_position = next_position
	snake_progress += gained
	_record_trail()
	_sync_segments()
	if map.hits_map_wall(global_position) or map.wall_catches(snake_progress):
		game_over()
		return
	_check_tail()
	_collect_pickups()


func grow() -> void:
	_add_segment_node()
	var tail := trail[trail.size() - 1] if not trail.is_empty() else global_position
	trail.append(tail)
	_sync_segments()


func shrink() -> void:
	if get_length() <= 1:
		game_over()
		return
	var segment: Node2D = segments.pop_back()
	segment.queue_free()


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
	global_position = map.start_position
	rotation = map.start_rotation
	trail = [global_position]
	for _i in range(START_LENGTH - 1):
		_add_segment_node()
		var back := global_position - Vector2.RIGHT.rotated(rotation) * SEGMENT_DISTANCE * float(segments.size())
		trail.append(back)
	_sync_segments()


func _read_steer() -> void:
	var direction := 0.0
	if Input.is_action_pressed("steer_left"):
		direction -= 1.0
	if Input.is_action_pressed("steer_right"):
		direction += 1.0
	steer_input = direction


func _add_segment_node() -> void:
	if segment_scene == null:
		return
	var segment := segment_scene.instantiate() as Node2D
	add_child(segment)
	segments.append(segment)


func _record_trail() -> void:
	trail.insert(0, global_position)
	var needed := get_length() * 8 + 8
	if trail.size() > needed:
		trail.resize(needed)


func _sync_segments() -> void:
	for i in range(segments.size()):
		segments[i].global_position = _point_along_trail(SEGMENT_DISTANCE * float(i + 1))


func _point_along_trail(distance: float) -> Vector2:
	if trail.is_empty():
		return global_position
	var traveled := 0.0
	for i in range(trail.size() - 1):
		var step := trail[i].distance_to(trail[i + 1])
		if traveled + step >= distance:
			var remain := distance - traveled
			var t := 0.0 if step <= 0.001 else remain / step
			return trail[i].lerp(trail[i + 1], t)
		traveled += step
	return trail[trail.size() - 1]


func _check_tail() -> void:
	for i in range(1, segments.size()):
		if global_position.distance_to(segments[i].global_position) <= TAIL_RADIUS:
			game_over()
			return


func _collect_pickups() -> void:
	var remaining: Array[Node2D] = []
	for food in foods:
		if food == null or not is_instance_valid(food):
			continue
		if global_position.distance_to(food.global_position) <= PICKUP_RADIUS:
			_apply_food(food)
		else:
			remaining.append(food)
	foods = remaining

	if note_present and global_position.distance_to(note_position) <= PICKUP_RADIUS:
		note_present = false
		var level_note := get_parent()
		if level_note.has_method("on_note_collected"):
			level_note.on_note_collected()

	if global_position.distance_to(map.CENTER) <= PICKUP_RADIUS + 4.0:
		var level_center := get_parent()
		if level_center.has_method("on_center_passed"):
			level_center.on_center_passed()


func _apply_food(food: Node2D) -> void:
	var kind := "red"
	if food.has_meta("kind"):
		kind = str(food.get_meta("kind"))
	var apple = APPLES.get(kind, APPLES["red"])
	apple.apply(self)
	var level := get_parent()
	if level.has_method("on_food_eaten"):
		level.on_food_eaten(food)
