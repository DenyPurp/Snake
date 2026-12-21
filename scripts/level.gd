extends Node

const FOOD_SCENE := preload("res://scenes/food/food.tscn")
const APPLE_KINDS := ["red", "yellow", "green"]

var pause_menu_scene = preload("res://scenes/ui/pause_menu.tscn")
var foods: Array[Node2D] = []
var result_shown: bool = false

@onready var map: Node2D = $InfinityMap
@onready var head: CharacterBody2D = $HeadSnake
@onready var note_marker: Node2D = $Note
@onready var note_label: Label = $UI/NoteLabel
@onready var result_label: Label = $UI/ResultLabel
@onready var camera: Camera2D = $Camera2D


func _ready() -> void:
	randomize()
	_setup_note()
	for kind in APPLE_KINDS:
		_spawn_food(kind, Vector2.INF)
	head.bind_pickups(foods, map.note_position, note_marker.visible)
	if GameState.note_collected:
		note_label.text = "Note: Pass through the center."
		note_label.visible = true
	else:
		note_label.visible = false
	result_label.visible = false


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		add_child(pause_menu_scene.instantiate())


func on_food_eaten(food: Node2D) -> void:
	var kind := "red"
	var old_position := Vector2.ZERO
	if food and food.has_meta("kind"):
		kind = str(food.get_meta("kind"))
	if food and is_instance_valid(food):
		old_position = food.global_position
		food.visible = false
	foods.erase(food)
	if food and is_instance_valid(food):
		food.queue_free()
	_spawn_food(kind, old_position)
	head.set_foods(foods)


func on_note_collected() -> void:
	GameState.collect_note()
	note_marker.visible = false
	note_label.text = "Note: Pass through the center."
	note_label.visible = true


func on_center_passed() -> void:
	if result_shown:
		return
	if not GameState.note_collected:
		return
	result_shown = true
	result_label.text = "You passed through the center."
	result_label.visible = true


func _setup_note() -> void:
	note_marker.position = map.note_position
	note_marker.visible = not GameState.note_collected


func _spawn_food(kind: String, avoid_position: Vector2) -> void:
	var food := FOOD_SCENE.instantiate()
	add_child(food)
	food.position = _pick_food_position(avoid_position)
	food.set_meta("kind", kind)
	_tint_food(food, kind)
	foods.append(food)


func _tint_food(food: Node2D, kind: String) -> void:
	var sprite := food.get_node_or_null("Sprite2D") as Sprite2D
	if sprite == null:
		return
	if kind == "red":
		sprite.modulate = Color(1.0, 0.25, 0.22, 1.0)
	elif kind == "yellow":
		sprite.modulate = Color(1.0, 0.86, 0.2, 1.0)
	else:
		sprite.modulate = Color(0.35, 0.9, 0.32, 1.0)


func _pick_food_position(avoid_position: Vector2) -> Vector2:
	for _attempt in range(32):
		var point: Vector2 = map.random_track_point()
		if point.distance_to(head.global_position) < 64.0:
			continue
		if avoid_position != Vector2.INF and point.distance_to(avoid_position) < 80.0:
			continue
		if note_marker.visible and point.distance_to(map.note_position) < 36.0:
			continue
		var crowded := false
		for food in foods:
			if food and is_instance_valid(food) and point.distance_to(food.position) < 48.0:
				crowded = true
				break
		if not crowded:
			return point
	return map.random_track_point()
