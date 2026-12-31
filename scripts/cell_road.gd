extends Node2D

# Fixed stonework is drawn once. Only the player and cell contents animate.
const Run = preload("res://scripts/cell_run.gd")
const Tile = Run.Terrain
const COLORS := {
	Tile.ICE: [Color("31566e"),Color("94e5ff"),Color("142f48")],
	Tile.COALS: [Color("713338"),Color("ff9070"),Color("401921")],
	Tile.SPRING: [Color("205948"),Color("89ffc5"),Color("0f332d")]
}
const SLATE := [Color("414a49"),Color("454d4a"),Color("3d4848"),Color("47504e")]
const BLIGHT := [Color("483655"),Color("493953"),Color("473451"),Color("513959")]
const CLEAR := [Color("28494b"),Color("2d5150"),Color("314d4f"),Color("304d4b")]
var game: Run

func _draw():
	if not game: return
	for lane in [-1,0,1]:
		var path := PackedVector2Array()
		for j in Run.COLUMNS*4:
			path.append(game.at(game.pitch*j*0.25,lane))
		path.append(path[0])
		draw_polyline(path,Color("07141bf7"),68)
		draw_polyline(path,Color("1c252c"),62)
	for i in Run.COLUMNS:
		for lane in [-1,0,1]: _tile(i,lane)

func _tile(i: int,lane: int):
	var s := game.pitch*i
	var p := game.at(s,lane)
	var tone := (i*7+lane*3+i%3)&3
	var face: Color = SLATE[tone]
	var bevel := Color("778077")
	var edge := Color("283033")
	var tile := game.terrain_at(i,lane)
	if tile == Tile.CURSE:
		face = CLEAR[tone] if game.protected else BLIGHT[tone]
		bevel = Color("5b9684") if game.protected else Color("996396")
		edge = Color("192e34") if game.protected else Color("301f40")
	elif COLORS.has(tile):
		var colors: Array = COLORS[tile]
		face = colors[0].lightened(tone*0.015)
		bevel = colors[1]
		edge = colors[2]
	# Sample the actual loop along the inner and outer edges. On bends
	# the four corner coordinates differ for every lane.
	var points := PackedVector2Array()
	for q in [Vector2(-0.47,-0.39),Vector2(-0.39,-0.47),Vector2(0,-0.47),
			Vector2(0.39,-0.47),Vector2(0.47,-0.39),Vector2(0.47,0),
			Vector2(0.47,0.39),Vector2(0.39,0.47),Vector2(0,0.47),
			Vector2(-0.39,0.47),Vector2(-0.47,0.39),Vector2(-0.47,0)]:
		points.append(game.at(s+game.pitch*q.x,lane+q.y))
	draw_colored_polygon(points,edge)
	var inset := PackedVector2Array()
	for q in points: inset.append(p+(q-p)*0.939+Vector2(0,-1))
	draw_colored_polygon(inset,face)
	for n in inset.size():
		var a := inset[n]
		var b := inset[(n+1)%inset.size()]
		var light := (b-a).normalized().dot(Vector2(0.8,-0.6))
		if light>0.13: draw_line(a,b,bevel,1.5)
		elif light< -0.5: draw_line(a,b,Color("0e182750"),2)
	draw_set_transform(p,game.course.forward(s).angle())
	for j in 9:
		var dot := Vector2((i*17+j*29+lane*3)%37-18,(i*31+j*19+j*j)%39-19)
		draw_rect(Rect2(dot,Vector2(2+j%4,1+j%2)),Color("11192342") if j%3 else Color("ccd0a41e"))
	if COLORS.has(tile):
		for side in [-1,1]:
			draw_line(Vector2(-16,side*23),Vector2(16,side*23),Color(bevel,0.65),1.5)
		draw_set_transform(p)
		_glyph(tile,bevel)
	elif tile == Tile.CURSE:
		var aura := Color("80e8bc") if game.protected else Color("db8ff1")
		draw_line(Vector2(-18,24),Vector2(18,24),Color(aura,0.6),2)
		draw_rect(Rect2(-2,21,4,4),aura)
		var rune := Color(aura,0.46)
		if game.protected:
			draw_polyline([Vector2(-7,-3),Vector2(0,5),Vector2(7,-3)],rune,2)
		else:
			draw_polyline([Vector2(-9,-7),Vector2(-5,0),Vector2(0,-6),Vector2(5,0),Vector2(9,-7)],rune,2)
			draw_polyline([Vector2(-6,4),Vector2(0,10),Vector2(6,4)],rune,2)
	elif i%3==lane+1:
		draw_polyline([Vector2(-21,-10),Vector2(-15,-8),Vector2(-10,-13),Vector2(-5,-12)],Color("253030a0"),1)
		draw_rect(Rect2(-17,-8,3,2),Color("69735c"))
	if lane == -1 and tile==Tile.STONE:
		draw_line(Vector2(-16,-24),Vector2(16,-24),Color("bab08280"),1)
		draw_rect(Rect2(-2,-25,4,3),Color("bab082"))
	if i == 0:
		for j in range(-2,3):
			draw_rect(Rect2(-23,j*10-3,5,6),Color("ebcc82"))
	draw_set_transform(Vector2.ZERO)

func _glyph(tile: int, ink: Color):
	match tile:
		Tile.ICE:
			for j in 6:
				var v := Vector2.from_angle(PI/6+j*PI/3)
				draw_line(Vector2.ZERO,v*14,ink,2)
				for side in [-1,1]:
					draw_line(v*7,v*11+v.orthogonal()*side*4,ink,1.5)
		Tile.COALS:
			draw_colored_polygon([Vector2(-12,3),Vector2(-9,-7),Vector2(-5,-1),
				Vector2(0,-16),Vector2(7,-3),Vector2(10,-6),Vector2(12,5),
				Vector2(7,12),Vector2(-6,12)],ink)
			draw_colored_polygon([Vector2(-6,7),Vector2(1,-5),Vector2(6,7),
				Vector2(2,12),Vector2(-3,12)],Color("ffdc82"))
		Tile.SPRING:
			draw_colored_polygon([Vector2(0,-16),Vector2(7,-5),Vector2(7,0),
				Vector2(3,4),Vector2(-3,4),Vector2(-7,0),Vector2(-7,-5)],ink)
			draw_line(Vector2(-3,-4),Vector2(-3,0),Color("278370"),2)
			for h in [8,13]:
				draw_polyline([Vector2(-13,h-2),Vector2(-6,h),Vector2(0,h-2),Vector2(7,h),Vector2(13,h-2)],ink,2)
