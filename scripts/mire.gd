extends "res://scripts/rings.gd"

const LIFE = preload("res://sprites/mire_life.png")
const MOSS = Color("5f7b53")
const ROOT = Color("141f25")
const OCHRE = Color("a6884a")
const RUST = Color("83473d")

func _body_hit() -> String:
	var hit = super._body_hit()
	match hit:
		"Шипы": return "Зубастая трясина"
		"Огненный луч": return "Ядовитые споры"
		"Вращающееся лезвие": return "Болотная пиявка"
	return hit

func _place(scene: PackedScene, pos: Vector2):
	var fruit = scene.instantiate()
	var sprite = fruit.get_node("Sprite2D")
	sprite.texture = LIFE
	sprite.region_enabled = true
	sprite.region_rect = Rect2(89,2,23,24)
	fruit.position = pos
	add_child(fruit)

func _draw_entrance():
	for i in 4:
		var r = int(fposmod(elapsed*18+i*19,76))
		for j in 160:
			var p = Vector2.from_angle(j*0.04)*Vector2(r,r*0.75)
			if j%31<20:
				ink.draw_rect(Rect2(p.round(),Vector2(2,1)),Color("32534a"))

func _paint():
	if not intro: _secret_road()
	if intro:
		_draw_entrance()
		return
	if shield or grace>0:
		for i in 24:
			var p = player.position+Vector2.from_angle(i*TAU/24+clock)*17
			ink.draw_rect(Rect2(p.round(),Vector2(2,2)),Color("798a92"))
	for pos in visible_spikes():
		var phase = _phase(pos)
		var stage = 2 if phase>2.35 else (1 if phase>1.3 else 0)
		ink.draw_texture_rect_region(LIFE,Rect2(pos-Vector2(26,26),Vector2(53,53)),Rect2(stage*55,29,53,53))
	for pos in beams:
		var axis = _beam_axis(pos)
		var phase = _phase(pos)
		var active = phase>2.35
		for j in range(-60,61,3):
			var p = pos+axis*j
			if active:
				ink.draw_rect(Rect2(p.round()-Vector2(4,4),Vector2(8,8)),Color("32534a"))
		for j in range(-60,60,3 if active else 9):
			var p = pos+axis*j+axis.orthogonal()*roundf(2*sin(j+clock*6))
			var tint = OCHRE if active else (RUST if phase>1.3 else MOSS)
			ink.draw_rect(Rect2(p.round()-Vector2.ONE,Vector2(3,3)),tint)
			if active:
				ink.draw_rect(Rect2((p+axis.orthogonal()*3*sin(j)).round(),Vector2(2,2)),Color("798a92"))
		for side in [-60,60]:
			_shrooms(pos+axis*side)
	for pos in blades:
		var end = _blade(pos)
		var normal = (end-pos).normalized().orthogonal()
		for layer in 3:
			for j in 35:
				var p = (pos.lerp(end,j/43.0)+normal*5*sin(j*0.2+clock*5)*sin(j*PI/34)).round()
				var w = 4+int(j/13)-layer*2
				var tint = [ROOT,Color("612638"),RUST][layer]
				if layer==2 and j%6<2: continue
				ink.draw_rect(Rect2(p-Vector2(w,w),Vector2.ONE*(w*2+1)),tint)
		_shrooms(pos)
		ink.draw_texture_rect_region(LIFE,Rect2(end-Vector2(15,15),Vector2(31,31)),Rect2(161,33,31,31))
	_landmarks()
	for p in chests:
		ink.draw_rect(Rect2(p-Vector2(13,10),Vector2(26,20)),ROOT)
		ink.draw_rect(Rect2(p-Vector2(11,8),Vector2(22,16)),Color("825337"))
		for x in [-9,6]:
			ink.draw_rect(Rect2(p+Vector2(x,-8),Vector2(3,16)),OCHRE)
		ink.draw_rect(Rect2(p-Vector2(11,2),Vector2(22,2)),ROOT)
		ink.draw_rect(Rect2(p-Vector2(3,3),Vector2(6,6)),OCHRE)
		ink.draw_rect(Rect2(p-Vector2.ONE,Vector2(2,3)),ROOT)

func _shrooms(p: Vector2):
	ink.draw_texture_rect_region(LIFE,Rect2(p-Vector2(17,12),Vector2(34,24)),Rect2(111,0,34,24))
