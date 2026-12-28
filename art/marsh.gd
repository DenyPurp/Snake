extends SceneTree
# Original pixel atlas. Rows are creatures, columns are animation phases.
var im=Image.create(256,768,false,Image.FORMAT_RGBA8)
var pal=[]
var base=Vector2.ZERO
var f=0
var rng=RandomNumberGenerator.new()
func rect(x,y,w,h,k):
	im.fill_rect(Rect2i(int(base.x)+roundi(x),int(base.y)+roundi(y),w,h),pal[k])
func disc(x,y,w,h,k):
	for i in range(-h,h+1):
		var r=floori(w*sqrt(1.0-pow(i/(h+0.35),2)))
		rect(x-r,y+i,2*r+1,1,k)
func stroke(x,y,u,v,r,k):
	var steps=maxi(1,ceili(Vector2(x,y).distance_to(Vector2(u,v))))
	for i in steps+1:
		var t=float(i)/steps
		disc(lerpf(x,u,t),lerpf(y,v,t),r,r,k)
func gem(x,y,k):
	disc(x,y,3,3,0)
	disc(x,y,2,2,k)
	rect(x-1,y-1,2,1,13)
func roof():
	rect(-19,-8,39,33,0)
	for j in 6:
		rect(-18+j*6,-7,5,30,3)
		rect(-17+j*6,-7,2,30,4)
		rect(-16+j*6,13,1,6,6)
	for i in 3:
		rect(-24,17+i*4,49,3,0)
		rect(-21,17+i*4,42,1,5)
	for i in 23:
		rect(-i-2,i-29,i*2+5,4,0)
		rect(-i,i-29,i*2+1,2,6 if i%4==0 else 2)
		for j in 4: rect(rng.randi_range(-i,i),i-29,2,2,7)
	for s in [-1,1]:
		stroke(0,-29,25*s,-6,2,0)
		stroke(0,-29,25*s,-6,1,5)
		rect(s*11-3,-2,7,10,0)
		rect(s*11-2,-1,5,8,11 if f!=2 else 10)
		rect(s*11,-2,1,10,3)
		rect(s*11-2,2,5,1,3)
		for j in 5: rect(s*(18+j),-8,1,3+j*2,7)
	rect(-5,1,11,16,0)
	rect(-4,3,8,14,1)
	gem(0,-12,11)
func claw(s,y):
	var x=s*(19-f*2)
	stroke(9*s,3,x,y,3,0)
	disc(x,y,8,7,0)
	disc(x,y,7,6,9)
	disc(x,y-2,5,3,10)
	for side in [-1,1]:
		stroke(x+side*5,y-3,x+side*(4-f),y-10,2,0)
		stroke(x+side*5,y-3,x+side*(4-f),y-10,1,11)
func monster(row):
	var b=[0,-1,-2,0][f]
	disc(0,12,22,6,0)
	match row:
		0:
			for m in [[-11,6,7],[10,7,8],[0,-4+b,12]]:
				var x=m[0]
				var y=m[1]
				var r=m[2]
				stroke(x,y,x/2,13,4,0)
				stroke(x,y,x/2,12,2,14)
				disc(x,y,r+1,7,0)
				disc(x,y-1,r,6,6)
				disc(x,y-3,r-2,4,8)
				disc(x-2,y-4,2,1,13)
				rect(x+3,y-2,2,2,11)
				rect(x-4,y+2,10,1,0)
		1:
			for j in 12:
				var a=j*TAU/12
				var x=cos(a)*15
				var y=sin(a)*10
				disc(x,y,6,5,0)
				disc(x,y-2,5,4,4)
				disc(x-2,y-4,3,1,5)
			disc(0,0,13,8,0)
			disc(0,0,10,5,6)
			for j in 8: disc(sin(j*2.7)*7,-(j*f%8),2,1,8)
		2:
			for s in [-1,1]:
				for i in 3:
					stroke(6*s,2+i*3,17*s,i*6+b,2,0)
					stroke(17*s,i*6+b,21*s,5+i*6+b,1,10)
				claw(s,-5-f*3)
			disc(0,b+2,15,12,0)
			disc(0,b,14,10,9)
			disc(0,b-2,12,7,10)
			for s in [-1,1]:
				stroke(s*2,1+b,s*9,-6+b,1,11)
				gem(s*6,b-8,11)
				stroke(s*8,b+5,0,b+9,1,0)
			for j in 3: rect(-4+j*4,b+5,2,3,13)
		3:
			for j in 14:
				var a=j*2.4
				var x=cos(a)*21
				var y=sin(a)*17+b
				stroke(0,0,x,y,3,0)
				stroke(0,-1,x,y,1,4)
				stroke(x,y,x+sin(j)*7,y-6,1,7)
			disc(0,1,11,12,0)
			disc(0,-2,9,10,5)
			for s in [-1,1]: disc(4*s,-3,3,3,0)
			for j in 4: rect(-6+j*4,4,2,6,0)
		4:
			for i in 24:
				var x=sin(i*0.18+f)*7
				disc(x,14-i,7,5,0)
				disc(x,13-i,5,4,9 if i%4 else 10)
			var u=sin(23*0.18+f)*7
			disc(u,-10,11,10,0)
			disc(u,-10,9,8,10)
			disc(u,-10,7,6,0)
			for j in 9: disc(u+cos(j*0.7)*6,-10+sin(j*0.7)*5,1,1,13)
		5: roof()
		6:
			for s in [-1,1]:
				disc(16*s,8,12,9,0)
				disc(16*s,6,10,8,6)
				for k in 3: disc((12+k*5)*s,16,3,2,8)
			disc(0,3+b,21,16,0)
			disc(0,2+b,19,15,6)
			disc(0,7+b,15,9,8)
			for s in [-1,1]:
				disc(12*s,-10+b,9,9,0)
				disc(12*s,-10+b,8,7,7)
				gem(12*s,-10+b,11)
				stroke(0,6+b,15*s,2+b,1,0)
				stroke(0,9+b,15*s,5+b,0,12)
				stroke(0,-16,8*s,-23,1,11)
				disc(5*s,-2+b,1,1,0)
			gem(0,-19,10)
		7:
			for s in [-1,1]:
				for j in 4:
					var v=11+j*5
					stroke(s*5,0,s*v,j*8-18+b,2,0)
					stroke(s*v,j*8-18+b,29*s,j*7-5,1,14)
					gem(s*v,j*8-18+b,11)
			disc(0,-5,13,16,0)
			disc(0,-8,11,12,2)
			disc(0,-8,7,9,14)
			for s in [-1,1]:
				stroke(2*s,-5,6*s,-10,1,0)
				stroke(s*5,1,s*11,18,2,2)
			gem(0,-14,10)
			rect(-7,6,15,11,4)
			for j in 3: rect(-5,8+j*3,11,1,12)
		8:
			for y in range(-24,23):
				var r=mini(20,5+int((y+24)*0.4))
				rect(-r,y,r*2,1,0)
				rect(-r+1,y,2,1,14)
				rect(r-3,y,2,1,2)
			for s in [-1,1]:
				stroke(0,1,10*s,-10,1,4)
				gem(s*4,-9,12)
				stroke(s*3,9,s*10,3,0,11)
			gem(0,11,11)
		9:
			for j in 15:
				var a=j*2.4
				stroke(0,0,cos(a)*23,sin(a)*18,2,0)
				disc(cos(a)*14,sin(a)*12,6,4,6)
			gem(0,0,11)
		10:
			for j in 17:
				var a=PI+j*PI/16
				stroke(0,0,cos(a)*26,4+sin(a)*29,3,0)
				stroke(0,0,cos(a)*26,4+sin(a)*29,1,4 if j%2 else 11)
			for s in [-1,1]:
				stroke(8*s,-9,20*s,-19,2,3)
				stroke(20*s,-19,19*s,-29,1,11)
				stroke(20*s,-19,26*s,-25,1,11)
			disc(0,10,22,17,0)
			disc(0,11,20,15,6)
			for j in 13:
				var x=j*3-18
				stroke(x,7,x*0.68,22-abs(x)*0.4,1,7 if j%2 else 8)
			disc(0,-3,16,15,0)
			disc(0,-3,14,13,5)
			for s in [-1,1]:
				disc(s*7,-4,6,6,4)
				gem(s*7,-4,11)
				disc(s*7,-4,1,2,0)
			disc(0,4,6,5,12)
			disc(0,3,3,2,0)
			gem(0,17,10)
		11:
			for s in [-1,1]:
				disc(17*s,13,13,12,0)
				disc(17*s,12,11,10,2)
				stroke(12*s,7,21*s,5,2,5)
				stroke(20*s,6,23*s,11,1,14)
			disc(0,1,19,24,0)
			rect(-16,-19,33,36,2)
			rect(-12,-22,24,6,5)
			rect(-14,-16,28,8,4)
			for s in [-1,1]:
				stroke(s*3,-3,s*13,-7,4,0)
				stroke(s*4,-3,s*10,-5,1,11 if f!=2 else 10)
				stroke(s*3,-8,s*14,-12,2,5)
				stroke(s*12,6,s*9,13,2,12)
				for i in 5: disc(s*(4+i*3),-21+int(i/2),3,3,7 if i%2 else 6)
			rect(-5,-4,10,10,5)
			rect(-4,-3,3,7,14)
			stroke(-6,13,6,13,1,0)
			gem(0,-15,11)
func _initialize():
	for code in "0b1016 141f25 323b42 46332c 4f493b 78735d 32534a 5f7b53 73804b 612638 83473d a6884a bdbbae e3ddd1 5e7e8b".split(" "): pal.append(Color(code))
	for row in 12:
		for i in 4:
			base=Vector2(32+i*64,32+row*64)
			f=i
			rng.seed=83
			monster(row)
	im.save_png("res://sprites/marsh.png")
	quit()
