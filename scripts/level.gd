extends Node

const FOOD_SCENE := preload("res://scenes/food/food.tscn")

var pause_menu_scene = preload("res://scenes/ui/pause_menu.tscn")
var food_instance: Node2D = null
var result_shown: bool = false

@onready var map: Node2D = $InfinityMap
@onready var head: CharacterBody2D = $HeadSnake
@onready var note_marker: Node2D = $Note
@onready var note_label: Label = $UI/NoteLabel
@onready var result_label: Label = $UI/ResultLabel


func _ready() -> void:
	randomize()
	_setup_note()
	_spawn_food()
	head.bind_pickups(_food_cell(), map.note_cell(), note_marker.visible)
	if GameState.note_collected:
		note_label.text = "Note: Pass through the center."
		note_label.visible = true
	else:
		note_label.visible = false
	result_label.visible = false


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		add_child(pause_menu_scene.instantiate())


func on_food_eaten() -> void:
	if food_instance and is_instance_valid(food_instance):
		food_instance.queue_free()
		food_instance = null
	_spawn_food()
	head.set_food_cell(_food_cell())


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
	note_marker.position = map.cell_to_world(map.note_cell())
	note_marker.visible = not GameState.note_collected


func _spawn_food() -> void:
	var cell := _pick_food_cell()
	food_instance = FOOD_SCENE.instantiate()
	add_child(food_instance)
	food_instance.position = map.cell_to_world(cell)
	food_instance.set_meta("cell", cell)


func _food_cell() -> Vector2i:
	if food_instance and food_instance.has_meta("cell"):
		return food_instance.get_meta("cell")
	return Vector2i(9999, 9999)


func _pick_food_cell() -> Vector2i:
	var blocked := {}
	for cell in head.body_cells:
		blocked[cell] = true
	if note_marker.visible:
		blocked[map.note_cell()] = true
	var options: Array[Vector2i] = []
	for cell in map.path_cells:
		if not blocked.has(cell):
			options.append(cell)
	if options.is_empty():
		return map.path_cells[0]
	return options[randi() % options.size()]
