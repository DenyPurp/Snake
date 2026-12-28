extends CanvasLayer

const UI = preload("res://scripts/ui/temple.gd")
const ATLAS = preload("res://sprites/keeper.png")
const LINES = [
	"Тише, змей. Здесь даже вода слушает.",
	"В ту ночь с ясеня слетели два ворона. Один нёс прядь волчьей шерсти, другой — ключ от могилы.",
	"Я спросил их, где третий дар Всеотца. В ответ оба посмотрели на воду.",
	"С тех пор я каждую ночь зажигаю свечу у переправы.",
	"Вот и дождался тебя, сын Локи."
]
var index := 0
var speaker: Label
var speech: Label
var prompt: Label
var leave: Button
var finished := false

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 9
	var veil := ColorRect.new()
	veil.size = Vector2(640,320)
	veil.color = Color("0b1016ed")
	add_child(veil)
	var actor := Sprite2D.new()
	actor.texture = ATLAS
	actor.region_enabled = true
	actor.region_rect = Rect2(120,0,120,120)
	actor.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	actor.scale = Vector2(2,2)
	actor.position = Vector2(320,123)
	add_child(actor)
	var panel := UI.panel(self,Rect2(44,199,552,111),Color("b38a50"))
	panel.add_theme_stylebox_override("panel",UI.style(Color("100e14fd"),Color("b38a50")))
	speaker = UI.label(panel,"",20,8,508,16,UI.GOLD,true)
	speech = UI.label(panel,"",20,34,507,14,UI.PAPER)
	speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	speech.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	speaker.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	prompt = UI.label(panel,"ЛКМ   ·   Далее  ›",381,82,150,12,UI.MUTED)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	leave = UI.button(panel,"Уйти",_leave,true)
	leave.position = Vector2(419,70)
	leave.size = Vector2(112,33)
	leave.focus_mode = Control.FOCUS_NONE
	_line()

func _line():
	speaker.text = "Смотритель свечей"
	speech.text = LINES[index]
	leave.visible = index==LINES.size()-1
	prompt.visible = not leave.visible

func _input(event):
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and not leave.visible:
		get_viewport().set_input_as_handled()
		index += 1
		_line()

func _leave():
	if finished or not leave.visible:
		return
	finished = true
	var arena=get_parent()
	arena.finish_encounter()
	if not arena.build.seen.has("candle"): arena.read_note("candle")
	queue_free()
