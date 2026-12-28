extends RefCounted

const FONT = preload("res://assets/Play-Regular.ttf")
const BOLD = preload("res://assets/Play-Bold.ttf")
const GOLD := Color("ffda8d")
const JADE := Color("85f5ce")
const PAPER := Color("e2f5e9")
const MUTED := Color("a3c6c1")
const EDGE := Color("47736a")
const INK := Color("05191df5")

static func style(fill: Color, edge: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = edge
	s.set_border_width_all(1)
	s.set_corner_radius_all(5)
	return s

static func panel(parent: Node, rect: Rect2, edge := EDGE) -> Panel:
	var box := Panel.new()
	box.position = rect.position
	box.size = rect.size
	box.add_theme_stylebox_override("panel", style(INK, edge))
	parent.add_child(box)
	return box

static func label(parent: Node, caption: String, x: int, y: int, width: int, px := 13, tint := PAPER, heading := false) -> Label:
	var l := Label.new()
	l.text = caption
	l.position = Vector2(x,y)
	l.size.x = width
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", BOLD if heading or px >= 15 else FONT)
	l.add_theme_font_size_override("font_size",px)
	l.add_theme_color_override("font_color",tint)
	parent.add_child(l)
	return l

static func button(parent: Node, caption: String, action: Callable, primary := false) -> Button:
	var b := Button.new()
	b.text = caption
	b.custom_minimum_size.y = 33
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal","hover","focus","pressed"]:
		var fill := Color("10302e") if state == "normal" else Color("235449")
		if primary:
			fill = Color("efc77f") if state == "normal" else Color("ffe6ac")
		var s := style(fill, EDGE if state == "normal" and not primary else GOLD)
		if state == "focus":
			s.draw_center = false
			s.border_color = Color.WHITE if primary else JADE
		b.add_theme_stylebox_override(state,s)
	for key in ["font_color","font_hover_color","font_focus_color","font_pressed_color"]:
		b.add_theme_color_override(key,Color("082325") if primary else PAPER)
	b.add_theme_font_override("font",BOLD)
	b.add_theme_font_size_override("font_size",15)
	b.pressed.connect(action)
	parent.add_child(b)
	return b

static func shade(parent: Node):
	var veil := ColorRect.new()
	veil.size = Vector2(640,320)
	veil.color = Color("001015c7")
	parent.add_child(veil)

static func record_path() -> String:
	return "res://.godot/test_record.cfg" if "--ui-test" in OS.get_cmdline_user_args() else "user://record.cfg"

static func best() -> int:
	var cfg := ConfigFile.new()
	if cfg.load(record_path()) == OK:
		return cfg.get_value("run","score",0)
	return 0

static func save_score(score: int):
	var cfg := ConfigFile.new()
	cfg.set_value("run","score",score)
	if cfg.save(record_path()) != OK:
		push_warning("Не удалось сохранить рекорд")

static func modal(parent: Node, run: Node, paused: bool, action: Callable, leave: Callable):
	shade(parent)
	var card := panel(parent,Rect2(161,23,318,274),Color("ad9259"))
	var banner := "Х Р А М   З М Е Я" if paused else "И Т О Г И   З А Б Е Г А"
	if paused and run.get("Path")!=null and not run.build.story:
		banner="Болото %d   ·   Угроза %d%%   ·   %d"%[run.region,roundi(run.threat()*100),run.Path.map_seed]
	if not paused and run.score > run.previous_best:
		banner = "Н О В Ы Й   Р Е К О Р Д"
	label(card,banner,0,15,318,11,JADE)
	label(card,"Пауза" if paused else "Путь окончен",0,33,318,27,GOLD,true)
	label(card,"Tab — снаряжение     Esc — продолжить" if paused else run.cause,0,74,318,12,MUTED)
	var stats := panel(card,Rect2(17,103,284,60))
	var names := ["Кругов","Очки","Рекорд"]
	var values := [run.player.count_circle,run.score,maxi(run.score,run.previous_best)]
	if run.has_method("run_time") and not run.build.story:
		names[0]="Время"
		values[0]=run.run_time()
	for i in 3:
		label(stats,names[i],i*94,6,94,11,MUTED)
		label(stats,str(values[i]),i*94,22,94,20,GOLD if i==1 else PAPER)
	var box := VBoxContainer.new()
	box.position = Vector2(53,181)
	box.size.x = 212
	box.add_theme_constant_override("separation",7)
	card.add_child(box)
	var first := button(box,"Продолжить" if paused else "Ещё раз",action,true)
	button(box,"В главное меню",leave)
	first.grab_focus()
	card.modulate.a = 0
	card.create_tween().tween_property(card,"modulate:a",1.0,0.16)

const ICON_IDS = ["step","ward","ember","clock","wisdom","magnet","faith","speed","blood","bounty","shield","ice","wax","key","salt","coin"]
const ICON_ATLAS = preload("res://sprites/inventory.png")

static func region(id: String) -> Rect2:
	var index := ICON_IDS.find(id)
	assert(index>=0)
	return Rect2(index%8*24,floori(index/8.0)*24,24,24)

static func icon(parent: Node, id: String, center: Vector2, factor := 1.0) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = ICON_ATLAS
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.region_enabled = true
	sprite.region_rect = region(id)
	sprite.position = center
	sprite.scale = Vector2.ONE*factor
	parent.add_child(sprite)
	return sprite

static func shield_icon(canvas: CanvasItem, pos: Vector2):
	canvas.draw_texture_rect_region(ICON_ATLAS,Rect2(pos-Vector2(12,12),Vector2(24,24)),region("shield"))

# Set wrapping before the text can expand the label's minimum width.
static func paragraph(parent: Node, caption: String, area: Rect2, px: int):
	var scroll=ScrollContainer.new()
	scroll.name="ReadingArea"
	scroll.position=area.position
	scroll.size=area.size
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(scroll)
	var body=label(scroll,"",0,0,int(area.size.x),px,PAPER)
	body.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	body.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	body.text=caption
	return body
