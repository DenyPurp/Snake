extends CanvasLayer

const UI = preload("res://scripts/ui/temple.gd")
var icons: Array
const STOP := 23
const STEP := 72
var reward: String
var reel := Control.new()
var cards: Array[Panel] = []
var title: Label
var note: Label
var take: Button
var landed := false
var finished := false
var spin: Tween

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 9
	UI.shade(self)
	var frame := UI.panel(self,Rect2(71,44,498,232),UI.GOLD)
	title = UI.label(frame,"Сундук храма",0,10,498,21,UI.GOLD,true)
	var window := Control.new()
	window.clip_contents = true
	window.position = Vector2(17,48)
	window.size = Vector2(464,76)
	frame.add_child(window)
	window.add_child(reel)
	icons = get_parent().build.ITEMS.keys()
	var deck := []
	for i in STOP+5:
		if deck.is_empty():
			deck = icons.duplicate()
			deck.shuffle()
		var id: String = deck.pop_back()
		if i==STOP:
			id = reward
		elif absi(i-STOP)==1 and id==reward:
			id = icons[(icons.find(reward)+1)%icons.size()]
		var card := UI.panel(reel,Rect2(i*STEP,5,66,66))
		UI.icon(card,id,Vector2(33,33),2.0)
		cards.append(card)
	for y in [48,124]:
		var pin := Polygon2D.new()
		pin.polygon = PackedVector2Array([Vector2(-7,0),Vector2(7,0),Vector2(0,8)])
		pin.position = Vector2(249,y)
		pin.scale.y = 1 if y==48 else -1
		pin.color = UI.GOLD
		frame.add_child(pin)
	note = UI.label(frame,"ЛКМ   ·   Пропустить прокрутку",0,139,498,14,UI.MUTED)
	take = UI.button(frame,"Забрать",_take,true)
	take.position = Vector2(159,180)
	take.size = Vector2(180,33)
	take.hide()
	_move(3.0)
	spin = create_tween().set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	spin.tween_method(_move,3.0,float(STOP),2.3)
	spin.tween_callback(_land)

func _move(value: float):
	reel.position.x = roundf(199.0-value*STEP)
	for i in cards.size():
		var brightness := clampf(1.0-absf(i-value)*0.22,0.32,1.0)
		cards[i].modulate = Color(brightness,brightness,brightness)

func _land():
	landed = true
	_move(STOP)
	cards[STOP].add_theme_stylebox_override("panel",UI.style(Color("48351e"),UI.GOLD))
	var data: Array = get_parent().build.ITEMS[reward]
	title.text = data[0]+"   ·   "+data[2]
	note.text = data[1]
	take.show()
	take.grab_focus()

func _input(event):
	if not landed and event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		spin.kill()
		_land()

func _take():
	if not landed or finished:
		return
	finished = true
	get_parent().finish_encounter(reward)
	queue_free()
