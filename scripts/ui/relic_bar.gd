extends Control

const UI = preload("res://scripts/ui/temple.gd")
const ART = preload("res://sprites/crypt.png")
const BRASS := Color("ae824c")
const SOOT := Color("0b1016ec")
var run: Node
var page: Control
var book: Button
var inventory: Panel
var xp_label: Label
var pickup: Label

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	book = Button.new()
	book.flat = true
	book.focus_mode = Control.FOCUS_NONE
	book.position = Vector2(9,9)
	book.size = Vector2(30,30)
	book.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	book.pressed.connect(_toggle)
	add_child(book)
	book.draw.connect(func():
		_frame(book,Vector2(15,15),book.is_hovered())
		book.draw_texture_rect_region(ART,Rect2(7,7,16,16),Rect2(120,208,16,16)))
	xp_label = UI.label(self,"",178,266,72,13,UI.GOLD,true)
	pickup = UI.label(self,"",120,9,400,13,UI.GOLD,true)
	pickup.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for label in [xp_label,pickup]:
		label.add_theme_constant_override("outline_size",5)
		label.add_theme_color_override("font_outline_color",SOOT)
	page = Control.new()
	page.size = Vector2(640,320)
	add_child(page)
	UI.shade(page)
	page.hide()

func _inventory():
	if inventory:
		inventory.free()
	inventory = UI.panel(page,Rect2(18,10,604,300),BRASS)
	inventory.add_theme_stylebox_override("panel",UI.style(SOOT,BRASS))
	if "build" in run:
		var b = run.build
		UI.label(inventory,"Уровень %d    ·    Опыт %d / %d" % [b.level,b.xp,b.needed()],0,9,604,18,UI.GOLD,true)
		var total := 0
		for n in b.items.values():
			total += n
		UI.label(inventory,"Умения   %d / %d" % [b.skills.size(),b.slots],0,39,302,15,UI.JADE)
		UI.label(inventory,"Предметы   ×%d" % total,302,39,302,15,UI.JADE)
		for side in 2:
			var entries: Dictionary = b.skills if side==0 else b.items
			var data: Dictionary = b.SKILLS if side==0 else b.ITEMS
			var x := 302*side
			if entries.is_empty():
				UI.label(inventory,"Собирай теневые плоды" if side==0 else "Ищи узлы на дорогах",x,90,302,12,UI.MUTED)
			var row := 0
			for key in entries:
				var y := 59+row*33
				UI.icon(inventory,key,Vector2(x+21,y+15))
				var suffix := "×%d" % entries[key]
				if key=="shield":
					suffix = "%d/%d" % [run.charges,entries[key]]
				UI.label(inventory,"%s   %s" % ["Рывок" if key=="step" and b.dash else data[key][0],suffix],x+39,y,258,13,UI.GOLD,true).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
				UI.label(inventory,data[key][1],x+39,y+15,258,11,UI.PAPER).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
				row += 1
	else:
		UI.label(inventory,"Книга",0,45,604,18,UI.GOLD)
	if "build" in run:
		UI.label(inventory,"Ход %d    ·    Поворот %d%%    ·    Удача %d"%[roundi(run.pace),roundi(100*run.turn_rate()),run.build.luck()],0,237,604,12,UI.JADE)
	var close := UI.button(inventory,"Закрыть",_toggle)
	close.position = Vector2(227,259)
	close.size = Vector2(150,33)
	close.focus_mode = Control.FOCUS_NONE

func _input(event):
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_TAB or (page.visible and event.keycode == KEY_ESCAPE):
			get_viewport().set_input_as_handled()
			_toggle()

func _toggle():
	if not run.player.is_alive or (get_tree().paused and not page.visible):
		return
	if not page.visible:
		_inventory()
	page.visible = not page.visible
	get_tree().paused = page.visible

func _frame(canvas: CanvasItem, at: Vector2, lit: bool):
	var border := UI.GOLD if lit else BRASS
	canvas.draw_rect(Rect2(at-Vector2(14,14),Vector2(28,28)),SOOT)
	canvas.draw_rect(Rect2(at-Vector2(13,13),Vector2(26,26)),border,false)
	for x in [-12,11]:
		for y in [-12,11]:
			canvas.draw_rect(Rect2(at+Vector2(x,y),Vector2(2,2)),border)

func _draw():
	if not run or not run.player.is_alive:
		return
	var active := "build" in run

	if active:
		var b = run.build
		var turn=run.available_exit() if run.has_method("available_exit") else 0
		if "marker" in run and (run.actor or turn!=0) and not page.visible:
			var where=run.marker
			var action=8
			if turn!=0 and not run.actor:
				where=run._point(run.progress,1+turn*1.85)
				action=0 if turn<0 else 1
			var at_key=(run.ink.get_global_transform_with_canvas()*where).round()
			at_key.y=clampf(at_key.y,15,305)
			var key_text=OS.get_keycode_string(run.binding(action))
			var width=maxi(22,ceili(UI.BOLD.get_string_size(key_text,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x)+8)
			for layer in [2,0]:
				var tint=Color("0b1016") if layer else Color("e3ddd1")
				var r=11+layer
				for y in range(-r,r+1):
					var half=floori(sqrt((r+0.4)*(r+0.4)-y*y))+int(width/2)-11
					draw_rect(Rect2(at_key+Vector2(-half,y),Vector2(half*2+1,1)),tint)
			draw_string(UI.BOLD,at_key+Vector2(-floor(width/2.0),5),key_text,HORIZONTAL_ALIGNMENT_CENTER,width,14,Color("0b1016"))
		xp_label.text = "Ур. %d" % b.level
		draw_rect(Rect2(251,271,138,7),SOOT)
		draw_rect(Rect2(252,272,136,5),Color("473b2c"))
		draw_rect(Rect2(252,272,roundf(136*minf(1.0,float(b.xp)/b.needed())),5),UI.JADE)
		pickup.text = ""
		if run.item_timer>0:
			var data: Array = b.ITEMS[run.last_item]
			pickup.text = "+ %s ×%d" % [data[0],b.count(run.last_item)]
		elif run.hint_time>0: pickup.text="Вода вытолкнула тебя"
		if "event_text" in run and run.event_text: pickup.text=run.event_text
		var x: float = 320-17*(b.skills.size()-1)
		var i=0
		for id in b.skills:
			var cd = ceili(b.cooldown.get(id,0))
			if id=="step": cd=ceili(run.turn_lock)
			var at = Vector2(x,296)
			_slot(at,id,0 if cd else 1,true)
			var key = OS.get_keycode_string(run.binding(i+2))
			if id=="step":
				key=OS.get_keycode_string(run.binding(0))+"/"+OS.get_keycode_string(run.binding(1))
				draw_rect(Rect2(at+Vector2(-13,15),Vector2(roundf(26*(1-run.turn_lock/b.SKILLS.step[2])),3)),UI.JADE)
			draw_rect(Rect2(at+Vector2(-13,3),Vector2(26,11)),SOOT)
			draw_string(UI.BOLD,at+Vector2(-13,13),("%.1f"%run.turn_lock if id=="step" else str(cd)) if cd else key,HORIZONTAL_ALIGNMENT_CENTER,26,10,UI.GOLD)
			x+=34
			i+=1
		var y=42
		for id in b.items:
			_slot(Vector2(617,y),id,b.count(id),false)
			y+=34
		var stats = ["Длина  %d"%run.player.segments.size()]
		if run.charges: stats.append("Щит  %d"%run.charges)
		if "toxin" in run and run.toxin:
			stats.append("Яд  %d"%run.toxin+("  %d с"%ceili(run.poison_time) if run.poison_time>0 else " / 3"))
		if run.crown: stats.append("Венец  1")
		for j in stats.size():
			draw_rect(Rect2(7,44+j*18,79,17),SOOT)
			draw_string(UI.FONT,Vector2(12,57+j*18),stats[j],HORIZONTAL_ALIGNMENT_LEFT,-1,12,UI.PAPER)

func _slot(at: Vector2, id: String, amount: int, relic: bool):
	_frame(self,at,relic)
	var tint := Color.WHITE if amount>0 else Color("695b4f")
	draw_texture_rect_region(UI.ICON_ATLAS,Rect2(at-Vector2(12,12),Vector2(24,24)),UI.region(id),tint)
	if not relic and amount!=1:
		var text := str(amount)
		var width := UI.BOLD.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x
		draw_rect(Rect2(at+Vector2(10-width,2),Vector2(width+4,13)),SOOT)
		draw_string(UI.BOLD,at+Vector2(12-width,12),text,HORIZONTAL_ALIGNMENT_LEFT,-1,11,UI.GOLD if relic else UI.JADE)
