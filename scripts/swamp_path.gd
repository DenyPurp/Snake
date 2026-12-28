extends RefCounted

# A traversal runs from the south sluice back to it. The parameter is a
# landmark coordinate, not an angle. Branches share the same end tangents.
const SOUTH=0.68
const REEDS=1.94
const NORTH=2.92
const JOIN=3.82
const ISLAND=4.16
const DELTA=5.29
const CUT=4.46
const RETURN=5.025
const BANKS=6
const BASE_ROUTES=[[1,false,1],[-1,false,-1],[1,true,1],[-1,true,-1],[1,true,-1],[-1,true,1]]

const ROUTES=BASE_ROUTES+BASE_ROUTES+BASE_ROUTES

# Give the through road a straight lead. The slip road peels off immediately.
static func split(a:Vector2,b:Vector2,u:float,lead:float)->Vector2:
	var axis=Vector2(0,signf(b.y-a.y))
	var fraction=lead/absf(b.y-a.y)
	if u<fraction: return a+axis*absf(b.y-a.y)*u
	var start=a+axis*lead
	var run=absf(b.y-start.y)
	var handle=maxf(sqrt(60.0*absf(b.x-a.x)),run*0.36)
	if lead==0: handle=sqrt(60.0*absf(b.x-a.x))
	return start.bezier_interpolate(start+axis*handle,b-axis*maxf(handle,run*0.43),b,(u-fraction)/(1-fraction))

# Shared by the shore raster and the swimmer so every map has a clear inlet.
static func inlet_point(u:float)->Vector2:
	return Vector2(-468,1090).bezier_interpolate(Vector2(-305,1060),Vector2(-104,1310),Vector2(-104,1180),u)

static func center(t:float,route:int=0)->Vector2:
	t=fposmod(t,TAU)
	var info=ROUTES[route]
	var s:float=info[0]
	var inner:bool=info[1]
	var e:float=info[2]
	# Independent landings for the western marsh and the eastern jetty.
	var landing=Vector2(-550,-310) if s<0 else Vector2(446,-482)
	var delta=Vector2(36,-1030)
	var bend_start=Vector2(-898,-855) if e<0 else Vector2(797,-1038)
	var bend_end=Vector2(-1220,-855) if e<0 else Vector2(1180,-1038)
	var cliff=Vector2(-1660,-855) if e<0 else Vector2(1660,-1038)
	var confluence=Vector2(-1440,-425) if e<0 else Vector2(1420,-620)
	var sluice=Vector2(-104,1180)
	if t<SOUTH:
		return sluice.lerp(Vector2(-104,572),t/SOUTH)
	if t<1.38:
		var u=(t-SOUTH)/(1.38-SOUTH)
		return split(Vector2(-104,572),landing+Vector2(0,435),u,155 if s>0 else 0)
	if t<REEDS:
		var u=(t-1.38)/(REEDS-1.38)
		return landing+Vector2(-61*pow(sin(PI*u),2) if s<0 else 0,435*(1-u))
	if t<2.61:
		var u=(t-REEDS)/(2.61-REEDS)
		var dest=delta if inner else bend_start
		return split(landing,dest,u,165 if inner else 0)
	if t<NORTH and inner:
		return delta.lerp(Vector2(36,-1260),(t-2.61)/(NORTH-2.61))
	var bend=3.54 if inner else 3.25
	if t<bend:
		var start=NORTH if inner else 2.61
		var u=(t-start)/(bend-start)
		var a=Vector2(36,-1260) if inner else bend_start
		var b=cliff if inner else bend_end
		var rise=Vector2(-1585,-1680) if e<0 else Vector2(-1880,-1860)
		if inner and e>0:
			if u<0.064: return a+Vector2.UP*135*u/0.064
			u=(u-0.064)/0.936
			a.y-=135
		if not inner: rise=Vector2(-1160,-1100) if e<0 else Vector2(-1320,-1400)
		return a.bezier_interpolate(Vector2(a.x,rise.x),Vector2(b.x,rise.y),b,u)
	if t<JOIN:
		var u=(t-bend)/(JOIN-bend)
		var start=cliff if inner else bend_end
		return Vector2(lerpf(start.x,confluence.x,smoothstep(0,1,u)),lerpf(start.y,confluence.y,u))
	var fork=Vector2(-1290,-97) if e<0 else Vector2(1290,-215)
	if t<ISLAND:
		var u=(t-JOIN)/(ISLAND-JOIN)
		return Vector2(lerpf(confluence.x,fork.x,smoothstep(0,1,u)),lerpf(confluence.y,fork.y,u))
	var inlet=Vector2(-1190,961) if e<0 else Vector2(1400,1030)
	if t<DELTA:
		if route>=2*BANKS:
			var base=route% BANKS
			if t<CUT: return center(t,base+BANKS)
			if t>=RETURN: return center(t,base)
			var a=center(CUT,base+BANKS)
			var b=center(RETURN,base)
			return a.bezier_interpolate(a+tangent(CUT,base+BANKS).normalized()*230,b-tangent(RETURN,base).normalized()*225,b,inverse_lerp(CUT,RETURN,t))
		var outside=route>=BANKS
		var knee=Vector2(-1635,465) if e<0 else Vector2(1680,299)
		if not outside: knee=Vector2(-903,378) if e<0 else Vector2(805,478)
		var turn=4.74 if e<0 else 4.68
		var u=inverse_lerp(ISLAND,turn,t) if t<turn else inverse_lerp(turn,DELTA,t)
		var start=fork if t<turn else knee
		var end=knee if t<turn else inlet
		if t<turn: return split(start,end,u,0 if outside else 125)
		return Vector2(lerpf(start.x,end.x,smoothstep(0,1,u)),lerpf(start.y,end.y,u))
	var u=(t-DELTA)/(TAU-DELTA)
	var h=Vector2(1470,1800) if e<0 else Vector2(2020,1600)
	return inlet.bezier_interpolate(Vector2(inlet.x,h.x),Vector2(sluice.x,h.y),sluice,u)

static func tangent(t:float,route:int=0)->Vector2:
	return (center(t+0.0005,route)-center(t-0.0005,route))*1000

static func point(t:float,road:float,route:int=0)->Vector2:
	return center(t,route)-tangent(t,route).normalized().orthogonal()*(road-1)*54.0

# Exactly one copy of each physical stretch for the pixel atlas.
static func unique_stretch(t:float,r:int)->bool:
	if r>=2*BANKS: return r in [12,13] and t>=CUT and t<RETURN
	if t>=ISLAND and t<DELTA: return r in [0,1,6,7]
	if r>=BANKS: return false
	if t<SOUTH: return r==0
	if t<REEDS or t>=JOIN: return r<2
	if t<2.61: return r<4
	if t<NORTH: return r<3
	return r<4
