extends RefCounted

const Base=preload("res://scripts/swamp_path.gd")
const CUT=Base.CUT
const RETURN=Base.RETURN
const SOUTH=Base.SOUTH
const REEDS=Base.REEDS
const NORTH=Base.NORTH
const JOIN=Base.JOIN
const ISLAND=Base.ISLAND
const DELTA=Base.DELTA
const BANKS=Base.BANKS
const ROUTES=Base.ROUTES

# Missing bypasses, west/east in the north, then west/east in the south.
# Always keep at least two bypasses plus the permanent central crossing.
const MASKS=[0,17,34,36,24,19,37,25,38,26,35,16,32,49,50,18,33,48,51]
var map_seed:int
var mask=0
var bend=Vector4.ZERO
var skew=Vector2.ZERO
var angle=0.0

func start():
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--map-seed="):
			generate(int(arg.get_slice("=",1)))
			return
	var previous=Engine.get_meta("last_marsh_mask",-1)
	var candidate=randi()
	while MASKS[candidate%MASKS.size()]==previous:
		candidate=randi()
	generate(candidate)
	Engine.set_meta("last_marsh_mask",mask)

func generate(value:int):
	map_seed=value
	mask=MASKS[posmod(value,MASKS.size())]
	var rng=RandomNumberGenerator.new()
	rng.seed=value
	bend=Vector4(rng.randf_range(-92,92),rng.randf_range(-32,32),rng.randf_range(-84,84),rng.randf_range(-35,35))
	angle=rng.randf_range(-0.36,0.36)
	skew=Vector2(rng.randf_range(-145,145),rng.randf_range(-145,145))

func configure(floor_node):
	var mat=floor_node.material.duplicate()
	floor_node.material=mat
	mat.set_shader_parameter("short_atlas",preload("res://sprites/mire_short.png"))
	mat.set_shader_parameter("closed",Vector4(mask&1,mask&2,mask&4,mask&8))
	mat.set_shader_parameter("braid_atlas",preload("res://sprites/mire_braid.png"))
	mat.set_shader_parameter("braid",Vector2(mask&16,mask&32))
	mat.set_shader_parameter("skew",skew)
	mat.set_shader_parameter("bend",bend)
	mat.set_shader_parameter("rotation_cs",Vector2(cos(angle),sin(angle)))

func is_fork(fork,route:int)->bool:
	if fork==CUT: return route>=BANKS and has_cut(route)
	if fork==REEDS: return (mask & (2 if ROUTES[route][0]>0 else 1))==0
	if fork==ISLAND: return (mask & (8 if ROUTES[route][2]>0 else 4))==0
	if fork==NORTH: return ROUTES[route][1]
	return fork==SOUTH

func has_cut(route:int)->bool:
	return (mask & (32 if ROUTES[route][2]>0 else 16))!=0

# Two invertible shears keep coincident endpoints and all lane boundaries
# together. The floor shader applies the inverse in reverse order.
func warp(p:Vector2)->Vector2:
	p.x+=skew.x*(1-cos(p.y*0.0016))+bend.x*sin(p.y*0.0025)+bend.y*sin(p.y*0.0043)
	p.y+=skew.y*(1-cos(p.x*0.0016))+bend.z*sin(p.x*0.0029)+bend.w*sin(p.x*0.0041)
	return p.rotated(angle)

# Coordinates always advance with the snake. Mirror both the parameter and
# the lane order when travelling backwards on the same physical road.
var backward=false
const HUB=2.61
const BACK_DELTA=TAU-DELTA
const BACK_RETURN=TAU-RETURN
const BACK_JOIN=TAU-JOIN
const BACK_HUB=TAU-HUB

func parameter(t):
	return TAU-t if backward else t

func raw_point(t,road,r):
	return Base.point(parameter(t),2-road if backward else road,r)

func bank(r):
	return 0 if ROUTES[r][2]>0 else 1

# Each triple identifies the two arms on the divided side of a junction.
# The shared stem is implicit. First arm continues by default.
func arms(t,r,reverse):
	var b=bank(r)
	if reverse:
		if t==0.0: return [0,1]
		if t==BACK_DELTA and is_fork(ISLAND,r): return [b,b+BANKS]
		if t==BACK_RETURN and has_cut(r) and (r<BANKS or r>=2*BANKS): return [b,b+2*BANKS]
		if t==BACK_JOIN and is_fork(REEDS,b): return [b+2,b]
		if t==BACK_HUB and ROUTES[r][1]: return [2,3]
	else:
		var s=0 if ROUTES[r][0]>0 else 1
		if t==SOUTH: return [0,1]
		if t==REEDS and is_fork(t,r): return [s+2,s]
		if t==NORTH and ROUTES[r][1]: return [2,3]
		if t==ISLAND and is_fork(t,r): return [b,b+BANKS]
		if t==CUT and is_fork(t,r): return [b+BANKS,b+2*BANKS]
	return []

func reverse_after(t,r):
	if t<BACK_DELTA: return BACK_DELTA
	if t<BACK_RETURN and r<BANKS and has_cut(r): return BACK_RETURN
	if t<BACK_JOIN: return BACK_JOIN
	if t<BACK_HUB and ROUTES[r][1]: return BACK_HUB
	return -1.0

func reverse_pair(t,r):
	var pair=arms(t,r,true)
	if pair.is_empty():
		var b=bank(r)
		return [b+2,b+2] if t==BACK_JOIN else [b,b]
	return pair

func edge(t,r0,r1,reverse):
	var u=TAU-t if reverse else t
	var step=-0.11 if reverse else 0.11
	var side=Base.center(u+step,r1)-Base.center(u+step,r0)
	var right=-Base.tangent(u,r0).orthogonal()
	if reverse: right=-right
	return 2 if side.dot(right)>0 else 0

func center(t:float,route:int=0)->Vector2:
	return warp(Base.center(parameter(t),route))

func tangent(t:float,route:int=0)->Vector2:
	return (center(t+0.0005,route)-center(t-0.0005,route))*1000

func point(t:float,road:float,route:int=0)->Vector2:
	return warp(raw_point(t,road,route))
