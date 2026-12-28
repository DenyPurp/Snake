extends Control

const UI = preload("res://scripts/ui/temple.gd")
const ART = preload("res://sprites/crypt.png")
const BRASS := Color("ae824c")
const SOOT := Color("0d0a0af5")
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
	pickup = UI.label(self,"",225,9,190,13,UI.GOLD,true)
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
				UI.label(inventory,"Собирай гранаты для опыта" if side==0 else "Ищи сундуки на дорогах",x,90,302,12,UI.MUTED)
			var row := 0
			for key in entries:
				var y := 59+row*33
				UI.icon(inventory,key,Vector2(x+21,y+15))
				var suffix := "×%d" % entries[key]
				if key=="shield":
					suffix = "%d/%d" % [run.charges,entries[key]]
				UI.label(inventory,"%s   %s" % [data[key][0],suffix],x+39,y,258,13,UI.GOLD,true).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
				UI.label(inventory,data[key][1],x+39,y+15,258,11,UI.PAPER).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
				row += 1
	else:
		UI.label(inventory,"Книга",0,45,604,18,UI.GOLD)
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
		xp_label.text = "Ур. %d" % b.level
		draw_rect(Rect2(251,271,138,7),SOOT)
		draw_rect(Rect2(252,272,136,5),Color("473b2c"))
		draw_rect(Rect2(252,272,roundf(136*minf(1.0,float(b.xp)/b.needed())),5),UI.JADE)
		pickup.text = ""
		if run.item_timer>0:
			var data: Array = b.ITEMS[run.last_item]
			pickup.text = "+ %s ×%d" % [data[0],b.count(run.last_item)]
		elif run.hint_time>0: pickup.text="Раскол на знаке × в центре"
		elif run.gate: pickup.text=OS.get_keycode_string(run.binding(8))+"   ·   Войти в храм"
		var x: float = 320-17*(b.skills.size()-1)
		var i=0
		for id in b.skills:
			var cd = ceili(b.cooldown.get(id,0))
			var at = Vector2(x,296)
			_slot(at,id,0 if cd else 1,true)
			var key = OS.get_keycode_string(run.binding(i+2))
			draw_string(UI.BOLD,at+Vector2(-13,13),str(cd) if cd else key,HORIZONTAL_ALIGNMENT_LEFT,-1,12,UI.GOLD)
			x+=34
			i+=1
		var y=42
		for id in b.items:
			_slot(Vector2(617,y),id,b.count(id),false)
			y+=34
		var stats = ["Длина  %d"%run.player.segments.size(),"Ход  %d"%roundi(run.pace),"Поворот  %d%%"%roundi(100*run.turn_rate()),"Удача  %d"%b.luck()]
		if run.charges: stats.append("Щит  %d"%run.charges)
		if run.crown: stats.append("Венец  1")
		for j in stats.size():
			draw_rect(Rect2(7,44+j*18,99,17),SOOT)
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
