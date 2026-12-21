extends Camera2D

const FOLLOW_ZOOM := 2.0
const MIN_ZOOM := 0.35
const FIT_MARGIN := 18.0
const ZOOM_STEP := 0.08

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
	_fit_snake(player)
	if not _snapped:
		reset_smoothing()
		_snapped = true


func _fit_snake(player: Node2D) -> void:
	var target := FOLLOW_ZOOM
	if player.has_method("body_points"):
		var view := get_viewport_rect().size
		var extent := Vector2.ZERO
		for point in player.body_points():
			var body_offset: Vector2 = point - player.global_position
			extent.x = maxf(extent.x, absf(body_offset.x))
			extent.y = maxf(extent.y, absf(body_offset.y))
		var width := 8.0
		if player.has_method("body_width"):
			width = 8.0 * float(player.body_width())
		extent += Vector2(width + FIT_MARGIN, width + FIT_MARGIN)
		if extent.x > 1.0:
			target = minf(target, (view.x * 0.5) / extent.x)
		if extent.y > 1.0:
			target = minf(target, (view.y * 0.5) / extent.y)
		target = clampf(target, MIN_ZOOM, FOLLOW_ZOOM)
	var next := zoom.x
	if next > target:
		next = maxf(target, next - ZOOM_STEP)
	elif next < target:
		next = minf(target, next + ZOOM_STEP)
	zoom = Vector2(next, next)
