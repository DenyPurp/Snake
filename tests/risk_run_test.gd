extends SceneTree

const Risk = preload("res://scripts/risk_run.gd")
const Tile = Risk.Terrain
const Kind = Risk.Kind
const Item = Risk.Item

func _initialize():
	seed(72401)
	var totals := [0,0,0,0]
	for trial in 125:
		var map := Risk.Layout.new()
		for lap in range(1,5):
			if lap>1: map = Risk.Layout.new(map)
			assert(map.lap==lap)
			assert(map.objects.values().count(Kind.APPLE)==[0,28,19,18,18][lap])
			var thorns := map.objects.values().count(Kind.THORN)
			assert(thorns+map.extra.size()==42)
			var risk_apples := 0
			for cell in map.objects:
				assert(cell.x>=1 and cell.x<Risk.COLUMNS and abs(cell.y)<=1)
				if map.objects[cell]==Kind.THORN:
					assert(not map.terrain.has(cell))
				elif map.terrain.get(cell) in [Tile.CURSE,Tile.ICE,Tile.COALS]:
					risk_apples+=1
			for cell in map.terrain:
				assert(cell.x>=1 and cell.x<Risk.COLUMNS and absi(cell.y)<=1)
			for item in map.extra.values():
				assert(not map.terrain.has(item[0]) and not map.objects.has(item[0]))
			totals[lap-1]+=map.terrain.size()+thorns
			if lap<3:
				var count := 0
				for i in Risk.Layout.SECTIONS:
					if map.terrain.has(Vector2i(map.centers[i],map.safe_lanes[i])): count+=1
				assert(count==(5 if lap==1 else 9))
			else:
				assert(risk_apples==12 and map.bridges.size()==3)
				for i in Risk.Layout.GATES:
					var x := map.centers[i]
					assert(map.objects[Vector2i(x,0)]==Kind.THORN)
					assert(map.terrain.has(Vector2i(x,map.special_lanes[i])))
					assert(not map.terrain.has(Vector2i(x,map.safe_lanes[i])))
				if lap==4: assert(map.terrain.size()+thorns>=288)
	print("500 layouts: special or thorn cells per lap, excluding optional early thorns ",totals.map(func(n):return snappedf(n/125.0,0.1)))
	for fps in [60,120,144]:
		for i in 3: safe_route(1.0/fps,i)
		check_effects(1.0/fps)
		check_time(1.0/fps)
		check_opening(1.0/fps)
	check_progression()
	check_items()
	print("PASS: 90 full laps without a finish, time ramp, hazard density, tile effects and upgrades at 60/120/144 Hz")
	quit()

func travel(g: Risk, column: float, dt: float):
	var lap := g.lap
	while g.distance < g.pitch*column and not g.over and g.lap==lap:
		g.advance(dt)
		if g.growth.choosing:
			# Leave all perks inactive when validating routes.
			g.growth.offers.clear()

func safe_route(dt: float, strategy: int):
	var g := Risk.new()
	var apples := [0]
	g.contact.connect(func(kind):
		if kind==Kind.APPLE: apples[0]+=1)
	for lap in range(1,11):
		assert(g.lap==lap)
		if lap<3:
			var prev := 0
			for i in Risk.Layout.SECTIONS:
				var lane := g.layout.safe_lanes[i]
				if g.lane!=lane:
					travel(g,prev+3.6 if prev else 0.0,dt)
					assert(g.shift(lane-g.lane))
				prev = g.layout.centers[i]
		else:
			if g.lane!=0: assert(g.shift(-g.lane))
			var i := 0
			while i<Risk.Layout.GATES:
				var effect := strategy==1 or (strategy==2 and i%2==0)
				var x := g.layout.centers[i]
				var side := g.layout.special_lanes[i] if effect else g.layout.safe_lanes[i]
				# Exercise human timing variation at top speed, not just
				# a single sub-frame-perfect input sequence.
				travel(g,x-(2.56 if effect else 1.65)+randf_range(-0.25,0.25),dt)
				assert(g.shift(side))
				var bridge := effect and i in g.layout.bridges
				if bridge:
					i+=1
					x=g.layout.centers[i]
				var frozen_exit := effect and i-1 in g.layout.bridges
				travel(g,x+(1.8 if frozen_exit else 0.71)+randf_range(-0.25,0.25),dt)
				assert(g.shift(-side))
				i+=1
		travel(g,126,dt)
		assert(g.upcoming!=null)
		var preview := g.upcoming
		travel(g,Risk.COLUMNS,dt)
		assert(g.layout==preview and g.lap==lap+1)
		assert(not g.over and g.growth.picked==apples[0])
		assert(g.segments==Risk.START_SIZE+g.growth.level-1)
		if lap==1: assert(g.growth.level==3)
	assert(not g.finished and g.lap==11 and g.speed==Risk.MAX_SPEED)

func check_time(dt: float):
	var g := Risk.new()
	var h := Risk.new()
	h.lap=2
	for a in [g,h]:
		a.layout.terrain.clear()
		a.layout.extra.clear()
		a.objects.clear()
	for i in roundi(12/dt):
		g.advance(dt)
		h.advance(dt)
	assert(is_equal_approx(g.elapsed,12) and is_equal_approx(g.speed,162))
	assert(h.speed==g.speed and h.curse_time==g.curse_time and h.distance==g.distance)
	g.elapsed=80
	g.advance(dt)
	assert(g.speed==Risk.MAX_SPEED and is_equal_approx(g.curse_time,0.78))
	for ratio in [0.0,0.25,0.5,0.75,1.0]:
		var a := Risk.new()
		a.layout = Risk.Layout.new()
		a.objects = a.layout.objects.duplicate()
		a.speed = lerpf(Risk.SPEED,Risk.MAX_SPEED,ratio)
		for col in range(-Risk.LOOKAHEAD,Risk.COLUMNS):
			a._add_thorns(a.layout,col)
		assert(a.objects.values().count(Kind.THORN)==14+roundi(28*ratio))
		assert(a.layout.extra.is_empty())

func track(tile: int) -> Risk:
	var g := Risk.new()
	g.objects.clear()
	g.layout.extra.clear()
	g.layout.terrain.clear()
	for col in [4,5,6,7]:
		g.layout.terrain[Vector2i(col,0)] = tile
		g.layout.patch_ids[Vector2i(col,0)] = 0
	g.distance=3.45*g.pitch
	return g

func check_effects(dt: float):
	for tile in [Tile.STONE,Tile.ICE,Tile.COALS,Tile.CURSE,Tile.SPRING]:
		var fruit := track(tile)
		fruit.objects[Vector2i(5,0)] = Kind.APPLE
		travel(fruit,5.25,dt)
		assert(not fruit.objects.has(Vector2i(5,0)) and fruit.ground==tile)
		assert(fruit.growth.xp==fruit.growth.value(tile) and fruit.segments==(2 if tile==Tile.COALS else 3))
		if tile==Tile.ICE: assert(not fruit.shift(1))
		if tile==Tile.CURSE: assert(fruit.exposure>0)
		if tile==Tile.SPRING: assert(fruit.blessing>0)
	var ice := track(Tile.ICE)
	travel(ice,5,dt)
	assert(not ice.shift(1))
	travel(ice,7.6,dt)
	assert(ice.shift(1))
	for guard in [true,false]:
		var hot := track(Tile.COALS)
		hot.growth.shields=int(guard)
		travel(hot,8,dt)
		assert(hot.growth.shields==0 and hot.segments==(3 if guard else 2))
	for ward in [true,false]:
		var g := track(Tile.SPRING if ward else Tile.STONE)
		for i in range(9,14): g.layout.terrain[Vector2i(i,0)]=Tile.CURSE
		travel(g,14,dt)
		assert(g.segments==(3 if ward else 2))
		travel(g,18,dt)
		assert(g.blessing==0)
	var dying := track(Tile.COALS)
	dying.segments=1
	travel(dying,6,dt)
	assert(dying.dead and not dying.shift(1))

func check_opening(dt: float):
	var g := Risk.new()
	travel(g,9.6,dt)
	assert(g.growth.picked==3 and g.segments==3)
	assert(g.shift(g.layout.safe_lanes[1]))
	while not g.growth.choosing and g.elapsed<8: g.advance(dt)
	assert(g.growth.picked==7 and g.growth.xp==0 and g.growth.level==2 and g.segments==4)
	var time := g.elapsed
	var pos := g.distance
	for j in 100: g.advance(dt)
	assert(g.elapsed==time and pos==g.distance and not g.shift(1))
	assert(g.take_item(-1)==-1 and g.take_item(1)>=0 and g.take_item(2)==-1)
	for i in [2,3,4]:
		travel(g,g.layout.centers[i-1]+3.6,dt)
		var side := g.layout.safe_lanes[i]-g.lane
		if side!=0: assert(g.shift(side))
	while not g.growth.choosing and g.elapsed<20: g.advance(dt)
	assert(g.growth.picked in [14,15] and g.growth.level==3 and g.segments==5)
	print("Level times: ",snappedf(time,0.01)," / ",snappedf(g.elapsed,0.01))

func check_progression():
	for risk_pairs in [0,3,6]:
		var g := Risk.new()
		g.growth.level=3
		for lap in 3:
			for n in (6+2*risk_pairs):
				g.layout.terrain[Vector2i.ZERO] = Tile.STONE if n<6 else Tile.ICE
				g._collect(Kind.APPLE)
				if g.growth.choosing: g.take_item(0)
		print("Across three batches, pairs taken per lap ",risk_pairs," -> level ",g.growth.level," + ",g.growth.xp)
		assert(g.growth.level==[5,7,9][int(risk_pairs/3)])
	var endless := Risk.new()
	for i in 2000:
		endless._collect(Kind.APPLE)
		var a := endless.growth
		assert(a.xp<a.required and endless.segments==a.level+2)
		if not a.choosing: continue
		assert(a.offers.size()==3)
		for id in a.offers:
			assert(a.offers.count(id)==1)
			var limit: int = Risk.Growth.ITEMS[id][3]
			assert(limit==0 or a.ranks[id]<limit)
		endless.take_item(i%3)

func check_items():
	var dt := 1.0/120.0
	for id in Risk.Growth.ITEMS.size():
		var g := track(Tile.ICE)
		g.growth.offers = [id]
		assert(g.take_item(0)==id and g.segments==3)
		match id:
			Item.SCALE: assert(is_equal_approx(g.curse_time,1.52))
			Item.TENDON:
				assert(g.shift(1) and is_equal_approx(g.cooldown,0.45))
			Item.FANG:
				travel(g,5,dt)
				assert(g.shift(1) and g.ice_locked)
			Item.ASH:
				g.layout.terrain[Vector2i(4,0)]=Tile.COALS
				travel(g,4,dt)
				assert(not g.growth.ash_ready and g.segments==3)
				g._reset_objects()
				assert(g.growth.ash_ready)
			Item.ROOT:
				g.layout.terrain[Vector2i(4,0)]=Tile.SPRING
				travel(g,4,dt)
				assert(g.blessing>6)
			Item.RESIN,Item.BARK:
				for i in (2 if id==Item.RESIN else 3): g._collect(Kind.THORN)
				assert(g.segments==3)
				g._collect(Kind.THORN)
				assert(g.segments==2)
			Item.DEW:
				g.layout.terrain[Vector2i(4,0)]=Tile.CURSE
				travel(g,4,dt)
				g.exposure=g.curse_time
				g.advance(dt)
				assert(g.growth.wards==2 and g.segments==3)
