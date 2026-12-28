extends Control

const UI = preload("res://scripts/ui/temple.gd")
const GOLD := UI.GOLD
var sparks := Node2D.new()
var clock := 0.0
var buttons := VBoxContainer.new()
var help := Control.new()
var back: Button
var profile := preload("res://scripts/progression.gd").new()
var sheet: Panel
var capture = -1
var tab=0
const KEYS=[KEY_A,KEY_D,KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_E]
const ACTIONS=["Влево","Вправо","Поворот","Умение 2","Умение 3","Умение 4","Умение 5","Умение 6","Действие"]

func _ready():
	add_child(sparks)
	sparks.draw.connect(_paint)
	add_child(buttons)
	buttons.position = Vector2(39,109)
	buttons.size.x = 214
	buttons.add_theme_constant_override("separation",6)
	var play=UI.button(buttons,"Начать забег",func(): get_tree().change_scene_to_file("res://scenes/mire.tscn"),true)
	UI.button(buttons,"Настройки",_settings)
	UI.button(buttons,"Кодекс",_codex.bind(0))
	UI.button(buttons,"Выход",func(): get_tree().quit())
	add_child(help)
	help.size=Vector2(640,320)
	UI.shade(help)
	_close()
	play.grab_focus()

func _base_mode():
	if profile.story and not profile.seen.has("hut"):
		_codex(2,"step")
		return
	profile.dash=not profile.dash
	profile.save()
	_settings()

func _close():
	help.hide()
	buttons.show()
	buttons.get_child(0).grab_focus()
	capture=-1

func _btn(t,x,y,w,fn,lit=false):
	var b=UI.button(sheet,t,fn,lit)
	b.position=Vector2(x,y)
	b.size=Vector2(w,33)
	b.add_theme_font_size_override("font_size",13)
	return b

func _open():
	buttons.hide()
	help.show()
	if sheet: sheet.queue_free()
	sheet=UI.panel(help,Rect2(18,9,604,302),GOLD)
	_btn("Назад",468,259,120,_close)

func _key(i):
	return profile.cfg.get_value("keys",str(i),KEYS[i])

func _input(event):
	if not help.visible or not event is InputEventKey or not event.pressed or event.echo: return
	if event.keycode==KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_close()
	elif capture>=0:
		get_viewport().set_input_as_handled()
		var k = event.physical_keycode if event.physical_keycode else event.keycode
		if k in [KEY_LEFT,KEY_RIGHT,KEY_TAB]: return
		for i in KEYS.size():
			if _key(i)==k: profile.cfg.set_value("keys",str(i),_key(capture))
		profile.cfg.set_value("keys",str(capture),k)
		profile.save()
		capture=-1
		_settings()

func _settings():
	_open()
	UI.label(sheet,"Настройки",0,10,604,20,GOLD)
	UI.label(sheet,"Громкость",15,49,100)
	var slider=HSlider.new()
	slider.position=Vector2(120,49)
	slider.size=Vector2(160,20)
	slider.value=profile.cfg.get_value("settings","volume",80)
	slider.value_changed.connect(func(v):
		AudioServer.set_bus_volume_linear(0,v/100.0)
		profile.cfg.set_value("settings","volume",v)
		profile.save())
	sheet.add_child(slider)
	_btn("Полный экран   ·   "+("да" if get_window().mode==Window.MODE_FULLSCREEN else "нет"),328,41,248,func():
		var full=get_window().mode!=Window.MODE_FULLSCREEN
		get_window().mode=Window.MODE_FULLSCREEN if full else Window.MODE_WINDOWED
		profile.cfg.set_value("settings","full",full)
		profile.save()
		_settings())
	for i in KEYS.size():
		if i==2:
			_btn("Рывок  ·  0,5 с" if profile.dash else "Поворот  ·  0,5 с",398,96,179,_base_mode)
			continue
		var title=ACTIONS[i]+"    "+OS.get_keycode_string(_key(i))
		_btn("Нажми клавишу" if capture==i else title,22+i%3*188,96+int(i/3)*43,179,_listen.bind(i),capture==i)
	UI.label(sheet,"Tab — снаряжение     ·     Esc — пауза     ·     ← / → — смена дороги",0,232,604,12,UI.MUTED)

func _listen(i):
	capture=i
	_settings()

func _codex(which,id=""):
	tab=which if profile.story else maxi(1,which)
	_open()
	for i in range(0 if profile.story else 1,3):
		_btn(["Записки","Предметы","Способности"][i],21+189*i if profile.story else 21+282*(i-1),13,181 if profile.story else 274,_codex.bind(i),tab==i)
	var data=[profile.NOTES,profile.ITEMS,profile.SKILLS][tab]
	if id=="": id=data.keys()[0]
	var i=0
	for key in data:
		var b=_btn("",20+(i%3)*59,61+int(i/3)*46,52,_codex.bind(tab,key),id==key)
		var spr=UI.icon(b,key if tab else "wisdom",Vector2(26,16))
		if not profile.seen.has(key): spr.modulate=Color("090d11")
		i+=1
	var known=profile.seen.has(id)
	var title=data[id][0] if known else "Не открыто"
	var art=UI.icon(sheet,id if tab else "wisdom",Vector2(249,91),2)
	if not known: art.modulate=Color("090d11")
	UI.label(sheet,title,278,78,300,18,GOLD,true)
	var desc=data[id][1]
	if not known:
		desc={"blood":"Найди записку Собирательницы.","salt":"Собери пять плодов.","bounty":"???","wall":"???"}.get(id,["Найди в пути.","Получи из Узла Умбры.","Выбери при повышении уровня."][tab])
		if not profile.story and tab==2: desc="Выбери при повышении уровня."
	elif tab==1:
		desc+="\n"+data[id][2]+"   ·   До 3 копий\n\n"+data[id][3]
	elif tab==2:
		desc+="\nПерезарядка   ·   %s с"%str(data[id][2]).replace(".",",")
	if id=="step" and profile.story: desc+="\nПрочти журнал лодочника, чтобы менять поворот на быстрый рывок в настройках."
	UI.paragraph(sheet,desc,Rect2(212,109,361,136),14)
	UI.label(sheet,"Кодекс    ·    %d / %d"%[data.keys().filter(func(k): return profile.seen.has(k)).size(),data.size()],10,266,180,13,UI.JADE)

func _process(delta):
	clock += delta
	sparks.queue_redraw()

func _paint():
	for i in 48:
		var y := fposmod(i * 83 - clock * (6 + i % 9), 320)
		var x := 275 + i * 137 % 355 + sin(clock + i) * 6
		sparks.draw_circle(Vector2(x,y), 0.9, Color(1,0.84,0.38,0.5 + 0.45*sin(clock*2+i)))
	_word("UROBOROS", 35, 4, 1, GOLD)
	_word("CODEX", 82, 2, 3, UI.JADE)
	for x in [49, 201]:
		sparks.draw_line(Vector2(x,89),Vector2(x+42,89),GOLD)

# Seven rows per letter. Repeated glyphs share the same pixel pattern.
const GLYPHS := {
	"U":[17,17,17,17,17,17,14],
	"R":[30,17,17,30,20,18,17],
	"O":[14,17,17,17,17,17,14],
	"B":[30,17,17,30,17,17,30],
	"S":[15,16,16,14,1,1,30],
	"C":[15,16,16,16,16,16,15],
	"D":[30,17,17,17,17,17,30],
	"E":[31,16,16,30,16,16,31],
	"X":[17,17,10,4,10,17,17]
}

func _word(word: String, top: int, unit: int, gap: int, tint: Color):
	var left := 146.0 - (word.length() * (5+gap) - gap) * unit * 0.5
	for letter in word:
		for row in 7:
			for col in 5:
				if GLYPHS[letter][row] & (16 >> col):
					sparks.draw_rect(Rect2(left+col*unit,top+row*unit,unit,unit),tint)
		left += (5+gap)*unit
