extends Node2D

const SCALE := 3
const CELL := 16.0
const HALF_WIDTH := 28.0
const CENTER := Vector2.ZERO

var polylines: Array[PackedVector2Array] = []
var start_position: Vector2 = Vector2.ZERO
var start_rotation: float = 0.0
var note_position: Vector2 = Vector2.ZERO
var map_bounds: Rect2 = Rect2()


func _ready() -> void:
	build()
	queue_redraw()


func build() -> void:
	polylines.clear()
	var left_upper := _world_path([
		Vector2i(0, 0), Vector2i(0, -2), Vector2i(-3, -5), Vector2i(-7, -8),
		Vector2i(-12, -8), Vector2i(-16, -5), Vector2i(-18, -2), Vector2i(-18, 0),
	])
	var left_lower := _world_path([
		Vector2i(0, 0), Vector2i(-2, 0), Vector2i(-5, 3), Vector2i(-9, 7),
		Vector2i(-13, 8), Vector2i(-16, 5), Vector2i(-18, 2), Vector2i(-18, 0),
	])
	var right_upper := _world_path([
		Vector2i(0, 0), Vector2i(2, 0), Vector2i(5, -3), Vector2i(9, -7),
		Vector2i(13, -8), Vector2i(16, -5), Vector2i(18, -2), Vector2i(18, 0),
	])
	var right_lower := _world_path([
		Vector2i(0, 0), Vector2i(0, 2), Vector2i(3, 5), Vector2i(7, 8),
		Vector2i(12, 8), Vector2i(16, 5), Vector2i(18, 2), Vector2i(18, 0),
	])
	polylines.append(left_upper)
	polylines.append(left_lower)
	polylines.append(right_upper)
	polylines.append(right_lower)

	var left_join: Vector2 = left_upper[left_upper.size() / 2]
	var right_join: Vector2 = right_upper[right_upper.size() / 2]
	polylines.append(_points_through([
		_cell_to_world(Vector2i(-18, 0)),
		_cell_to_world(Vector2i(-14, -3)),
		left_join,
	]))
	polylines.append(_points_through([
		_cell_to_world(Vector2i(18, 0)),
		_cell_to_world(Vector2i(14, -3)),
		right_join,
	]))

	var start_index := clampi(left_lower.size() / 2, 1, left_lower.size() - 2)
	start_position = left_lower[start_index]
	var ahead := left_lower[start_index + 1]
	start_rotation = (ahead - start_position).angle()

	var note_index := clampi(right_upper.size() / 2, 0, right_upper.size() - 1)
	note_position = right_upper[note_index]
	map_bounds = _compute_bounds()


func is_on_track(point: Vector2) -> bool:
	return distance_to_track(point) <= HALF_WIDTH


func distance_to_track(point: Vector2) -> float:
	var best := INF
	for line in polylines:
		for i in range(line.size() - 1):
			best = minf(best, _distance_to_segment(point, line[i], line[i + 1]))
	return best


func clamp_to_track(point: Vector2) -> Vector2:
	if is_on_track(point):
		return point
	var nearest := point
	var best := INF
	for line in polylines:
		for i in range(line.size() - 1):
			var candidate := _closest_on_segment(point, line[i], line[i + 1])
			var dist := point.distance_to(candidate)
			if dist < best:
				best = dist
				nearest = candidate
	var offset := point - nearest
	if offset.length() <= 0.001:
		return nearest
	return nearest + offset.normalized() * (HALF_WIDTH - 1.0)


func random_track_point() -> Vector2:
	var line: PackedVector2Array = polylines[randi() % polylines.size()]
	var index := randi() % line.size()
	var point := line[index]
	var sideways := Vector2.RIGHT.rotated(randf() * TAU) * randf_range(-HALF_WIDTH * 0.45, HALF_WIDTH * 0.45)
	var placed := point + sideways
	if is_on_track(placed):
		return placed
	return point


func _cell_to_world(cell: Vector2i) -> Vector2:
	return Vector2(cell.x * SCALE * CELL, cell.y * SCALE * CELL)


func _world_path(waypoints: Array) -> PackedVector2Array:
	var cells: Array[Vector2i] = []
	for i in range(waypoints.size() - 1):
		var line := _ortho_line(waypoints[i], waypoints[i + 1])
		if not cells.is_empty():
			line.remove_at(0)
		cells.append_array(line)
	var points := PackedVector2Array()
	for cell in cells:
		points.append(_cell_to_world(cell))
	return points


func _points_through(points: Array) -> PackedVector2Array:
	var packed := PackedVector2Array()
	for point in points:
		packed.append(point)
	return packed


func _ortho_line(from_cell: Vector2i, to_cell: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = [from_cell]
	var cursor := from_cell
	var guard := 0
	while cursor != to_cell and guard < 2000:
		guard += 1
		var dx := to_cell.x - cursor.x
		var dy := to_cell.y - cursor.y
		if dx != 0 and (dy == 0 or absi(dx) >= absi(dy)):
			cursor.x += 1 if dx > 0 else -1
		elif dy != 0:
			cursor.y += 1 if dy > 0 else -1
		else:
			cursor.x += 1 if dx > 0 else -1
		cells.append(cursor)
	return cells


func _compute_bounds() -> Rect2:
	var bounds := Rect2(start_position, Vector2.ZERO)
	for line in polylines:
		for point in line:
			bounds = bounds.expand(point)
	return bounds.grow(HALF_WIDTH)


func _distance_to_segment(point: Vector2, a: Vector2, b: Vector2) -> float:
	return point.distance_to(_closest_on_segment(point, a, b))


func _closest_on_segment(point: Vector2, a: Vector2, b: Vector2) -> Vector2:
	var span := b - a
	var length_sq := span.length_squared()
	if length_sq <= 0.0001:
		return a
	var t := clampf((point - a).dot(span) / length_sq, 0.0, 1.0)
	return a + span * t


func _draw() -> void:
	for line in polylines:
		if line.size() < 2:
			continue
		draw_polyline(line, Color(0.16, 0.2, 0.26, 1.0), HALF_WIDTH * 2.0, true)
		draw_polyline(line, Color(0.28, 0.38, 0.5, 1.0), 3.0, true)
	draw_circle(CENTER, 10.0, Color(0.55, 0.72, 0.9, 1.0))
