extends "res://art/mire.gd"
# Rebuild with godot --headless --script art/bog.gd
const Course = preload("res://scripts/bog_course.gd")
var route := Course.new()

func _initialize():
	for code in ("101922 192831 28383f 31434b 262627 23473f 325d51 537450 889452 " +
			"474748 605c53 b68e46 bd533e 752b40 91aca6 e3dcc4 " +
			"373231 403937 504641 2e2a2a 343a3b 272d30 635447 938065 " +
			"163432 254a44 345b50 486a55 749063 c3af63 37536b 527b8b").split(" "):
		colors.append(Color(code))
	seed(7946)
	im = Image.create(route.MAP_SIZE.x,route.MAP_SIZE.y,false,Image.FORMAT_RGB8)
	im.fill(colors[1])
	for i in 55000:
		var x := randi_range(38,4570)
		var y := randi_range(9,3063)
		oval(x,y,randi_range(4,36),randi_range(0,3),[0,2,2,1][i%4])
		if i%6 == 0:
			oval(x,y+2,7,3,0)
			oval(x,y,6,3,25)
			oval(x-1,y-1,4,2,26)
			oval(x-3,y-2,2,0,27)
			if i%18 == 0:
				oval(x,y-3,2,1,7)
				dot(x,y-4,29)
	for i in 2600:
		var p := Vector2(randi_range(100,4508),randi_range(175,3015))
		if ((p-route.ORIGIN)*Vector2(1,1.58)).length() < 660+roll(80): continue
		oval(p.x,p.y+5,57,18,0)
		for j in 17:
			var x: int = int(p.x)+roll(46)
			var y: int = int(p.y)+roll(16)
			oval(x,y,14,7,24 if j%3 else 2)
			if j%2: tuft(x,y)
			else: rock(x,y)
		if i%2 == 0: tree(int(p.x),int(p.y))
		elif i%5 == 0: stump(p)
	# Keep an open channel through the trees for the arrival from the lake.
	var channel := Curve2D.new()
	channel.add_point(Vector2.ZERO, Vector2.ZERO, Vector2(-28,360))
	channel.add_point(route.at(0), -route.forward(0) * 210)
	for s in range(180,int(channel.get_baked_length()),2):
		var p := channel.sample_baked(s) + route.ORIGIN
		oval(p.x,p.y,69+roll(7),16,1)
	for i in 740:
		var p := channel.sample_baked(randf_range(180,channel.get_baked_length())) + route.ORIGIN
		p.x += roll(70)
		oval(p.x,p.y,randi_range(2,18),randi_range(0,2),[0,2,1][i%3])
		if i%14 == 0:
			oval(p.x,p.y,6,3,25)
			oval(p.x-1,p.y-1,4,2,26)
			oval(p.x-3,p.y-2,2,0,27)
	for i in range(1250):
		var a := i*0.047
		var r := i*0.21
		var p := route.ORIGIN + Vector2(cos(a)*r,sin(a)*r*0.54)
		oval(p.x,p.y,8,2,[0,30,3,30,2,31][int(i/135.0)%6])
	oval(route.ORIGIN.x,route.ORIGIN.y,46,22,0)
	print("Marsh ",im.save_png("res://sprites/bog.png"))
	for choice in 3:
		route = Course.new(choice)
		for section in 3:
			first = route.starts[section]
			last = route.starts[section+1]
			im = Image.create(route.MAP_SIZE.x,route.MAP_SIZE.y,false,Image.FORMAT_RGBA8)
			for lane in [-1,0,1]: shore(lane)
			for lane in [-1,0,1]: path(lane)
			var rect := im.get_used_rect()
			var file := "res://sprites/bog_%d_%d.png" % [section,choice]
			print(file," ",rect.position," ",im.get_region(rect).save_png(file))
	quit()

var first := 0.0
var last := 0.0

func rock(x,y):
	var w := randi_range(3,10)
	oval(x,y+2,w+1,4,0)
	oval(x,y,w,4,21)
	oval(x-1,y-2,w-1,2,20)
	oval(x-2,y-3,2,0,9 if randf()<0.5 else 27)

func stump(p):
	for j in 6:
		branch(p,p+Vector2(roll(26),roll(8)),5,0)
	for j in range(-9,10):
		var start: Vector2 = p+Vector2(j,0)
		branch(start,start+Vector2(-3, -randi_range(23,39)),3,[0,4,19,0,16][j%5])
	tuft(p.x-8,p.y)

func shore(lane):
	for s in range(int(first),int(last),3):
		var p := route.at(s,lane)+route.ORIGIN
		oval(p.x,p.y+4,33,33,0)
		if route.bridge(s): continue
		for side in [-1,1]:
			var q: Vector2 = p+route.across(s).normalized()*side*(33+roll(4))
			oval(q.x,q.y,8,6,24)
			if randi()%4 == 0: tuft(q.x,q.y)
			if randi()%5 == 0: rock(q.x,q.y)
			if randi()%6 == 0: oval(q.x,q.y,4,2,26)

func path(lane):
	# Stamp the trail in its local frame. Grain and nail positions follow the turns.
	var grain := PackedInt32Array()
	var plank := -1
	for tick in range(int(first*3),int(last*3)):
		var s := tick/3.0
		var p := route.at(s,lane)+route.ORIGIN
		var normal := -route.forward(s,lane).orthogonal()
		var wood := route.bridge(s)
		var u := floori(s)%19
		if plank != int(s/19):
			plank = int(s/19)
			grain.clear()
			for i in 19: grain.append([9,9,9,20,9,9,22].pick_random())
		for j in range(-42,43):
			var t := j*0.71
			var edge := absf(t)
			var c := 16
			if wood:
				c = grain[u]
				if edge>27 or u<2: c = 1
				elif u==2 or t < -25: c = 10
				elif edge>24: c = 20
				elif (u==5 or u==15) and absf(edge-20)<1: c = 0
				elif (u+int(t/6))%9==0: c = 20
			else:
				if edge>28: c=24
				elif edge>26: c=27 if lane else 7
				elif edge>24: c=19
				elif randf()<0.014: c = [17,18,9].pick_random()
				elif sin(t*0.5+s*0.018)>0.88: c = 19
			var q: Vector2 = p+normal*t
			dot(q.x,q.y,c)
	for j in range(530):
		var s := randf_range(first,last)
		var p := route.at(s,lane)+route.ORIGIN
		var normal := -route.forward(s,lane).orthogonal()
		if j%3 and not route.bridge(s):
			var q: Vector2 = p+normal*(20+roll(5))*[-1,1].pick_random()
			oval(q.x,q.y,5,2,19)
			for k in 5:
				oval(q.x+roll(4),q.y+roll(3),randi_range(1,3),1,[20,9,21,17,20][k])
		elif j%3 == 0:
			var q: Vector2 = p+normal*(29+roll(2))*[-1,1].pick_random()
			oval(q.x,q.y,5,2,24)
			oval(q.x,q.y-1,3,1,27)
			if j%12==0: tuft(q.x,q.y)
