extends Node

const APPLE_SCENES := {
	"red": preload("res://scenes/food/red_apple.tscn"),
	"yellow": preload("res://scenes/food/yellow_apple.tscn"),
	"green": preload("res://scenes/food/green_apple.tscn"),
}
const APPLE_KINDS := ["red", "yellow", "green"]
const APPLES_PER_KIND := 10
const START_SPIKES := 10
const SPIKES_SCENE := preload("res://scenes/spikes.tscn")
const SPIKE_SPACING := 480.0

var pause_menu_scene = preload("res://scenes/ui/pause_menu.tscn")
var foods: Array[Node2D] = []
var spike_traps: Array[Node2D] = []
var result_shown: bool = false
var lap_count: int = 0

@onready var map: Node2D = $InfinityMap
@onready var head: CharacterBody2D = $HeadSnake
@onready var note_marker: Node2D = $Note
@onready var note_label: Label = $UI/NoteLabel
@onready var result_label: Label = $UI/ResultLabel
@onready var lap_label: Label = $UI/LapLabel
@onready var camera: Camera2D = $Camera2D


func _ready() -> void:
	randomize()
	_setup_note()
	for _spike in range(START_SPIKES):
		_spawn_spike()
	_update_lap_label()
	for kind in APPLE_KINDS:
		for _copy in range(APPLES_PER_KIND):
			_spawn_food(kind, Vector2.INF)
	head.bind_pickups(foods, map.note_position, note_marker.visible)
	if GameState.note_collected:
		note_label.text = "Note: Pass through the center."
		note_label.visible = true
	else:
		note_label.visible = false
	result_label.visible = false


func _process(_delta: float) -> void:
	sync_laps()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		add_child(pause_menu_scene.instantiate())


func sync_laps() -> void:
	if head == null or map == null:
		return
	var circumference: float = TAU * float(map.get("RADIUS"))
	if circumference <= 0.0:
		return
	var laps: int = int(head.snake_progress / circumference)
	if laps <= lap_count:
		return
	lap_count = laps
	_update_lap_label()
	while spike_traps.size() < START_SPIKES + lap_count:
		_spawn_spike()


func _update_lap_label() -> void:
	if lap_label:
		lap_label.text = "Laps: %s" % str(lap_count)
		lap_label.visible = true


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


func _spawn_spike() -> void:
	var spikes: Node2D = SPIKES_SCENE.instantiate()
	add_child(spikes)
	if spike_traps.is_empty():
		spikes.name = "Spikes"
	var along: float = 220.0 + SPIKE_SPACING * float(spike_traps.size())
	var angle: float = along / float(map.get("RADIUS"))
	var point := Vector2.RIGHT.rotated(angle) * float(map.get("RADIUS"))
	if head and point.distance_to(head.global_position) < 80.0:
		along += 160.0
		angle = along / float(map.get("RADIUS"))
		point = Vector2.RIGHT.rotated(angle) * float(map.get("RADIUS"))
	spikes.position = point
	spikes.rotation = angle + PI * 0.5
	spike_traps.append(spikes)


func _spawn_food(kind: String, avoid_position: Vector2) -> void:
	var food: Node2D = APPLE_SCENES[kind].instantiate()
	add_child(food)
	food.position = _pick_food_position(avoid_position)
	food.set_meta("kind", kind)
	foods.append(food)


func _pick_food_position(avoid_position: Vector2) -> Vector2:
	for _attempt in range(128):
		var point: Vector2 = map.random_track_point()
		if point.distance_to(head.global_position) < 64.0:
			continue
		if avoid_position != Vector2.INF and point.distance_to(avoid_position) < 80.0:
			continue
		if note_marker.visible and point.distance_to(map.note_position) < 36.0:
			continue
		var near_spikes := false
		for spikes in spike_traps:
			if spikes and is_instance_valid(spikes) and point.distance_to(spikes.global_position) < 36.0:
				near_spikes = true
				break
		if near_spikes:
			continue
		var crowded := false
		for food in foods:
			if food and is_instance_valid(food) and point.distance_to(food.position) < 48.0:
				crowded = true
				break
		if not crowded:
			return point
	return map.random_track_point()
