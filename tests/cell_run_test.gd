extends SceneTree

const Run = preload("res://scripts/cell_run.gd")
const DT := 1.0/120.0

func _initialize():
	var g := Run.new()
	var original := g.objects.duplicate()
	for cell in original:
		assert(cell.x >= 0 and cell.x < Run.COLUMNS and absi(cell.y)<=1)
		assert(g.center(cell) == g.at(cell.x*g.pitch,cell.y))
	# Free motion at a non-integral cell position.
	for i in 17: g.advance(DT)
	assert(g.shift(1))
	for i in 18: g.advance(DT)
	assert(is_equal_approx(g.lateral,0.5))
	assert(is_equal_approx(g.distance,35*DT*Run.SPEED))
	assert(not g.shift(-1))
	for i in 42: g.advance(DT)
	assert(g.shift(-1))
	for i in 38: g.advance(DT)
	assert(g.exposure == 0 and g.segments == 3)
	g = Run.new()
	assert(g.shift(1))
	for i in 138: g.advance(DT)
	assert(g.segments == 2 and g.cursed)
	for i in 240: g.advance(DT)
	assert(g.dead)
	var stopped := g.distance
	g.advance(DT)
	assert(g.distance == stopped and not g.shift(-1))
	g = Run.new()
	for i in 350: g.advance(DT)
	assert(g.segments == 2 and not g.objects.has(Vector2i(6,0)))
	assert(not g.protected and Run.new().objects == original)
	for fps in [60,120,144]: verify_loops(fps)
	print("PASS: fixed cells, steering, curse, thorn, reset, ward and two clean laps at 60/120/144 Hz")
	quit()

func verify_loops(fps: int):
	var g := Run.new()
	var turns := [0.1,7.7,12.0,18.0,24.3,28.5,32.4,38.5,43.5,48.0,53.9,64.0,75.0,86.9,89.0,99.9,103.4,106.5,111.6,118.0,119.7,126.0]
	var dirs := [-1,1,-1,1,-1,1,-1,1,-1,1,1,-1,-1,1,1,-1,-1,1,1,-1,-1,1]
	for lap in [1,2]:
		var move := 0
		var size_before := g.segments
		while g.lap == lap:
			if move<turns.size() and g.distance>=turns[move]*g.pitch:
				assert(g.shift(dirs[move]))
				move += 1
			var old := g.segments
			g.advance(1.0/fps)
			assert(g.segments>=old and not g.dead)
		assert(g.protected and g.segments > size_before)
		assert(g.objects.size() == Run.new().objects.size()-1)
		assert(not g.objects.has(Vector2i(53,0)))
