extends RefCounted

enum Kind { FRUIT, LOG, THORNS, PIT }
const Course = preload("res://scripts/bog_course.gd")
const TURN_TIME := 0.30
const COOLDOWN := 1.0
const SPEEDS := [150.0, 175.0, 200.0]
const LAP_GAIN := 0.10
const MAX_LAP_BONUS := 0.70
const CRUISE_LIMIT := 300.0
const SPEED_LIMIT := 320.0
const SURGE_DURATION := 1.25
const SPEED_CHANGE := 85.0
const INTRO := 4.2
const Layout = preload("res://scripts/bog_layout.gd")
const EXIT_LAP := 5
const DASH_DISTANCE := 210.0
const DASH_TIME := 0.25
const DASH_CD := 1.15
const DASH_WINDOW := 0.18
const FAST_TURN := 0.18
const EXIT_DISTANCE := 48.0
const HIT_REACH := 26.0
const PERFECT_WINDOW := 0.20
const PERFECT_CD := 0.50

class Token:
	var s: float
	var lane: int
	var kind: Kind
	var pos: Vector2
	var used := false
	var destroyed := false
	var active: bool:
		get: return not destroyed if kind == Kind.LOG else not used

	func _init(distance: float, track: int, type: Kind, course):
		s = distance
		lane = track
		kind = type
		pos = course.at(s, lane)

signal impact(kind: Kind, pos: Vector2, broken: bool)
signal spent(pos: Vector2, is_dash: bool)
signal pierced(pos: Vector2, refunded: bool)
var course := Course.new()
var rng := RandomNumberGenerator.new()
var layout := Layout.new()
var apples := 0
var dash_left := 0.0
var dash_cd := 0.0
var dash_target: Token
var turn_time := TURN_TIME
var portal_open: bool:
	get: return lap >= EXIT_LAP
var perfect_left := 0.0
var active_cd := COOLDOWN
var at_exit := false
var won := false
var stayed := false
var frozen: bool:
	get: return dead or won or at_exit
var turns_ago := 10.0
var tokens: Array[Token] = []
var lap := 1
var s := 0.0
var segments := 3
var speed: float = SPEEDS[0]
var surge_left := 0.0
var surge_speed := 0.0
var lap_bonus: float:
	get: return minf(MAX_LAP_BONUS, (lap - 1) * LAP_GAIN)
var cruise_speed: float:
	get:
		var length_gain := 1.0 + 0.02 * clampi(segments - 10, 0, 5)
		return minf(CRUISE_LIMIT, SPEEDS[size_index] * (1.0 + lap_bonus) * length_gain)
var size_index: int:
	get: return 2 if segments >= 10 else (1 if segments >= 5 else 0)
var scale_factor: float:
	get: return [1.0, 1.15, 1.35][size_index]
var lane := 0
var from_lane := 0.0
var lateral := 0.0
var cooldown := 0.0
var blocked := false
var dead := false
var intro := INTRO
var head := Vector2.ZERO
var direction := Vector2.DOWN
var trail: Array[Vector2] = []
var links := PackedVector2Array()
var cause := ""

func _init(seed_id: int = -1):
	if seed_id < 0: rng.randomize()
	else: rng.seed = seed_id
	populate()
	trace()

func populate():
	tokens.clear()
	var rows := layout.generate(rng,course.length,SPEED_LIMIT*(COOLDOWN+0.08),lap,lane)
	for i in rows.size():
		var row := rows[i]
		var kind := _hazard(i)
		tokens.append(Token.new(row.s, row.blocker, kind, course))
		if row.double:
			var other := _hazard(i)
			if other == kind: other = Kind.THORNS if kind == Kind.PIT else Kind.PIT
			tokens.append(Token.new(row.s, row.alternate, other, course))
		if row.follow > 0:
			tokens.append(Token.new(row.s+row.follow, row.blocker, _hazard(i), course))
			if row.paired:
				tokens.append(Token.new(row.s+row.follow, row.alternate, _hazard(i), course))
		if row.guarded:
			tokens.append(Token.new(row.s+Layout.GUARDED_GAP, row.blocker, Kind.FRUIT, course))
		if row.apple:
			tokens.append(Token.new(row.s, row.alternate, Kind.FRUIT, course))

func _hazard(i: int) -> Kind:
	var wave := floori(i/4.0)
	var danger: float = [0.0,0.07,0.0,0.03,0.12][wave]
	if wave != 2 and i >= 3 and rng.randf() < minf(0.52, danger + 0.055*lap):
		return Kind.PIT
	return Kind.LOG if rng.randi_range(0,1) else Kind.THORNS

func _spend(is_dash: bool):
	var tail := links[links.size()-1] if not links.is_empty() else head
	segments -= 1
	links.resize(segments)
	spent.emit(tail,is_dash)

func shift(side: int) -> bool:
	if frozen or intro > 0 or absi(side) != 1 or absi(lane + side) > 1:
		return false
	var paid := cooldown > 0.00001
	if paid:
		if segments <= 1: return false
		_spend(false)
	# A second input may arrive before the first turn has completed.
	from_lane = lateral
	lane += side
	turn_time = FAST_TURN if paid else TURN_TIME
	turns_ago = 0
	perfect_left = 0.0
	active_cd = COOLDOWN
	cooldown = active_cd
	return true

func dash_window(token: Token) -> bool:
	if segments <= 1 or dash_cd > 0.00001 or token.used or not token.active: return false
	if token.kind == Kind.FRUIT or token.lane != lane: return false
	var distance := token.s-HIT_REACH-s
	return distance >= 0.0 and distance <= speed*DASH_WINDOW

func dash() -> bool:
	if frozen or intro > 0 or dash_cd > 0.00001 or segments <= 1: return false
	dash_target = null
	for token in tokens:
		if dash_window(token):
			dash_target = token
			break
	dash_left = DASH_TIME
	dash_cd = DASH_CD
	perfect_left = 0.0
	_spend(true)
	return true

# The window starts half a turn before contact, so the body has time to clear.
func in_window(token: Token) -> bool:
	if not token.active or token.used or token.kind == Kind.FRUIT: return false
	if token.lane != lane or cooldown > 0.00001 or dash_left > 0: return false
	var lead := (token.s-HIT_REACH-s)/speed - TURN_TIME*0.5
	if lead < 0 or lead > PERFECT_WINDOW: return false
	if lane != 0:
		# From an outside lane the only escape is through the middle.
		for other in tokens:
			if other.s == token.s and other.lane == 0 and other.kind != Kind.FRUIT and other.active:
				return false
	return true

func _perfect():
	active_cd = PERFECT_CD
	cooldown = maxf(0.0,active_cd-turns_ago)
	perfect_left = 0.62

func finish(leave: bool):
	if not at_exit: return
	at_exit = false
	won = leave
	stayed = not leave

func advance(dt: float):
	if frozen: return
	if intro > 0.0:
		intro = maxf(0.0, intro - dt)
		var t := 1.0 - intro / INTRO
		var p := Vector2.ZERO.bezier_interpolate(Vector2(-28,360), course.at(0) - course.forward(0) * (speed * INTRO / 3), course.at(0), t)
		p.x += sin(t * TAU * 2.0) * 33 * pow(sin(PI * t), 2)
		move(p)
		return
	perfect_left = maxf(0.0,perfect_left-dt)
	cooldown = maxf(0.0, cooldown - dt)
	turns_ago += dt
	dash_cd = maxf(0.0,dash_cd-dt)
	lateral = lerpf(from_lane, lane, smoothstep(0.0, turn_time, turns_ago))
	surge_left = maxf(0.0, surge_left - dt)
	speed = move_toward(speed, surge_speed if surge_left > 0 else cruise_speed, SPEED_CHANGE * dt)
	var burst := minf(dash_left,dt)
	var next := s + speed*(dt-burst) + DASH_DISTANCE*(burst/DASH_TIME)
	dash_left = maxf(0.0,dash_left-dt)
	if dash_left < 0.00001: dash_left = 0.0
	var clean := true
	var dodged := false
	blocked = false
	for token in tokens:
		if not token.active: continue
		var reach := 19.0 if token.kind == Kind.FRUIT else HIT_REACH
		if absf(next - token.s) > reach: continue
		var width := course.across(token.s).length()
		if token.kind != Kind.FRUIT and token.lane == lane: clean = false
		if absf(lateral - token.lane) * width > (22 if token.kind == Kind.FRUIT else 30):
			if token.kind != Kind.FRUIT and not token.used and token.lane == from_lane and from_lane != lane:
				var entry := token.s - HIT_REACH
				if s < entry and next >= entry:
					var timing := turns_ago - (next-entry)/speed - TURN_TIME*0.5
					dodged = timing >= -0.00001 and timing <= PERFECT_WINDOW+0.00001
			continue
		if token.kind != Kind.FRUIT: clean = false
		if token.kind != Kind.FRUIT and burst > 0.0:
			token.used = true
			token.destroyed = true
			var refund := token == dash_target
			if refund:
				segments += 1
				dash_target = null
			pierced.emit(token.pos,refund)
			continue
		if token.kind == Kind.LOG and segments < 10:
			blocked = true
			# The log keeps blocking the lane, but only the first contact hurts.
			if not token.used:
				resolve(token)
				links.resize(segments)
			next = s
			break
		resolve(token)
	if dash_left == 0: dash_target = null
	if dodged and clean and burst == 0.0 and turn_time == TURN_TIME: _perfect()
	move(course.at(next, lateral))
	s = next
	if dead: return
	if portal_open and not stayed and s >= course.length - EXIT_DISTANCE:
		at_exit = true
	elif s >= course.length:
		lap += 1
		s -= course.length
		stayed = false
		populate()

func resolve(token: Token):
	var broken := (token.kind == Kind.LOG and segments >= 10) or (token.kind == Kind.THORNS and size_index == 2)
	token.used = token.kind != Kind.PIT
	token.destroyed = broken
	match token.kind:
		Kind.FRUIT:
			segments += 1
			apples += 1
		Kind.LOG, Kind.THORNS:
			if broken and token.kind == Kind.THORNS:
				# Use the pre-hit size even when a ten-segment snake drops to nine.
				surge_speed = minf(SPEED_LIMIT, maxf(speed, cruise_speed) + 35.0)
				surge_left = SURGE_DURATION
			segments -= 1
			if segments == 0:
				dead = true
				cause = "Завал отнял последний сегмент" if token.kind == Kind.LOG else "Терновник отнял последний сегмент"
		Kind.PIT:
			dead = true
			cause = "Змей упал в бездну"
	impact.emit(token.kind, token.pos, broken)

func move(p: Vector2):
	if head.distance_squared_to(p) < 0.0001: return
	direction = head.direction_to(p)
	head = p
	trace()

func trace():
	# Sample the actual path by distance, keeping spare trail for the next growth.
	trail.push_front(head)
	var spacing := 14 * scale_factor
	var d := spacing
	var i := 0
	links.resize(segments)
	for j in segments:
		while i + 1 < trail.size():
			var length := trail[i].distance_to(trail[i+1])
			if length >= d: break
			d -= length
			i += 1
		if i + 1 >= trail.size():
			links[j] = trail[i]
		else:
			links[j] = trail[i].move_toward(trail[i+1], d)
			d += spacing
	if trail.size() > i + 100: trail.resize(i + 100)
