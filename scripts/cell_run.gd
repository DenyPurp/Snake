extends RefCounted

const Course = preload("res://scripts/bog_course.gd")
const COLUMNS := 128
const LANE_WIDTH := 64.0
const SPEED := 150.0
const TURN_TIME := 0.30
const COOLDOWN := 0.50
const DRAIN := 1.0
const START_SIZE := 3

enum Kind { APPLE, THORN, WARD }
enum Terrain { STONE, CURSE, ICE, COALS, SPRING }
# One fixed loop. Each coordinate is (column, lane); +1 is the outer bank.
const CELLS := {
	Kind.APPLE: [
		Vector2i(4,-1), Vector2i(13,1), Vector2i(23,0), Vector2i(34,-1),
		Vector2i(44,1), Vector2i(60,1), Vector2i(74,0), Vector2i(86,-1),
		Vector2i(99,1), Vector2i(111,0), Vector2i(122,-1)
	],
	Kind.THORN: [
		Vector2i(6,0), Vector2i(10,-1), Vector2i(15,0), Vector2i(19,1),
		Vector2i(21,-1), Vector2i(26,0), Vector2i(29,1), Vector2i(31,-1),
		Vector2i(35,0), Vector2i(38,1), Vector2i(41,-1), Vector2i(46,0),
		Vector2i(49,1), Vector2i(51,-1), Vector2i(56,0), Vector2i(59,-1),
		Vector2i(63,0), Vector2i(63,-1), Vector2i(67,1), Vector2i(70,-1),
		Vector2i(73,1), Vector2i(77,0), Vector2i(80,1), Vector2i(83,0),
		Vector2i(88,-1), Vector2i(88,1), Vector2i(92,0), Vector2i(95,-1),
		Vector2i(98,0), Vector2i(98,-1), Vector2i(102,1), Vector2i(105,0),
		Vector2i(109,-1), Vector2i(109,1), Vector2i(113,0), Vector2i(116,-1),
		Vector2i(116,0), Vector2i(120,1), Vector2i(124,0)
	],
	Kind.WARD: [Vector2i(53,0)]
}

signal contact(kind: int)
signal curse_hit

var course := Course.new()
var pitch := course.length / COLUMNS
var distance := 0.0
var speed := SPEED
var lap := 1
var segments := START_SIZE
var lane := 0
var lateral := 0.0
var from_lane := 0
var cooldown := 0.0
var turn_interval := COOLDOWN
var exposure := 0.0
var protected := false
var finished := false
var dead: bool:
	get: return segments == 0
var over: bool:
	get: return dead or finished
var cursed: bool:
	get: return not protected and ground == Terrain.CURSE
var ground: int:
	get: return terrain_at(posmod(roundi(distance/pitch),COLUMNS),roundi(lateral))
var objects := {}
var head := Vector2.ZERO
var direction := Vector2.RIGHT
var trail := PackedVector2Array()
var links := PackedVector2Array()

func _init():
	_reset_objects()
	for i in range(32,-1,-1): _move(at(-i*3.0))

func _reset_objects():
	objects.clear()
	for kind in CELLS:
		if kind == Kind.WARD and protected: continue
		for cell in CELLS[kind]:
			assert(not objects.has(cell))
			objects[cell] = kind

func terrain_at(_column: int, track: int) -> int:
	return Terrain.CURSE if track==1 else Terrain.STONE

func at(s: float, track := 0.0) -> Vector2:
	return course.at(s) + course.across(s).normalized()*LANE_WIDTH*track

func center(cell: Vector2i) -> Vector2:
	return at(cell.x*pitch,cell.y)

func turn_delay() -> float:
	return COOLDOWN

func shift(side: int) -> bool:
	if over or cooldown > 0.00001 or absi(side) != 1 or absi(lane+side) > 1:
		return false
	from_lane = lane
	lane += side
	turn_interval = turn_delay()
	cooldown = turn_interval
	return true

func _wrap():
	distance -= course.length
	lap += 1
	_reset_objects()

func _collect(kind: int):
	match kind:
		Kind.APPLE: segments += 1
		Kind.THORN: segments -= 1
		Kind.WARD: protected = true

func advance(dt: float):
	if over: return
	cooldown = maxf(0,cooldown-dt)
	lateral = lerpf(from_lane,lane,smoothstep(0,TURN_TIME,turn_interval-cooldown))
	distance += speed*dt
	if distance >= course.length:
		_wrap()
		if finished:
			_move(at(distance,lateral))
			return

	# Only objects snap to the grid. Test the head against cell centres
	# throughout a turn, independently of when the input was received.
	var p := at(distance,lateral)
	var column := roundi(distance/pitch)
	for i in range(column-1,column+2):
		var cell := Vector2i(posmod(i,COLUMNS),roundi(lateral))
		if not objects.has(cell): continue
		var kind: int = objects[cell]
		var reach := 26.0 if kind == Kind.THORN else 23.0
		if p.distance_to(center(cell)) > reach: continue
		objects.erase(cell)
		_collect(kind)
		contact.emit(kind)
		break

	_update_curse(dt)
	_move(p)

func _update_curse(dt: float):
	if cursed and not dead:
		exposure += dt
		if exposure >= DRAIN-0.00001:
			exposure = maxf(0,exposure-DRAIN)
			segments -= 1
			curse_hit.emit()
	else:
		exposure = 0.0

func _move(p: Vector2):
	if not trail.is_empty(): direction = head.direction_to(p)
	head = p
	trail.insert(0,p)
	links.resize(segments)
	var index := 0
	var left := 0.0
	for j in segments:
		left += 15.0
		while index+1 < trail.size():
			var span := trail[index].distance_to(trail[index+1])
			if span >= left: break
			left -= span
			index += 1
		links[j] = trail[index]
		if index+1 < trail.size(): links[j] = trail[index].move_toward(trail[index+1],left)
	if trail.size() > index+64: trail.resize(index+64)
