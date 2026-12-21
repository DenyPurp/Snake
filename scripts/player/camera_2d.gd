extends Camera2D

const FOLLOW_ZOOM := 2.4

var _snapped := false

func _ready() -> void:
	zoom = Vector2(FOLLOW_ZOOM, FOLLOW_ZOOM)
	position_smoothing_enabled = true
	position_smoothing_speed = 10.0
	make_current()


func _process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	global_position = player.global_position
	if not _snapped:
		reset_smoothing()
		_snapped = true
