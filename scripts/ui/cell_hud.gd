extends Control

const FONT = preload("res://assets/Play-Regular.ttf")
const BOLD = preload("res://assets/Play-Bold.ttf")
const Run = preload("res://scripts/cell_run.gd")
const INK := Color("091419ee")
const LINE := Color("506460")
const PAPER := Color("f3eddc")
const GOLD := Color("f1c677")
const COOL := Color("97d7c1")
const GRAY := Color("a3b8b2")
const VIOLET := Color("e49dff")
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
	if not arena or not arena.game: return
	var g: Run = arena.game
	var cx := floorf(size.x*0.5)
	var bottom := size.y-10
	if arena.hit_time>0: draw_rect(Rect2(Vector2.ZERO,size),Color(1,0.12,0.09,arena.hit_time*0.44))
	_panel(Rect2(10,10,110,34))
	draw_texture_rect_region(arena.LIFE,Rect2(16,16,30,22),Rect2(0,0,31,23),Color(1.45,1.35,1.1))
	_label("Длина",46,31,42,12,PAPER)
	_label(str(g.segments),86,32,28,16,GOLD,true)
	_panel(Rect2(cx-64,10,128,31))
	_label("КРУГ   %d" % g.lap,cx-62,28,124,12,PAPER,true)
	draw_rect(Rect2(cx-57,33,114,3),LINE)
	draw_rect(Rect2(cx-57,33,114*g.distance/g.course.length,3),GOLD)
	var status := "Оберег активен" if g.protected else "Порча   −1 / сек"
	var ink := COOL if g.protected else VIOLET
	_panel(Rect2(size.x-144,10,134,34),ink if g.cursed else LINE)
	_label(status,size.x-144,30,134,13,ink,true)
	draw_rect(Rect2(size.x-136,36,118,3),LINE)
	draw_rect(Rect2(size.x-136,36,118*(1.0 if g.protected else g.exposure/Run.DRAIN),3),ink)
	if g.dead or arena.paused:
		var y := floorf(size.y/2)
		draw_rect(Rect2(Vector2.ZERO,size),Color("03080ca1"))
		_panel(Rect2(cx-144,y-49,288,98),GOLD)
		_label("Змей погиб" if g.dead else "Пауза",cx-144,y-18,288,19,PAPER,true)
		_label(arena.flash if g.dead else "A / D   Сменить дорожку",cx-144,y+5,288,13,arena.flash_color if g.dead else COOL)
		_label("Пробел   Заново" if g.dead else "Пробел   Продолжить    ·    R   Заново",cx-144,y+32,288,13,GOLD,true)
		return
	if arena.waiting:
		_panel(Rect2(cx-217,bottom-62,434,62))
		_label("A / D   Сменить дорожку      ·      Пробел   Начать",cx-217,bottom-41,434,14,GOLD,true)
		_label("На фиолетовых клетках змей теряет сегмент каждую секунду.",cx-217,bottom-23,434,12,PAPER)
		_label("Золотой щит снимает порчу.",cx-217,bottom-8,434,12,COOL)
		return
	if arena.flash_time>0:
		_panel(Rect2(cx-96,46,192,22))
		_label(arena.flash,cx-96,61,192,12,arena.flash_color,true)
	_panel(Rect2(cx-57,bottom-30,114,30))
	for side in [-1,1]:
		var color := PAPER if g.lane!=side and g.cooldown<=0.00001 else LINE
		_label("A" if side<0 else "D",cx+side*37-10,bottom-11,20,14,color,true)
	for j in [-1,0,1]:
		var p := Vector2(cx+12*j,bottom-16)
		draw_rect(Rect2(p-Vector2(4,4),Vector2(8,8)),ink if j==1 else GRAY,false)
	draw_circle(Vector2(cx+12*g.lateral,bottom-16),3,GOLD)
	draw_rect(Rect2(cx-49,bottom-6,98*(1.0-g.cooldown/Run.COOLDOWN),2),COOL)
	_panel(Rect2(size.x-167,bottom-25,157,25))
	_label("Esc   Пауза    ·    R   Заново",size.x-167,bottom-8,157,12,GRAY)
