extends SceneTree
const Run = preload("res://scripts/bog_run.gd")
const DT := 1.0 / 60

func _initialize():
	var game := Run.new()
	game.tokens.clear()
	game.intro = 0
	game.move(game.course.at(0))
	assert(game.segments == 3 and game.size_index == 0)
	assert(game.shift(-1))
	for i in 59: game.advance(DT)
	assert(game.cooldown>0)
	game.advance(DT)
	assert(game.shift(1))
	for i in 30: game.advance(DT)
	assert(game.lateral == 0.0)
	var log_block := Run.Token.new(game.s+40,0,Run.Kind.LOG,game.course)
	game.tokens.append(log_block)
	for i in 30: game.advance(DT)
	assert(game.blocked and game.segments == 2 and game.links.size() == 2)
	var stopped_at := game.s
	for i in 90: game.advance(DT)
	assert(game.blocked and game.segments == 2 and game.s == stopped_at)
	assert(game.shift(1))
	for i in 40: game.advance(DT)
	assert(not game.blocked and game.s > log_block.s)
	for i in range(3,11):
		game.resolve(Run.Token.new(0,0,Run.Kind.FRUIT,game.course))

		assert(game.size_index == (0 if i<5 else (1 if i<10 else 2)))
		if i in [3,5,10]:
			var old_speed := game.speed
			game.advance(DT)
			if i > 3: assert(game.speed > old_speed and game.speed < Run.SPEEDS[game.size_index])
			for j in 59: game.advance(DT)
			var start := game.s
			for j in 60: game.advance(DT)
			assert(is_equal_approx(game.s-start, float({3:150,5:175,10:200}[i])))
	var breakable := Run.Token.new(game.s+40,game.lane,Run.Kind.LOG,game.course)
	game.tokens.append(breakable)
	for i in 30: game.advance(DT)
	assert(breakable.destroyed and not game.blocked and game.s > breakable.s)
	assert(game.segments == 9 and game.surge_left == 0)
	game.resolve(Run.Token.new(0,0,Run.Kind.FRUIT,game.course))
	var briar := Run.Token.new(game.s+40,game.lane,Run.Kind.THORNS,game.course)
	game.tokens.append(briar)
	for i in 40: game.advance(DT)
	assert(briar.destroyed and game.segments == 9 and game.surge_left > 0)
	assert(game.speed > 200)
	for i in 100: game.advance(DT)
	assert(game.surge_left == 0 and game.speed == 175)
	game.segments = 11
	assert(is_equal_approx(game.cruise_speed,204.0))
	game.lap = 2
	assert(is_equal_approx(game.cruise_speed,204.0*1.10))
	game.segments = 30
	game.lap = 100
	assert(game.cruise_speed == Run.CRUISE_LIMIT)
	game.resolve(Run.Token.new(0,0,Run.Kind.THORNS,game.course))
	assert(game.surge_speed == Run.SPEED_LIMIT and game.segments == 29)
	game.resolve(Run.Token.new(0,0,Run.Kind.PIT,game.course))
	assert(game.dead)
	game = Run.new()
	for i in 3: game.resolve(Run.Token.new(0,0,Run.Kind.THORNS,game.course))
	assert(game.dead and game.segments == 0)
	game = Run.new()
	game.intro = 0
	game.segments = 5
	game.tokens.clear()
	for i in 60: game.advance(DT)
	game.tokens.append(Run.Token.new(game.s+40,0,Run.Kind.LOG,game.course))
	for i in 60: game.advance(DT)
	assert(game.segments == 4 and game.speed == 150 and game.blocked)
	game.resolve(Run.Token.new(0,0,Run.Kind.THORNS,game.course))
	assert(game.segments == 3 and game.surge_left == 0)
	game.segments = 1
	game.resolve(Run.Token.new(0,0,Run.Kind.LOG,game.course))
	assert(game.dead and game.cause.begins_with("Завал"))
	for i in range(0,int(game.course.length),2):
		assert(game.course.across(i).length() > 60)
		for j in [-1,0,1]:
			assert(game.course.at(i,j).distance_to(game.course.at(i+1,j)) < 4)
	verify_layouts()
	verify_dodges()
	verify_maneuvers()
	for seed_id in 4:
		for full_speed in [false,true]:
			for collect in [false,true]:
				assert(drive(seed_id,full_speed,collect))
	print("PASS: 16 runs, regular and max speed, no fruit and 4 optional fruit, exit and continue")
	quit()

func verify_layouts():
	var g := Run.new(8127)
	var seen := {}
	var patterns := {}
	var choices := 0
	var last := []
	var older := []
	for lap in range(1,501):
		if lap>1:
			g.lap = lap
			g.lane = g.rng.randi_range(-1,1)
			g.populate()
		var order := g.layout.order
		assert(order.size() == 5)
		for j in 5:
			patterns[order[j]] = true
			assert(order.count(order[j]) == 1)
			if last: assert(order[j] != last[j])
			if older: assert(order[j] != older[j])
		older = last
		last = order
		var signature := []
		var fruit := 0
		for t in g.tokens:
			signature.append([roundi(t.s),t.lane,t.kind])
			if t.kind == Run.Kind.FRUIT: fruit += 1
		assert(fruit == 7)
		assert(not seen.has(signature))
		seen[signature] = true
		for mask in 16:
			assert(not plan_route(g,mask).is_empty())
			choices += 1
	assert(patterns.size() == 15)
	print("PASS: ",seen.size()," distinct laps, 15 patterns, ",choices," fruit routes")

func test_dodge(speed: float, lead: float, expected: bool, mode := ""):
	var g := Run.new(93)
	g.intro = 0
	g.speed = speed
	g.surge_speed = speed
	g.surge_left = 5
	g.tokens.clear()
	var gate := speed*lead + Run.HIT_REACH
	var t := Run.Token.new(gate,0,Run.Kind.THORNS,g.course)
	g.tokens.append(t)
	if mode == "fruit": t.kind = Run.Kind.FRUIT
	if mode == "both": g.tokens.append(Run.Token.new(gate,1,Run.Kind.LOG,g.course))
	if mode == "plain": assert(g.in_window(t)==expected)
	assert(g.shift(1))
	for i in 25: g.advance(DT)
	assert((g.perfect_left>0) == expected)
	if expected:
		assert(g.segments == 3 and not g.blocked)
		assert(is_equal_approx(g.active_cd,0.5))
		assert(g.cooldown>0)
		for i in 5: g.advance(DT)
		assert(g.shift(-1))
		assert(g.cooldown == Run.COOLDOWN)
	elif lead < 0.1 and mode == "plain":
		assert(g.segments == 2)

func verify_dodges():
	for speed in [150.0,210.0,320.0]:
		for lead in [0.16,0.25,0.34]: test_dodge(speed,lead,true,"plain")
		for lead in [0.08,0.37]: test_dodge(speed,lead,false,"plain")
		for mode in ["fruit","both"]: test_dodge(speed,0.25,false,mode)
	print("PASS: turn timing and recovery")

# Solve using actual tokens only. Each bit requires collecting or skipping a fruit.
func plan_route(g: Run, mask: int) -> Dictionary:
	var rows := {}
	var fruit := 0
	var guarded := 0
	var apple_lanes := {}
	var last := -INF
	var choices := {g.lane: []}
	for token in g.tokens:
		if token.kind == Run.Kind.FRUIT:
			if token.s != last:
				assert(is_equal_approx(token.s-last,112.0) and token.lane not in rows[last])
				guarded += 1
				continue
			assert(token.lane in rows[last] and rows[last].size() == 2)
			apple_lanes[last] = token.lane
			fruit += 1
			continue
		# Follow-up obstacles extend the same barrier.
		if token.s - last > 150:
			assert(token.s - last >= 245.99)
			last = token.s
			rows[last] = [-1,0,1]
		rows[last].erase(token.lane)
	assert(guarded == 3 and fruit == 4 and rows.size() == Run.Layout.ROWS)
	var distances := rows.keys()
	for i in distances.size():
		var row: float = distances[i]
		if apple_lanes.has(row):
			var apple: int = apple_lanes[row]
			assert(i > 0 and i+1 < distances.size())
			assert(apple not in rows[distances[i-1]] and apple not in rows[distances[i+1]])
			if mask & 1:
				rows[row] = [apple]
			else:
				rows[row].erase(apple)
			mask >>= 1
		var available := {}
		for a in choices:
			for b in rows[row]:
				if absi(a-b) <= 1: available[b] = choices[a]+[b]
		choices = available
		assert(not choices.is_empty())
	var path: Array = choices.values()[0]
	for row in rows: rows[row] = path.pop_front()
	return rows

func verify_maneuvers():
	for speed in [150.0,210.0,320.0]:
		for kind in [Run.Kind.THORNS,Run.Kind.LOG,Run.Kind.PIT]:
			for lead in [0.08,0.17,0.23]:
				var g := Run.new(77)
				g.tokens.clear()
				g.intro = 0
				g.speed = speed
				var s: float = Run.HIT_REACH+speed*lead
				var t := Run.Token.new(s,0,kind,g.course)
				g.tokens.append(t)
				g.tokens.append(Run.Token.new(s+92,0,Run.Kind.PIT,g.course))
				g.tokens.append(Run.Token.new(s+112,0,Run.Kind.FRUIT,g.course))
				var exact: bool = lead <= Run.DASH_WINDOW
				assert(g.dash_window(t) == exact)
				assert(g.dash() and g.segments == 2 and not g.dash())
				for i in 15: g.advance(DT)
				assert(is_equal_approx(g.s,Run.DASH_DISTANCE))
				assert(t.destroyed and g.tokens[1].destroyed and not g.dead)
				assert(g.apples == 1 and g.segments == (4 if exact else 3))
				assert(not g.dash())
	var g := Run.new(54)
	assert(not g.dash())
	g.intro = 0
	g.tokens.clear()
	assert(g.shift(-1) and not g.shift(-1) and g.segments == 3)
	for i in 6: g.advance(DT)
	var lateral := g.lateral
	assert(g.shift(1) and g.segments == 2 and g.lateral == lateral)
	assert(g.turn_time == Run.FAST_TURN)
	for i in 12: g.advance(DT)
	assert(g.lateral == 0 and g.shift(1) and g.segments == 1)
	assert(not g.shift(-1) and not g.dash() and g.segments == 1)
	for i in 60: g.advance(DT)
	assert(g.shift(-1) and not g.dead and g.segments == 1)
	g = Run.new(80)
	g.intro = 0
	g.tokens.clear()
	assert(g.dash())
	for i in 70: g.advance(DT)
	assert(g.segments == 2 and g.dash())
	assert(g.segments == 1 and not g.dash())
	g = Run.new(81)
	g.intro = 0
	g.tokens.clear()
	g.tokens.append(Run.Token.new(35,0,Run.Kind.LOG,g.course))
	for i in 10: g.advance(DT)
	assert(g.blocked and g.segments == 2 and g.dash())
	for i in 16: g.advance(DT)
	assert(not g.blocked and g.segments == 1)
	print("PASS: dash cost, 27 timing cases, one refund, paid turns, last segment and blocked log")

func drive(seed_id: int, full_speed: bool, collect: bool) -> bool:
	var g := Run.new(seed_id)
	g.intro = 0
	if full_speed:
		g.speed = Run.SPEED_LIMIT
		g.surge_speed = Run.SPEED_LIMIT
		g.surge_left = 1000.0
	g.segments = 3 if collect else 1
	var end_lap := 6 if collect else 5
	for lap in range(1,end_lap+1):
		var rows := plan_route(g,15 if collect else 0)
		# Work backwards to anticipate the compressed pairs without paying.
		var moves := []
		var lane := g.lane
		for distance in rows:
			if lane != rows[distance]:
				lane = rows[distance]
				moves.append([distance-96,lane])
		for i in range(moves.size()-2,-1,-1):
			moves[i][0] = minf(moves[i][0],moves[i+1][0]-330.0)
		var ticks := 0
		while g.lap == lap:
			if g.at_exit:
				assert(lap >= 5 and not g.dash() and not g.shift(1))
				assert(g.apples == (lap*4 if collect else 0))
				assert(g.segments == (3+g.apples if collect else 1))
				g.finish(lap==end_lap)
				if lap==end_lap: return g.won
			if moves and g.s >= moves[0][0]:
				assert(g.cooldown <= 0.00001)
				assert(g.shift(moves.pop_front()[1]-g.lane))
			g.advance(DT)
			ticks += 1
			assert(not g.dead and not g.blocked and ticks < 4500)
	return false
