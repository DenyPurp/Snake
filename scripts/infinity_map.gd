extends Node2D

const RADIUS := 1600.0
const HALF_WIDTH := 110.0
const SAMPLE_COUNT := 192

var start_position: Vector2 = Vector2.ZERO
var finish_position: Vector2 = Vector2.ZERO
var start_rotation: float = 0.0
var note_position: Vector2 = Vector2.ZERO
var map_bounds: Rect2 = Rect2()
var CENTER: Vector2 = Vector2.ZERO


func _ready() -> void:
	build()
	queue_redraw()


func build() -> void:
	start_position = Vector2(RADIUS, 0.0)
	finish_position = start_position
	start_rotation = PI * 0.5
	note_position = Vector2(-RADIUS, 0.0)
	CENTER = finish_position
	var outer := RADIUS + HALF_WIDTH
	map_bounds = Rect2(Vector2(-outer, -outer), Vector2(outer * 2.0, outer * 2.0))


func is_on_track(point: Vector2) -> bool:
	return absf(point.length() - RADIUS) <= HALF_WIDTH


func clamp_to_track(point: Vector2) -> Vector2:
	if is_on_track(point):
		return point
	var radius := point.length()
	if radius <= 0.001:
		return Vector2(RADIUS, 0.0)
	var clamped_radius := clampf(radius, RADIUS - HALF_WIDTH + 1.0, RADIUS + HALF_WIDTH - 1.0)
	return point * (clamped_radius / radius)


func random_track_point() -> Vector2:
	var angle := randf() * TAU
	var radial := RADIUS + randf_range(-HALF_WIDTH * 0.7, HALF_WIDTH * 0.7)
	return Vector2.RIGHT.rotated(angle) * radial


func _draw() -> void:
	draw_arc(Vector2.ZERO, RADIUS, 0.0, TAU, SAMPLE_COUNT, Color(0.16, 0.2, 0.26, 1.0), HALF_WIDTH * 2.0, true)
	draw_arc(Vector2.ZERO, RADIUS, 0.0, TAU, SAMPLE_COUNT, Color(0.28, 0.38, 0.5, 1.0), 3.0, true)
	var inner := Vector2(RADIUS - HALF_WIDTH, 0.0)
	var outer := Vector2(RADIUS + HALF_WIDTH, 0.0)
	draw_line(inner, outer, Color(0.85, 0.9, 1.0, 1.0), 4.0)
