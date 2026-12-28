extends "res://scripts/rings.gd"
var Path=preload("res://scripts/marsh_map.gd").new()
const LIFE=preload("res://sprites/mire_life.png")
const ROOT=Color("141f25")
const OCHRE=Color("a6884a")
var route:int=0
var fruit_spots={}
var threats=[]
var active_seconds=0.0
var dodge_window=0.0
var shield_timer=0.0
var sector=0
var road_style=0

var region=1
var region_start=1
var boss_left=0
var portal_at=-1.0
var portal_wait=0.0

func threat():
	var growth=clampf((build.level-region_start)/9.0,0,1)
	var time=minf(1,active_seconds/600.0)
	return 0.6*growth+0.4*time+minf(0.5,(region-1)*0.1)+minf(0.8,storm/120.0)

# Account for the actual canvas, plus the pending physics camera transform.
func _outside(p:Vector2,margin:=44.0):
	var camera=$Camera2D
	var size=get_viewport().get_visible_rect().size/camera.zoom
	var area=Rect2(camera.position+camera.offset-size*0.5,size).grow(margin)
	var rendered=get_viewport().get_canvas_transform().affine_inverse()*get_viewport().get_visible_rect()
	return not area.has_point(p) and not rendered.grow(margin).has_point(p)

func _behind_camera():
	var camera=$Camera2D
	var axis=Path.tangent(progress,route).normalized()
	var p=camera.position+camera.offset
	for i in 80:
		p-=axis*32
		if _outside(p,70): break
	return p

var guardian_pos=Vector2.ZERO
var hound_timer=22.0
var hound_pos=Vector2.ZERO
var bite=Vector2.ZERO
var bite_from=Vector2.ZERO
var hound_state=""
var hunt_time=0.0

func _hound(dt):
	if boss_left>0 or player.segments.size()<3:
		hound_state=""
		return
	if hound_state=="":
		hound_timer-=dt
		if hound_timer>0: return
		hound_pos=_behind_camera()
		hound_state="hunt"
		hunt_time=8
		_notice("Гончая топей  ·  Береги хвост")
		return
	var tail=player.segments.back().position
	hunt_time-=dt
	if hound_state=="hunt":
		hound_pos=hound_pos.move_toward(tail,(pace+88)*dt)
		if hound_pos.distance_to(tail)<92:
			bite=tail+player.segments.back().transform.x*pace*1.10
			hound_state="warn"
			hunt_time=0.85
		elif hunt_time<=0: _end_hunt()
	elif hound_state=="warn":
		if hunt_time<=0:
			bite_from=hound_pos
			hound_state="bite"
			hunt_time=0.25
	elif hound_state=="bite":
		hound_pos=bite_from.lerp(bite,clampf(1-hunt_time/0.25,0,1))
		if grace<=0 and hound_pos.distance_to(tail)<20:
			hit_index=player.segments.size()-1
			_hurt("Гончая топей")
			_end_hunt()
		elif hunt_time<=0: _end_hunt()

func _end_hunt():
	hound_state=""
	hound_timer=rng.randf_range(24,38)/maxf(1,threat())

func _draw_hound():
	if hound_state=="": return
	if hound_state=="warn":
		for j in 16:
			var p=bite+Vector2.from_angle(j*TAU/16)*(18+7*hunt_time)
			ink.draw_rect(Rect2(p.round(),Vector2(3,3)),Color("ff8274"))
	var facing=player.segments.back().position-hound_pos
	var stride=roundi(sin(clock*15)*3) if hound_state!="warn" else 0
	ink.draw_set_transform(hound_pos.round(),facing.angle())
	for side in [-1,1]:
		for x in [-12,8]:
			ink.draw_rect(Rect2(x+side*stride,side*9-3,10,5),Color("73804b"))
	_creature({"kind":"hound"},Vector2.ZERO)
	ink.draw_set_transform(Vector2.ZERO,0)

func _guardian(dt):
	glint=maxf(0,glint-dt)
	tongue=maxf(0,tongue-dt)
	if boss_left>0:
		guardian_pos=guardian_pos.move_toward(player.position-Path.tangent(progress,route).normalized()*67,dt*480)
		strike_timer-=dt
		if strike_timer<=1.85 and strike<0:
			strike=target
			attack_mode=1-attack_mode
		if strike_timer<=0:
			tongue=0.32
			impact=_point(progress,strike)
			if absf(travel_lane-strike)<0.48:
				if grace<=0:
					hit_index=-1
					_hurt("Жаба трясины")
			else:
				boss_left-=1
			strike=-1
			strike_timer=2.95+boss_left*0.18
			if boss_left==0:
				gate=true
				portal_wait=0
				grace=maxf(grace,2)
	elif gate:
		portal_wait-=dt
		if portal_at>=0 and (progress>portal_at+0.055 or portal_at-progress>1.0):
			portal_at=-1
			portal_wait=10
		if portal_at<0 and portal_wait<=0:
			var a=progress+0.03
			while a<TAU-0.09 and a-progress<0.92:
				var p=_point(a,1)
				if _outside(p) and p.distance_to(_point(progress,1))>=330 and not _junction(a) and not _near_chest(a):
					portal_at=a
					break
				a+=0.02
			if portal_at<0: portal_wait=0.5
		if portal_at>=0:
			for h in threats:
				if absf(h.a-portal_at)<0.14: h.used=true

func _near_chest(a):
	for p in chests:
		if absf(chest_spots[p].x-a)<0.1: return true
	return false

func _draw_guardian():
	if boss_left>0 or tongue>0:
		var frog=guardian_pos
		if tongue>0:
			if attack_mode==1: frog=frog.lerp(impact,sin(PI*tongue/0.32))
			else: ink.draw_line(frog,impact,Color("d53c6a"),5)
		_stamp(6,frog.round(),int(clock*3),92)
	if portal_at>=0:
		var p=_point(portal_at,1).round()
		ink.draw_circle(p,24,ROOT)
		for j in 64:
			var q=p+Vector2.from_angle(j*0.39+clock*2)*(6+j*0.33)
			ink.draw_rect(Rect2(q.round(),Vector2(4,4)),UI.JADE if j%3 else UI.GOLD)

func _travel():
	hound_state=""
	hound_timer=22
	exit_pressed=false
	junction=-1
	connector=null
	Path.backward=false
	region+=1
	if build.level==region_start+9:
		build.level+=1
		player.add_segment()
		_resize_body()
	region_start=build.level
	active_seconds=0
	storm=0
	gate=false
	portal_at=-1
	portal_wait=0
	strike=-1
	actor=""
	event_text=""
	glint=0
	sector=0
	road_style=0
	route=0
	progress=0
	lane=1
	target=1
	travel_lane=1
	turn_lock=0
	grace=2
	Path.start()
	road_samples.clear()
	Path.configure($TempleFloor)
	threats.clear()
	chests.clear()
	chest_spots.clear()
	for food in fruit_spots:
		if is_instance_valid(food): food.queue_free()
	fruit_spots.clear()
	player.segment_positions.clear()
	player.segment_rotations.clear()
	player.position=Vector2.ZERO
	player.hide()
	for link in player.segments: link.hide()
	player.reset_physics_interpolation()
	$Camera2D.position=Vector2.ZERO
	$Camera2D.reset_physics_interpolation()
	relic_bar.hide()
	elapsed=0
	intro=true
	_prepare_swim()
	ink.queue_redraw()

func run_time():
	return "%02d:%02d"%[int(active_seconds/60),int(active_seconds)%60]

func _danger_scale():
	return super._danger_scale() if build.story else 0.48*threat()

var road_samples={}
func _sample_row(t,r):
	return [Path.point(t,0,r),Path.point(t,1,r),Path.point(t,2,r)]

func _prepare(start,end,r,budget):
	var key=Vector3(start,end,r+32*int(Path.backward))
	if not road_samples.has(key):
		road_samples[key]=[_sample_row(start,r),_sample_row(end,r)]
	var rows=road_samples[key]
	var count=maxi(0,ceili((end-start-0.11)/0.012))
	while rows.size()<count+2 and budget>0:
		rows.append(_sample_row(start+0.02+(rows.size()-2)*0.012,r))
		budget-=1
	return rows

func _warm_routes(fork):
	if fork<0: return
	for right in [true,false]:
		var r=_next_route(fork,right if Path.backward or Path.is_fork(fork,route) else _middle_right(fork))
		var end=_after(fork,r)
		_prepare(fork,end if end>0 else TAU,r,5)

func _populate(start,end):
	# Reserve a clear approach to both switches. Measure spacing on all lanes.
	if boss_left>0: return
	var stage=mini(5,int(threat()*6))
	var tier=build.level-region_start
	var pool=["mushroom","vent"]
	pool.append("leech")
	if tier>=1: pool.append_array(["frog","keeper"])
	if tier>=2: pool.append_array(["crab","leech"])
	if tier>=3: pool.append_array(["jaw","frog","crab"])
	if road_style==2 and tier>=1: pool.append("frog")
	# Alternating centre / sides requires one shift. Allow for dash cooldown.
	var gap=maxf(315,410-130*threat())
	if road_style==1: gap+=60
	if road_style==2: gap=maxf(315,gap-55)
	var rows=_prepare(start,end,route,600)
	var last=rows[0]
	var cols=0
	for idx in range(2,rows.size()):
		var a=start+0.02+(idx-2)*0.012
		var enough=true
		for r in 3:
			var pos=rows[idx][r]
			if pos.distance_to(last[r])<(gap if cols else 215) or pos.distance_to(rows[1][r])<195:
				enough=false
				break
		if enough and not build.story and not _outside(rows[idx][1],128): enough=false
		if enough and not (absf(a-4.74)<0.16 or absf(a-2.33)<0.18):
			var middle=(cols+sector)%2==0
			var side=0 if rng.randi()%2==0 else 2
			var kind=pool[rng.randi()%pool.size()]
			if road_style==0 and cols==0: kind="pool"
			if tier>=5 and cols%3==1: kind="crab"
			_add_threat(a,1 if middle else side,kind)
			if not middle and (tier>=1 or stage>=1 or cols%3==1):
				_add_threat(a,2-side,"crab" if tier>=2 else "mushroom")
			last=rows[idx]
			cols+=1

func _next_sector(fork):
	sector+=1
	road_style=posmod(hash([Path.map_seed,route,fork]),4)
	var end=_upcoming()
	if end<0: end=TAU
	_populate(fork,end)
	if end-fork>0.72:
		var mark=lerpf(fork,end,0.56)
		if road_style==3 and boss_left==0 and _outside(_point(mark,1)):
			threats.append({"a":mark,"lane":1,"p":_point(mark,1),"used":false,"kind":"light"})
		elif road_style==2:
			for offset in [-0.06,0.0,0.06]: _fruit_at(mark+offset,1)

var toxin=0
var poison_time=0.0
var leech=false
var feeding=0.0
var flood_in=150.0
var flooded=-1
var storm=0.0
var chase=0.0
var strike=-1
var strike_timer=0.0
var event_text=""
var marker=Vector2.ZERO
var chest_spots={}
var selected_chest=Vector2.ZERO
const HOUSE_ART=preload("res://sprites/boathouse.png")
var actor=""
var departure=0.0
var origin=Vector2.ZERO
var visited=false
var talked=false
var spider=0.0
var stream=0.0
var travel_lane=1.0
var calm=0.0
var wisp=true

const THRONE=0.39
const GUIDE=0.085
const WISP=5.47

func _ready():
	if not ProjectSettings.get_setting("game/story_enabled",false): Path.start()
	Path.configure($TempleFloor)
	super._ready()
	pace=_travel_speed()
	wisp=build.story and rng.randf()<0.65
	wisp_prize=rng.randf()<0.6
	quest_point=rng.randf_range(4.55,4.65)
	spider=1.53
	stream=rng.randf_range(4.68,4.96)
	flood_in=rng.randf_range(120,180) if build.story else INF
	_prepare_swim()

func _point(turn:float,road:float)->Vector2:
	return Path.point(turn,road,route)

# Steer towards a point ahead instead of moving along a second, shorter arc.
# Only the direction changes in a bend. A lane change is absorbed gradually.
# Keep the tracking path independent of the vertical framing bias.
func _frame_vertical(forward:Vector2,dt:float):
	var camera=$Camera2D
	var weight=smoothstep(0.52,0.96,absf(forward.y))
	var desired=clampf(player.position.y+forward.y*34-camera.position.y,-76,76)*weight
	var blend=1.0-exp(-dt*4.5) if dt>0 else 1.0
	camera.offset.y=lerpf(camera.offset.y,desired,blend)

func _follow(dt:=0.0):
	var forward=Path.tangent(progress,route).normalized()
	if connector: forward=player.velocity.normalized()
	if dt<=0:
		$Camera2D.position=player.position+forward*12
		_frame_vertical(forward,dt)
		return
	var lead=36.0
	var offset=player.position+forward*lead-$Camera2D.position
	var correction=clampf((offset.length()-lead)*0.001,0.0,0.025)
	$Camera2D.position+=offset.normalized()*pace*dt*(1.0+correction)
	_frame_vertical(forward,dt)

# The choice stays open while the outside shoulder touches the side road.
# Test in atlas space so bends and rotation cannot change the opening.
var junction=-1.0
var slip_route=0
var slip_samples=[]
var slip_index=0
var exit_ready=false
var connector:Curve2D
var arc_length=0.0

# Approaching the same junction from either arm, the sibling arm runs
# against our current direction. Offer it before reaching the shared stem.
var return_arm=-1
var return_dir=0
var return_node=0.0

func _scan_merge():
	return_arm=-1
	if build.story or connector or junction>=0: return
	var nodes=[Path.SOUTH,Path.REEDS,Path.NORTH,Path.ISLAND,Path.CUT] if Path.backward else [TAU,Path.DELTA,Path.RETURN,Path.JOIN,Path.HUB]
	for node in nodes:
		var ahead=progress-(TAU-node if Path.backward else node)
		if ahead>=0 or ahead< -0.46: continue
		var fork=0.0 if node==TAU else (node if Path.backward else TAU-node)
		var pair=Path.arms(fork,route,not Path.backward)
		if pair.is_empty(): continue
		var t=Path.parameter(progress)
		var here=Path.Base.center(t,route)
		var p0=Path.Base.center(t,pair[0])
		var p1=Path.Base.center(t,pair[1])
		if minf(here.distance_to(p0),here.distance_to(p1))>1: continue
		var gap=p0.distance_to(p1)
		if gap<18 or gap>160: continue
		var other=pair[1] if here.distance_to(p0)<1 else pair[0]
		var side=Path.Base.center(t,other)-here
		var right=-Path.Base.tangent(t,route).normalized().orthogonal()
		if Path.backward: right=-right
		return_dir=1 if side.dot(right)>0 else -1
		return_arm=other
		return_node=fork
		return

func _reverse_exit():
	var forward=Path.tangent(progress,route).normalized()
	var start=TAU-progress
	var fork=return_node
	route=return_arm
	return_arm=-1
	Path.backward=not Path.backward
	var end=_after(fork,route)
	if end<0: end=TAU
	var best=INF
	var closest=start
	# Find the nearest landing on the opposite arm, excluding the common stem.
	var t=maxf(fork+0.002,start-0.18)
	for i in 200:
		if t>=end-0.005 or t>start+0.24: break
		for road in 3:
			var d=player.position.distance_squared_to(_point(t,road))
			if d<best:
				best=d
				closest=t
				lane=road
		t+=0.003
	target=lane
	travel_lane=lane
	progress=closest
	for i in 9:
		progress=minf(end-0.004,progress+5.0/maxf(1,Path.tangent(progress,route).length()))
	var dest=_point(progress,lane)
	var handle=clampf(dest.distance_to(player.position)*0.55,34,72)
	# Reorient existing pickups, without refilling consumed loot on each turn.
	for fruit in fruit_spots.keys():
		if not is_instance_valid(fruit) or fruit.is_queued_for_deletion(): continue
		var spot=fruit_spots[fruit]
		spot=Vector2(TAU-spot.x,2-spot.y)
		fruit_spots[fruit]=spot
		_move_fruit(fruit,_point(spot.x,spot.y))
	var old_spots=chest_spots
	chest_spots={}
	for i in range(chests.size()-1,-1,-1):
		var spot=old_spots[chests[i]]
		spot=Vector2(TAU-spot.x,2-spot.y)
		var new_pos=_point(spot.x,spot.y)
		if not _outside(new_pos) and new_pos.distance_to(chests[i])>1:
			chests.remove_at(i)
			continue
		chests[i]=new_pos
		chest_spots[chests[i]]=spot
	portal_at=-1
	portal_wait=0
	threats.clear()
	_next_sector(progress)
	grace=maxf(grace,0.65)
	_connect_arm(forward,dest,handle)
	_trace_exit("reverse ready")

func _connect_arm(forward,dest,handle):
	connector=Curve2D.new()
	connector.bake_interval=0.5
	connector.add_point(player.position,Vector2.ZERO,forward*handle)
	connector.add_point(dest,-Path.tangent(progress,route).normalized()*handle)
	arc_length=0
	actor=""

func _open_exit(fork):
	return_arm=-1
	if build.story or (Path.arms(fork,route,true).is_empty() if Path.backward else not Path.is_fork(fork,route)):
		_branch(fork)
		return
	exit_ready=false
	junction=fork
	slip_route=_next_route(fork,not _middle_right(fork))
	route=_next_route(fork,_middle_right(fork))
	slip_samples.clear()
	slip_index=0
	var a=fork
	var end=_after(fork,slip_route)
	for i in 90:
		if end>0 and a>=end-0.01: break
		slip_samples.append(a)
		a+=5.0/maxf(Path.Base.tangent(Path.parameter(a),slip_route).length(),1)

func _check_exit():
	var edge=_exit_lane(junction)
	var shoulder=Path.raw_point(progress,1+(edge-1)*1.5,route)
	var best=INF
	for i in range(slip_index,slip_samples.size()):
		var d=shoulder.distance_to(Path.Base.center(Path.parameter(slip_samples[i]),slip_route))
		if d>best: break
		best=d
		slip_index=i
	# The road is 81 pixels wide on either side of its centreline.
	if best<=80: exit_ready=true
	if (best>80 and exit_ready) or slip_index>=slip_samples.size()-5:
		var fork=junction
		junction=-1
		_finish_branch(fork)

var exit_pressed=false
var exit_log:FileAccess

func _trace_exit(stage:String):
	if exit_log:
		exit_log.store_line("%d %s route=%d t=%.5f lane=%d"%[Time.get_ticks_msec(),stage,route,progress,lane])
		exit_log.flush()

func _take_exit():
	exit_pressed=false
	if not "--ui-test" in OS.get_cmdline_user_args():
		exit_log=FileAccess.open("user://last_exit.log",FileAccess.WRITE)
		_trace_exit("start seed=%d fork=%.3f destination=%d"%[Path.map_seed,return_node if return_arm>=0 else junction,return_arm if return_arm>=0 else slip_route])
	if return_arm>=0:
		_reverse_exit()
		return
	var fork=junction
	junction=-1
	var forward=Path.tangent(progress,route).normalized()
	route=slip_route
	# Compare the actual warped lanes at the instant of the turn, before
	# advancing the landing point along the selected lane.
	var best=INF
	var closest=0
	for r in 3:
		var prev=_point(slip_samples[0],r)
		for i in range(1,slip_samples.size()):
			var p=_point(slip_samples[i],r)
			var q=Geometry2D.get_closest_point_to_segment(player.position,prev,p)
			var d=q.distance_squared_to(player.position)
			if d<best:
				best=d
				lane=r
				closest=i
			prev=p
	target=lane
	travel_lane=lane
	progress=slip_samples[mini(closest+14,slip_samples.size()-1)]
	var dest=_point(progress,lane)
	_connect_arm(forward,dest,player.position.distance_to(dest)*0.36)
	_trace_exit("curve ready")
	_finish_branch(fork)
	_trace_exit("objects ready")

func _travel_speed():
	if effect("speed"): return 204.0
	return minf(164.0,124.0+4.0*build.level)*(0.5+0.5*pow(0.84,build.count("ice")))

func available_exit():
	if turn_lock>0 or exit_pressed or target!=lane or connector or shortcut or departure>0: return 0
	if return_arm>=0: return return_dir if lane==return_dir+1 else 0
	if junction<0 or not exit_ready or lane!=_exit_lane(junction): return 0
	return lane-1

func _shift(dir:int):
	# One lock for lane changes and route changes. Never buffer a blocked press.
	if turn_lock>0 or exit_pressed or target!=lane or connector or shortcut or departure>0: return
	if dir!=0 and dir==available_exit():
		exit_pressed=true
		return
	var next=clampi(lane+dir,0,2)
	if next==lane: return
	if flood_in<=0 and next==flooded: return
	target=next
	if target!=lane:
		dodge_window=0.37
		for h in threats:
			h.incoming=h.lane==lane and h.a>progress and player.position.distance_to(h.p)<62
		actor=""
		relic_bar.queue_redraw()
	slide=0

func _advance(dt:float):
	if exit_pressed: _take_exit()
	if not build.story:
		active_seconds+=dt
		if charges<build.count("shield"):
			shield_timer+=dt
			if shield_timer>=60:
				charges+=1
				shield=true
				shield_timer=0
		else: shield_timer=0
		dodge_window=maxf(0,dodge_window-dt)
	pace=_travel_speed()
	var distance=dt*pace
	var steady=target==lane and not shortcut
	var joining=connector!=null
	if connector:
		var length=connector.get_baked_length()
		if arc_length==0: _trace_exit("moving")
		if arc_length+distance<length:
			arc_length+=distance
			var aim=connector.sample_baked(arc_length)
			_move(player.position+player.position.direction_to(aim)*distance,dt)
			_follow(dt)
			_events(dt)
			return
		# Spend the rest of this frame on the new lane.
		_trace_exit("joined")
		exit_log=null
		distance-=length-arc_length
		connector=null
		turn_lock=build.SKILLS.step[2]
	var fork=_upcoming()
	if not build.story: _warm_routes(fork)
	if target!=lane:
		slide=minf(1,slide+dt*turn_rate()/CHANGE_TIME)
		travel_lane=lerpf(lane,target,smoothstep(0,1,slide))
		if slide>=1:
			lane=target
			turn_lock=build.SKILLS.step[2]
			leech=false
	player.segment_distance=move_toward(player.segment_distance,13*body_size/sqrt(turn_rate()),dt*9)
	# Different paths cover different distances over the same parameter interval.
	# Measure the forward step on the chosen lane even across a join.
	var start=player.position if steady and not joining else _point(progress,travel_lane)
	var lo=0.0
	var hi=distance/600.0
	var next_route=route
	# Tight inner bends can travel less than 180 px per path unit.
	for attempt in 8:
		if fork>0 and progress+hi>=fork: next_route=_next_route(fork,_right(fork))
		if start.distance_to(Path.point(progress+hi,travel_lane,next_route))>=distance: break
		hi*=2
	for i in 15:
		var step=(lo+hi)*0.5
		if start.distance_to(Path.point(progress+step,travel_lane,next_route))<distance:
			lo=step
		else:
			hi=step
	progress+=(lo+hi)*0.5
	if fork>0 and progress>=fork: _open_exit(fork)
	if junction>=0: _check_exit()
	if progress>=TAU:
		progress-=TAU
		player.set_circle(player.count_circle+1)
		if build.story:
			charges=build.count("shield")
			shield=charges>0
		_restock()
		if Path.backward: _open_exit(0.0)
	_scan_merge()
	if wisp_start>=0: travel_lane=1-_trail(progress)
	var dest=_point(progress,travel_lane)
	# Lane normals are sampled in single precision. Remove subpixel step noise.
	if steady and not shortcut:
		dest=player.position+player.position.direction_to(dest)*pace*dt
	_move(dest,dt)
	_follow(dt)
	_events(dt)

func _move(pos,dt):
	player.velocity=(pos-player.position)/dt
	player.rotation=player.velocity.angle()
	player.position=pos
	player.update_segments()

func _layout():
	threats.clear()
	if not build.story:
		_populate(0,Path.SOUTH)
		return
	# Each gate leaves the centre open or both sides open. Never force a double shift.
	var lap=player.count_circle
	var pool=["mushroom","vent"]
	if lap>=1: pool.append("leech")
	if lap>=2: pool.append_array(["crab","root"])
	var count=mini(19,11+lap+(4 if gate else 0))
	for i in range(1,count+1):
		var a=TAU*i/(count+1)
		if build.story and (absf(a-HUT)<0.12 or absf(a-quest_point)<0.10 or absf(a-THRONE)<0.14 or absf(a-stream)<0.18 or absf(a-spider)<0.14): continue
		var road=rng.randi_range(0,2)
		var kind=pool[rng.randi()%pool.size()]
		_add_threat(a,road,kind)
		if road!=1 and (gate or lap>=3) and i%2==0:
			_add_threat(a,2-road,"vent")

func _add_threat(a,r,kind):
	if not build.story and not _outside(_point(a,r),120 if kind in ["frog","leech"] else 48): return
	if (build.story and absf(a-WISP)<0.10) or absf(a-4.74)<0.17: return
	if build.story and (_junction(a) or (a>2.09 and a<2.5)): return
	for other in threats:
		if other.a!=a and _point(a,1).distance_to(_point(other.a,1))<(325 if build.story else 315): return
	var elite=not build.story and kind=="crab" and build.level-region_start>=5
	threats.append({"elite":elite,"p":_point(a,r),"lane":r,"kind":kind,"used":false,"a":a})

func _restock():
	return_arm=-1
	exit_pressed=false
	junction=-1
	connector=null
	if player.count_circle>0:
		wisp=build.story and rng.randf()<0.65
		wisp_prize=rng.randf()<0.6
	_layout()
	for child in get_children():
		if child.is_in_group("food"): child.queue_free()
	chests.clear()
	chest_spots.clear()
	fruit_spots.clear()
	for i in range(1,42):
		var a=i*TAU/42
		if _junction(a): continue
		if a>2.10 and a<2.48: continue
		if (build.story and absf(a-WISP)<0.09) or absf(a-4.74)<0.15: continue
		var r=rng.randi_range(0,2)
		if i%4==0: r=1
		var p=_point(a,r)
		for h in threats:
			if p.distance_to(h.p)<60:
				r=(h.lane+1)%3
				p=_point(a,r)
		if build.story and (absf(a-HUT)<0.10 or absf(a-quest_point)<0.07 or absf(a-THRONE)<0.08 or absf(a-spider)<0.09 or absf(a-stream)<0.07): continue
		if not build.story and not _outside(p): continue
		if i in [8,21,29] and (not gate or not build.story):
			chests.append(p)
			chest_spots[p]=Vector2(a,r)
		else: _fruit_at(a,r)

func _check_gate():
	if not build.story:
		if build.level>=region_start+9 and not gate and boss_left==0:
			guardian_pos=_behind_camera()
			boss_left=6
			strike_timer=3.6
			strike=-1
			threats.clear()
		return
	if not gate and build.level>=10:
		actor=""
		gate=true
		chests.clear()
		chase=0
		strike=-1
		_add_threat(fposmod(progress+0.5,TAU),0,"crab")
		_add_threat(fposmod(progress+1.4,TAU),2,"vent")

func _poison():
	toxin+=1
	if toxin>=3 and poison_time<=0: poison_time=10

func _toxin_tick(dt):
	if poison_time<=0: return
	poison_time-=dt
	if poison_time<=0:
		if player.segments.size()>2: _shed()
		toxin-=1
		poison_time=10 if toxin else 0

func _attack_phase(h):
	if h.get("elite",false): return fposmod(clock*1.35+h.p.x*0.02,3.8)
	return _phase(h.p)

func _enemy_pos(h):
	var d=h.p.distance_to(player.position)
	var side=0 if h.lane==2 else 2
	if h.lane!=1: side=1
	var f=clampf((270-d)/160,0,1) if progress<h.a else 1.0
	if h.kind=="leech" and not build.story:
		return h.p.lerp(_point(h.a,side),1-smoothstep(0,1,f))
	if h.kind=="frog":
		return h.p.lerp(_point(h.a,side),1-f)+Vector2.UP*round(42*sin(PI*f))
	if h.kind=="light":
		return _point(h.a+0.07*f,h.lane)
	return h.p

func _events(dt):
	_toxin_tick(dt)
	if leech:
		feeding+=dt
		if feeding>=5:
			feeding=0
			_poison()
	calm=maxf(0,calm-dt)
	flood_in-=dt
	if flood_in<=4 and flooded<0: flooded=0 if rng.randi()%2==0 else 2
	if flood_in<=-30:
		flood_in=rng.randf_range(120,180)-30
		flooded=-1
	if not shortcut and flood_in<=0 and absf(travel_lane-flooded)<0.48:
		cause="Затопление"
		player.game_over()
		return
	if flood_in<=4:
		for h in threats:
			if h.lane==flooded or h.kind=="root": h.used=true
	if gate: storm+=dt
	if not build.story:
		_guardian(dt)
		_hound(dt)
	if chase>0:
		chase=maxf(0,chase-dt)
		strike_timer-=dt
		if strike_timer<=0:
			if strike>=0:
				tongue=0.32
				impact=_point(progress,strike)
			if not shortcut and strike>=0 and absf(travel_lane-strike)<0.45 and grace<=0:
				hit_index=-1
				_hurt("Язык Жабы" if attack_mode==0 else "Прыжок Жабы")
			strike=-1
			strike_timer=3.75
		elif strike_timer<1.8 and strike<0:
			attack_mode=1-attack_mode
			strike=lane
			for h in threats:
				if player.position.distance_to(h.p)<500: h.used=true
		if chase<=0: strike=-1
	if build.story and route<Path.BANKS and Path.ROUTES[route][2]>0 and player.position.distance_to(_point(stream,1))<22:
		build.cooldown.clear()
		leech=false
	for h in threats:
		if shortcut or h.used: continue
		var distance=player.position.distance_to(_enemy_pos(h))
		if distance>23:
			if not build.story and dodge_window>0 and h.get("incoming",false) and grace<=0 and distance<42 and absf(travel_lane-h.lane)>0.42 and not h.get("dodged",false) and (h.kind in ["jaw","frog","mushroom","leech"] or (h.kind in ["vent","crab"] and _attack_phase(h)>2.35)):
				h.dodged=true
				dodge_window=0
				_notice("Уклонение  ·  +6 опыта")
				glint=0.85
				_gain(6)
			continue
		h.until=clock+0.5
		match h.kind:
			"light":
				h.used=true
				_gain(20)
			"pool":
				h.used=true
				_poison()
			"mushroom":
				_poison()
				h.used=true
			"leech":
				h.used=true
				leech=true
				feeding=0
				_poison()
			"root":
				h.used=true
				if lane==target:
					var dest=1 if lane!=1 else (0 if flooded!=0 else 2)
					target=dest
					slide=0
					grace=maxf(grace,1.5)
	if progress>WISP+0.1: wisp=false
	if build.story: _explore(dt)
	_refresh_target()
	event_text=""
	if gate and build.story: event_text="Вихрь открыт  ·  Проводник у старта"
	if chase>0: event_text="Погоня  ·  %d с"%ceili(chase)
	if flood_in<=4:
		event_text=("Паводок через %d с"%ceili(flood_in) if flood_in>0 else "Паводок  ·  %d с"%ceili(30+flood_in))+"  ·  "+("левая" if flooded==0 else "правая")
	if glint>0 and flood_in>4: event_text=tell
	if actor and flood_in>4 and chase<=0: event_text=""
	var fork=_upcoming()
	if build.story and Path.is_fork(fork,route) and fork-progress<0.42 and not actor and flood_in>4 and chase<=0:
		var names=_signs(fork)
		var right=_right(fork)
		event_text=("[ "+names[0]+" ]    /    "+names[1]) if not right else (names[0]+"    /    [ "+names[1]+" ]")
		if target==1: event_text="Середина "+("ведёт вправо" if right else "ведёт влево")+"    ·    "+names[0]+"  /  "+names[1]
	if not build.story:
		if boss_left>0: event_text="Жаба трясины  ·  Уклонения %d/6"%[6-boss_left]
		elif gate and (not event_text or actor=="Вихрь"):
			event_text="Вихрь  ·  %s в центре или проезжай мимо"%OS.get_keycode_string(binding(8)) if portal_at>=0 else "Вихрь вернётся  ·  Угроза %d%%"%roundi(threat()*100)

	var physical=Path.parameter(progress)
	var proximity=minf(physical,TAU-physical)
	for point in [Path.SOUTH,Path.REEDS,Path.JOIN,Path.ISLAND,Path.DELTA]:
		if point==Path.REEDS and not Path.is_fork(point,route): continue
		if point==Path.JOIN and not Path.is_fork(Path.REEDS,0 if Path.ROUTES[route][2]>0 else 1): continue
		if point in [Path.ISLAND,Path.DELTA] and not Path.is_fork(Path.ISLAND,route): continue
		proximity=minf(proximity,absf(physical-point))
	if Path.has_cut(route):
		proximity=minf(proximity,absf(physical-Path.RETURN))
		if route>=Path.BANKS: proximity=minf(proximity,absf(physical-Path.CUT))
	if Path.ROUTES[route][1]:
		proximity=minf(proximity,minf(absf(physical-2.61),absf(physical-Path.NORTH)))
	$TempleFloor.material.set_shader_parameter("junction",1.0-smoothstep(0.15,0.46,proximity))
	$TempleFloor.material.set_shader_parameter("focus",_point(progress,1))
	$TempleFloor.material.set_shader_parameter("normal",-Path.tangent(progress,route).normalized().orthogonal())

func _body_hit()->String:
	for h in threats:
		if h.used or h.kind not in ["vent","crab","frog","jaw","keeper"]: continue
		if h.kind in ["vent","crab"] and _attack_phase(h)<2.35: continue
		for i in range(-1,player.segments.size()):
			var p=player.position if i<0 else player.segments[i].position
			var center=_enemy_pos(h)
			if h.kind=="crab": center=center.lerp(_point(h.a-0.01,h.lane),sin((_attack_phase(h)-2.35)*PI/1.45))
			if h.kind=="keeper" and _attack_phase(h)<1.3: continue
			if p.distance_to(center)<(28 if h.get("elite",false) else 22) and (i<0 or not build.story or absf(progress-h.a)<0.018):
				hit_index=i
				if not build.story: h.used=true
				if h.kind=="keeper": return "Корневик"
				if h.kind=="jaw": return "Болотная пасть"
				if h.kind=="frog": return "Прыжок жабы"
				h.used=true
				if h.kind=="vent": _poison()
				return "Миазмы" if h.kind=="vent" else "Щелкун"
	return ""

func _notes():
	return {} if not build.story or build.seen.has("ford") else {"ford":_point(1.37,1)}

func manual_interactions():
	return true

# Measure along the road at its junction, not to the sprite on the bank.
func _near(angle,road,reach=86.0):
	if lane!=road: return false
	var offset=_point(angle,road)-player.position
	return offset.length_squared()<=reach*reach and offset.dot(Path.tangent(angle,route).normalized())>=-20

func _refresh_target():
	actor=""
	if connector or intro or encounter or choosing or shortcut or departure>0 or lane!=target or not player.is_alive: return
	if not build.story:
		if portal_at>=0 and _near(portal_at,1,118):
			actor="Вихрь"
			marker=_point(portal_at,1)+Vector2.UP*39
		else: _target_chest()
		return
	if Path.ROUTES[route][0]>0 and not collapsed and not inside and player.segments.size()>=5 and _near(HUT,2,76):
		actor="Хижина" if player.segments.size()<10 else "Сломать хижину"
		marker=_point(HUT,2)+Vector2(87,-109)
	elif not visited and calm<=0 and chase<=0 and _near(THRONE,2):
		actor="Трон" if gate else "Жаба"
		marker=_point(THRONE,2)+Vector2(0,-54)
	elif gate and calm<=0 and _near(GUIDE,1):
		actor="Проводник"
		marker=_point(GUIDE,1)+Vector2(0,-45)
	elif Path.ROUTES[route][0]<0 and calm<=0 and _near(spider,0):
		actor="Собирательница имён"
		marker=_point(spider,0)+Vector2(0,-46)
	elif wisp and _near(WISP,1):
		actor="Блуждающий огонь"
		marker=_point(WISP,1)+Vector2(0,-29)
	elif quest==1 and route<Path.BANKS and Path.ROUTES[route][2]<0 and _near(quest_point,1):
		actor="Бирка"
		marker=Path.point(quest_point,1,1)+Vector2(0,-32)
	elif not build.seen.has("ford") and _near(1.37,1):
		actor="Записка"
		marker=_point(1.37,1)+Vector2(0,-29)
	else:
		_target_chest()

func _target_chest():
	for p in chests:
		if not chest_spots.has(p): continue
		var spot=chest_spots[p]
		if _near(spot.x,int(spot.y),86):
			actor="Сундук"
			selected_chest=p
			marker=p+Vector2(0,-33)
			break

func _interact():
	if not build.story and actor not in ["Сундук","Вихрь"]: return
	if not actor or encounter or shortcut or departure>0 or lane!=target or choosing: return
	var action=actor
	actor=""
	relic_bar.queue_redraw()
	if action=="Вихрь":
		_travel()
	elif action=="Записка":
		read_note("ford")
	elif action=="Сундук":
		chests.erase(selected_chest)
		_open_chest()
	elif action=="Бирка":
		quest=2
		_notice("Медная бирка  ·  Вернись к паучихе")
	elif action=="Трон":
		visited=true
		var maze=preload("res://scripts/ui/underthrone.gd").new()
		maze.wet=flood_in<=0
		_start_encounter(maze)
	elif action=="Блуждающий огонь":
		wisp=false
		actor=""
		inside_wisp=false
		wisp_start=progress
		shortcut=true
	elif action=="Сломать хижину":
		collapsed=true
		_notice("Сваи не выдержали веса")
	else:
		var dialog=preload("res://scripts/ui/swamp_talk.gd").new()
		dialog.who=action
		dialog.small=player.segments.size()<=5
		_start_encounter(dialog)

func farewell(who,go,small):
	finish_encounter()
	calm=3
	actor=""
	if who=="Жаба" and small:
		chase=30
		strike_timer=2.3
	elif who=="Собирательница имён":
		talked=true
		if quest==2:
			quest=3
			charges+=2
			shield=true
			_notice("Дар Собирательницы  ·  Щит +2")
		elif quest==0: quest=1
		if not build.seen.has("candle"): read_note("candle")
	elif who=="Хижина":
		inside=true
		poison_time=0
		toxin=0
		leech=false
		if not build.seen.has("hut"): read_note("hut")
	elif go:
		origin=player.position
		departure=0.01
		relic_bar.hide()

func _physics_process(dt):
	if departure>0:
		departure+=dt
		$Camera2D.zoom=$Camera2D.zoom.move_toward(Vector2.ONE*_view_zoom(),dt*0.35)
		clock+=dt
		var f=smoothstep(0,5,departure)
		_move(origin.rotated(-f*f*TAU)*(1-f),dt)
		$Camera2D.position=player.position-Vector2(0,100*f)
		ink.queue_redraw()
		if departure>=5 and not returning: _complete_swamp()
		return
	super._physics_process(dt)

func _paint():
	if intro:
		_draw_entrance()
		return
	if flood_in<=4:
		var pts=PackedVector2Array()
		for i in range(-130,131):
			var p=_point(progress+i*0.005,flooded)
			pts.append(p)
		ink.draw_polyline(pts,Color("245273d9") if flood_in<=0 else Color("4e74997a"),51)
		for j in range(0,pts.size(),2):
			var p=pts[j]+Vector2(sin(j*2.7+clock)*19,cos(j*3.6)*17)
			ink.draw_rect(Rect2(p.round(),Vector2(9,2)),Color("798a92"))
	if strike>=0:
		for i in 35:
			var p=_point(progress+i*0.004,strike)
			ink.draw_rect(Rect2(p-Vector2(5,5),Vector2(10,10)),Color("bb7f57") if i%2 else Color("612638"))
	if shield or grace>0: ink.draw_arc(player.position,20,0,TAU,32,Color("798a92"),2)
	_draw_wisp()
	_scenery()
	_wildlife()
	_draw_hound()
	if not build.story: _draw_guardian()
	for p in chests:
		for j in 3:
			ink.draw_arc(p,16-j*4,clock+j,clock+j+5,16,[Color("245273"),Color("798a92"),OCHRE][j],3)
		ink.draw_rect(Rect2(p-Vector2(3,3),Vector2(6,6)),UI.PAPER)
	if not build.story: return
	for p in _notes().values():
		ink.draw_texture_rect_region(UI.ICON_ATLAS,Rect2(p-Vector2(12,12),Vector2(24,24)),UI.region("wisdom"))
	var seat=_point(THRONE,2)
	for i in range(-4,5):
		ink.draw_line(seat+Vector2(i*5,15),seat+Vector2(i*8,-41+absi(i)*5),Color("46332c"),6)
		ink.draw_line(seat+Vector2(i*5,15),seat+Vector2(i*8,-41+absi(i)*5),Color("78735d"),2)
	if not gate: _portrait("Жаба",seat)
	if chase>0:
		var frog=_point(progress-0.09,travel_lane)
		if tongue>0 and attack_mode==1:
			frog=frog.lerp(impact,sin(PI*tongue/0.32))
			ink.draw_arc(impact,42*(1-tongue/0.32),0,TAU,24,Color("89ad99"),2)
		elif tongue>0:
			ink.draw_line(frog,impact,Color("612638"),8)
			ink.draw_line(frog,impact,Color("d53c6a"),3)
		_portrait("Жаба",frog)
	_portrait("Собирательница имён",Path.point(spider,0,1))
	if wisp:
		var p=_point(WISP,1)+Vector2(0,sin(clock*4)*6)
		ink.draw_circle(p,9,Color("245273"))
		ink.draw_circle(p,5,Color("798a92"))
		ink.draw_circle(p,2,UI.PAPER)
	for i in range(-11,12):
		ink.draw_rect(Rect2(Path.point(stream+sin(i)*0.004,1+i/25.0,0),Vector2(9,3)),Color("798a92"))
	if gate:
		_portrait("Проводник",_point(GUIDE,1))
		if player.position.length()<620:
			for j in 124:
				var r=roundi(6+pow(j/124.0,1.8)*110)
				var u=roundi(sin(j*0.055+clock)*14)
				var y=-j*2
				ink.draw_rect(Rect2(u-r,y,r*2,2),Color("245273"))
				for k in 4:
					var f=sin(clock*4+j*0.19+k*1.65)
					var spot=roundi(u+f*r*0.75)
					ink.draw_rect(Rect2(spot,y,roundi(r*0.24),2),[Color("798a92"),Color("1f2d36"),Color("5e7e8b"),Color("323b42")][k])
				if j%2==0:
					var p=Vector2(u+cos(j*3+clock*5)*r*1.35,y)
					ink.draw_rect(Rect2(p.round(),Vector2(7,2)),Color("879ea3"))
		for i in mini(200,20+int(storm)):
			var p=player.position+Vector2(fposmod(i*257-clock*76,1100)-550,fposmod(i*73+clock*340,720)-360)
			ink.draw_line(p,p+Vector2(-2,9),Color("798a9270"),1)

func _portrait(who,p):
	_stamp({"Жаба":6,"Собирательница имён":7,"Проводник":8}[who],p,int(clock*3),70)

func _place(scene: PackedScene, pos: Vector2):
	var fruit = scene.instantiate()
	var sprite = fruit.get_node("Sprite2D")
	sprite.texture = LIFE
	sprite.region_enabled = true
	sprite.region_rect = Rect2(89,2,23,24)
	fruit.position = pos
	add_child(fruit)
	return fruit

var swim_path:Curve2D

func _prepare_swim():
	$Camera2D.offset=Vector2.ZERO
	$Camera2D.zoom=Vector2.ONE*_view_zoom()
	swim_path=Curve2D.new()
	swim_path.bake_interval=1.5
	for i in 121:
		swim_path.add_point(Path.warp(Path.Base.inlet_point(i/120.0)))
	player.position=swim_path.get_point_position(0)
	player.reset_physics_interpolation()
	$Camera2D.position=player.position
	$Camera2D.reset_physics_interpolation()


func _entrance(dt:float):
	elapsed=minf(INTRO_TIME,elapsed+dt)
	if elapsed>INTRO_TIME-0.00001: elapsed=INTRO_TIME
	var t=elapsed/INTRO_TIME
	var length=swim_path.get_baked_length()
	var distance=length*t*t*(2.0-t)
	var front=swim_path.sample_baked(distance)
	var axis=(swim_path.sample_baked(minf(length,distance+2))-swim_path.sample_baked(maxf(0,distance-2))).normalized()
	var pos=front+axis.orthogonal()*sin(distance*0.06)*4*sin(PI*t)
	player.rotation=(pos-player.position).angle() if distance>0.5 else axis.angle()
	player.position=pos
	player.visible=distance>2
	player.update_segments()
	for i in player.segments.size():
		player.segments[i].visible=distance>(i+1)*player.segment_distance
	var forward=Path.tangent(0,route).normalized()
	$Camera2D.position=pos+forward*12*smoothstep(0.65,1,t)
	$Camera2D.offset.y=forward.y*22*smoothstep(0.52,0.96,absf(forward.y))*smoothstep(0.65,1,t)
	var mat=$TempleFloor.material
	mat.set_shader_parameter("focus",pos)
	mat.set_shader_parameter("normal",forward.orthogonal())

	ink.queue_redraw()
	if elapsed>=INTRO_TIME:
		intro=false
		pace=_travel_speed()
		_restock()
		relic_bar.show()
		_follow()

func _draw_entrance():
	var source=swim_path.get_point_position(0)
	for i in 4:
		var r=fposmod(elapsed*24+i*12,48)
		for j in 90:
			if j%23>14: continue
			var p=source+Vector2.from_angle(j*TAU/90)*Vector2(r,r*0.65)
			ink.draw_rect(Rect2(p.round(),Vector2(2,1)),Color("32534a" if r>26 else "798a92"))

const MARSH=preload("res://sprites/marsh.png")
const HUT=1.77
var quest=0
var collapsed=false
var inside=false
var wisp_start=-1.0
var wisp_prize=false
var glint=0.0
var tell=""
var tongue=0.0
var impact=Vector2.ZERO
var attack_mode=1
var quest_point=4.36

func _stamp(row,p,frame=0,size=48):
	var area=Rect2((p-Vector2.ONE*size/2).round(),Vector2.ONE*size)
	ink.draw_texture_rect_region(MARSH,area,Rect2(frame%4*64,row*64,64,64))

const CREATURES={
	"hound":[".11....1..1","12211112111","12222222231","11211212222","12122112231",".1221112111",".......1..1"],
	"keeper":["..1..2..1..",".12.121.21.","..2222222..","12113331121",".121111121.",".122222221.","12.12.21.21"],
	"frog":["..22...22..",".2322.2232.",".222222222.","12222222221","12111111121","12233333221",".122222221.","22.11.11.22"],
	"jaw":["..1111111..",".122222221.","12323232321","12.......21","1.........1","12.......21","12323232321",".122222221.","..1111111.."],
	"light":["..3..3..","23.11.32",".223322.","..1331..","..1221..","...11..."]
}

func _creature(h,p):
	if h.kind=="frog":
		for j in 12:
			ink.draw_rect(Rect2((h.p+Vector2.from_angle(j*TAU/12)*19).round(),Vector2(3,3)),Color("bb7f57"))
	if h.kind=="light": p.y+=round(3*sin(clock*6))
	var colors=[ROOT,Color("141f25"),Color("73804b") if h.kind in ["frog","keeper"] else Color("bb7f57"),Color("e3ddd1")]
	var rows=CREATURES[h.kind]
	for y in rows.size():
		for x in rows[y].length():
			var c=rows[y][x]
			if c!=".": ink.draw_rect(Rect2(p+Vector2(x*3-15,y*3-12),Vector2(3,3)),colors[int(c)])

func _wildlife():
	for h in threats:

		var p=_enemy_pos(h).round()
		if h.used:
			if h.get("until",0)>clock:
				for j in 9:
					var f=1-(h.until-clock)*2
					var q=p+Vector2.from_angle(j*2.4)*f*21
					ink.draw_rect(Rect2(q.round(),Vector2(3,3)),Color("73804b"))
			continue
		if h.kind=="keeper":
			_creature(h,p)
			var grow=smoothstep(0.65,1.3,_attack_phase(h))
			for j in range(-2,3):
				var q=p+Vector2(j*8,0)
				ink.draw_line(q,q+Vector2(4*signi(j),-22*grow).round(),Color("73804b"),4)
			continue
		if h.kind=="pool":
			for j in 9:
				ink.draw_rect(Rect2(p+Vector2(-17+abs(j-4)*2,j*4-18),Vector2(34-abs(j-4)*4,4)),Color("245273"))
			for j in 4:
				ink.draw_rect(Rect2(p+Vector2(-10,j*7-12),Vector2(20,2)),Color("798a92"))
			continue
		if h.kind in ["frog","jaw","light"]:
			_creature(h,p)
			continue
		var phase=_attack_phase(h)
		var frame=int(clock*4)%4
		var row=["mushroom","vent","crab","root","leech"].find(h.kind)
		if row==2:
			frame=clampi(int((phase-1.0)*2.1),0,3)
			if phase>2.35:
				p+=(_point(h.a-0.01,h.lane)-p)*sin((phase-2.35)*PI/1.45)
		if h.get("elite",false):
			_stamp(row,p,frame,72)
			for k in range(-2,3):
				ink.draw_rect(Rect2(p+Vector2(k*4-2,-34+absi(k)%2*4),Vector2(4,8)),UI.GOLD)
		else: _stamp(row,p,frame,56 if row==2 else 50)
		if row==1 or row==0:
			for j in range(14 if row==1 else 4):
				var t=fposmod(clock*1.6+j*0.36,1)
				var active=phase>2.35 and row==1
				var at=p+Vector2(sin(j*2.4)*t*(19 if active else 9),-t*(35 if active else 17))
				var r=roundi((6 if active else 2)*(1-t*0.65))
				ink.draw_circle(at.round(),r,Color("73804b" if active else "5f7b53"))
				ink.draw_rect(Rect2(at.round(),Vector2.ONE),Color("bdbbae"))
		if row in [1,2] and phase>1.3:
			for s in [-1,1]:
				var q=p+Vector2(21*s,0)
				ink.draw_rect(Rect2(q,Vector2(2,7)),Color("bb7f57" if phase<2.35 else "ff8274"))
	if leech: _stamp(4,player.position, int(clock*4),30)

func _scenery():
	for k in 64:
		var angle=k*TAU/64
		if sin(angle*5+0.9)<0.22: continue
		var post=_point(angle,3.04 if k%2 else -1.04)
		if post.distance_squared_to(player.position)<420000: _lantern(post.round(),k)
	if build.story: _draw_hut()
	_fireflies()

func _draw_hut():
	var landing=Path.point(HUT,2,0).round()
	if not collapsed:
		ink.draw_texture(HOUSE_ART,landing-Vector2(0,100))
		for i in 9:
			var a=fposmod(clock*9+i*5,45)
			var pos=landing+Vector2(124+sin(a/8)*4+a/3,-97-a)
			ink.draw_rect(Rect2(pos.round(),Vector2.ONE*(4+floor(a/8))),Color("798a92",0.48-a/100))
		for side in [72,127]:
			for j in 6:
				var p=landing+Vector2(side+sin(clock*2+j)*4,19+j*5)
				ink.draw_rect(Rect2(p.round(),Vector2(10-j,2)),Color("a6884a70"))
	else:
		ink.draw_texture_rect_region(HOUSE_ART,Rect2(landing+Vector2(0,-16),Vector2(47,32)),Rect2(0,84,47,32))
		for i in 24:
			var p=landing+Vector2(90+sin(i)*41,cos(i*2.7)*16)
			ink.draw_line(p,p+Vector2(15,sin(i*3)*11),Color("46332c"),5)
	if quest==1:
		var q=Path.point(quest_point,1,1)
		ink.draw_texture_rect_region(UI.ICON_ATLAS,Rect2(q-Vector2(16,16),Vector2(32,32)),UI.region("key"))
		for i in 6:
			ink.draw_rect(Rect2((q+Vector2.from_angle(i*TAU/6+clock)*19).round(),Vector2(2,2)),UI.GOLD)

func _fireflies():
	for i in 48:
		var a=floor(progress*10)*0.1+(i-24)*0.012
		var p=_point(a,1+(-1 if i%2 else 1)*(1.7+0.9*absf(sin(i*32.1))))
		p+=Vector2(sin(clock+i)*8,cos(clock*1.4+i)*7)
		if sin(clock*2+i)>0:
			ink.draw_rect(Rect2(p.round()-Vector2(2,2),Vector2(6,6)),Color("a6884a36"))
			ink.draw_rect(Rect2(p.round(),Vector2(2,2)),Color("a29f7e"))

func _trail(a):
	var u=clampf((a-wisp_start)/0.67,0,1)
	return sin(PI*u)*sin(PI*u)*2.55

func _draw_wisp():
	if wisp_start<0: return
	var pts=PackedVector2Array()
	for i in 151:
		var a=wisp_start+0.67*i/150
		pts.append(_point(a,1-_trail(a)).round())
	for pair in [[46,"141f25"],[40,"32534a"],[33,"4f493b"]]:
		ink.draw_polyline(pts,Color(pair[1]),pair[0])
	for j in range(3,148,3):
		var n=(pts[j+1]-pts[j]).normalized().orthogonal()
		ink.draw_line(pts[j]-n*16,pts[j]+n*16,ROOT,2)
		ink.draw_rect(Rect2(pts[j]+n*19,Vector2(3,3)),Color("798a92"))
	if not wisp_prize:
		_stamp(0,pts[83],int(clock*4))
	else:
		ink.draw_texture_rect_region(UI.ICON_ATLAS,Rect2(pts[83]-Vector2(14,14),Vector2(28,28)),UI.region("bounty"))

func _explore(dt):
	glint=maxf(0,glint-dt)
	tongue=maxf(0,tongue-dt)
	if wisp_start>=0:
		actor=""
		if progress>=wisp_start+0.67:
			wisp_start=-1
			shortcut=false
			travel_lane=1
			grace=1.5
		elif not inside_wisp and progress>=wisp_start+0.37:
			inside_wisp=true
			if wisp_prize:
				_notice("Огонь оставил дар")
				_award("coin")
			else:
				_poison()
				_notice("Ложный свет  ·  Споры")
var inside_wisp=false

func _notice(words):
	tell=words
	glint=4.0

func _complete_swamp():
	returning=true
	var end=CanvasLayer.new()
	end.process_mode=Node.PROCESS_MODE_ALWAYS
	end.layer=10
	add_child(end)
	get_tree().paused=true
	UI.shade(end)
	var card=UI.panel(end,Rect2(120,76,400,168),UI.GOLD)
	UI.label(card,"Болота пройдены",0,17,400,23,UI.GOLD)
	UI.label(card,"Уровень %d   ·   Сегментов %d   ·   Проходов %d"%[build.level,player.segments.size(),player.count_circle],0,63,400,14)
	var again=UI.button(card,"Играть снова",_leave_swamp.bind("res://scenes/mire.tscn"),true)
	again.position=Vector2(23,110)
	again.size.x=170
	var menu=UI.button(card,"В меню",_leave_swamp.bind("res://scenes/ui/main_menu.tscn"))
	menu.position=Vector2(207,110)
	menu.size.x=170

func _leave_swamp(path):
	get_tree().paused=false
	get_tree().change_scene_to_file(path)

func _lantern(p,k):
	var gold=Color("a6884a")
	ink.draw_rect(Rect2(p-Vector2(3,34),Vector2(7,36)),ROOT)
	ink.draw_rect(Rect2(p-Vector2(1,33),Vector2(2,34)),Color("696353"))
	ink.draw_rect(Rect2(p-Vector2(10,36),Vector2(21,4)),ROOT)
	ink.draw_rect(Rect2(p-Vector2(9,36),Vector2(18,1)),gold)
	var lamp=p+Vector2(8,-25)
	ink.draw_rect(Rect2(lamp-Vector2(5,9),Vector2(11,17)),ROOT)
	ink.draw_rect(Rect2(lamp-Vector2(3,6),Vector2(7,11)),gold)
	ink.draw_rect(Rect2(lamp-Vector2(1,4),Vector2(3,8)),Color("e3ddd1"))
	for j in 5:
		var r=6+j*4+roundi(sin(k+clock*3)*2)
		ink.draw_circle(lamp,r,Color("f6cd2610"))
		var v=p+Vector2(4+roundi(sin(j*3+clock*2)*4),4+j*4)
		ink.draw_rect(Rect2(v,Vector2(10-j,2)),Color("a6884a88"))

func _upcoming():
	return _after(progress,route)

func _after(t,r):
	if Path.backward: return Path.reverse_after(t,r)
	if t<Path.SOUTH: return Path.SOUTH
	if t<Path.REEDS: return Path.REEDS
	if t<Path.NORTH and Path.ROUTES[r][1]: return Path.NORTH
	if t<Path.ISLAND: return Path.ISLAND
	if t<Path.CUT and Path.is_fork(Path.CUT,r): return Path.CUT
	return -1.0

func _junction(a):
	a=Path.parameter(a)
	if Path.mask>=16 and (absf(a-Path.CUT)<0.11 or absf(a-Path.RETURN)<0.1): return true
	for t in [Path.SOUTH,Path.REEDS,Path.NORTH,Path.JOIN,Path.ISLAND,Path.DELTA,2.61]:
		if absf(a-t)<0.135: return true
	return false

func _right(fork):
	if not build.story: return _middle_right(fork)
	if not Path.is_fork(fork,route): return _middle_right(fork)
	if target==_exit_lane(fork): return not _middle_right(fork)
	return _middle_right(fork)

func _middle_right(fork):
	if Path.backward: return false
	if fork==Path.CUT: return Path.ROUTES[route][2]>0
	if fork==Path.ISLAND: return Path.ROUTES[route][2]<0
	if fork==Path.NORTH: return true
	if fork==Path.SOUTH: return true
	if fork==Path.REEDS: return Path.ROUTES[route][0]<0
	return Path.ROUTES[route][0]>0

func _signs(fork):
	if not build.story: return ["Налево","Направо"]
	if fork==Path.ISLAND:
		var outer="Дальний брод" if gate else "Тайник"
		if Path.ROUTES[route][2]>0: return ["Ручей",outer]
		return [outer,"Бирка" if quest==1 else "Ближний брод"]
	if fork==Path.SOUTH: return ["Собирательница","Хижина"]
	if fork==Path.NORTH: return ["Бирка" if quest==1 else "Западный берег","Ручей"]
	var middle="Переправа" if gate else "Сундук"
	var outer="Плоды и ручей" if Path.ROUTES[route][0]>0 else ("Плоды и бирка" if quest==1 else "Плоды")
	return [middle,outer] if Path.ROUTES[route][0]>0 else [outer,middle]

func _move_fruit(fruit,p):
	if not build.story and not _outside(p) and p.distance_to(fruit.position)>1:
		fruit.queue_free()
		return
	fruit.position=p
	fruit.reset_physics_interpolation()

func _fruit_at(a,r):
	var p=_point(a,r)
	if not build.story and not _outside(p): return
	var fruit=_place(preload("res://scenes/food/food.tscn"),p)
	fruit_spots[fruit]=Vector2(a,r)
	fruit.tree_exiting.connect(_forget_fruit.bind(fruit),CONNECT_ONE_SHOT)

func _forget_fruit(fruit):
	fruit_spots.erase(fruit)

func _next_route(fork,right):
	if Path.backward: return Path.reverse_pair(fork,route)[int(right)]
	var east=Path.ROUTES[route][0]>0
	if fork==Path.CUT:
		return route%Path.BANKS+Path.BANKS*(1 if right==(Path.ROUTES[route][2]>0) else 2)
	if fork==Path.ISLAND:
		return route%Path.BANKS+(Path.BANKS if right==(Path.ROUTES[route][2]>0) else 0)
	if fork==Path.SOUTH:
		var bank=0 if right else 1
		return bank if Path.is_fork(Path.REEDS,bank) else bank+2
	if fork==Path.REEDS:
		if east!=right: return 2 if east else 3
		return 0 if east else 1
	return (2 if right else 4) if east else (5 if right else 3)

func _branch(fork):
	route=_next_route(fork,_right(fork))
	_finish_branch(fork)

func _finish_branch(fork):
	if portal_at>=0 and portal_at>fork and not _outside(_point(portal_at,1)): portal_at=-1
	if not build.story: _next_sector(fork)
	_trace_exit("sector ready")
	# Project only untouched encounters ahead of the fork onto the selected leg.
	for h in threats:
		if h.a>fork:
			var dest=_point(h.a,h.lane)
			if not build.story and not _outside(dest,120) and dest.distance_to(h.p)>1: h.used=true
			h.p=dest
	for fruit in fruit_spots:
		if not is_instance_valid(fruit) or fruit.is_queued_for_deletion(): continue
		var point=fruit_spots[fruit]
		if point.x>fork: _move_fruit(fruit,_point(point.x,point.y))
	for i in range(chests.size()-1,-1,-1):
		var p=chests[i]
		var point=chest_spots[p]
		if point.x<=fork: continue
		chest_spots.erase(p)
		var new_pos=_point(point.x,point.y)
		if not build.story and not _outside(new_pos) and new_pos.distance_to(p)>1:
			chests.remove_at(i)
			continue
		chests[i]=new_pos
		chest_spots[chests[i]]=point
	if Path.backward: return
	if (fork==Path.ISLAND and route<Path.BANKS and not build.story) or (fork==Path.CUT and route>=2*Path.BANKS):
		for a in [4.67,4.78,4.89]: _fruit_at(a,1)
	if (fork==Path.ISLAND and route>=Path.BANKS and not Path.has_cut(route)) or (fork==Path.CUT and route<2*Path.BANKS):
		if not gate or not build.story:
			var cache=_point(4.74,1)
			if not build.story and not _outside(cache): return
			chests.append(cache)
			chest_spots[cache]=Vector2(4.74,1)
		else:
			for a in [4.67,4.78,4.89]: _fruit_at(a,1)
	if fork==Path.REEDS:
		if Path.ROUTES[route][1]:
			if not gate or not build.story:
				var p=_point(2.33,1)
				if not build.story and not _outside(p): return
				chests.append(p)
				chest_spots[p]=Vector2(2.33,1)
		else:
			for a in [2.17,2.32,2.46]: _fruit_at(a,1)

# Main road stays fixed even when the approach to the same fork changes.
func _exit_lane(fork):
	if Path.backward:
		var pair=Path.reverse_pair(fork,route)
		return Path.edge(fork,pair[0],pair[1],true)
	var reversed_axis=fork in [Path.ISLAND,Path.CUT]
	return 0 if _middle_right(fork)!=reversed_axis else 2
