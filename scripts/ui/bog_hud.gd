extends Control

const FONT = preload("res://assets/Play-Regular.ttf")
const BOLD = preload("res://assets/Play-Bold.ttf")
const Run = preload("res://scripts/bog_run.gd")
const INK := Color("091419ee")
const LINE := Color("506460")
const PAPER := Color("f3eddc")
const GOLD := Color("f1c677")
const COOL := Color("97d7c1")
const GRAY := Color("a3b8b2")
const RED := Color("ff826e")
const MARKS := [COOL, Color("cda36c"), Color("ff9957"), Color("ff5266")]
var arena

func _label(s: String, x: float, y: float, w: float, px: int, color: Color, bold := false):
	var f := BOLD if bold else FONT
	draw_string(f,Vector2(roundf(x),roundf(y)),s,HORIZONTAL_ALIGNMENT_CENTER,w,px,color)

func _panel(r: Rect2, line := LINE):
	draw_rect(r,INK)
	draw_rect(r,line,false,1)
	for p in [r.position, r.end-Vector2(2,2)]:
		draw_rect(Rect2(p,Vector2(2,2)),GOLD)

func _draw():
	if not arena: return
	var g: Run = arena.game
	var cx := floorf(size.x*0.5)
	var cy := floorf(size.y*0.5)
	if g.at_exit:
		_exit_choice(g,cx,cy)
		return
	if arena.held or g.dead or g.won:
		_summary(g,cx,cy)
		return
	if g.intro>0:
		if g.intro>1.1:
			_label("Б О Л О Т А   З А Б Ы Т Ь Я",0,46,size.x,16,PAPER,true)
			_panel(Rect2(cx-195,size.y-84,390,69))
			_label("Пройди %d кругов и войди в вихрь" % Run.EXIT_LAP,0,size.y-63,size.x,14,GOLD,true)
			_label("A / D   Повторный поворот во время КД стоит 1 сегмент",0,size.y-43,size.x,12,PAPER)
			_label("Пробел   Рывок за 1 сегмент • золотая метка вернёт его",0,size.y-27,size.x,12,PAPER)
		return
	if arena.hit_time>0: draw_rect(Rect2(Vector2.ZERO,size),Color(1,0.12,0.09,arena.hit_time*0.29))
	_panel(Rect2(10,10,122,39))
	draw_texture_rect_region(arena.LIFE,Rect2(16,16,31,23),Rect2(0,0,31,23),Color(1.45,1.35,1.1))
	_label(str(g.segments),48,30,23,17,GOLD,true)
	_label(["Малый","Средний","Большой"][g.size_index],71,29,55,11,PAPER,true)
	for j in 10:
		var color := COOL if j < g.segments else Color("344347")
		if g.size_index == 2: color = GOLD
		draw_rect(Rect2(17+j*11,39,9,4),color)
	_panel(Rect2(10,51,122,22))
	_label("Запас",13,66,50,12,PAPER,true)
	_label("%d" % maxi(0,g.segments-1),62,66,26,12,GOLD,true)
	draw_texture_rect_region(arena.LIFE,Rect2(89,54,15,16),Rect2(89,2,23,24),Color(1.6,1.3,1.2))
	_label(str(g.apples),104,66,24,12,COOL,true)
	_panel(Rect2(cx-64,10,128,26))
	_label("КРУГ  %d" % g.lap,cx-62,27,64,12,PAPER,true)
	draw_rect(Rect2(cx+3,16,1,13),LINE)
	var speed_color := RED if g.surge_left > 0 else COOL
	for x in [cx+12,cx+17]:
		draw_polyline([Vector2(x,18),Vector2(x+4,22),Vector2(x,26)],speed_color,2)
	_label(str(roundi(g.speed)),cx+24,27,36,13,speed_color,true)
	draw_rect(Rect2(cx-59,32,118,2),Color("344347"))
	draw_rect(Rect2(cx-59,32,118*g.s/g.course.length,2),GOLD)
	var goal := "Вихрь на финише" if g.portal_open else "Пройдено   %d / %d" % [g.lap-1,Run.EXIT_LAP]
	_panel(Rect2(size.x-146,10,136,30))
	_label(goal,size.x-146,27,136,12,COOL if g.portal_open else GOLD,true)
	for i in Run.EXIT_LAP:
		var x := size.x-137+i*24
		draw_rect(Rect2(x,33,21,3),COOL if i < g.lap-1 else LINE)
		if i == g.lap-1: draw_rect(Rect2(x,33,21*g.s/g.course.length,3),GOLD)
	_preview(g)
	var y := size.y-40
	var cd := g.cooldown / g.active_cd
	_panel(Rect2(cx-46,y,92,31))
	for side in [-1,1]:
		var x: float = cx+side*30
		var ready: bool = g.lane!=side and (cd<=0.00001 or g.segments>1)
		_label("A" if side<0 else "D",x-10,y+19,20,15,(PAPER if cd<=0.00001 else GOLD) if ready else LINE,true)
		var a := Vector2(x-side*12,y+14)
		draw_polyline([a+Vector2(-side*4,-4),a,a+Vector2(-side*4,4)],GOLD if ready else LINE,2)
	if cd>0:
		_label("%.1f" % snappedf(ceilf(g.cooldown*10)/10,0.1),cx-16,y+18,32,10,GOLD)
	else:
		draw_colored_polygon([Vector2(cx,y+8),Vector2(cx+4,y+14),Vector2(cx,y+20),Vector2(cx-4,y+14)],COOL)
	draw_rect(Rect2(cx-40,y+25,80*(1-cd),2),COOL if cd<=0 else GOLD)
	var can_pay := g.segments > 1
	var dash_ready := g.dash_cd <= 0.00001 and can_pay
	var timing := false
	if dash_ready:
		for token in g.tokens:
			if g.dash_window(token):
				timing = true
				break
	var dash_color := GOLD if timing or g.dash_left>0 else COOL if dash_ready else GRAY
	_panel(Rect2(10,y,168,31),dash_color if timing else LINE)
	draw_rect(Rect2(16,y+5,57,18),GOLD if timing else Color("203439"))
	_label("ПРОБЕЛ",16,y+18,57,11,INK if timing else PAPER,true)
	var text := "Рывок   −1"
	if g.dash_left>0: text = "Рывок"
	elif not can_pay: text = "Нет запаса"
	elif not dash_ready: text = "%.1f с" % (ceilf(g.dash_cd*10)*0.1)
	elif timing: text = "Жми сейчас!"
	_label(text,74,y+18,100,12,dash_color,true)
	draw_rect(Rect2(16,y+25,156*(1.0-g.dash_cd/Run.DASH_CD),2),dash_color if can_pay else LINE)
	_panel(Rect2(size.x-178,y,168,31))
	var pay := cd>0.00001
	var price := "Бесплатно" if not pay else ("−1 сегмент" if can_pay else "Подожди")
	_label("Поворот",size.x-176,y+19,72,12,PAPER,true)
	_label(price,size.x-104,y+19,92,12,COOL if not pay else GOLD if can_pay else RED,true)
	if g.perfect_left>0 and not g.blocked and arena.hit_time <= 0:
		_panel(Rect2(cx-85,y-26,170,22),COOL)
		_label("Идеально!   ·   %s с" % str(snappedf(g.active_cd,0.01)).replace(".",","),cx-85,y-11,170,12,COOL,true)
	if g.blocked or arena.flash_time>0:
		var msg: String = arena.flash
		if g.blocked:
			msg = "Завал   ·   Смените дорожку"
			if arena.flash_time > 0: msg = "−1 сегмент   ·   " + msg
		var w := ceilf(BOLD.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x)+24
		_panel(Rect2(cx-w/2,43,w,23))
		_label(msg,cx-w/2,59,w,12,GOLD if arena.hit_time<=0 else RED,true)

func _summary(g: Run,cx: float,cy: float):
	draw_rect(Rect2(Vector2.ZERO,size),Color("050c12d9"))
	var mid := Vector2(cx,cy-4)
	var box := Rect2(mid-Vector2(210,108),Vector2(420,216))
	_panel(box.grow(2))
	var ratio := Vector2(10.95,13.7)
	var crop := Rect2(g.course.ORIGIN-box.size*ratio*0.5,box.size*ratio)
	draw_texture_rect_region(arena.get_node("Marsh").texture,box,crop,Color("98a69f"))
	for lane in [-1,0,1]:
		var line := PackedVector2Array()
		for s in range(0,int(g.course.length)+1,16):
			line.append(mid+g.course.at(s,lane)/ratio)
		draw_polyline(line,Color("a98f6a"),2.5,true)
	for t in g.tokens:
		if not t.active: continue
		var p := mid+t.pos/ratio
		draw_circle(p,3,INK)
		draw_circle(p,1.9,MARKS[t.kind])
	var here := mid+g.head/ratio
	draw_circle(here,6,INK)
	draw_circle(here,5,PAPER,false,1.5,true)
	draw_circle(here,2.4,GOLD)
	_label("Путь окончен" if g.dead else ("Болота пройдены" if g.won else "Болота забытья"),0,cy-124,size.x,21,PAPER,true)
	draw_rect(Rect2(cx-103,mid.y-14,206,38),INK)
	_label("Круг %d   ·   Длина %d   ·   Яблок %d" % [g.lap,g.segments,g.apples],0,mid.y+1,size.x,12,GOLD,true)
	_label(g.cause if g.dead else ("Выход найден" if g.won else "Пауза"),0,mid.y+16,size.x,11,RED if g.dead else COOL)
	for i in 4:
		var x: float = cx-208+i*106
		draw_circle(Vector2(x,cy+119),3,MARKS[i])
		_label(["Плод  +1","Завал  −1","Тернии  −1","Бездна"][i],x+5,cy+123,83,12,PAPER)
	_label("Пробел   Новый забег" if g.dead or g.won else "Esc   Продолжить      ·      R   Заново",0,cy+148,size.x,13,GOLD,true)
	var x := cx-315
	var y := cy-109
	_panel(Rect2(x,y,98,220))
	_label("Поворот",x,y+23,98,13,COOL,true)
	var info := ["A / D","КД 1 с","","До конца КД","−1 сегмент","","Бирюзовая","метка","","Уклонись","для КД 0,5 с"]
	for i in info.size():
		_label(info[i],x,y+44+i*15,98,11,COOL if i in [6,7] else PAPER)
	x = cx+217
	_panel(Rect2(x,y,98,220))
	_label("Рывок",x,y+23,98,13,GOLD,true)
	info = ["Пробел","−1 сегмент","","Пробивает","ловушки","","Золотая","метка","","Пробей цель","и верни","сегмент"]
	for i in info.size():
		_label(info[i],x,y+44+i*15,98,11,GOLD if i in [6,7] else PAPER)

# Read the next three rows from the same tokens as collision detection.
# The nearest row is at the bottom, above the player's lane marker.
func _preview(g: Run):
	var x := size.x-96
	_panel(Rect2(x,43,86,80))
	draw_rect(Rect2(x+31+24*g.lane,48,22,58),Color("8befca20"))
	for j in 3:
		for i in 3:
			draw_rect(Rect2(x+9+24*i,50+20*j,20,16),Color("58707336"))
	var row := -1
	var dist := -INF
	for t in g.tokens:
		if not t.active or t.s < g.s-Run.HIT_REACH: continue
		if t.s != dist:
			row += 1
			if row >= 3: break
			dist = t.s
		var p := Vector2(x+43+24*t.lane,98-20*row)
		if t.kind == Run.Kind.FRUIT:
			draw_texture_rect_region(arena.LIFE,Rect2(p-Vector2(6,6),Vector2(12,12)),Rect2(89,2,23,24),Color(1.7,1.4,1.3))
		elif t.kind == Run.Kind.LOG:
			draw_rect(Rect2(p-Vector2(7,3),Vector2(14,6)),MARKS[t.kind])
			for offset in [-4,3]: draw_rect(Rect2(p+Vector2(offset,-3),Vector2(2,6)),INK)
		elif t.kind == Run.Kind.THORNS:
			for offset in [-5,0,5]:
				var a := p+Vector2(offset,0)
				draw_colored_polygon([a+Vector2(-2,4),a+Vector2(0,-5),a+Vector2(2,4)],MARKS[t.kind])
		else:
			draw_circle(p,6,MARKS[t.kind])
			draw_circle(p,3.5,INK)
		if g.dash_window(t): draw_rect(Rect2(p-Vector2(10,8),Vector2(20,16)),GOLD,false,1)
		elif g.in_window(t): draw_rect(Rect2(p-Vector2(10,8),Vector2(20,16)),COOL,false,1)
	var head := Vector2(x+43+24*g.lateral,110)
	draw_colored_polygon([head+Vector2(0,-4),head+Vector2(-5,4),head+Vector2(5,4)],COOL)
	_panel(Rect2(x,126,86,18))
	_label("Esc   Карта",x,139,86,11,GRAY)

func exit_rect(i: int) -> Rect2:
	return Rect2(floorf(size.x*0.5)-177+183*i,floorf(size.y*0.5)+33,171,36)

func _exit_choice(g: Run,cx,cy):
	draw_rect(Rect2(Vector2.ZERO,size),Color("050c12b0"))
	_panel(Rect2(cx-200,cy-94,400,188),GOLD)
	_label("Вихрь открыт",0,cy-57,size.x,24,COOL,true)
	_label("Круг %d    ·    Яблок %d    ·    Длина %d" % [g.lap,g.apples,g.segments],0,cy-27,size.x,14,PAPER)
	_label("Заверши забег с победой или пройди ещё круг.",0,cy+6,size.x,13,GOLD)
	for i in 2:
		var r := exit_rect(i)
		var over := r.has_point(get_local_mouse_position())
		_panel(r,GOLD if over else LINE)
		if over: draw_rect(r.grow(-1),Color(GOLD,0.12))
		_label("1    Войти в вихрь" if i==0 else "2    Ещё круг",r.position.x,r.position.y+23,r.size.x,14,COOL if i==0 else PAPER,true)
