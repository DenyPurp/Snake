extends RefCounted

# A path lists four safe lanes. Fruit is a one-row excursion which rejoins
# the path on the following beat. The middle group has a tempting wrong lane.
const PATTERNS := {
	"Ворота":     {"path":[0,0,0,1],   "fruit":1, "lane":-1},
	"Объезд":     {"path":[1,1,1,0],   "fruit":1, "lane":0},
	"Возврат":    {"path":[1,0,0,0],   "fruit":2, "lane":1},
	"Уступ":      {"path":[0,1,1,1],   "fruit":2, "lane":0},
	"Просека":    {"path":[0,0,0,0],   "fruit":1, "lane":1},
	"Перелом":    {"path":[1,1,0,-1],  "bait":0},
	"Крюк":       {"path":[1,1,0,1],   "bait":0},
	"Ступени":    {"path":[1,0,0,-1],  "bait":2},
	"Скоба":      {"path":[1,0,0,1],   "bait":2},
	"Затвор":     {"path":[1,1,0,0],   "bait":0},
	"Слалом":     {"path":[0,1,0,-1],  "fruit":1, "lane":-1},
	"Маятник":    {"path":[1,0,-1,0],  "fruit":2, "lane":1},
	"Челнок":     {"path":[1,0,1,0],   "fruit":2, "lane":-1},
	"Зигзаг":     {"path":[0,1,0,1],   "fruit":1, "lane":-1},
	"Выпад":      {"path":[0,0,1,0],   "fruit":2, "lane":-1}
}
const GROUPS := [
	["Ворота","Объезд","Возврат","Уступ","Просека"],
	["Перелом","Крюк","Ступени","Скоба","Затвор"],
	["Слалом","Маятник","Челнок","Зигзаг","Выпад"]
]
const WAVES := [0,1,0,2,2]
const ROWS := 20
const GUARDED_GAP := 112.0

class Row:
	var s: float
	var blocker: int
	var alternate: int
	var apple := false
	var guarded := false
	var double := false
	var follow := 0.0
	var paired := false

	func close_lane(lane: int):
		if alternate == lane:
			alternate = blocker
			blocker = lane

var order := []
var previous := []
var positions := []
var bags := [[],[],[]]

func _shuffle(items: Array, rng: RandomNumberGenerator):
	for i in range(items.size()-1,0,-1):
		var j := rng.randi_range(0,i)
		var tmp = items[i]
		items[i] = items[j]
		items[j] = tmp

func _deal(rng: RandomNumberGenerator):
	var next := []
	for i in WAVES.size():
		var group: int = WAVES[i]
		var bag: Array = bags[group]
		if bag.is_empty():
			bag.append_array(GROUPS[group])
			_shuffle(bag,rng)
		var options := []
		for name in GROUPS[group]:
			if name in next: continue
			if order and order[i] == name: continue
			if previous and previous[i] == name: continue
			options.append(name)
		# Prefer patterns not played recently, without repeating a slot.
		for name in bag:
			if name in options:
				options = [name]
				break
		var pick: String = options[0]
		bag.erase(pick)
		bag.append(pick)
		next.append(pick)
	previous = order
	order = next

func _distances(rng: RandomNumberGenerator, length: float, spacing: float):
	# Preserve a full unassisted turn at top speed. Concentrate the spare
	# distance at the start and after the first peak, leaving a tight finish.
	var fewest := ROWS+1
	var best := []
	for trial in 12:
		var start := rng.randf_range(435,600)
		var spare := length-start-rng.randf_range(250,345)-(ROWS-1)*spacing
		assert(spare > 0)
		var points := [0.0]
		for i in range(1,ROWS):
			var weight := 7.0 if i == 8 else (2.3 if i in [1,2,3,9,10,11,12] else 0.65)
			points.append(points.back()+weight*rng.randf_range(0.35,1.8))
		var scale_gap: float = spare/points.back()
		var overlaps := 0
		for i in ROWS:
			points[i] = start+i*spacing+points[i]*scale_gap
			for old in positions:
				if absf(points[i]-old) < 60:
					overlaps += 1
					break
		if overlaps < fewest:
			best = points
			fewest = overlaps
	positions = best

func generate(rng: RandomNumberGenerator, length: float, spacing: float, lap: int, lane: int) -> Array[Row]:
	_deal(rng)
	_distances(rng,length,spacing)
	var rows: Array[Row] = []
	# Borrow space from the last beat of each peak. The extra space before
	# the pair lets a player line up early, or spend a segment to recover.
	for i in mini(3,lap-1):
		var end: int = [7,19,15][i]
		positions[end-1] = positions[end]-rng.randf_range(246,268)
	var last := lane
	for wave in WAVES.size():
		var pattern: Dictionary = PATTERNS[order[wave]]
		var side := 1 if rng.randi_range(0,1) else -1
		if absi(pattern.path[0]*side-last)>1: side *= -1
		var start := rows.size()
		var has_fruit := wave != 1
		var candidates := []
		var bait: int = pattern.get("bait",-2) if lap >= 3 else -2
		for j in 4:
			var safe: int = pattern.path[j]*side
			var row := Row.new()
			row.s = positions[rows.size()]
			row.apple = has_fruit and j == pattern.fruit
			if row.apple:
				row.alternate = pattern.lane*side
				row.blocker = -safe-row.alternate
			elif j == bait:
				# The far opening costs two turns to reach the next gate.
				row.alternate = -pattern.path[j+1]*side
				row.blocker = -safe-row.alternate
			else:
				var others := [-1,0,1]
				others.erase(safe)
				row.blocker = last if last != safe else others[rng.randi_range(0,1)]
				row.alternate = -safe-row.blocker
				if j == bait+1: row.double = true
				else: candidates.append(rows.size())
			rows.append(row)
			last = safe
		if has_fruit:
			var fruit: int = start+pattern.fruit
			rows[fruit-1].close_lane(rows[fruit].alternate)
			rows[fruit+1].close_lane(rows[fruit].alternate)
		_shuffle(candidates,rng)
		if wave in [1,3,4]:
			rows[candidates[0]].guarded = true
		var density: int = [lap-1,lap+1,0,lap,lap+1][wave]
		var doubles := clampi(density,0,candidates.size())
		for j in doubles:
			var row: Row = rows[candidates[j]]
			row.double = true
			if wave in [1,3,4] and j < lap and not row.guarded:
				row.follow = rng.randf_range(88,115)
				row.paired = j < lap-2
	return rows
