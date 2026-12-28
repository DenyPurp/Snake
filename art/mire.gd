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
	for i in 1950:
		var x = 2048+roll(1900)
		var y = 2048+roll(1900)
		if Vector2(x,y).distance_to(O)<125: continue
		oval(x,y,46,19,1)
		for j in 17:
			var u = x+roll(38)
			var v = y+roll(14)
			oval(u,v,14,7,5)
			tuft(u,v)
		if i%2==0: tree(x,y)
	for i in 26:
		var a = (i+0.21)*TAU/26
		shrine(O+Vector2.from_angle(a)*(1450+(137 if i%2 else -145)))
	for i in 1600:
		var a = i*TAU/1600
		for side in [-1,1]:
			var p = O+Vector2.from_angle(a)*(1450+side*(92+roll(6)))
			oval(p.x,p.y,11,11,5)
			tuft(p.x,p.y)
	for y in range(-1536,1537):
		for x in range(-1536,1537):
			var d = sqrt(x*x+y*y)-1450
			if abs(d)>81: continue
			var edge = abs(fposmod(d+27,54)-27)
			var a = atan2(y,x)
			var stagger = floori((d+81)/54)
			var u = fposmod(a*1450+stagger*13,TAU*1450/332)
			var v = fposmod(d+27,54)
			var c = 9
			if u<2 or edge>24: c = 4
			elif u<3 or v<5: c = 10
			elif v>47: c = 4
			if edge>26: c = 1
			dot(x+2048,y+2048,c)
	for i in 4200:
		var p = O+Vector2.from_angle(randf()*TAU)*(1450+roll(80))
		oval(p.x,p.y,randi_range(1,4),1,[4,10,9][i%3])
	for i in 175:
		var p = O+Vector2.from_angle(randf()*TAU)*(1450+roll(76))
		for j in 12:
			p += Vector2(roll(2),1)
			dot(p.x,p.y,4)
			dot(p.x+1,p.y,10)
	for i in 720:
		var p = O+Vector2.from_angle(randf()*TAU)*(1450+[-81,-27,27,81][i%4]+roll(2))
		oval(p.x,p.y,5,2,5)
		oval(p.x,p.y-1,3,1,7)
		if i%4==0 or i%4==3: tuft(p.x,p.y)
	for i in 110:
		var axis = Vector2.from_angle(randf()*TAU)
		var s = 1 if i%2 else -1
		var base = O+axis*(1450+94*s)
		for j in 23:
			var q = base+Vector2(roll(16),roll(16))
			oval(q.x,q.y,6,3,5)
			oval(q.x,q.y-2,4,2,6)
			oval(q.x-1,q.y-3,2,1,7)
		for j in 3:
			var m = base-axis*s*12+axis.orthogonal()*roll(18)
			var end = m-axis*s*(11+roll(8))+axis.orthogonal()*roll(18)
			for c in [0,4,10]:
				branch(base,m,5 if c!=10 else 1,c)
				branch(m,end,3 if c!=10 else 1,c)
				base.y -= 1
				m.y -= 1
	for i in 12:
		oval(2048,2048,84-i*5,64-i*4,[1,3,2,1][i%4])
	oval(2048,2048,31,24,0)
	im.save_png("res://sprites/mire.png")

func _initialize():
	for code in "141f25 1f2d36 323b42 3e4055 323230 32534a 3b6d62 5f7b53 73804b 4b4e4f 595c55 a6884a 83473d 612638 798a92 bdbbae".split(" "):
		colors.append(Color(code))
	seed(819)
	if not "--sprites-only" in OS.get_cmdline_user_args():
		world()
	sprites()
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
