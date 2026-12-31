extends "res://scripts/ui/cell_hud.gd"

const Risk = preload("res://scripts/risk_run.gd")
const WARN := Color("ff826e")
const ICE := Color("94e5ff")
const Tile = Run.Terrain

func _legend(cx: float, y: float):
	_label("Лёд",cx-256,y,136,13,ICE,true)
	_label("Один поворот" if arena.run.growth.ranks[Item.FANG]>0 else "Только прямо",cx-256,y+15,136,12,PAPER)
	_label("Угли",cx-118,y,194,13,WARN,true)
	_label("−1 сегмент или щит",cx-118,y+15,194,12,PAPER)
	_label("Родник",cx+78,y,178,13,COOL,true)
	_label("%d с без порчи" % arena.run.spring_time,cx+78,y+15,178,12,PAPER)

func _draw():
	if not arena or not arena.game: return
	var g: Risk = arena.game
	var growth := g.growth
	var cx := floorf(size.x*0.5)
	var bottom := size.y-10
	if arena.hit_time>0: draw_rect(Rect2(Vector2.ZERO,size),Color(1,0.12,0.09,arena.hit_time*0.44))
	_panel(Rect2(10,9,88,35))
	draw_texture_rect_region(arena.LIFE,Rect2(14,16,30,22),Rect2(0,0,31,23),Color(1.45,1.35,1.1))
	_label(str(g.segments),43,32,24,13 if g.segments>=100 else 16,PAPER,true)
	var charges := growth.shields+growth.wards+growth.armor+int(growth.ash_ready)
	draw_polyline([Vector2(70,21),Vector2(78,18),Vector2(86,21),Vector2(85,30),Vector2(78,36),Vector2(71,30),Vector2(70,21)],COOL if charges else LINE,1.5)
	_label(str(charges),69,30,18,11,COOL if charges else GRAY,true)
	_panel(Rect2(105,9,147,35))
	_label("Ур. %d" % growth.level,108,27,51,14,GOLD,true)
	_label("Опыт  %d / %d" % [growth.xp,growth.required],159,26,89,12,PAPER)
	draw_rect(Rect2(114,33,129,5),LINE)
	draw_rect(Rect2(114,33,129*growth.xp/growth.required,5),COOL)
	_panel(Rect2(cx-56,9,112,35))
	_label("КРУГ   %d" % g.lap,cx-56,29,112,12,PAPER,true)
	draw_rect(Rect2(cx-48,35,96,3),LINE)
	draw_rect(Rect2(cx-48,35,96*g.distance/g.course.length,3),GOLD)
	_panel(Rect2(size.x-249,9,97,35))
	_label("%02d:%02d" % [int(g.elapsed/60),int(g.elapsed)%60],size.x-247,30,44,12,GRAY)
	_label("×%.2f" % (g.speed/Run.SPEED),size.x-203,30,49,13,GOLD,true)
	var t := g.exposure/g.curse_time
	var ink := VIOLET if t<0.7 else WARN
	var status := "Порча" if not g.cursed else "До урона   %.1f с" % maxf(0,g.curse_time-g.exposure)
	if g.blessing>0:
		status = "Родник   %.1f с" % g.blessing
		ink = COOL
		t = g.blessing/g.spring_time
	if g.ground==Tile.ICE:
		ink = ICE
		status = "Лёд   ·   Прямо" if g.ice_locked else "Клык   ·   Поворот"
		t = 1.0
	_panel(Rect2(size.x-144,9,134,35),ink if g.cursed else LINE)
	_label(status,size.x-144,29,134,13,ink,true)
	draw_rect(Rect2(size.x-136,35,118,3),LINE)
	draw_rect(Rect2(size.x-136,35,118*t,3),ink)
	if growth.choosing and not g.dead:
		_offers(growth,cx)
		return
	if arena.paused and not g.over:
		_pause(g,cx)
		return
	if g.over:
		var y := floorf(size.y/2)
		draw_rect(Rect2(Vector2.ZERO,size),Color("03080ca1"))
		_panel(Rect2(cx-163,y-61,326,122),GOLD)
		var title := "Змей погиб   ·   Круг %d" % g.lap
		_label(title,cx-163,y-31,326,20,PAPER,true)
		_label("Ур. %d    ·    Яблок %d    ·    Рекорд ур. %d" % [growth.level,growth.picked,arena.best],cx-163,y-6,326,14,GOLD,true)
		_label(arena.flash,cx-163,y+15,326,12,WARN)
		_label("Пробел   Заново",cx-163,y+43,326,13,PAPER,true)
		return
	if arena.waiting:
		_panel(Rect2(cx-228,50,456,37))
		_label("Собери две цепочки яблок для первого повышения",cx-228,65,456,14,GOLD,true)
		_label("На льду, углях и в порче яблоко даёт 4 опыта. На камне и у родника — 3.",cx-228,80,456,12,PAPER)
		_panel(Rect2(cx-260,bottom-62,520,62))
		_legend(cx,bottom-46)
		_label("A / D   Сменить дорожку     ·     Пробел   Начать     ·     Esc   Пауза",cx-258,bottom-9,516,13,GOLD,true)
		return
	if arena.flash_time>0:
		_panel(Rect2(10,bottom-26,185,26))
		_label(arena.flash,10,bottom-9,185,11,arena.flash_color,true)
	_panel(Rect2(cx-57,bottom-30,114,30))
	for side in [-1,1]:
		var color := PAPER if g.lane!=side and g.cooldown<=0.00001 and not g.ice_locked else LINE
		_label("A" if side<0 else "D",cx+side*37-10,bottom-11,20,14,color,true)
	for j in [-1,0,1]:
		var p := Vector2(cx+12*j,bottom-16)
		var tile := g.terrain_at(roundi(g.distance/g.pitch)%Run.COLUMNS,j)
		var tint: Color = [GRAY,VIOLET,ICE,WARN,COOL][tile]
		draw_rect(Rect2(p-Vector2(4,4),Vector2(8,8)),tint,false)
	draw_circle(Vector2(cx+12*g.lateral,bottom-16),3,GOLD)
	draw_rect(Rect2(cx-49,bottom-6,98*(1.0-g.cooldown/g.turn_interval),2),COOL)
	_panel(Rect2(size.x-167,bottom-25,157,25))
	_label("Esc   Пауза    ·    R   Заново",size.x-167,bottom-8,157,12,GRAY)

const Growth = Risk.Growth
const Item = Growth.Item
const COLORS := [Color("dcacff"),Color("91e7cc"),Color("91deff"),Color("ffa279"),
	Color("afea98"),Color("ffc267"),Color("ddb384"),Color("79dcff")]

func card_rect(i: int) -> Rect2:
	return Rect2(floorf(size.x*0.5)-88+(i-1)*188,floorf(size.y*0.5)-76,176,160)

func _offers(g: Growth, cx: float):
	var y := floorf(size.y*0.5)
	draw_rect(Rect2(Vector2.ZERO,size),Color("030b10d8"))
	_label("Уровень %d    ·    +1 сегмент" % g.level,cx-250,y-110,500,21,GOLD,true)
	var subtitle := "Выбери один предмет"
	_label(subtitle,cx-250,y-89,500,14,PAPER)
	for i in 3:
		var id: int = g.offers[i]
		var item: Array = Growth.ITEMS[id]
		var r := card_rect(i)
		var x := r.position.x
		var tint: Color = COLORS[id]
		var active: bool = i==arena.selected
		_panel(r,tint if active else LINE)
		draw_rect(r.grow(-4),Color(tint,0.11 if active else 0.035))
		if active: draw_rect(r.grow(-3),Color(tint,0.6),false,1)
		draw_rect(Rect2(x+10,y-65,20,20),tint if active else LINE)
		_label(str(i+1),x+10,y-50,20,14,INK if active else PAPER,true)
		var badge := "Заряды" if item[3]==0 else "На забег"
		if item[3]>1: badge = "Ранг %d / %d" % [g.ranks[id]+1,item[3]]
		_label(badge,x+77,y-51,90,11,tint,true)
		_icon(id,Vector2(x+88,y-24),tint)
		_label(item[0],x+4,y+12,168,15,PAPER,true)
		draw_line(Vector2(x+30,y+22),Vector2(x+146,y+22),Color(tint,0.5))
		_label(item[1],x+3,y+42,170,13,PAPER)
		_label(item[2],x+3,y+59,170,13,tint,true)
	_label("1 / 2 / 3   Взять предмет     ·     Или нажми на карточку",cx-270,y+109,540,13,PAPER)

func _icon(id: int,p: Vector2,c: Color):
	draw_set_transform(p)
	draw_circle(Vector2.ZERO,22,Color(c,0.08))
	draw_arc(Vector2.ZERO,22,0,TAU,32,Color(c,0.45),1)
	var dark := c.darkened(0.52)
	match id:
		Item.SCALE,Item.BARK:
			for i in (3 if id==Item.SCALE else 1):
				var z := 14-i*4
				draw_colored_polygon([Vector2(-z,-z*0.67),Vector2(0,-z),Vector2(z,-z*0.67),Vector2(z-2,z*0.38),Vector2(0,z),Vector2(-z+2,z*0.38)],c if i%2==0 else dark)
			if id==Item.BARK:
				for x in [-7,0,7]:
					draw_line(Vector2(x,-8),Vector2(x,10-abs(x)),dark,2)
		Item.TENDON:
			for x in [-12,-3,6]:
				draw_polyline([Vector2(x,-10),Vector2(x+8,0),Vector2(x,10)],c,3)
		Item.FANG:
			draw_colored_polygon([Vector2(-11,-13),Vector2(12,-10),Vector2(8,3),Vector2(-9,16),Vector2(-3,0)],c)
			draw_colored_polygon([Vector2(-9,16),Vector2(2,-7),Vector2(12,-10),Vector2(8,3)],dark)
		Item.ASH:
			draw_colored_polygon([Vector2(-15,12),Vector2(-7,-12),Vector2(7,-12),Vector2(15,12),Vector2(0,8)],c)
			draw_colored_polygon([Vector2(-6,11),Vector2(0,-9),Vector2(6,11)],dark)
			draw_circle(Vector2(0,-9),4,GOLD)
		Item.ROOT:
			draw_line(Vector2(0,-6),Vector2(0,14),c,3)
			for k in [-1,1]:
				draw_colored_polygon([Vector2(0,0),Vector2(5*k,-11),Vector2(14*k,-13),Vector2(11*k,-4)],c)
				draw_polyline([Vector2(0,1),Vector2(k*7,6),Vector2(k*10,12)],c,2)
		Item.RESIN,Item.DEW:
			draw_colored_polygon([Vector2(0,-16),Vector2(11,2),Vector2(9,10),Vector2(0,15),Vector2(-9,10),Vector2(-11,2)],c)
			draw_colored_polygon([Vector2(0,-16),Vector2(11,2),Vector2(9,10),Vector2(0,15)],dark)
			draw_circle(Vector2(-4,3),2,PAPER)
	draw_set_transform(Vector2.ZERO)

func _pause(g: Risk,cx: float):
	var y := floorf(size.y*0.5)
	var a := g.growth
	draw_rect(Rect2(Vector2.ZERO,size),Color("03080ca1"))
	_panel(Rect2(cx-264,y-117,528,234),GOLD)
	_label("Пауза    ·    Уровень %d" % a.level,cx-250,y-92,500,17,PAPER,true)
	var xp_note := "Камень и родник   +3 опыта      ·      Лёд, угли и порча   +4 опыта"
	_label(xp_note,cx-250,y-72,500,13,COOL)
	_label("Порча отнимает сегмент при заполнении шкалы.",cx-250,y-54,500,12,VIOLET)
	_legend(cx,y-34)
	draw_line(Vector2(cx-244,y-8),Vector2(cx+244,y-8),LINE)
	for i in 8:
		var value := "—"
		if a.ranks[i]>0: value = str(a.ranks[i])
		if i==Item.RESIN: value = str(a.armor)
		if i==Item.BARK: value = str(a.shields)
		if i==Item.DEW: value = str(a.wards)
		if i==Item.ASH and a.ranks[i]>0: value = "готов" if a.ash_ready else "израсходован"
		_label("%s   ·   %s" % [Growth.ITEMS[i][0],value],cx-253+int(i/4)*253,y+10+(i%4)*17,253,12,COLORS[i] if a.ranks[i]>0 else GRAY)
	_label("Пробел   Продолжить    ·    R   Заново",cx-250,y+97,500,13,GOLD,true)
