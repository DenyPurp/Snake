extends SceneTree
# The path's centre is at (0,100). All coordinates are native world pixels.
var im=Image.create(164,148,false,Image.FORMAT_RGBA8)
var c=[]
func box(x,y,w,h,k):
	im.fill_rect(Rect2i(x,y,w,h),c[k])
func beam(x,y,u,v,r,k):
	var n=maxi(1,maxi(abs(x-u),abs(y-v)))
	for j in n+1:
		var t=float(j)/n
		box(roundi(lerpf(x,u,t))-r,roundi(lerpf(y,v,t))-r,r*2+1,r*2+1,k)
func pile(x,y):
	box(x-3,y-9,7,17,0)
	box(x-2,y-8,4,14,3)
	box(x-2,y-7,1,11,5)
	box(x-4,y-10,9,4,0)
	box(x-3,y-10,7,3,5)
	box(x-2,y-9,4,1,4)
	box(x-3,y-5,7,2,6)
func moss(x,y,n):
	for j in n:
		var u=x+randi_range(-6,6)
		var v=y+randi_range(-2,2)
		box(u,v,4,randi_range(2,7),7)
		box(u,v,3,2,8)
		if j%3==0: box(u,v,2,1,9)
func window(x,y):
	box(x-3,y-3,19,24,0)
	box(x-2,y-2,17,21,4)
	box(x-1,y-1,15,19,0)
	for i in 2:
		for j in 2:
			var u=x+i*7
			var v=y+j*9
			box(u,v,6,8,10)
			box(u+1,v+2,5,6,11)
			box(u+2,v+4,3,4,12)
	box(x-4,y+18,21,3,0)
	box(x-4,y+18,21,1,6)
func _initialize():
	for code in "0b1016 141f25 1f2d36 46332c 4f493b 696353 969372 32534a 5f7b53 73804b 825337 a6884a e3ddd1 323b42 595c55 3b6d62".split(" "): c.append(Color(code))
	seed(114)
	# Dark timbers below the landing, diagonal braces and reflected piles.
	for x in [54,84,116,143]:
		beam(x,126,x+12,109,2,0)
		box(x-4,106,9,22,0)
		box(x-3,110,4,16,3)
		box(x-2,116,1,9,5)
		for j in 6: box(x+randi_range(-6,0),128+j*3,10-j,1,7 if j%2 else 1)
	box(48,85,101,32,0)
	for j in 5:
		box(49,86+j*5,98,4,4)
		box(50,86+j*5,96,1,5)
		for i in 8: box(randi_range(49,137),88+j*5,randi_range(3,10),1,3)
	box(48,111,101,2,5)
	# Continuous sill under the boards, flush with the road.
	box(12,89,52,24,0)
	for j in 8:
		var x=12+j*6
		var y=89+randi_range(-1,1)
		box(x,y,5,22,4)
		box(x,y,1,21,5)
		box(x+2,y+3,1,randi_range(5,14),3)
		for v in [2,18]: box(x+2,y+v,1,1,6)
	for y in [89,111]:
		for x in [25,47]: pile(x,y)
	for x in [65,132,146]: pile(x,111)
	beam(132,106,146,106,1,4)
	# Dark side wall and hand-hewn siding.
	box(57,42,85,47,0)
	for i in 8:
		var y=47+i*5
		box(59,y,80,4,3)
		box(59,y,55,2,4)
		box(117,y,22,3,1)
	for x in [58,113,138]:
		box(x,44,5,44,0)
		box(x+1,46,2,40,5)
	window(66,59)
	box(86,53,24,35,0)
	box(87,54,22,34,5)
	box(89,56,18,32,0)
	for i in 3: box(90+i*5,57,4,29,3)
	box(91,59,13,2,4)
	box(91,81,13,2,4)
	box(101,71,2,3,11)
	for j in 3:
		box(84-j*2,86+j*4,28+j*4,4,0)
		box(84-j*2,86+j*4,28+j*4,2,5)
	window(121,61)
	# Chimney, ridge and layered slate shingles.
	box(119,4,14,33,0)
	for j in 7:
		box(120,5+4*j,11,3,13)
		box(120,5+4*j,3,3,14)
		box(124+j%2*4,5+j*4,1,3,1)
	box(117,2,18,5,0)
	box(118,2,16,2,14)
	for j in 39:
		var w=int(j*0.94)
		box(87-w,13+j,2*w+32,3,0)
		box(87-w,13+j,2*w,1,7 if j%5==0 else 1)
		for k in 5:
			var u=87+w+k*6
			box(u,13+j,6,1,[2,13,13,13,7,1][j%6])
			box(u,13+j,1,1,1)
	for s in [-1,1]:
		beam(87,13,87+s*37,52,3,0)
		beam(87,13,87+s*37,52,1,5)
		beam(87,15,87+s*33,51,0,9)
		beam(87,17,87+s*12,6,1,4)
		beam(87+s*12,6,87+s*14,1,1,6)
	beam(87,24,87,46,2,4)
	for j in 9:
		var w=4-abs(j-4)
		box(87-w,30+j,w*2+1,1,11 if w<3 else 12)
	for p in [Vector2(56,49),Vector2(115,45),Vector2(141,51),Vector2(102,22),Vector2(135,102),Vector2(62,108)]:
		moss(p.x,p.y,11)
	for x in [54,61,115,137,143]:
		beam(x,52,x-2,randi_range(56,72),0,8)
	im.save_png("res://sprites/boathouse.png")
	quit()
