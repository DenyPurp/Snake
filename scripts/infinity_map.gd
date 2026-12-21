extends Node2D

const CELL := 14
const CENTER := Vector2i(0, 0)
const LEFT_NODE := Vector2i(-18, 0)
const RIGHT_NODE := Vector2i(18, 0)

var neighbors: Dictionary = {}
var path_cells: Array[Vector2i] = []


func _ready() -> void:
	build()
	queue_redraw()


func build() -> void:
	neighbors.clear()
	path_cells.clear()

	var left_upper: Array[Vector2i] = [
		Vector2i(0, 0), Vector2i(0, -2), Vector2i(-3, -5), Vector2i(-7, -8),
		Vector2i(-12, -8), Vector2i(-16, -5), Vector2i(-18, -2), Vector2i(-18, 0),
	]
	var left_lower: Array[Vector2i] = [
		Vector2i(0, 0), Vector2i(-2, 0), Vector2i(-5, 3), Vector2i(-9, 7),
		Vector2i(-13, 8), Vector2i(-16, 5), Vector2i(-18, 2), Vector2i(-18, 0),
	]
	var right_upper: Array[Vector2i] = [
		Vector2i(0, 0), Vector2i(2, 0), Vector2i(5, -3), Vector2i(9, -7),
		Vector2i(13, -8), Vector2i(16, -5), Vector2i(18, -2), Vector2i(18, 0),
	]
	var right_lower: Array[Vector2i] = [
		Vector2i(0, 0), Vector2i(0, 2), Vector2i(3, 5), Vector2i(7, 8),
		Vector2i(12, 8), Vector2i(16, 5), Vector2i(18, 2), Vector2i(18, 0),
	]

	var lu := _add_waypoints(left_upper)
	_add_waypoints(left_lower)
	var ru := _add_waypoints(right_upper)
	_add_waypoints(right_lower)

	var left_join: Vector2i = lu[lu.size() / 2]
	var right_join: Vector2i = ru[ru.size() / 2]
	_add_waypoints([LEFT_NODE, Vector2i(-14, -3), left_join])
	_add_waypoints([RIGHT_NODE, Vector2i(14, -3), right_join])

	for cell in neighbors.keys():
		path_cells.append(cell)


func is_path_cell(cell: Vector2i) -> bool:
	return neighbors.has(cell)


func is_node(cell: Vector2i) -> bool:
	return neighbors.has(cell) and neighbors[cell].size() != 2


func get_neighbors(cell: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if not neighbors.has(cell):
		return result
	for item in neighbors[cell]:
		result.append(item)
	return result


func cell_to_world(cell: Vector2i) -> Vector2:
	return Vector2(cell.x * CELL, cell.y * CELL)


func note_cell() -> Vector2i:
	return Vector2i(16, -5)


func start_head_cell() -> Vector2i:
	return Vector2i(-13, 8)


func start_prev_cell() -> Vector2i:
	return Vector2i(-13, 7)


func _add_waypoints(waypoints: Array) -> Array[Vector2i]:
	var path: Array[Vector2i] = []
	for i in range(waypoints.size() - 1):
		var line := _ortho_line(waypoints[i], waypoints[i + 1])
		if not path.is_empty():
			line.remove_at(0)
		path.append_array(line)
	for i in range(path.size() - 1):
		_link(path[i], path[i + 1])
	return path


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


func _link(a: Vector2i, b: Vector2i) -> void:
	if a == b:
		return
	if not neighbors.has(a):
		neighbors[a] = []
	if not neighbors.has(b):
		neighbors[b] = []
	if not neighbors[a].has(b):
		neighbors[a].append(b)
	if not neighbors[b].has(a):
		neighbors[b].append(a)


func _draw() -> void:
	for cell in path_cells:
		var origin := cell_to_world(cell) - Vector2(CELL, CELL) * 0.5
		var color := Color(0.18, 0.22, 0.28, 1.0)
		if is_node(cell):
			color = Color(0.32, 0.42, 0.55, 1.0)
		if cell == CENTER:
			color = Color(0.55, 0.72, 0.9, 1.0)
		draw_rect(Rect2(origin, Vector2(CELL - 1, CELL - 1)), color)
		for nxt in neighbors[cell]:
			if nxt.x < cell.x or (nxt.x == cell.x and nxt.y < cell.y):
				continue
			draw_line(cell_to_world(cell), cell_to_world(nxt), Color(0.28, 0.36, 0.46, 1.0), 3.0)
