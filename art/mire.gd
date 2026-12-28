extends SceneTree
# Offline pixel brush. Run with godot --headless --script art/mire.gd
var im: Image
var colors: Array[Color] = []
func dot(x,y,c):
	im.set_pixel(roundi(x),roundi(y),colors[c])

func oval(x,y,w,h,c):
	for j in range(-h,h+1):
		var r = floori(w*sqrt(1.0-pow(float(j)/(h+0.4),2)))
		im.fill_rect(Rect2i(roundi(x)-r,roundi(y)+j,2*r+1,1),colors[c])

func branch(a: Vector2,b: Vector2,w,c):
	var n = maxi(1,ceili(a.distance_to(b)))
	for j in n+1:
		var t = float(j)/n
		var p = a.lerp(b,t)
		var r = roundi(w*(1-t))
		oval(p.x,p.y,r,r,c)

func roll(n):
	return randi_range(-n,n)

func tuft(x,y):
	for j in 9:
		var p = Vector2(x+roll(5),y+roll(2))
		var v = Vector2(roll(6),-randi_range(4,14))
		branch(p,p+v,1,1 if j<4 else 6)
		if j>6:
			branch(p+v*0.5,p+v,0,8)

func crown(x,y,s):
	oval(x,y+5,s,s-5,0)
	for i in 28:
		var a = i*2.4
		var r = s*sqrt(1-i/28.0)
		var u = int(x+cos(a)*r)
		var v = int(y+sin(a)*r*0.82)
		var w = randi_range(6,13)
		oval(u,v,w,w-3,1)
		oval(u,v-3,w-2,w-5,5)
		for j in 10:
			var xx = u+roll(w-3)
			var yy = v+roll(4)-5
			oval(xx,yy,randi_range(1,4),1,6 if j<8 else 7)
			dot(xx-1,yy-1,7 if j<8 else 8)

func tree(x,y):
	oval(x,y+4,33,11,1)
	for j in 10:
		var p = Vector2(x,y)
		var d = Vector2(roll(36),roll(13))
		branch(p,p+d,6,0)
		branch(p-Vector2(0,3),p+d,3,4)
	var tip = Vector2(x+roll(20),y-75)
	for j in range(-10,11):
		var p = Vector2(x+j,y)
		branch(p,p.lerp(tip,0.55)+Vector2(-6,0),3,[0,1,4,1][j%4])
	for side in [-1,1]:
		var end = tip+Vector2(side*31,19+roll(12))
		branch(Vector2(x-5,y-26),end,6,1)
		crown(end.x,end.y,23)
		for j in 12:
			var p = end+Vector2(roll(22),8)
			branch(p,p+Vector2(0,20+roll(15)),1,5)
	crown(tip.x,tip.y-8,34)

const O = Vector2(2048,2048)
func shrine(p):
	for k in [-1,0,1]:
		var x = int(p.x)+k*26
		var y = int(p.y)+abs(k)*8
		var h = 47-abs(k)*21+roll(4)
		oval(x,y,24,7,1)
		for i in h:
			var w = 12-maxi(0,i-h+9)
			var a = x+int(i*k*0.2)
			oval(a,y-i,w,0,0)
			oval(a-2,y-i,w-3,0,9)
			dot(a-w+2,y-i,10)
		if k==0:
			for j in 24:
				oval(x-2,y-10-j,1,0,1)
				if j<8:
					for s in [-1,1]:
						dot(x-2+s*j,y-21-j,11)
						dot(x-2+s*j,y-14-j,1)
		for j in 6:
			tuft(x+roll(13),y+roll(4))

const Path = preload("res://scripts/swamp_path.gd")
func world():
	im = Image.create(4096,4096,false,Image.FORMAT_RGB8)
	im.fill(colors[1])
	for i in 42000:
		var x = 2048+roll(2000)
		var y = 2048+roll(2000)
		oval(x,y,randi_range(3,28),randi_range(0,3),[0,2,1,1][i%4])
		if i%7==0:
			oval(x,y,6,3,5)
			oval(x,y-1,5,2,6)
			oval(x-2,y-2,2,0,7)
			if i%21==0: oval(x,y-3,1,1,11)
	var inlet_area=Rect2i(1490,3030,524,320)
	var open_water=im.get_region(inlet_area)
	for i in 1950:
		var x = 2048+roll(1900)
		var y = 2048+roll(1900)
		if Vector2(x,y).distance_to(O)<840: continue
		oval(x,y,46,19,1)
		for j in 17:
			var u = x+roll(38)
			var v = y+roll(14)
			oval(u,v,14,7,5)
			tuft(u,v)
		if i%5==0: tree(x,y)
		elif i%3==0:
			branch(Vector2(x,y),Vector2(x+roll(9),y-44),5,0)
			branch(Vector2(x,y-15),Vector2(x+roll(24),y-31),2,4)
	var routes=[0,1,2,3] if alternate else [0,1,2,3,6,7]
	if braided: routes.append_array([12,13])
	for route in routes: banks(route)
	# Restore open water between the reeds before drawing the shore and road.
	for j in 121:
		var u=j/120.0
		var p=Vector2i(O+Path.inlet_point(u))
		var radius=roundi(34+32*exp(-u*6)+4*sin(u*24))
		for y in range(-radius,radius+1):
			var w=roundi(sqrt(radius*radius-y*y))
			var origin=p+Vector2i(-w,y)
			im.blit_rect(open_water,Rect2i(origin-inlet_area.position,Vector2i(2*w+1,1)),origin)
	var offsets=PackedByteArray()
	offsets.resize(im.get_width()*im.get_height())
	offsets.fill(255)
	for route in routes: trace_road(route,offsets)
	# Finish the continuous dividers of the main carriageway in the same
	# distance field, before any pixels, reeds or stones are painted.
	for pair in [[Path.SOUTH,0],[Path.REEDS,2],[Path.REEDS,3],[Path.NORTH,2],[Path.ISLAND,0],[Path.ISLAND,1]]:
		through_lane(pair[0],pair[1],offsets)
	if braided:
		for r in [6,7]: through_lane(Path.CUT,r,offsets)
	paint_roads(offsets)

	for route in routes: details(route,offsets)
	junction(Path.SOUTH,0,1,1,310)
	if not alternate:	junction(Path.REEDS,0,2,1,315)
	if not alternate:	junction(Path.REEDS,1,3,1,315)
	junction(2.61,2,3,-1,310)
	junction(Path.NORTH,2,3,1,345)
	if not alternate:	junction(Path.JOIN,0,2,-1,300)
	if not alternate:	junction(Path.JOIN,1,3,-1,300)
	for coast in [0,1]:
		if alternate: continue
		junction(Path.ISLAND,coast,coast+Path.BANKS,1,340)
		junction(Path.DELTA,coast,coast+Path.BANKS,-1,360)
		if braided:
			junction(Path.CUT,coast+6,coast+12,1,230)
			junction(Path.RETURN,coast,coast+12,-1,230)
	junction(0,0,1,-1,390)
	for i in 12:
		oval(2048,2048,84-i*5,64-i*4,[1,3,2,1][i%4])
	oval(2048,2048,31,24,0)
	im.save_png("res://sprites/mire_braid.png" if braided else "res://sprites/mire_short.png" if alternate else "res://sprites/mire.png")

var braided="--braid" in OS.get_cmdline_user_args()
var alternate="--alternate" in OS.get_cmdline_user_args()

func included(t,r):
	if alternate and r<2 and t>=Path.REEDS and t<Path.JOIN: return false
	return Path.unique_stretch(t,r)

func banks(route):
	for i in 2050:
		var a = i*TAU/2050
		if not included(a,route): continue
		for side in [-1,1]:
			var p = O+Path.point(a,1+side*(92+roll(6))/54.0,route)
			oval(p.x,p.y,11,11,5)
			tuft(p.x,p.y)
			if i%160==0:
				branch(p,p+Vector2(4,-32),4,0)
				for k in 2:
					oval(p.x+2,p.y-22+k*6,12,2,4)
					oval(p.x+1,p.y-23+k*6,10,1,10)
	for i in 300:
		var b=O+Path.point(randf()*TAU,1+(1 if i%2 else -1)*randf_range(2.15,3.8),route)
		for k in 5:
			var x=b.x+roll(21)
			var y=b.y+roll(11)
			var r=randi_range(5,11)
			oval(x,y+2,r+2,int(r/2),0)
			oval(x,y,r,int(r/2),5)
			oval(x-1,y-1,r-2,int(r/3),6 if k%2 else 7)
			oval(x-r/3,y-r/3,2,0,8)
			branch(Vector2(x+r,y-2),Vector2(x,y),2,1)
			if k==0 and i%3==0:
				for side in [-1,1]:
					branch(Vector2(x,y),Vector2(x+side*5,y-5),2,14)
				oval(x,y-3,1,3,15)
				oval(x,y-1,2,1,11)

# The nearest centreline owns each pixel, even where two branches overlap.
# Offsets are measured in half pixels from the middle of the three lanes.
func trace_road(route:int,offsets:PackedByteArray):
	var t=0.0
	while t<TAU:
		var tangent=Path.tangent(t,route)
		var step=0.38/maxf(1.0,tangent.length())
		if included(t,route):
			var p=O+Path.center(t,route)
			var n=tangent.normalized().orthogonal()
			for i in range(-164,165):
				var q=(p+n*(0.5*i)).round()
				var index=int(q.y)*4096+int(q.x)
				var d=roundi(2.0*absf((q-p).dot(n)))
				if d<offsets[index]: offsets[index]=d
		t+=step

func through_lane(t,r,offsets):
	var length=0.0
	while length<390:
		var p=O+Path.center(t,r)
		var v=Path.tangent(t,r)
		var n=v.normalized().orthogonal()
		for i in range(-162,163):
			var q=(p+n*(0.5*i)).round()
			offsets[int(q.y)*4096+int(q.x)]=mini(162,roundi(2.0*absf((q-p).dot(n))))
		t+=0.4/v.length()
		length+=0.4

func paint_roads(offsets:PackedByteArray):
	for i in offsets.size():
		var d=offsets[i]
		if d>162: continue
		var rim=mini(absi(d-54),absi(d-162))
		var color=4
		if rim<7: color=1
		elif rim<9: color=8
		elif rim<19: color=5
		elif randf()<0.019: color=9
		im.set_pixel(i%4096,i>>12,colors[color])

func bridges(route):
	for lane in 3:
		var length=0.0
		var prev=Path.point(0,lane,route)
		for i in 20000:
			var a=i*TAU/20000
			if not included(a,route): continue
			var p=Path.point(a,lane,route)
			var n=-Path.tangent(a,route).normalized().orthogonal()
			length+=p.distance_to(prev)
			prev=p
			var plank=int(length+lane*5)%16
			if not has_boards(a,route): continue
			for d in range(-27,27):
				var color=9
				if plank<2: color=1
				elif plank==2: color=10
				elif plank==13: color=4
				elif absi(d)==18 and plank==6: color=0
				elif (plank+int(sin(d*0.22+length*0.018)*1.6))%6==0 and abs(d+int(length/16)%23-11)<11: color=4
				if absi(d)>23: color=1
				elif absi(d)==23: color=10
				var q=O+p+n*d
				im.fill_rect(Rect2i(int(q.x),int(q.y),2,2),colors[color])

func details(route,offsets:PackedByteArray):
	for i in 1450:
		var a=randf()*TAU
		if not included(a,route): continue
		var p=O+Path.point(a,i%3+roll(17)/54.0,route)
		var d=offsets[roundi(p.y)*4096+roundi(p.x)]
		if mini(absi(d-54),absi(d-162))<20: continue
		var n=Path.tangent(a,route).normalized()
		for j in 3:
			var v=p+Vector2(roll(4),roll(4))
			var e=v+n*randi_range(3,10)
			branch(v,e,2,1)
			branch(v-Vector2(0,1),e,1,9 if j else 5)
	for i in 2400:
		var a=randf()*TAU
		if not included(a,route): continue
		var p=O+Path.point(a,1+([-81,-27,27,81][i%4]+roll(3))/54.0,route)
		var d=offsets[roundi(p.y)*4096+roundi(p.x)]
		if mini(absi(d-54),absi(d-162))>8: continue
		oval(p.x,p.y,5,3,5)
		oval(p.x,p.y-1,3,1,7)
		if i%11==0: tuft(p.x,p.y)

func _initialize():
	for code in "141f25 1f2d36 323b42 3e4055 323230 32534a 3b6d62 5f7b53 73804b 4b4e4f 595c55 a6884a 83473d 612638 798a92 bdbbae".split(" "):
		colors.append(Color(code))
	seed(819)
	if "--forest" in OS.get_cmdline_user_args():
		forest()
		quit()
		return
	if not "--sprites-only" in OS.get_cmdline_user_args():
		world()
	if not alternate and not braided and not "--roads" in OS.get_cmdline_user_args(): sprites()
	quit()

func mirror_rows(x,y,rows):
	for i in rows.size():
		for k in rows[i].length():
			var c = "0123456789abcdef".find(rows[i][k])
			if c>=0:
				dot(x+k,y+i,c)
				dot(x+k,y-i,c)

func serpent():
	mirror_rows(0,11,[
	"....6666eeefffeee666666eeee60",
	"....666ee6655566ee6666ee66660",
	"....55ee6555555566eeee6660060",
	"....1555656666665556666550060",
	"....01556ee66655000005555510",
	".....055666ee600bfb00111100",
	".....016555666600bb011000",
	"....00166ee66665000100",
	"...0bbbeee5555551100",
	"..0ffbb11111111100",
	".000000000000000"])
	for x in 51:
		var r = mini(7,1+int(x*0.39))
		for y in range(-r,r+1):
			var k = abs(y)
			var c = [6,6,6,5,5,5,1,0][k]
			var v = (x+k+(2 if x<28 else 0))%13
			if v<3 and k<5: c = 1
			if v==3 and k<5: c = 14
			if k==0 and v<3: c = 11
			if k==r: c = 0
			if x>=28 and (x<28+int(k*0.7) or x>50-int(k*0.7)): continue
			dot(x+33,11+y,c)

func maw(x,j):
	# A split seed pod with two closing rows of curved teeth.
	for layer in [[24,22,0],[22,20,1],[21,19,5],[19,17,6],[18,16,0],[17,15,13],[15,13,0]]:
		oval(x,55,layer[0],layer[1],layer[2])
	for s in [-1,1]:
		for t in [-1,1]:
			for i in 3:
				var p = Vector2(x+s*(13+i*3),55+t*(16-i*5))
				var end = p+Vector2(5*s,7*t)
				branch(p,end,4,0)
				branch(p,end,3,5)
				branch(p,end,1,7)
		for i in range(-2,3):
			var u = x+i*6
			var y = 55+s*(14-i*i)
			oval(u,y,3,3,[5,12,12][j])
			var h = [2,5,11][j]-abs(i)
			for k in h:
				var w = 2 if k<h*0.4 else (1 if k<h*0.8 else 0)
				var a = u+s*int(k/5)-int(i*k/9)
				oval(a,y-s*k,w,0,[7,11,14][j])
				if j==2 and k>2: dot(a-w,y-s*k,15)
	if j==0:
		oval(x-5,54,3,2,5)
		oval(x+3,58,2,1,6)

func sprites():
	im = Image.create(192,96,false,Image.FORMAT_RGBA8)
	serpent()
	for side in [-1,1]:
		branch(Vector2(100,11),Vector2(100+5*side,2),2,6)
	oval(100,14,9,9,0)
	oval(100,14,8,8,13)
	oval(100,12,7,5,12)
	oval(97,10,2,1,11)
	for j in 3:
		maw(26+j*55,j)
	for x in [128,119,137]:
		var y = 6 if x==128 else 14
		var p = Vector2(x,y)
		branch(p,Vector2(128,23),5,0)
		branch(p,Vector2(128,22),3,14)
		oval(x,y+1,7,5,0)
		oval(x,y+1,6,4,13)
		oval(x,y,6,3,12)
		oval(x-1,y-2,4,2,11)
		oval(x-2,y-2,1,1,15)
		dot(x+3,y,15)
		oval(x,y+3,4,0,0)
	mirror_rows(162,48,[
	"00dccbbd000000000000dbbccd00",
	"00dccbd00000000000000dbccd00",
	".0dccd0000000000000000dccd0",
	".0dccdbb000000000000bbdccd0",
	".0dccd0eee00000000eee0dccd0",
	"..0dccd0ee00000000ee0dccd0",
	"..0dccd00e00000000e00dccd0",
	"...0dccd000ee00ee000dccd0",
	"...00dccdddfe00efdddccd00",
	"....00dcccdffddffdcccd00",
	".....00ddccbbbbbbccdd00",
	".......00ddccccccdd00",
	".........0000000000"])
	im.save_png("res://sprites/mire_life.png")
func forest():
	im=Image.create(4096,4096,false,Image.FORMAT_RGB8)
	im.fill(colors[0])
	for j in 4700:
		var p=O+Vector2(roll(1850),roll(1850))
		if p.distance_to(O)<125: continue
		oval(p.x,p.y,44,21,1)
		tree(p.x,p.y)
	for i in 1800:
		var t=i*TAU/1800
		for side in [-1,1]:
			var p=O+Vector2.from_angle(t)*(1450+side*(149+roll(16)))
			tree(p.x,p.y)
	for i in 3:
		var a=Vector2.from_angle(i*2.4)
		branch(O+a*186,O,8,11)
	for y in range(-1590,1591):
		for x in range(-1590,1591):
			var d=sqrt(x*x+y*y)-1450.0
			if abs(d)>135: continue
			var edge=abs(fposmod(d+27,54)-27)
			var col=4 if edge>20 else 9
			if edge>23: col=1
			elif edge>19: col=8
			elif randf()<0.04: col=10
			dot(x+2048,y+2048,col)
	for i in 7400:
		var t=randf()*TAU
		var p=O+Vector2.from_angle(t)*(1450+27+randi_range(-3,2)*54+roll(4))
		oval(p.x,p.y,4,2,4)
		oval(p.x,p.y-2,3,1,11 if i%7==0 else 8)
	for i in 310:
		var a=Vector2.from_angle(randf()*TAU)
		var s=1 if i%2 else -1
		var p=O+a*(1450+s*155)
		for j in 4:
			var end=p-a*s*(36+roll(18))+a.orthogonal()*roll(34)
			branch(p,end,9,0)
			branch(p-Vector2(0,2),end,6,4)
			branch(p-Vector2(0,4),end,2,11 if i%4==0 else 10)
		if i%13==0: shrine(p)
	im.save_png("res://sprites/dusk.png")

# Local bounds for the reeds, mooring posts and island marker only.
func junction(at,a,b,sign_t,extent):
	var origin=(O+Path.center(at,a)).round()
	var field={}
	var post_list=[]
	for route in [a,b]:
		for direction in [-1,1]:
			if direction<0 and route==b: continue
			var t=at
			var length=0.0
			var limit=extent if direction>0 else 74
			while length<=limit:
				var p=O+Path.center(t,route)
				var tangent=Path.tangent(t,route)
				var axis=tangent.normalized().orthogonal()
				for d in range(-174,175):
					var v=axis*(d*0.5)
					var xy=Vector2i((p+v).round())
					var dist=absf(d*0.5)
					if not field.has(xy) or dist<field[xy].x:
						field[xy]=Vector2(dist,length*direction)
				var inc=0.40/maxf(1,tangent.length())
				t+=inc*sign_t*direction
				length+=0.40
	# Clusters of rushes grow on the water side of the junction.
	for xy in field:
		if field[xy].x<85 or randf()>0.047: continue
		var p=Vector2(xy)
		var outward=Vector2.ZERO
		for delta in [Vector2i.LEFT,Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN]:
			if not field.has(xy+delta*5): outward+=Vector2(delta)
		if outward==Vector2.ZERO: continue
		var foot=p+outward.normalized()*randi_range(3,14)
		if field.has(Vector2i(foot)): continue
		oval(foot.x,foot.y,7,3,1)
		for j in 6:
			var start=foot+Vector2(roll(6),roll(2))
			var tip=start+Vector2(roll(6),-randi_range(4,13))
			branch(start,tip,1,6 if j%3 else 7)
			if j==1 and randf()<0.3:
				oval(tip.x,tip.y,1,3,4)
				dot(tip.x,tip.y-1,11)
	# Mooring posts follow the shared silhouette, never a buried seam.
	for xy in field:
		var v=field[xy]
		if v.x<83 or v.x>84 or posmod(int(v.y),62)!=24: continue
		var p=Vector2(xy)
		var crowded=false
		for other in post_list:
			if p.distance_squared_to(other)<28*28:
				crowded=true
				break
		if crowded: continue
		var axis=Vector2(1,0) if xy.x>origin.x else Vector2(-1,0)
		var q=field.get(xy+Vector2i(axis*4),Vector2(100,0))
		if q.x<85: continue
		post_list.append(p)
		oval(p.x,p.y,5,4,0)
		oval(p.x,p.y-3,4,3,10)
		oval(p.x,p.y-4,2,2,4)
		dot(p.x,p.y-4,11)
		tuft(p.x+axis.x*6,p.y)

func has_boards(t,route):
	# A bridge occupies a complete straight, with earthen banks at both ends.
	if t>0.08 and t<0.48: return true
	if t>1.3 and t<1.59: return true
	if t>4.51 and t<4.88: return route==6 and not braided
	if t>4.64 and t<4.94: return route==1
	if t>5.46 and t<5.72: return Path.ROUTES[route][2]>0
	return Path.ROUTES[route][1] and t>3.18 and t<3.48 and route==2
