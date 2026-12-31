extends RefCounted

const ORIGIN := Vector2(2304, 1536)
const MAP_SIZE := Vector2i(4608, 3072)
const STEP := 4.0
const ANCHORS := [Vector2(0,840),Vector2(1190,-460),Vector2(-1190,-460),Vector2(0,840)]
const DIRECTIONS := [Vector2.RIGHT, Vector2(-0.8,-0.6), Vector2(-0.8,0.6), Vector2.RIGHT]
# Only the middle track is used in play. The offline brush can still
# regenerate the earlier prototype's two other sets of road sprites.
const EAST := [
	[Vector2(560,640),Vector2(1010,260),Vector2(1270,-130)],
	[Vector2(700,840),Vector2(1370,630),Vector2(1580,130),Vector2(1450,-280)],
	[Vector2(660,1140),Vector2(1340,1190),Vector2(1930,780),Vector2(1970,30),Vector2(1630,-410)]
]
const NORTH := [
	[Vector2(810,-480),Vector2(0,-340),Vector2(-810,-480)],
	[Vector2(710,-820),Vector2(0,-880),Vector2(-710,-820)],
	[Vector2(950,-1040),Vector2(440,-1300),Vector2(0,-1120),Vector2(-440,-1300),Vector2(-950,-1040)]
]

var length := 0.0
var centers := PackedVector2Array()
var spans := PackedVector2Array()
var jets := PackedVector2Array()
var starts := [0.0,0.0,0.0,0.0]

func _init(variant := 1):
	_build(variant)

func _sample(section: int, choice: int) -> PackedVector2Array:
	var knots := PackedVector2Array([ANCHORS[section]])
	var inner: Array = NORTH[choice] if section == 1 else EAST[choice]
	for j in inner.size():
		var p: Vector2 = inner[-1-j] * Vector2(-1,1) if section == 2 else inner[j]
		knots.append(p)
	knots.append(ANCHORS[section+1])
	var curve := Curve2D.new()
	for i in knots.size():
		var tangent: Vector2
		if i == 0: tangent = DIRECTIONS[section]*152.0
		elif i == knots.size()-1: tangent = DIRECTIONS[section+1]*152.0
		else: tangent = (knots[i+1]-knots[i-1])*0.19
		curve.add_point(knots[i],-tangent,tangent)
	var dist := curve.get_baked_length()
	var count := roundi(dist/STEP)
	var points := PackedVector2Array()
	for i in count:
		points.append(curve.sample_baked(i*dist/count,true))
	return points

func _build(variant: int):
	for k in 3:
		var points := _sample(k,variant)
		centers.append_array(points)
		starts[k+1] = centers.size()*STEP
		for i in points.size():
			var dir: Vector2 = DIRECTIONS[k] if i == 0 else points[maxi(i-5,0)].direction_to(points[mini(i+5,points.size()-1)])
			var width := 69.0 + 29.0 * pow(sin(TAU*i/points.size()),2)
			spans.append(-dir.orthogonal()*width)
	length = centers.size()*STEP
	for k in 3:
		for side in [-1,1]:
			for offset in [-1,1]:
				var s: float = starts[k]+side*142
				jets.append(at(s,offset)+across(s).normalized()*offset*40)

func across(s: float) -> Vector2:
	var index := fposmod(s, length) / STEP
	var i := floori(index)
	return spans[i].lerp(spans[(i + 1) % spans.size()], index - i)

func at(s: float, lane: float = 0.0) -> Vector2:
	var index := fposmod(s, length) / STEP
	var i := floori(index)
	return centers[i].lerp(centers[(i + 1) % centers.size()], index - i) + across(s) * lane

func forward(s: float, lane: float = 0.0) -> Vector2:
	return (at(s + 5, lane) - at(s - 5, lane)).normalized()

func bridge(s: float) -> bool:
	for start in starts:
		if absf(s-start) < 154: return true
	return false

