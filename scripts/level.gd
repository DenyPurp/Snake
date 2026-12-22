extends Node

const UI = preload("res://scripts/ui/temple.gd")
const CHAIN_TIME := 6.0
var previous_best := UI.best()
var saved_best := previous_best
var score := 0
var combo := 0
var remaining := 0.0
var clean := true
var cause := "Столкновение со стеной"
var pulse := -1.0
var relic_bar := preload("res://scripts/ui/relic_bar.gd").new()

const ROUTE := [Vector2(-320,0), Vector2(400,0), Vector2(560,-160),
	Vector2(560,-460), Vector2(410,-610), Vector2(170,-610),
	Vector2(0,-490), Vector2(-210,-610), Vector2(-430,-610),
	Vector2(-590,-450), Vector2(-590,-230), Vector2(-460,-100), Vector2(-320,0)]
const GATES := [Vector2(560,-305), Vector2(0,-490), Vector2(-590,-330), Vector2.ZERO]
const DIRECTIONS := [Vector2.UP, Vector2.LEFT, Vector2.DOWN, Vector2.RIGHT]
const SPIKES := [Vector2(325,32), Vector2(365,-638), Vector2(-555,-410)]
const BEAMS := [Vector2(523,-220), Vector2(-552,-253)]
const BLADES := [Vector2(506,-105), Vector2(-280,-586)]
const GOLD := Color("d1a459")
const MINT := Color("98d3b3")
const FIRE := Color("cc3c2b")
const DARK := Color("120f10")
@onready var player = $HeadSnake
var ink := Node2D.new()

var clock := 0.0
var checkpoint := 0
var shield := false
var grace := 0.0
var charms: Array[Vector2] = []

func _input(event):
	if event.is_action_pressed("pause") and player.is_alive and not get_tree().paused:
		add_child(preload("res://scenes/ui/pause_menu.tscn").instantiate())

func _ready():
	_build_track()
	add_child(ink)
	ink.draw.connect(_paint)
	ink.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	move_child(ink, player.get_index())
	_setup_hud()
	player.fruit_collected.connect(_collect)
	_restock()
	_status()

func _build_track():
	var layers = [$BackGround, $Floor, $Wall]
	for i in layers.size():
		var material := ShaderMaterial.new()
		material.shader = preload("res://sprites/ruins.gdshader")
		material.set_shader_parameter("atlas", preload("res://sprites/crypt.png"))
		material.set_shader_parameter("layer", i)
		layers[i].material = material
	for x in range(-130,131):
		for y in range(-112,35):
			var cell := Vector2i(x,y)
			$BackGround.set_cell(cell,0,Vector2i(11,1))
			var point: Vector2 = $Floor.map_to_local(cell)
			var distance := INF
			for i in range(ROUTE.size()-1):
				var near := Geometry2D.get_closest_point_to_segment(point, ROUTE[i], ROUTE[i+1])
				distance = minf(distance, point.distance_to(near))
			if distance < 98:
				$Floor.set_cell(cell,0,Vector2i(7,1))
			elif distance < 110:
				$Wall.set_cell(cell,0,Vector2i(12,0))

func _restock():
	charms.assign([Vector2(150,-28), Vector2(-115,-535)])
	for child in get_children():
		if child.is_in_group("food"):
			child.queue_free()
	for pos in [Vector2(95,25),Vector2(300,-42),Vector2(605,-385),Vector2(215,-580),Vector2(-420,-630),Vector2(-612,-270),Vector2(-250,30)]:
		_place(preload("res://scenes/food/food.tscn"),pos)
	for pos in [Vector2(425,-63),Vector2(55,-567),Vector2(-465,-84)]:
		_place(preload("res://scenes/food/food_slow.tscn"),pos)

func _place(scene: PackedScene, pos: Vector2):
	var item = scene.instantiate()
	item.position = pos
	add_child(item)

func _setup_hud():
	relic_bar.run = self
	$HeadSnake/CanvasLayer.add_child(relic_bar)

func _collect():
	if not player.is_alive:
		return
	pulse = 0.0
	combo = mini(combo+1,5)
	remaining = CHAIN_TIME
	score += combo*10
	_status()

func _status():
	if score > saved_best:
		saved_best = score
		UI.save_score(score)

func _effects(delta: float):
	remaining = maxf(0,remaining-delta)
	if remaining == 0:
		combo = 0
	if pulse >= 0:
		pulse += delta * 16
		for i in player.segments.size():
			player.segments[i].modulate = Color.WHITE.lerp(Color(2.5,1.65,0.65),maxf(0,1.0-absf(i-pulse)*0.55))
		if pulse > player.segments.size()+2:
			pulse = -1.0

func _physics_process(delta):
	if not player.is_alive:
		return
	_effects(delta)
	clock += delta * (1.0 + minf(player.count_circle * 0.09, 0.54))
	grace = maxf(0, grace-delta)
	var p: Vector2 = player.position
	var relative: Vector2 = p-GATES[checkpoint]
	var forward: Vector2 = DIRECTIONS[checkpoint]
	if absf(relative.dot(forward)) <= 6 and absf(relative.cross(forward)) < 140 and player.velocity.dot(forward)>0:
		checkpoint += 1
		if checkpoint < 4:
			score += 25
		if checkpoint == 4:
			score += 150 if clean else 100
			clean = true
			checkpoint = 0
			player.set_circle(player.count_circle+1)
			_restock()
		_status()
	for pos in charms:
		if not shield and p.distance_to(pos)<18:
			shield = true
			charms.erase(pos)
			_status()
			break
	var hazard := _hazard(p)
	if grace <= 0 and not hazard.is_empty():
		if shield:
			shield = false
			clean = false
			grace = 1.1
			_status()
		else:
			cause = hazard
			player.game_over()
	ink.queue_redraw()
	relic_bar.queue_redraw()

func _danger(p: Vector2) -> bool:
	return not _hazard(p).is_empty()

func _hazard(p: Vector2) -> String:
	for pos in SPIKES:
		if _phase(pos)>2.35 and p.distance_to(pos)<30:
			return "Шипы"
	for pos in BEAMS:
		if _phase(pos)>2.35 and absf(p.x-pos.x)<66 and absf(p.y-pos.y)<9:
			return "Огненный луч"
	for pos in BLADES:
		if p.distance_to(_blade(pos))<19 or p.distance_to(pos)<12:
			return "Вращающееся лезвие"
	return ""

func _phase(pos: Vector2) -> float:
	return fposmod(clock+pos.x*0.02,3.8)

func _blade(pos: Vector2) -> Vector2:
	return pos + Vector2.from_angle(clock*2.35)*43

func _paint():
	for i in GATES.size():
		var pos: Vector2 = GATES[i]
		var d: Vector2 = DIRECTIONS[i]
		var side := d.orthogonal()
		var tint := GOLD if i == 3 else (MINT if i == checkpoint else Color("65543b"))
		ink.draw_line(pos-side*98,pos+side*98,DARK,9)
		for sign_value in [-1,1]:
			var a: Vector2 = pos + d*4*sign_value
			ink.draw_line(a-side*98,a+side*98,tint)
		for j in range(-5,6):
			var c := pos+side*j*17
			ink.draw_polyline([c-d*2-side*4,c+d*2,c-d*2+side*4],tint,2)
	for i in range(ROUTE.size()-1):
		var a: Vector2 = ROUTE[i]
		var b: Vector2 = ROUTE[i+1]
		var d := a.direction_to(b)
		var side := d.orthogonal()
		for j in range(1, int(a.distance_to(b)/100)+1):
			var c := a.lerp(b, j/(floorf(a.distance_to(b)/100)+1))
			for sign_value in [-1,1]:
				var v: Vector2 = c+side*80*sign_value
				ink.draw_polyline([v-d*4-side*5,v+d*2,v-d*4+side*5],Color("ac8e5c"),2)
	_draw_hazards(SPIKES, BEAMS, BLADES)

func _beam_axis(_pos: Vector2) -> Vector2:
	return Vector2.RIGHT

func _draw_hazards(spikes: Array, beams: Array, blades: Array):
	for pos in charms:
		ink.draw_circle(pos,15+sin(clock*4),Color("63af933a"))
		UI.shield_icon(ink,pos)
	if shield or grace>0:
		ink.draw_arc(player.position,16,0,TAU,32,MINT if shield else GOLD,2)
	for pos in spikes:
		var t := _phase(pos)
		var tint := _warning(t)
		var atlas := preload("res://sprites/crypt.png")
		ink.draw_texture_rect_region(atlas,Rect2(pos-Vector2(26,26),Vector2(53,53)),Rect2(2,258,53,53))
		ink.draw_arc(pos,21,0,TAU,32,tint,1)
		for j in 7:
			var c: Vector2 = pos + (Vector2.from_angle(j*PI/3)* (13 if j<6 else 0)).round()
			ink.draw_rect(Rect2(c-Vector2(5,2),Vector2(11,5)),Color("070508"))
			var height := 13 if t>2.35 else (6 if t>1.3 else 3)
			ink.draw_texture_rect_region(atlas,Rect2(c+Vector2(-5,3-height),Vector2(11,height)),Rect2(142,208,11,height),Color.WHITE if t>2.35 else tint)
	for pos in beams:
		var t := _phase(pos)
		var tint := _warning(t)
		var a: Vector2 = pos-_beam_axis(pos)*60
		var b: Vector2 = pos+_beam_axis(pos)*60
		for end in [a,b]:
			ink.draw_circle(end,9,DARK)
			ink.draw_circle(end,6,tint)
			ink.draw_circle(end,3,Color.WHITE)
		if t>2.35:
			ink.draw_line(a,b,Color("ff431948"),16)
			ink.draw_line(a,b,FIRE,7)
			ink.draw_line(a,b,Color("fff9a4"),3)
		else:
			ink.draw_dashed_line(a,b,tint,2,5)
	for pos in blades:
		var blade := _blade(pos)
		ink.draw_arc(pos,43,0,TAU,48,Color("ff94668f"))
		ink.draw_line(pos,blade,DARK,5)
		ink.draw_line(pos,blade,GOLD,1)
		ink.draw_circle(pos,8,DARK)
		ink.draw_circle(pos,5,FIRE)
		var teeth := PackedVector2Array()
		for j in 20:
			teeth.append(blade+Vector2.from_angle(j*PI/10-clock*6)*(15 if j%2 else 9))
		ink.draw_colored_polygon(teeth,Color("ffd8b0"))
		ink.draw_circle(blade,9,FIRE)
		ink.draw_circle(blade,5,DARK)
		ink.draw_circle(blade,3,GOLD)

func _warning(t: float) -> Color:
	if t>2.35:
		return FIRE
	if t>1.3:
		return GOLD.lerp(Color.WHITE,0.5+0.5*sin(t*24))
	return Color("6b8591")
