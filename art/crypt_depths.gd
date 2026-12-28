extends SceneTree
# Original native pixel textures for the submerged galleries.
var im:Image
var pal=[]
func box(x,y,w,h,k):
	im.fill_rect(Rect2i(roundi(x),roundi(y),w,h),pal[k])
func oval(x,y,w,h,k):
	for i in range(-h,h+1):
		var r=floori(w*sqrt(1.0-pow(i/(h+0.3),2)))
		box(x-r,y+i,r*2+1,1,k)
func beam(a,b,w,k):
	var n=ceili(a.distance_to(b))
	for i in n+1:
		var t=float(i)/maxi(1,n)
		var p=a.lerp(b,t)
		var r=roundi(w*(1-t))
		box(p.x-r,p.y-r,2*r+1,2*r+1,k)
func growth(x,y,r):
	for i in r:
		var u=x+randi_range(-r,r)
		var v=y+randi_range(-3,3)
		var h=randi_range(2,7)
		box(u,v,4,h,1)
		box(u,v,3,h-1,6)
		box(u,v,2,1,7)
		if i%6==0: box(u,v,1,1,8)
func stone(x,y,w,h,k):
	box(x,y,w,h,0)
	box(x+1,y+1,w-2,h-2,2)
	box(x+1,y+1,w-3,h-4,k)
	box(x+2,y+1,w-4,1,5 if k==4 else 4)
	box(x+1,y+2,1,h-5,3)
	for j in 3:
		box(x+randi_range(2,w-5),y+randi_range(2,h-4),2,1,2)
func arch():
	im=Image.create(112,114,false,Image.FORMAT_RGBA8)
	for s in [-1,1]:
		var x=56+s*35
		for j in 4: stone(x-8,43+j*14,17,15,4 if j%2 else 3)
		box(x-2,48,5,50,1)
		box(x-1,48,1,48,5)
		stone(x-11,39,23,10,4)
		stone(x-11,92,23,11,3)
		stone(x-13,101,27,10,4)
		for y in range(8,44):
			var t=(y-8)/35.0
			var u=56+s*roundi(35*sin(t*1.52))
			var w=roundi(11-3*t)
			box(u-w,y,2*w+1,1,0)
			box(u-w+2,y,2*w-3,1,3 if y%8 else 1)
			box(u+s*(w-3),y,1,1,5)
			box(u-s*(w-3),y,2,1,9)
		for i in 3:
			var p=Vector2(x+8*s,59+i*11)
			beam(p,Vector2(x+17*s,106-i*4),4,0)
			beam(p,Vector2(x+16*s,106-i*4),2,4)
		growth(x,40,9)
		growth(x,102,7)
		for j in 5:
			var p=Vector2(x+randi_range(-9,9),43)
			beam(p,p+Vector2(s*3,randi_range(6,28)),1,6)
	for i in range(-12,13):
		var r=9-int(abs(i)*0.74)
		box(56-r,15+i,2*r+1,1,0)
		if r>1: box(58-r,15+i,2*r-3,1,9)
		if r>3: box(60-r,15+i,2*r-7,1,1)
	im.save_png("res://sprites/vault_arch.png")
func depths():
	im=Image.create(800,640,false,Image.FORMAT_RGBA8)
	im.fill(pal[0])
	for j in 5200:
		var x=randi_range(0,800)
		var y=randi_range(0,640)
		oval(x,y,randi_range(2,21),randi_range(0,2),1 if j%5 else 0)
		if j%17==0: box(x,y,7,1,2)
	for s in [-1,1]:
		for i in 510:
			var y=randi_range(0,639)
			var x=400+s*(randi_range(226,410)+sin(y*TAU/320)*27)
			oval(x,y,27,16,0)
			stone(x-17,y-11,randi_range(18,39),randi_range(12,21),2)
			if i%3==0: growth(x,y,10)
		for y in [103,318,531]:
			var x=400+s*randi_range(214,265)
			oval(x,y+64,56,17,0)
			stone(x-36,y+47,72,17,3)
			stone(x-29,y+36,58,14,4)
			for i in 6:
				stone(x-22,y+21-i*17,44,18,3)
			for i in range(-2,3):
				box(x+i*8,y-62,3,95,1)
				box(x+i*8-1,y-62,1,95,4)
			stone(x-27,y-68,54,10,4)
			stone(x-32,y-81,64,15,3)
			growth(x,y-80,25)
			growth(x,y+43,17)
			for j in 8:
				box(x+randi_range(-27,13),y+68+j*3,randi_range(7,29),1,6)
		for i in 50:
			var a=Vector2(400+s*385,randi_range(80,550))
			var b=a+Vector2(-s*randi_range(68,200),randi_range(-54,54))
			var mid=(a+b)*0.5+Vector2(0,randi_range(-45,45))
			for j in 3:
				var tip=b+Vector2(randi_range(-38,24),randi_range(-48,48))
				beam(mid,tip,8,0)
				beam(mid,tip,5,2)
				beam(mid-Vector2(0,2),tip,2,4)
			beam(a,mid,15,0)
			beam(a,mid,11,2)
			beam(a-Vector2(0,4),mid,3,4)
			growth(mid.x,mid.y,9)
	im.save_png("res://sprites/vault_water.png")
func landing():
	im=Image.create(240,260,false,Image.FORMAT_RGBA8)
	for i in range(0,259,13):
		var w=roundi(30+80*smoothstep(0,78,260-i))
		stone(120-w,i,w*2,14,3)
		for j in range(126-w,103+w,27):
			stone(j,i,mini(28,114+w-j),14,4 if randi()%5==0 else 3)
		for s in [-1,1]:
			var u=120+s*(w-5)
			stone(u-5,i,11,14,4)
			if i%3==0: growth(u,i,5)
	for r in [46,43,41,38,33,30,27,21]:
		oval(120,156,r,r,[1,5,2,3,1,9,2,3][[46,43,41,38,33,30,27,21].find(r)])
	for j in 12:
		var p=Vector2(120,156)+Vector2.from_angle(j*PI/6)*36
		oval(p.x,p.y,2,2,1)
		box(p.x,p.y,1,1,10)
	for s in [-1,1]:
		beam(Vector2(120,177),Vector2(120+s*14,153),2,9)
		beam(Vector2(120+s*14,153),Vector2(120,135),2,9)
	oval(120,156,5,10,1)
	oval(120,156,2,6,10)
	im.save_png("res://sprites/vault_floor.png")
func _initialize():
	seed(673)
	for code in "0b1016 141f25 1f2d36 323b42 595c55 798a92 32534a 3b6d62 5f7b53 78735d a6884a".split(" "): pal.append(Color(code))
	depths()
	landing()
	arch()
	quit()
