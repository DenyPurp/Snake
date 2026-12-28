extends CanvasLayer
const UI=preload("res://scripts/ui/temple.gd")
var who=""
var small=false
const ART=preload("res://sprites/marsh.png")
func _ready():
	process_mode=Node.PROCESS_MODE_ALWAYS
	layer=9
	UI.shade(self)
	var sprite=Sprite2D.new()
	sprite.texture=ART
	sprite.region_enabled=true
	var row={"Жаба":6,"Собирательница имён":7,"Проводник":8,"Хижина":5,"Малфуриёж":10,"Грид":11}[who]
	sprite.region_rect=Rect2(0,row*64,64,64)
	sprite.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.position=Vector2(320,96)
	sprite.scale=Vector2.ONE*3
	add_child(sprite)
	if who=="Хижина":
		sprite.texture=preload("res://sprites/boathouse.png")
		sprite.region_enabled=false
		sprite.scale=Vector2.ONE
	var cycle=create_tween().set_loops()
	for frame in 4:
		if who!="Хижина": cycle.tween_callback(sprite.set_region_rect.bind(Rect2(frame*64,row*64,64,64)))
		cycle.tween_interval(0.35)
	var card=UI.panel(self,Rect2(44,190,552,118),UI.GOLD)
	UI.label(card,who,0,6,552,17,UI.GOLD)
	var words="Я записываю имена тех, кого забрала топь. Для твоего ещё рано."
	if get_parent().gate: words="Дождь смывает имена. Не дай воде добраться до последней страницы."
	if who=="Собирательница имён":
		match get_parent().quest:
			0: words="Не хватает одного имени. На западном берегу на средней полосе лежит медная бирка. Вернёшь её мне?"
			1: words="На западном берегу сверни вправо, к ближнему броду. Бирка на средней полосе."
			2: words="Вот оно… Моё имя. А я и забыла, кого искала. Возьми две нити, каждая удержит один удар."
			3: words="В моём реестре больше нет пустых строк." if not get_parent().gate else "Вода заберёт книгу. Теперь я помню имена наизусть."
	if who=="Хижина": words="На столе лежит журнал лодочника. Из трещины в камнях бьёт чистая вода. Яд покидает тело."
	if who=="Жаба": words="Какая крохотная добыча. Беги. Я люблю, когда ужин пытается уползти." if small else "Стой! Не приближайся. Трон мой, а тропа… тропу забирай."
	if who=="Проводник": words="Вихрь открыт. Войди в него, чтобы завершить забег, или останься исследовать болота."
	if who=="Малфуриёж":
		words=["Видишь, как золотится мох? Я поливаю его из колодца. Только вода там теперь чёрная.","Мой брат говорит, что я болен. Но болеет лес, а я всего лишь слышу, как он растёт.","Соль отпугивает стражей. Спрячь её под чешуёй, пока не пройдёшь корни."].pick_random()
	var can_give=false
	if who=="Грид":
		var amount=get_parent().gifts+1
		var stock=get_parent().build.items.values().reduce(func(a,b): return a+b,0)
		can_give=stock>=amount
		words="Кожа опять треснула. Поделишься находками? Возьму первые из сумки. Нужно %d, у тебя %d."%[amount,stock]
	var body=UI.label(card,"",20,29,512,14)
	body.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	body.text=words
	body.size=Vector2(512,44)
	var travel=who=="Проводник" or can_give
	var b=UI.button(card,"Отказать" if can_give else "Остаться" if travel else "Уйти",finish.bind(false))
	b.position=Vector2(93 if travel else 191,76)
	b.size.x=170
	if travel:
		var go=UI.button(card,"Отдать" if can_give else "Завершить",finish.bind(true),true)
		go.position=Vector2(287,76)
		go.size.x=170

func finish(go):
	get_parent().farewell(who,go,small)
	queue_free()
