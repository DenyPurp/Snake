extends Node2D

const Run = preload("res://scripts/cell_run.gd")
const LIFE = preload("res://sprites/mire_life.png")
const DARK := Color("0d171e")
const GOLD := Color("ffd783")
const ROSE := Color("ff826e")
const VIOLET := Color("e49dff")
const MINT := Color("8aebc7")

var game: Run
var waiting := true
var paused := false
var clock := 0.0
var hit_time := 0.0
var flash := ""
var flash_time := 0.0
var flash_color := GOLD
var old_aspect: int
var palette_visible := false
@onready var cam: Camera2D = $Camera2D
@onready var hud = $CanvasLayer/HUD

func _ready():
	old_aspect = get_window().content_scale_aspect
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	var palette = get_node_or_null("/root/GamePalette")
	if palette:
		palette_visible = palette.visible
		palette.visible = false
	hud.arena = self
	reset(true)

func _exit_tree():
	get_window().content_scale_aspect = old_aspect
	var palette = get_node_or_null("/root/GamePalette")
	if palette: palette.visible = palette_visible

func _new_game() -> Run:
	return Run.new()

func reset(start_screen: bool):
	game = _new_game()
	game.contact.connect(_contact)
	game.curse_hit.connect(_curse)
	$Road.game = game
	$Road.queue_redraw()
	paused = false
	waiting = start_screen
	flash_time = 0
	hit_time = 0
	_camera(1)
	queue_redraw()
	hud.queue_redraw()

func _notification(what):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and game != null and not waiting:
		paused = true
		hud.queue_redraw()

func _input(event):
	if not event is InputEventKey or not event.pressed or event.echo: return
	var key = event.physical_keycode if event.physical_keycode else event.keycode
	if key == KEY_R or (game.over and key in [KEY_SPACE,KEY_ENTER]):
		reset(false)
		return
	if game.over: return
	if key in [KEY_ESCAPE,KEY_SPACE,KEY_ENTER]:
		if waiting: waiting = false
		else: paused = not paused
	elif not paused:
		if key in [KEY_A,KEY_LEFT,KEY_D,KEY_RIGHT]:
			waiting = false
			game.shift(-1 if key in [KEY_A,KEY_LEFT] else 1)
	hud.queue_redraw()

func _notice(message: String, color: Color):
	flash = message
	flash_color = color
	flash_time = 0.9

func _contact(kind: int):
	match kind:
		Run.Kind.APPLE: _notice("+1 сегмент",MINT)
		Run.Kind.THORN:
			_notice("Тернии   −1",ROSE)
			hit_time = 0.36
		Run.Kind.WARD:
			_notice("Оберег   ·   Порча снята",GOLD)
			flash_time = 1.65
			$Road.queue_redraw()

func _curse():
	_notice("Порча   −1",VIOLET)
	hit_time = 0.36

func _process(dt):
	if paused or game.over: return
	clock += dt
	if not waiting:
		var step := minf(dt,0.1)
		var frames := maxi(1,ceili(step*120))
		var lap := game.lap
		for i in frames: game.advance(step/frames)
		if game.lap != lap: _notice("Круг %d" % game.lap,GOLD)
		_camera(step)
		flash_time = maxf(0,flash_time-dt)
		hit_time = maxf(0,hit_time-dt)
	$Marsh.material.set_shader_parameter("seconds",clock)
	queue_redraw()
	hud.queue_redraw()

func _camera(dt: float):
	var tangent := game.course.forward(game.distance)
	var zoom := 0.94-0.18*absf(tangent.y)
	var goal := game.at(game.distance+106)+ (game.head-game.at(game.distance))*0.16
	cam.position = cam.position.lerp(goal,1-exp(-13*dt))
	cam.zoom = cam.zoom.move_toward(Vector2.ONE*zoom,dt*0.65)

func _draw():
	if not game: return
	var viewport := get_viewport_rect().size/cam.zoom
	var box := Rect2(cam.position-viewport/2,viewport).grow(48)
	for cell in game.objects:
		var p := game.center(cell)
		if not box.has_point(p): continue
		draw_set_transform(p)
		_draw_pickup(game.objects[cell])
	draw_set_transform(Vector2.ZERO)
	_serpent()

func _draw_pickup(kind: int):
	match kind:
		Run.Kind.APPLE: _fruit()
		Run.Kind.THORN: _thorns()
		Run.Kind.WARD: _ward()

func _ward():
	var glow := 0.7+sin(4*clock)*0.25
	draw_circle(Vector2.ZERO,30,Color(GOLD,0.15*glow))
	draw_circle(Vector2.ZERO,23,Color(GOLD,0.22*glow))
	draw_arc(Vector2.ZERO,21,0,TAU,32,Color(GOLD,glow),1.5)
	var rim := PackedVector2Array([Vector2(-13,-12),Vector2(0,-16),Vector2(13,-12),Vector2(12,5),Vector2(0,17),Vector2(-12,5)])
	draw_colored_polygon(rim,DARK)
	rim.append(rim[0])
	draw_polyline(rim,GOLD,2.5)
	draw_colored_polygon([Vector2(0,-10),Vector2(6,-1),Vector2(0,9),Vector2(-6,-1)],GOLD)
	draw_rect(Rect2(-1,-5,2,7),Color("fff6df"))

func _fruit():
	var p := Vector2(0,roundf(1.5*sin(4*clock)))
	draw_circle(p,17,Color("ffc35e19"))
	draw_circle(p,12,Color("ffcc7635"))
	draw_texture_rect_region(LIFE,Rect2(p-Vector2(12,14),Vector2(23,24)),Rect2(89,2,23,24),Color(1.45,1.24,1.08))
	draw_rect(Rect2(p-Vector2(5,5),Vector2(3,2)),Color("fff1a0"))

func _thorns():
	# A bramble wound around a coal-orange core.
	draw_circle(Vector2.ZERO,23,Color("14151c"))
	for j in 12:
		var a := Vector2.from_angle(j*TAU/12)
		var b := a.orthogonal()
		var p := a*(12+j%4)
		var tip := p+a*(10+j%5)+b*(4+j%3)
		draw_line(p+b*5,p-b*6,Color("703827"),6)
		draw_line(p+b*6,p-b*3,Color("b96935"),2)
		draw_colored_polygon([p+b*5,p-b*4,tip],Color("a7492d"))
		draw_colored_polygon([p+a*5,p+b*4,tip],Color("ffbc61"))
		draw_line(p+a*4,p+b*3,Color("eb8435"),2)
	draw_circle(Vector2.ZERO,11,Color("c55123"))
	draw_circle(Vector2.ZERO,9,Color("351b23"))
	draw_rect(Rect2(-2,-7,4,9),Color("ffb454"))
	draw_rect(Rect2(-2,4,4,3),Color("ffb454"))

func _aura():
	if game.cursed or game.protected:
		var color := VIOLET if game.cursed else GOLD
		draw_circle(game.head,23,Color(color,0.14))
		draw_arc(game.head,21,-PI/2,-PI/2+TAU*(game.exposure/Run.DRAIN if game.cursed else 1.0),40,color,2)

func _serpent():
	var scale_body := 1.13
	_aura()
	for layer in [0,1]:
		var shade := Color(0.04,0.08,0.09,0.52) if layer == 0 else Color(1.35,1.3,1.24)
		var shadow := Vector2(0,4) if layer == 0 else Vector2.ZERO
		for i in range(game.links.size()-1,-1,-1):
			var p := game.links[i]
			if p.is_zero_approx(): continue
			var prev := game.head if i==0 else game.links[i-1]
			var next := p if i==game.links.size()-1 else game.links[i+1]
			var tint := shade
			var tail := i==game.links.size()-1
			var rect := Rect2(33,4,27,15) if tail else Rect2(61,4,23,15)
			draw_set_transform(p+shadow,(prev-next).angle(),Vector2.ONE*scale_body)
			draw_texture_rect_region(LIFE,Rect2(-rect.size/2,rect.size),rect,tint)
		draw_set_transform(game.head+shadow,game.direction.angle(),Vector2.ONE*scale_body)
		if layer and hit_time>0: shade=Color(2.5,0.75,0.7)
		draw_texture_rect_region(LIFE,Rect2(-15,-11,31,23),Rect2(0,0,31,23),shade)
	draw_set_transform(Vector2.ZERO)
