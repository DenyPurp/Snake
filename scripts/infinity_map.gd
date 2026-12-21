extends Node2D

const RADIUS := 1600.0
const HALF_WIDTH := 110.0
const SAMPLE_COUNT := 192
const TILE := 16.0
const WALL_SPEED := 120.0
const WALL_GAP := 72.0
const ATLAS := preload("res://assets/photo_2025-10-08_15-44-50.jpg")
const FLOOR_TILES := [Vector2i(3, 5), Vector2i(4, 5), Vector2i(6, 1)]
const WALL_TILES := [Vector2i(1, 1), Vector2i(2, 1), Vector2i(7, 3)]
const TILE_MODULATE := Color(0.42, 0.36, 0.30, 1.0)

var start_position: Vector2 = Vector2.ZERO
var finish_position: Vector2 = Vector2.ZERO
var start_rotation: float = 0.0
var note_position: Vector2 = Vector2.ZERO
var map_bounds: Rect2 = Rect2()
var CENTER: Vector2 = Vector2.ZERO
var wall_progress: float = -WALL_GAP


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
	wall_progress = -WALL_GAP


func is_on_track(point: Vector2) -> bool:
	return absf(point.length() - RADIUS) <= HALF_WIDTH


func hits_map_wall(point: Vector2, radius: float = 6.0) -> bool:
	var dist := point.length()
	return dist - radius <= RADIUS - HALF_WIDTH or dist + radius >= RADIUS + HALF_WIDTH


func progress_delta(from_point: Vector2, to_point: Vector2) -> float:
	var from_angle := from_point.angle()
	var to_angle := to_point.angle()
	var delta := wrapf(to_angle - from_angle, -PI, PI)
	return delta * RADIUS


func advance_wall(delta: float) -> void:
	wall_progress += WALL_SPEED * delta
	queue_redraw()


func wall_catches(snake_progress: float) -> bool:
	return snake_progress <= wall_progress


func random_track_point() -> Vector2:
	var angle := randf() * TAU
	var radial := RADIUS + randf_range(-HALF_WIDTH * 0.55, HALF_WIDTH * 0.55)
	return Vector2.RIGHT.rotated(angle) * radial


func _draw() -> void:
	_draw_tiles()
	draw_arc(Vector2.ZERO, RADIUS - HALF_WIDTH, 0.0, TAU, SAMPLE_COUNT, Color(0.18, 0.12, 0.08, 1.0), 4.0, true)
	draw_arc(Vector2.ZERO, RADIUS + HALF_WIDTH, 0.0, TAU, SAMPLE_COUNT, Color(0.18, 0.12, 0.08, 1.0), 4.0, true)
	var inner := Vector2(RADIUS - HALF_WIDTH, 0.0)
	var outer := Vector2(RADIUS + HALF_WIDTH, 0.0)
	draw_line(inner, outer, Color(0.85, 0.9, 1.0, 1.0), 4.0)
	_draw_chase_wall()


func _draw_tiles() -> void:
	var inner := RADIUS - HALF_WIDTH
	var outer := RADIUS + HALF_WIDTH
	var radial := inner
	while radial <= outer:
		var circumference := TAU * radial
		var steps := maxi(8, int(circumference / TILE))
		for i in range(steps):
			var angle := TAU * float(i) / float(steps)
			var center := Vector2.RIGHT.rotated(angle) * radial
			var tile: Vector2i = FLOOR_TILES[i % FLOOR_TILES.size()]
			if radial <= inner + TILE * 0.5 or radial >= outer - TILE * 0.5:
				tile = WALL_TILES[i % WALL_TILES.size()]
			var region := Rect2(tile.x * 8, tile.y * 8, 8, 8)
			var dest := Rect2(center - Vector2(TILE, TILE) * 0.5, Vector2(TILE, TILE))
			draw_texture_rect_region(ATLAS, dest, region, TILE_MODULATE)
		radial += TILE


func _draw_chase_wall() -> void:
	var angle := wall_progress / RADIUS
	var direction := Vector2.RIGHT.rotated(angle)
	var inner := direction * (RADIUS - HALF_WIDTH)
	var outer := direction * (RADIUS + HALF_WIDTH)
	draw_line(inner, outer, Color(0.55, 0.08, 0.08, 1.0), 10.0)
