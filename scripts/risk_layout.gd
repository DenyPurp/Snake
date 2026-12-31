extends RefCounted

const Run = preload("res://scripts/cell_run.gd")
const Tile = Run.Terrain
const Kind = Run.Kind
const SECTIONS := 14
const GATES := 16

var lap := 1
var bridges := []

var objects := {}
var terrain := {}
var patch_ids := {}
var extra := {}
var centers: Array[int] = []
var safe_lanes: Array[int] = []
var special_lanes: Array[int] = []

# Paired effects touch along the direction of travel. Ice never leads
# directly into coals, so entering ice cannot force an immediate hit.
func _init(previous = null):
	if previous!=null: lap = previous.lap+1
	if lap>=3:
		_dense_loop(previous)
		return
	var patterns := [
		[Tile.SPRING,Tile.CURSE], [Tile.SPRING,Tile.CURSE],
		[Tile.ICE,Tile.CURSE], [Tile.ICE,Tile.CURSE],
		[Tile.CURSE,Tile.COALS], [Tile.CURSE,Tile.COALS], [Tile.CURSE,Tile.ICE],
		[Tile.COALS,Tile.ICE], [Tile.COALS,Tile.ICE], [Tile.COALS,Tile.ICE],
		[Tile.ICE], [Tile.ICE], [Tile.COALS], [Tile.COALS]
	]
	patterns.shuffle()
	# Cover all three lanes in five then nine sections, leaving room to steer before
	# and after each crossing. The opening section stays optional.
	var treasure := []
	var hazards := []
	var opening := previous==null
	for i in range(3 if opening else 1,SECTIONS):
		if patterns[i].has(Tile.CURSE): treasure.append(i)
		else: hazards.append(i)
	treasure.shuffle()
	hazards.shuffle()
	var crossings := treasure.slice(0,3 if opening else 5)+hazards.slice(0,2 if opening else 4)
	# Distribute speed thresholds without replacement across the course.
	var early := range(1,SECTIONS+1)
	var late := range(SECTIONS+1,SECTIONS*2+1)
	early.shuffle()
	late.shuffle()
	var safe := 0 if previous==null else int(previous.safe_lanes.back())
	var last := 2
	for i in SECTIONS:
		var col := 6+9*i+randi_range(-1,0)
		var rows := [-1,0,1]
		var options := rows.filter(func(row): return absi(row-safe)<=1)
		if options.size()>1 and (i==0 or randf()<0.8): options.erase(safe)
		safe = 0 if opening and i==0 else options.pick_random()
		if opening and i==1: safe = [-1,1].pick_random()
		safe_lanes.append(safe)
		centers.append(col)
		rows.erase(safe)
		var choices := rows.duplicate()
		if previous!=null: choices.erase(previous.special_lanes[i])
		if choices.size()>1: choices.erase(last)
		var track: int = choices.pick_random()
		last = track
		special_lanes.append(track)
		rows.erase(track)
		var other: int = rows.front()
		var pattern: Array = patterns[i]
		var adjacent := absi(track-other)==1
		if pattern.size()==1 and not adjacent:
			pattern = [Tile.COALS,Tile.ICE]
		_main_patch(col,track,pattern)
		var slots := [-3,0,3]
		if not opening or adjacent or i%2==0 or i in crossings:
			# The second lane offers a parallel hazard, separated from
			# the exit thorn by a clear cell when steering is locked.
			var neighbor := Tile.ICE if pattern.has(Tile.COALS) else Tile.COALS
			if i in crossings and not pattern.has(Tile.CURSE): neighbor = Tile.ICE
			_strip(col-1,other,3,neighbor)
			slots[1] = -2 if neighbor==Tile.ICE else 2
		if i in crossings:
			if pattern.has(Tile.CURSE):
				_strip(col-2,safe,4,Tile.ICE)
			else:
				# Two tiles take less than one damage tick throughout the ramp.
				_strip(col-1,safe,2,Tile.CURSE)
		if randf()<0.5: slots.reverse()
		objects[Vector2i(col+slots[0],other)] = Kind.THORN
		_extra_thorn(col+slots[2],other,early[i])
		_extra_thorn(col+slots[1],other,late[i])
	_place_apples(opening)

func _row(start: int, track: int, count: int):
	for j in count:
		var cell := Vector2i(start+j,track)
		assert(not objects.has(cell))
		objects[cell] = Kind.APPLE

func _place_apples(opening: bool):
	# Only the opening of a fresh run gets the long teaching trails.
	if opening:
		_row(2,0,3)
		_row(centers[1]-2,safe_lanes[1],4)
		_row(centers[2]-1,safe_lanes[2],3)
		_row(centers[3]-1,safe_lanes[3],3)
		_row(centers[4],safe_lanes[4],2)

	# Spread pairs over the remaining sectors instead of allowing a long
	# dry spell immediately after the teaching trails.
	var pool := []
	var remaining := []
	var start_section := 5 if opening else 0
	var pairs := 5 if opening else 7
	for i in pairs:
		var low := start_section+floori(float(i)*(SECTIONS-start_section)/pairs)
		var high := start_section+floori(float(i+1)*(SECTIONS-start_section)/pairs)
		var options := range(low,high)
		options.shuffle()
		pool.append(options.pop_back())
		remaining.append_array(options)
	remaining.shuffle()
	pool.append_array(remaining)
	for n in pairs:
		var section: int = pool[n]
		var track := special_lanes[section]
		var center := centers[section]
		var candidates := []
		var purple := []
		for x in range(center-3,center+3):
			var kind: int = terrain.get(Vector2i(x,track),Tile.STONE)
			if kind not in [Tile.CURSE,Tile.ICE,Tile.COALS]: continue
			if terrain.get(Vector2i(x+1,track))!=kind: continue
			candidates.append(x)
			if kind==Tile.CURSE: purple.append(x)
		var start: int = candidates.pick_random() if purple.is_empty() else purple.pick_random()
		_row(start,track,2)
	# Scattered singles reward accurate steering without demanding damage.
	for n in range(pairs,pairs+(3 if opening else 5)):
		var section: int = pool[n]
		var center := centers[section]
		var track := special_lanes[section]
		if terrain.get(Vector2i(center-3,track))==Tile.SPRING:
			_row(center-2,track,1)
		else:
			_row(center+2,safe_lanes[section],1)

func _extra_thorn(col: int, track: int, threshold: int):
	extra[col] = [Vector2i(col,track),float(threshold)/(SECTIONS*2)]

func _main_patch(col: int, track: int, pattern: Array):
	var start := col-3
	if pattern.size()==1:
		_strip(start,track,randi_range(5,7),pattern[0])
		return
	var split := randi_range(3,4)
	if pattern[0]==Tile.CURSE: split = randi_range(4,5)
	if pattern[1]==Tile.CURSE: split = randi_range(2,3)
	_strip(start,track,split,pattern[0])
	_strip(start+split,track,7-split,pattern[1])

func _strip(start: int, track: int, count: int, kind: int):
	var id := terrain.size()
	for j in count:
		var cell := Vector2i(start+j,track)
		assert(not terrain.has(cell))
		terrain[cell] = kind
		patch_ids[cell] = id

# At full speed one cell takes 0.28 s and successive turns need 0.50 s.
# Each centre thorn has two exits: a three-cell stone gap, and a longer
# path through special terrain. Both rejoin before the next decision.
func _dense_loop(previous):
	# Non-overlapping pairs of gates, spread around the loop.
	for start in [0,5,10]:
		bridges.append(randi_range(start,start+3))
	var exits := []
	for i in range(1,GATES-1):
		if i not in bridges and i-1 not in bridges: exits.append(i)
	exits.shuffle()
	var hot_exits := exits.slice(0,3)
	var sides := [-1,1]
	for i in GATES:
		var col := 4+i*8+randi_range(0,1)
		if i==0: col = 5
		if i==GATES-1 or i in hot_exits: col = 4+i*8
		centers.append(col)
		var stone: int = sides.pick_random()
		if i-1 in bridges: stone = safe_lanes.back()
		elif i>=2 and stone==safe_lanes.back() and stone==safe_lanes[i-2]: stone = -stone
		if i==0 and previous.safe_lanes[0]==stone: stone = -stone
		safe_lanes.append(stone)
		special_lanes.append(-stone)

	var dense := lap>=4
	for i in GATES:
		var x := centers[i]
		var dodge := safe_lanes[i]
		var effect := special_lanes[i]
		objects[Vector2i(x,0)] = Kind.THORN
		objects[Vector2i(x+3,dodge)] = Kind.THORN
		if i not in bridges and i not in hot_exits:
			objects[Vector2i(x+3,effect)] = Kind.THORN
		var first := centers[i-1]+4 if dense and i>0 else x-3
		if dense and i-1 in hot_exits: first += 1
		_strip(first,dodge,x-1-first,Tile.COALS)
		var gap := centers[i+1]-x if i+1<GATES else 7
		# Two curse tiles are safe at top speed. A third asks for a
		# timely sidestep before the central thorn. Ice ends before
		# the next steering window even with the shortest gate spacing.
		_strip(x-3,0,3 if dense and i%2==0 else 2,Tile.CURSE)
		_strip(x+1,0,gap-4 if dense else 2,Tile.ICE)
		if i in bridges:
			# A spring buys a passage through a long curse. Without it
			# the player can still weave around the two centre thorns.
			_strip(first if dense else x-2,effect,x-first if dense else 2,Tile.SPRING)
			_strip(x,effect,centers[i+1]-x-1,Tile.CURSE)
		elif i-1 in bridges:
			_strip(x-1,effect,3,Tile.ICE)
		else:
			_strip(first,effect,x-first,Tile.ICE)
			_strip(x,effect,2,Tile.CURSE)
			# One clear tile to complete the turn after the second apple.
			if i in hot_exits: _strip(x+3,effect,2,Tile.COALS)
	_dense_apples()

func _dense_apples():
	var order := range(GATES)
	order.shuffle()
	for n in order.size():
		var i: int = order[n]
		var x := centers[i]
		if n<6:
			_row(x,special_lanes[i],2)
		elif n<12:
			_row(x,safe_lanes[i],1)
