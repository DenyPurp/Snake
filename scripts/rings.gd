extends "res://scripts/level.gd"

const GAP := 1.45
const RADIUS := 1450.0
const SECTORS := 34
const INTRO_TIME := 4.2
const LOOK_AHEAD := 48.0
var intro := true
var elapsed := 0.0
var rng := RandomNumberGenerator.new()
var safe_lanes: Array[int] = []
const WIDTH := 54.0
const CHANGE_TIME := 0.30
const ART := preload("res://sprites/mire_life.png")
const Choice = preload("res://scripts/ui/chest.gd")
var build := preload("res://scripts/progression.gd").new()
var choosing := false
var encounter: CanvasLayer
var met_keeper := false
const KEEPER_SECTION := 20
var keeper_pos := _point((KEEPER_SECTION+0.5)*TAU/SECTORS,4+GAP)
var charges := 0
var last_item := ""
var item_timer := 0.0
var chests: Array[Vector2] = []
var pace := 150.0
var lane := 1
var target := 1
var pending := 0
var slide := 0.0
var progress := 0.0
var radius := RADIUS
var body_size := 1.0
var spikes: Array[Vector2] = []
var blades: Array[Vector2] = []
var beams: Array[Vector2] = []
var head_art := _crop(Rect2(0,0,31,23))
var scale_art := _crop(Rect2(61,4,23,15))
var tail_art := _crop(Rect2(33,4,27,15))

func _crop(region: Rect2) -> AtlasTexture:
	var texture := AtlasTexture.new()
	texture.atlas = ART
	texture.region = region
	return texture

func _point(turn: float, road: float) -> Vector2:
	return Vector2(sin(turn),cos(turn))*(RADIUS+(road-1)*WIDTH)

func _ready():
	temple = get_meta("location_index",1)==2
	if temple: keeper_pos = _point((KEEPER_SECTION+0.5)*TAU/SECTORS,5+GAP)
	_restore()
	if temple: $Camera2D.zoom=Vector2.ONE*0.82
	player.set_physics_process(false)
	player.get_node("Sprite2D").z_index = 2
	player.trail_reserve = 36
	# World-grid resampling jitters when the view rotates.
	player.get_node("Sprite2D").material = null
	player.get_node("Sprite2D").texture = head_art
	$TempleFloor.material.set_shader_parameter("middle",RADIUS)
	$TempleFloor.material.set_shader_parameter("spacing",WIDTH)
	add_child(ink)
	move_child(ink,player.get_index())
	ink.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ink.draw.connect(_paint)
	_setup_hud()
	player.fruit_collected.connect(_collect)
	_layout()
	_resize_body()
	player.segment_positions.clear()
	player.segment_rotations.clear()
	player.position = Vector2.ZERO
	player.rotation = PI/2
	player.hide()
	for link in player.segments:
		link.hide()
	relic_bar.hide()
	$Camera2D.position = Vector2.ZERO
	$Camera2D.reset_physics_interpolation()
	player.reset_physics_interpolation()

func _layout():
	# One reachable corridor through each sector, even with both traps armed.
	spikes.clear()
	beams.clear()
	blades.clear()
	safe_lanes.clear()
	var safe := 1
	for sector in range(1,SECTORS):
		var angle := sector*TAU/SECTORS
		if sector%3==1:
			safe = 1
		elif sector%3==2:
			safe = rng.randi_range(0,1)*2
		safe_lanes.append(safe)
		if sector in [16,24]: continue
		match sector%6:
			2,5:
				# A sweeping arm can reach its neighbouring road.
				blades.append(_point(angle,2-safe))
			3,0:
				beams.append(_point(angle,1.5 if safe==0 else 0.5))
			_:
				for road in 3:
					if road!=safe and (sector>3 or road==0):
						spikes.append(_point(angle,road))

	if temple:
		for j in range(2,SECTORS,2):
			if j in [16,24]: continue
			spikes.append(_point(j*TAU/SECTORS,3 if j%4 else -1))
	spikes.append(_point(18*TAU/SECTORS,outer()+2+GAP))
	spikes.append(_point(22*TAU/SECTORS,outer()+1+GAP))

func _beam_axis(pos: Vector2) -> Vector2:
	return pos.normalized()

func _restock():
	for item in get_children():
		if item.is_in_group("food"):
			item.queue_free()
	charms.clear()
	chests.clear()
	# Shuffle spaces between hazards. Never spawn loot on the start seam.
	var available := range(1,SECTORS-1)
	for i in [3,8,15,16,23,24,28]: available.erase(i)
	if not met_keeper:
		available.erase(KEEPER_SECTION)
	var fruit_count := rng.randi_range(9,12)
	var chest_count := rng.randi_range(2,3)
	for i in fruit_count+chest_count:
		var section: int = available.pop_at(rng.randi_range(0,available.size()-1))
		var angle := (section+rng.randf_range(0.41,0.59))*TAU/SECTORS
		# Three rewards on the route between safe gates, the rest invite detours.
		var road := rng.randi_range(0,2)
		if i<3:
			road = safe_lanes[section]
			angle = (section+0.65)*TAU/SECTORS
		var point := _point(angle,road)
		if i<fruit_count:
			_place(preload("res://scenes/food/food.tscn"),point)
		else:
			chests.append(point)

func _entrance(delta: float):
	elapsed = minf(INTRO_TIME,elapsed+delta)
	if INTRO_TIME-elapsed<0.00001:
		elapsed = INTRO_TIME
	var t := elapsed/INTRO_TIME
	# Match the tangent and forward speed at the start of the middle road.
	var arc := Vector2.ZERO.bezier_interpolate(Vector2(0,136),Vector2(-INTRO_TIME*player.speed/3.0,RADIUS),Vector2(0,RADIUS),t)
	arc.x += 20.0*sin(5.0*PI*t)*pow(sin(PI*t),2)
	player.rotation = (arc-player.position).angle()
	player.position = arc
	player.visible = arc.length()>7
	player.update_segments()
	for i in player.segments.size():
		player.segments[i].visible = arc.length()>18+i*player.segment_distance
	$Camera2D.position = arc+Vector2(LOOK_AHEAD*smoothstep(0.56,1,t),35*sin(PI*t)*sin(PI*t))
	ink.queue_redraw()
	if elapsed>=INTRO_TIME:
		intro = false
		_restock()
		relic_bar.show()
		_follow()

func _draw_entrance():
	var t := elapsed/INTRO_TIME
	var glow := Color("eabf75")
	glow.a = 1.0-smoothstep(0.15,0.42,t)
	for i in 4:
		var wave := fposmod(t*3+i*0.25,1.0)
		var tint := glow
		tint.a *= (1.0-wave)*0.7
		ink.draw_arc(Vector2.ZERO,14+wave*75,elapsed+i,elapsed+i+4.8,64,tint,1.5)
	for i in 120:
		var a := i*2.4+t
		var dist := 24+i*71%248
		var mote := Vector2.from_angle(a)*dist+Vector2(0,i*103%710)
		ink.draw_circle(mote,1.0,Color(1.0,0.78,0.43,(0.35+0.3*sin(4*elapsed+i))*(1.0-t)))
	ink.draw_circle(Vector2.ZERO,10,Color("020105"))

func _resize_body():
	body_size = minf(1.5,1.0+0.05*(player.segments.size()-3))
	player.segment_distance = 13.0*body_size
	player.get_node("Sprite2D").scale = Vector2.ONE*body_size
	player.get_node("CollisionShape2D").scale = Vector2.ONE*0.5*body_size
	for i in player.segments.size():
		var sprite: Sprite2D = player.segments[i].get_node("Sprite2D")
		sprite.z_index=1
		sprite.material = null
		sprite.texture = tail_art if i==player.segments.size()-1 else scale_art
		sprite.scale = Vector2.ONE*body_size

func _collect():
	if not player.is_alive:
		return
	super._collect()
	_resize_body()
	build.fruits += 1
	build.save()
	remaining = chain_time()
	_check_gate()
	score += 5*build.count("coin")
	_status()
	_gain(20 if effect("wisdom") else 10)

func _input(event):
	if intro:
		if event.is_action_pressed("pause"):
			super._input(event)
		return
	super._input(event)
	if get_tree().paused or not player.is_alive:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key = event.physical_keycode if event.physical_keycode else event.keycode
		if key==binding(0) or event.keycode==KEY_LEFT: _shift(-1)
		elif key==binding(1) or event.keycode==KEY_RIGHT: _shift(1)
		elif key==binding(8) and gate and not secret: _next_location()
		else:
			for i in build.skills.size():
				if key==binding(i+2): cast(build.skills.keys()[i])

func _shift(direction: int):
	if shortcut or (secret and (section()<16.9 or section()>23.05)): return
	if not secret and lane==target and lane==outer() and direction==1 and near_exit():
		_enter_secret()
		return
	var lo = outer()+1 if secret else (-1 if temple else 0)
	var hi = outer()+2 if secret else outer()
	if lane!=target:
		pending = direction if target+direction>=lo and target+direction<=hi else 0
		return
	target = clampi(lane+direction,lo,hi)
	slide = 0

func _advance(delta: float):
	player.segment_distance=move_toward(player.segment_distance,13.0*body_size/sqrt(turn_rate()),delta*9)
	player.is_boosting = effect("speed")
	var desired: float = player.speed*(0.5+0.5*pow(0.84,build.count("ice")))
	if player.is_boosting:
		desired = player.boost_speed
	pace = move_toward(pace,desired,delta*950.0)
	if lane!=target:
		slide = minf(slide+delta*(turn_rate())/CHANGE_TIME,1.0)
		radius = RADIUS+(lerpf(lane,target,smoothstep(0,1,slide))-1.0)*WIDTH
		if slide>=1.0:
			lane = target
			if pending:
				var next := pending
				pending = 0
				_shift(next)
	progress += delta*pace/radius
	_branch_motion()
	if progress>=TAU:
		progress -= TAU
		player.set_circle(player.count_circle+1)
		charges = build.count("shield")
		shield = charges>0
		score += 150 if clean else 100
		clean = true
		_status()
		_restock()
	var pos := Vector2(sin(progress),cos(progress))*radius
	player.velocity = (pos-player.position)/delta
	player.rotation = player.velocity.angle()
	player.position = pos
	player.update_segments()
	_follow()

func _follow():
	# Fixed north-up camera, no position rounding or lateral banking.
	var tangent := Vector2.from_angle(-progress)
	$Camera2D.position = _point(progress,1+branch_view)+tangent*LOOK_AHEAD
	$Camera2D.rotation = 0.0

func _physics_process(delta):
	if encounter or choosing or not player.is_alive:
		return
	if intro:
		_entrance(delta)
		return
	_effects(delta)
	_tick(delta)
	clock += delta*(1.0+minf(player.count_circle*0.09,0.54))*(0.35 if effect("clock") else 1.0)
	$TempleFloor.material.set_shader_parameter("seconds",clock)
	grace = maxf(0,grace-delta)
	_advance(delta)
	if grace<=0 and not shortcut:
		var hit := _body_hit()
		if not hit.is_empty():
			_hurt(hit)
	item_timer = maxf(0,item_timer-delta)
	if not player.is_alive or choosing: return
	if _find_note(): return
	if secret and not met_keeper and player.position.distance_to(keeper_pos)<13+9*body_size:
		met_keeper = true
		_start_encounter(preload("res://scripts/ui/dialogue.gd").new())
		return
	if player.is_alive and not secret and not shortcut:
		for chest in chests:
			if player.position.distance_to(chest)<12+9*body_size+5*build.count("key"):
				chests.erase(chest)
				_open_chest()
				return
	if player.is_alive and effect("magnet"):
		for fruit in get_tree().get_nodes_in_group("food"):
			if not fruit.is_queued_for_deletion() and player.position.distance_to(fruit.position)<112:
				fruit.queue_free()
				player.grow()
	ink.queue_redraw()
	relic_bar.queue_redraw()

func _body_hit() -> String:
	# A fixed trap behind the head's trailing edge is cleared for this pass.
	# Moving blades remain dangerous along the entire body.
	var head_radius := 9.0*body_size
	for i in range(-1,player.segments.size()):
		hit_index = i
		var p: Vector2 = player.position if i<0 else player.segments[i].position
		var size := head_radius if i<0 else 7.0*body_size
		for center in spikes:
			if p.distance_to(center)<24+size and _phase(center)>2.35 and _exposed(center,24+head_radius,i):
				return "Шипы"
		for center in beams:
			var axis := _beam_axis(center)
			if absf((p-center).dot(axis))<60+size and absf((p-center).cross(axis))<4+size and _phase(center)>2.35 and _exposed(center,4+head_radius,i):
				return "Огненный луч"
		for center in blades:
			if p.distance_to(_blade(center))<13+size or p.distance_to(center)<7+size:
				return "Вращающееся лезвие"
	return ""

func _exposed(center: Vector2, extent: float, index: int) -> bool:
	if index<0:
		return true
	var behind := angle_difference(atan2(center.x,center.y),progress)
	return behind*center.length() <= extent

func _paint():
	if intro:
		_draw_entrance()
		return
	_secret_road()
	_draw_hazards(visible_spikes(),beams,blades)
	_landmarks()
	for pos in chests:
		ink.draw_set_transform(pos,-atan2(pos.x,pos.y)+PI*0.5)
		ink.draw_circle(Vector2.ZERO,17,Color(1.0,0.68,0.15,0.13+0.07*sin(clock*4)))
		ink.draw_rect(Rect2(-12,-9,24,18),DARK)
		ink.draw_rect(Rect2(-11,-8,22,16),Color("76371e"))
		ink.draw_rect(Rect2(-11,-8,22,16),GOLD,false)
		for x in [-8,6]:
			ink.draw_rect(Rect2(x,-8,2,16),GOLD)
		ink.draw_rect(Rect2(-11,-2,22,2),GOLD)
		ink.draw_rect(Rect2(-3,-3,6,6),Color("ffea92"))
		ink.draw_rect(Rect2(-1,-1,2,3),DARK)
		ink.draw_set_transform(Vector2.ZERO)

func chain_time() -> float:
	return CHAIN_TIME+2.0*build.count("wax")

func _start_encounter(scene: CanvasLayer):
	encounter = scene
	relic_bar.hide()
	ink.queue_redraw()
	get_tree().paused = true
	add_child(scene)

func _open_chest():
	var roll := preload("res://scripts/ui/loot_roll.gd").new()
	roll.reward = build.reward()
	if roll.reward.is_empty():
		roll.free()
		_gain(30)
		return
	_start_encounter(roll)

func finish_encounter(reward := ""):
	if not encounter:
		return
	encounter = null
	relic_bar.show()
	if not reward.is_empty():
		_award(reward)
	if build.xp>=build.needed():
		if not choosing:
			_gain(0)
	else:
		get_tree().paused = false

func _award(id: String):
	if build.count(id)>=build.CAP: return
	build.seen[id]=true
	build.save()
	if id=="shield":
		charges += 1
		shield = true
	last_item = id
	build.items[last_item] = build.count(last_item)+1
	item_timer = 2.5
	_gain(0)

func _gain(amount: int):
	build.xp += amount
	if not choosing and not encounter and build.xp>=build.needed():
		choosing = true
		_present_choice.call_deferred()

func _present_choice():
	if not player.is_alive:
		choosing = false
		return
	build.xp -= build.needed()
	build.level += 1
	add_child(Choice.new())

func finish_choice(id: String):
	if id=="ember": hint_time=5
	if build.xp>=build.needed():
		_present_choice.call_deferred()
	else:
		choosing = false
		get_tree().paused = false
		relic_bar.queue_redraw()

var temple := false
var secret := false
var discovered := false
var branch_view := 0.0
var hit_index := -1
var crown := false
var gate := false
var hint_time := 0.0
var shortcut := false
var note_panel: CanvasLayer
var returning := false

func outer():
	return 3 if temple else 2

func section():
	return progress*SECTORS/TAU

func near_exit():
	return section()>=15.1 and section()<=15.94

func _enter_secret():
	secret=true
	discovered=true
	pending=0
	lane=outer()+1
	target=lane
	slide=0
	grace=maxf(grace,0.65)

func _branch_motion():
	var t = section()
	if secret:
		branch_view = (outer()+0.5+GAP)*smoothstep(15.94,16.9,t)*(1.0-smoothstep(23.05,23.95,t))
		if t>=16.9 and t<23.05:
			radius=_point(0,lerpf(lane,target,smoothstep(0,1,slide))+GAP).y
		else:
			var weight = smoothstep(15.94,16.9,t)*(1.0-smoothstep(23.05,23.95,t))
			radius=lerpf(_point(0,outer()).y,_point(0,lane+GAP).y,weight)
		if t>=23.95:
			secret=false
			lane=outer()
			target=lane
			pending=0
			grace=maxf(grace,1.3)
	elif shortcut:
		branch_view=-3.0*smoothstep(8.7,9.6,t)*(1.0-smoothstep(11.5,12.4,t))
		radius=RADIUS+branch_view*WIDTH
		if t>12.4:
			shortcut=false
			lane=1
			target=1
			grace=maxf(grace,1.2)

func _road_strip(start,end,road,entry):
	var pts = PackedVector2Array()
	for i in 181:
		var t = lerpf(start,end,i/180.0)
		var weight = smoothstep(start,start+0.9,t)*(1-smoothstep(end-0.9,end,t))
		pts.append(_point(t*TAU/SECTORS,lerpf(entry,road,weight)).round())
	for pair in [[54,"141f25"],[49,"323230"],[45,"4b4e4f"]]:
		ink.draw_polyline(pts,Color(pair[1]),pair[0])
	for j in range(3,180,4):
		var d = (pts[j+1]-pts[j]).normalized().orthogonal()*23
		ink.draw_line(pts[j]-d,pts[j]+d,Color("323230"),2)
		for k in 6:
			var spot=pts[j]+d*sin(j*9+k*12)*0.82+d.orthogonal()*cos(k*j)*0.75
			ink.draw_rect(Rect2(spot.round(),Vector2(3,2)),Color("595c55") if k%2 else Color("323230"))
		var moss=pts[j]+d*(1 if j%3 else -1)
		ink.draw_rect(Rect2(moss.round(),Vector2(6,4)),Color("32534a"))
		ink.draw_rect(Rect2(moss.round(),Vector2(4,2)),Color("5f7b53"))

func _secret_road():
	if discovered:
		for i in [1,2]: _road_strip(15.94,23.95,outer()+i+GAP,outer())
	if shortcut:
		if temple:
			# Cut a narrow corridor between two rows of stone inside the inner wall.
			for side in [-1,1]:
				for i in 38:
					var a=(9.55+i*0.053)*TAU/SECTORS
					var p=_point(a,-2+side*0.62)
					ink.draw_set_transform(p,-a)
					ink.draw_rect(Rect2(-7,-8,14,16),Color("141f25"))
					ink.draw_rect(Rect2(-6,-7,12,14),Color("382d35"))
					ink.draw_rect(Rect2(-6,-7,12,2),Color("725956"))
					if i%8==0:
						ink.draw_rect(Rect2(-3,-5,6,9),Color("825337"))
						ink.draw_rect(Rect2(-1,-6,2,6),Color("a6884a"))
			ink.draw_set_transform(Vector2.ZERO)
		_road_strip(8.7,12.4,-2,1)

func visible_spikes():
	return spikes if discovered else spikes.filter(func(p): return p.length()<=RADIUS+WIDTH*2.1)

func _landmarks():
	var exit_pos = _point(15.55*TAU/SECTORS,outer())
	for i in 6:
		var step_pos = exit_pos+exit_pos.normalized()*i*8+exit_pos.normalized().orthogonal()*sin(i*1.6)*3
		ink.draw_rect(Rect2(step_pos.round(),Vector2(8,5)),Color("323230"))
		ink.draw_rect(Rect2(step_pos.round(),Vector2(7,3)),Color("78735d"))
		ink.draw_rect(Rect2(step_pos.round(),Vector2(2,2)),Color("969372"))
	var cross = _point(8.45*TAU/SECTORS,1)
	for i in [-1,1]:
		var d = Vector2(8,i*8)
		ink.draw_line(cross-d,cross+d,Color("a6884a"),3)
	if discovered and not met_keeper:
		ink.draw_texture_rect( preload("res://sprites/pilgrim.png"),Rect2(keeper_pos-Vector2(24,36),Vector2(48,56)),false)
		for i in [-5,0,5]:
			ink.draw_rect(Rect2(keeper_pos+Vector2(i,-41),Vector2(3,3)),UI.GOLD)
	for id in _notes():
		var p = _notes()[id]
		if id=="wall":
			ink.draw_rect(Rect2(p-Vector2(16,18),Vector2(32,36)),Color("141f25"))
			ink.draw_rect(Rect2(p-Vector2(14,16),Vector2(28,32)),Color("725956"))
			ink.draw_rect(Rect2(p-Vector2(17,17),Vector2(34,4)),Color("907c75"))
		ink.draw_rect(Rect2(p-Vector2(9,11),Vector2(18,22)),Color("46332c"))
		ink.draw_rect(Rect2(p-Vector2(7,9),Vector2(14,18)),Color("af9e94"))
		for i in [-5,-2,1]: ink.draw_rect(Rect2(p+Vector2(-5,i),Vector2(10,1)),Color("46332c"))
		ink.draw_rect(Rect2(p+Vector2(1,3),Vector2(4,4)),Color("612638"))

func _notes():
	var found = {}
	var id = "thunder" if temple else "ford"
	if not build.seen.has(id): found[id]=_point(3.55*TAU/SECTORS,1)
	if shortcut and not build.seen.has("wall"): found["wall"]=_point(10.5*TAU/SECTORS,-2)
	return found

func _find_note():
	for id in _notes():
		if player.position.distance_to(_notes()[id])<22:
			read_note(id)
			return true
	return false

func read_note(id):
	build.seen[id]=true
	build.save()
	note_panel=CanvasLayer.new()
	_start_encounter(note_panel)
	note_panel.process_mode=Node.PROCESS_MODE_ALWAYS
	note_panel.layer=10
	UI.shade(note_panel)
	var card=UI.panel(note_panel,Rect2(90,52,460,216),UI.GOLD)
	UI.label(card,build.NOTES[id][0],0,18,460,20,UI.GOLD)
	var body=UI.label(card,build.NOTES[id][1],35,60,390,15,UI.PAPER)
	body.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var btn=UI.button(card,"В кодекс",func():
		note_panel.queue_free()
		finish_encounter())
	btn.position=Vector2(150,166)
	btn.size.x=160

func binding(i):
	return build.cfg.get_value("keys",str(i),[KEY_A,KEY_D,KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_E][i])

func turn_rate():
	return (1.8 if effect("step") else 1.0)+(0.3 if build.count("ice") and build.count("wax") else 0.0)

func effect(id):
	return build.active.get(id,0)>0

func cast(id):
	if not build.rank(id) or build.cooldown.get(id,0)>0: return
	match id:
		"ember":
			if absf(section()-8.45)>0.26 or lane!=1 or target!=lane:
				hint_time=3
				return
			shortcut=true
			grace=maxf(grace,2.2)
		"ward":
			if crown: return
			crown=true
		"blood":
			if player.segments.size()<=2: return
			_shed()
			charges+=1
			shield=true
		"faith": grace=maxf(grace,2)
		"bounty":
			if effect(id): return
			build.active[id]=1
		_: build.active[id]={"step":4,"speed":3,"clock":5,"magnet":6,"wisdom":10}[id]
	build.cooldown[id]=build.SKILLS[id][2]*pow(0.9,build.rank(id)-1)

func _tick(delta):
	hint_time=maxf(0,hint_time-delta)
	for timers in [build.cooldown,build.active]:
		for id in timers:
			if id=="bounty" and is_same(timers,build.active): continue
			timers[id]=maxf(0,timers[id]-delta)
	var zoom = (0.72 if temple else 0.81) if player.segments.size()>=10 else (0.82 if temple else 1.0)
	$Camera2D.zoom=$Camera2D.zoom.move_toward(Vector2.ONE*zoom,delta*0.35)

func _shed():
	player.segments.pop_back().queue_free()
	_resize_body()
	_check_gate()

func _hurt(hit):
	var head = hit_index<0 or player.segments.size()<=2
	if head and crown: crown=false
	elif charges>0:
		charges-=1
		shield=charges>0
		grace=1.1+build.count("salt")
	elif build.count("salt"):
		build.items.salt-=1
		if not build.items.salt: build.items.erase("salt")
		grace=3.0
	elif not head: _shed()
	else:
		cause=hit
		player.game_over()
	clean=false
	grace=maxf(grace,1.1)

func _check_gate():
	gate=not temple and player.segments.size()>=10

func _next_location():
	if returning or shortcut: return
	returning=true
	var next = load("res://scenes/rings.tscn").instantiate()
	next.build=build
	next.score=score
	next.charges=charges
	next.shield=shield
	next.crown=crown
	next.met_keeper=met_keeper
	next.start_length=player.segments.size()
	get_tree().change_scene_to_node(next)

var start_length := 3
func _restore():
	while player.segments.size()<start_length: player.add_segment()
