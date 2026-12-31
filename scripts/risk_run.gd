extends "res://scripts/cell_run.gd"

signal ward_used
signal terrain_changed
signal patch_entered(type: int)

const Layout = preload("res://scripts/risk_layout.gd")
const Growth = preload("res://scripts/apple_growth.gd")
const Item = Growth.Item
var growth := Growth.new()
const RAMP := 78.0
const MAX_SPEED := 228.0
const SPRING_TIME := 5.0
const LOOKAHEAD := 12

var elapsed := 0.0
var intensity: float:
	get: return minf(elapsed/RAMP,1.0)
var curse_time: float:
	get: return lerpf(1.34,0.78,intensity)+0.18*growth.ranks[Item.SCALE]
var blessing := 0.0
var layout: Layout
var upcoming: Layout
var last_column := -1
var last_tile := Terrain.STONE
var spent := {}
var blocked := false
var spring_time: float:
	get: return SPRING_TIME+2.0*growth.ranks[Item.ROOT]
var ice_locked: bool:
	get:
		if ground!=Terrain.ICE: return false
		return growth.ranks[Item.FANG]==0 or spent.has(_patch_id())

func _patch_id() -> int:
	return layout.patch_ids[Vector2i(roundi(distance/pitch),roundi(lateral))]

func take_item(slot: int) -> int:
	if over: return -1
	return growth.take(slot)

func _reset_objects():
	layout = upcoming if upcoming!=null else Layout.new(layout)
	upcoming = null
	objects = layout.objects.duplicate()
	spent.clear()
	growth.ash_ready = growth.ranks[Item.ASH]>0
	last_column = -1
	last_tile = Terrain.STONE
	_refresh(0)
	terrain_changed.emit()

func terrain_at(column: int, track: int) -> int:
	var map := upcoming if upcoming!=null and column<LOOKAHEAD else layout
	return map.terrain.get(Vector2i(column,track),Terrain.STONE)

func _refresh(column: int):
	# Show the next opening before the lap marker comes into view.
	if column>=COLUMNS-LOOKAHEAD and upcoming==null:
		upcoming = Layout.new(layout)
		for cell in objects.keys():
			if cell.x<LOOKAHEAD: objects.erase(cell)
		for cell in upcoming.objects:
			if cell.x<LOOKAHEAD: objects[cell]=upcoming.objects[cell]
		terrain_changed.emit()
	_add_thorns(layout,column)
	if upcoming!=null: _add_thorns(upcoming,column-COLUMNS)

func _add_thorns(map: Layout, column: int):
	var density := inverse_lerp(SPEED,MAX_SPEED,speed)
	for key in map.extra.keys():
		if key>column+LOOKAHEAD: continue
		var candidate: Array = map.extra[key]
		if density>=candidate[1] and key>column:
			objects[candidate[0]] = Kind.THORN
			map.objects[candidate[0]] = Kind.THORN
		map.extra.erase(key)

func turn_delay() -> float:
	return COOLDOWN-0.05*growth.ranks[Item.TENDON]

func shift(side: int) -> bool:
	if growth.choosing or ice_locked: return false
	if not super(side): return false
	if ground==Terrain.ICE: spent[_patch_id()] = true
	return true

func advance(dt: float):
	if over or growth.choosing: return
	elapsed += dt
	speed = lerpf(SPEED,MAX_SPEED,intensity)
	blessing = maxf(0,blessing-dt)
	var column := floori(distance/pitch)
	if column!=last_column:
		last_column = column
		_refresh(column)
	super(dt)

func _collect(kind: int):
	if kind==Kind.APPLE:
		if growth.collect(ground): segments += 1
	elif kind==Kind.THORN:
		blocked = growth.shields>0 or growth.armor>0
		if growth.shields>0: growth.shields -= 1
		elif growth.armor>0: growth.armor -= 1
		else: segments -= 1

func _update_curse(dt: float):
	if dead: return
	var tile := ground
	if tile!=last_tile:
		last_tile = tile
		if tile==Terrain.SPRING:
			blessing = spring_time
			patch_entered.emit(tile)
		elif tile==Terrain.ICE:
			patch_entered.emit(tile)
		elif tile==Terrain.COALS:
			var id := _patch_id()
			if not spent.has(id):
				spent[id] = true
				if growth.ash_ready:
					growth.ash_ready = false
					blocked = true
				else:
					_collect(Kind.THORN)
				patch_entered.emit(tile)
	if not cursed or blessing>0:
		exposure = 0.0
		return
	exposure += dt
	if exposure >= curse_time:
		exposure -= curse_time
		if growth.wards>0 or growth.armor>0:
			if growth.wards>0: growth.wards -= 1
			else: growth.armor -= 1
			ward_used.emit()
		else:
			segments -= 1
			curse_hit.emit()
