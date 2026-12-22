extends CanvasLayer

const UI = preload("res://scripts/ui/temple.gd")
var options: Array
var pending := ""
var resolved := false
var frame: Panel
var build

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 8
	build = get_parent().build
	options = build.offers()
	get_tree().paused = true
	UI.shade(self)
	_render()

func _render():
	if frame:
		remove_child(frame)
		frame.queue_free()
	frame = UI.panel(self,Rect2(85,10,470,300),UI.GOLD)
	var swap := not pending.is_empty()
	UI.label(frame,"Что заменить?" if swap else "Уровень %d" % build.level,0,9,470,22,UI.GOLD,true)
	var hint := "Выбери способность    ·    Слоты %d / %d" % [build.skills.size(),build.slots]
	if swap:
		hint = "Способность — %s" % build.SKILLS[pending][0]
	UI.label(frame,hint,0,39,470,13,UI.PAPER)
	var keys: Array = build.skills.keys() if swap else options
	if swap: keys.erase(build.base)
	for i in keys.size():
		var id: String = keys[i]
		var data: Array = build.SKILLS[id]
		var suffix := ""
		if swap:
			suffix = "   ·   ур. %d" % build.rank(id)
		elif build.rank(id)>0:
			suffix = "   ·   ур. %d → %d" % [build.rank(id),build.rank(id)+1]
		elif build.skills.size()==build.slots:
			suffix = "   ·   замена"
		var btn := UI.button(frame,"%d   %s%s" % [i+1,data[0],suffix],choose.bind(i))
		var y := 64+i*(37 if swap else 69)
		btn.position = Vector2(49,y)
		btn.size = Vector2(372,33)
		UI.icon(btn,id,Vector2(20,16))
		if not swap:
			UI.label(frame,data[1],0,y+35,470,12,UI.MUTED)
		if i==0:
			btn.grab_focus()
	if swap:
		var back := UI.button(frame,"Назад",_back)
		back.position = Vector2(145,255)
		back.size = Vector2(180,33)
	else:
		UI.label(frame,"Повтор сокращает перезарядку.",0,269,470,12,UI.GOLD)

func _back():
	pending = ""
	_render()

func _input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode>=KEY_1 and event.keycode<=KEY_5:
			get_viewport().set_input_as_handled()
			choose(event.keycode-KEY_1)
		elif event.keycode==KEY_ESCAPE and not pending.is_empty():
			get_viewport().set_input_as_handled()
			_back()

func choose(index: int):
	if resolved or index<0:
		return
	var replace := ""
	if pending.is_empty():
		if index>=options.size():
			return
		pending = options[index]
		if not build.rank(pending) and build.skills.size()>=build.slots:
			_render()
			return
	else:
		var swaps = build.skills.keys()
		swaps.erase(build.base)
		if index>=swaps.size():
			return
		replace = swaps[index]
	if not build.equip(pending,replace):
		return
	resolved = true
	get_parent().finish_choice(pending)
	queue_free()
