extends Node2D

const Run = preload("res://scripts/bog_run.gd")
const LIFE = preload("res://sprites/mire_life.png")
const ROADS := [preload("res://sprites/bog_0_1.png"),preload("res://sprites/bog_1_1.png"),preload("res://sprites/bog_2_1.png")]
const OFFSETS := [Vector2(2271,993),Vector2(1040,518),Vector2(579,992)]
const DARK := Color("0d171e")
const GOLD := Color("ffd783")
const ROSE := Color("ff5962")
const SPARK := Color("ffdc86")
var game := Run.new()
var held := false
var clock := 0.0
var hit_time := 0.0
var pulse := -1.0
var flash := ""
var flash_time := 0.0
var particles: Array[Dictionary] = []
var prior_aspect: int
var previous_palette := true
@onready var cam: Camera2D = $Camera2D
@onready var hud: Control = $CanvasLayer/HUD

func _ready():
	prior_aspect = get_window().content_scale_aspect
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	# The baked swamp has its own palette, including subtly different wood tones.
	var palette = get_node_or_null("/root/GamePalette")
	if palette:
		previous_palette = palette.visible
		palette.visible = false
	hud.arena = self
	reset(true)

func _exit_tree():
	get_window().content_scale_aspect = prior_aspect
	var palette = get_node_or_null("/root/GamePalette")
	if palette: palette.visible = previous_palette

func reset(arrival: bool):
	game = Run.new()
	game.impact.connect(_impact)
	game.spent.connect(_spent)
	game.pierced.connect(_pierced)
	held = false
	flash_time = 0
	hit_time = 0
	pulse = -1
	particles.clear()
	if not arrival:
		game.intro = 0
		game.trail.clear()
		for i in range(80,-1,-1): game.move(game.course.at(-i*2.5))
	cam.position = game.head
	cam.zoom = Vector2.ONE
	cam.reset_smoothing()
	_camera(1)
	queue_redraw()
	hud.queue_redraw()

func _input(event):
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and not held:
		if game.at_exit:
			if hud.exit_rect(0).has_point(event.position): game.finish(true)
			elif hud.exit_rect(1).has_point(event.position): game.finish(false)
		return
	if not event is InputEventKey or not event.pressed or event.echo: return
	var key = event.physical_keycode if event.physical_keycode else event.keycode
	if key == KEY_R or ((game.dead or game.won) and key in [KEY_SPACE, KEY_ENTER]):
		reset(false)
	elif game.dead or game.won:
		return
	elif game.at_exit:
		if key in [KEY_ENTER, KEY_1]: game.finish(true)
		elif key == KEY_2: game.finish(false)
	elif key in [KEY_ESCAPE, KEY_TAB]:
		held = not held
		hud.queue_redraw()
	elif not held:
		if key in [KEY_A, KEY_LEFT]: game.shift(-1)
		if key in [KEY_D, KEY_RIGHT]: game.shift(1)
		if key == KEY_SPACE and not game.dash() and game.segments == 1 and game.intro <= 0:
			flash = "Для рывка нужен ещё один сегмент"
			flash_time = 0.9

func _spent(pos: Vector2, is_dash: bool):
	flash = "Рывок   ·   −1 сегмент" if is_dash else "Быстрый поворот   ·   −1 сегмент"
	flash_time = 0.68
	for i in 12:
		var v := Vector2.from_angle(i*TAU/12)*randf_range(24,78)
		particles.append({"p":pos,"v":v,"t":0.32,"color":GOLD})

func _pierced(pos: Vector2, refunded: bool):
	if refunded:
		flash = "Точный рывок   ·   Сегмент возвращён"
		flash_time = 1.0
		pulse = 0.0
	for i in 22:
		var v := Vector2.from_angle(i*TAU/22)*randf_range(45,180)
		particles.append({"p":pos,"v":v,"t":0.38,"color":GOLD if refunded else Color("98ebcc")})

func _notification(what):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and not game.frozen:
		held = true
		hud.queue_redraw()

func _impact(kind, pos, broken):
	var tint := GOLD
	if kind == Run.Kind.FRUIT:
		pulse = 0
		if game.segments in [5,10] and game.dash_left <= 0:
			flash = "Средний змей" if game.segments == 5 else "Большой змей  ·  Пролом за 1 сегмент"
			flash_time = 1.65
	else:
		tint = Color("cb9764") if broken else ROSE
		hit_time = 0.42
		flash = "−1 сегмент"
		if broken:
			flash += "   ·   Разгон" if kind == Run.Kind.THORNS else "   ·   Завал разбит"
		flash_time = 1.0 if broken else 0.75
	for j in (12 if kind == Run.Kind.FRUIT else 24):
		var vel := Vector2.from_angle(randf()*TAU)*randf_range(24,105)
		particles.append({"p":pos,"v":vel,"t":randf_range(0.15,0.5),"color":tint})

func _process(delta):
	if held: return
	if game.frozen:
		hud.queue_redraw()
		return
	var dt := minf(0.1, delta)
	clock += dt
	if not game.dead:
		# Substeps keep the head inside the contact band even on slow frames.
		var lap := game.lap
		var steps := maxi(1,ceili(dt*60.0))
		for i in steps:
			game.advance(dt/steps)
			if game.frozen: break
		_camera(dt)
		if game.lap != lap:
			flash = "Круг %d   ·   Темп +%d%%" % [game.lap,roundi(game.lap_bonus*100)]
			flash_time = 1.4
	if pulse >= 0:
		pulse += dt * 17
		if pulse > game.segments+2: pulse = -1
	hit_time = maxf(0,hit_time-dt)
	flash_time = maxf(0,flash_time-dt)
	for i in range(particles.size()-1,-1,-1):
		var bit := particles[i]
		bit.t -= dt
		bit.p += bit.v * dt
		bit.v *= exp(-4*dt)
		if bit.t <= 0: particles.remove_at(i)
	$Marsh.material.set_shader_parameter("seconds",clock)
	queue_redraw()
	hud.queue_redraw()

func _camera(dt):
	if game.intro > 0:
		cam.position = game.head + game.direction * 32
		return
	var route = game.course
	var span := route.across(game.s)
	var zoom := 0.96 - game.size_index * 0.095
	var width := maxf(span.length(),route.across(game.s+110).length())
	zoom = minf(zoom, 138.0 / (width+39))
	# Keep all three lanes in view and lead the head on north/south bends.
	var tangent := route.forward(game.s)
	var rush := clampf(inverse_lerp(150.0, Run.SPEED_LIMIT, game.speed),0.0,1.0)
	var forward := tangent * (55 + absf(tangent.y)*25 + 40*rush)
	zoom = minf(zoom, 0.96 - 0.26*rush)
	var goal := route.at(game.s)+forward+span*game.lateral*0.19
	cam.position = cam.position.lerp(goal,1-exp(-11*dt))
	cam.zoom = cam.zoom.move_toward(Vector2.ONE*zoom,dt*0.68)

func _draw():
	if not is_node_ready(): return
	var view := get_viewport_rect().size / cam.zoom
	var bounds := Rect2(cam.position-view/2,view).grow(75)
	for k in 3:
		draw_texture(ROADS[k],OFFSETS[k]-game.course.ORIGIN)
	for k in 3:
		var anchor: Vector2 = game.course.ANCHORS[k]
		if bounds.grow(110).has_point(anchor):
			_jetty(anchor,game.course.DIRECTIONS[k])
	for jet in game.course.jets:
		if bounds.has_point(jet): _lantern(jet)
	if game.portal_open and not game.stayed and game.s > game.course.length-850:
		_portal()
	for tok in game.tokens:
		if not bounds.has_point(tok.pos): continue
		if tok.destroyed or (tok.used and tok.kind == Run.Kind.FRUIT): continue
		if game.dash_window(tok):
			draw_arc(tok.pos,33,0,TAU,32,GOLD,3)
			for i in 4:
				var point := tok.pos+Vector2.from_angle(i*PI/2)*33
				draw_rect(Rect2(point-Vector2(3,3),Vector2(6,6)),Color("fff1ac"))
		elif game.in_window(tok):
			for i in 4:
				draw_arc(tok.pos,32,i*PI/2+0.15,i*PI/2+1.25,8,Color("80ffdc"),3)
		draw_set_transform(tok.pos,game.course.forward(tok.s,tok.lane).angle() if tok.kind==Run.Kind.LOG else 0.0)
		match tok.kind:
			Run.Kind.FRUIT: _fruit()
			Run.Kind.LOG: _log()
			Run.Kind.THORNS: _thorns()
			Run.Kind.PIT: _pit()
	draw_set_transform(Vector2.ZERO)
	_serpent()
	for bit in particles:
		draw_rect(Rect2(bit.p,Vector2.ONE*(3 if bit.t>0.15 else 2)),bit.color)
	# Drifting motes are anchored in the marsh, outside the UI.
	for i in 48:
		var p := Vector2(i*337.0+sin(clock*0.53+i)*15,i*i*83.0+cos(clock+i)*12)
		p = (p-bounds.position).posmodv(bounds.size)+bounds.position
		var strength := maxf(0.0,sin(clock*1.6+i*7))
		if strength<0.24: continue
		draw_rect(Rect2(p,Vector2(2,2)),Color(SPARK,0.7*strength))
		draw_circle(p,4,Color(SPARK,0.09*strength))

func _jetty(anchor: Vector2,axis: Vector2):
	draw_set_transform(anchor,axis.angle())
	draw_rect(Rect2(-39,-104,78,208),DARK)
	for j in 6:
		var x := -37+j*12
		draw_rect(Rect2(x,-101,11,202),Color("504c45") if j%2 else Color("484643"))
		draw_rect(Rect2(x,-101,1,202),Color("706957"))
		for y in [-95,-36,36,95]:
			draw_rect(Rect2(x+4,y-1,3,3),DARK)
	for y in [-35,35]:
		draw_rect(Rect2(-39,y-2,78,4),Color("292827"))
		for x in [-30,28]:
			draw_rect(Rect2(x,y-1,3,3),GOLD)
	draw_set_transform(Vector2.ZERO)

func _portal():
	var p := game.course.at(game.course.length - game.EXIT_DISTANCE)
	draw_line(p-game.course.across(-game.EXIT_DISTANCE),p+game.course.across(-game.EXIT_DISTANCE),Color("72ecc2"),3)
	draw_circle(p,50,Color("3bebb539"))
	draw_circle(p,38,Color("0c1d2c"))
	for i in 7:
		var a := clock*2 + i*0.86
		draw_arc(p,36-i*4,a,a+3.8,24,GOLD if i%3==0 else Color("7ce3c6"),2)

func _lantern(base):
	var p: Vector2 = base.round()
	var glow := 0.97+0.07*sin(clock*4+p.x)+0.04*sin(clock*8+p.y)
	draw_rect(Rect2(p-Vector2(3,29),Vector2(6,30)),DARK)
	draw_rect(Rect2(p-Vector2(2,27),Vector2(2,26)),Color("896941"))
	p.y -= 27
	for i in 6:
		draw_circle(p,(10+i*6)*glow,Color(1.0,0.62,0.17,0.04))
	draw_rect(Rect2(p-Vector2(7,10),Vector2(14,20)),DARK)
	draw_rect(Rect2(p-Vector2(6,8),Vector2(12,16)),Color("a37337"))
	draw_rect(Rect2(p-Vector2(4,6),Vector2(8,12)),Color("ffc359"))
	draw_rect(Rect2(p-Vector2(2,6),Vector2(4,11)),Color("fff9bc"))
	draw_rect(Rect2(p-Vector2(10,11),Vector2(20,3)),Color("372b24"))
	draw_rect(Rect2(p-Vector2(7,13),Vector2(14,2)),Color("765637"))
	draw_rect(Rect2(p-Vector2(4,15),Vector2(8,2)),GOLD)

func _fruit():
	var p := Vector2(0,roundf(1.5*sin(4*clock)))
	draw_circle(p,17,Color("ffc35e19"))
	draw_circle(p,12,Color("ffcc7635"))
	draw_texture_rect_region(LIFE,Rect2(p-Vector2(12,14),Vector2(23,24)),Rect2(89,2,23,24),Color(1.45,1.24,1.08))
	draw_rect(Rect2(p-Vector2(5,5),Vector2(3,2)),Color("fff1a0"))

func _log():
	# Horizontal to the road. Cut end, bark, two rope bindings and a split.
	for i in [-1,1]:
		var a := Vector2(0,8*i)
		var b := Vector2(i*18,16*i)
		draw_line(a,b,DARK,9)
		draw_line(a,b,Color("855338"),5)
	draw_rect(Rect2(-13,-25,26,51),DARK)
	draw_rect(Rect2(-10,-23,20,45),Color("77462f"))
	draw_rect(Rect2(-8,-23,5,45),Color("b08249"))
	for j in 17:
		var p := Vector2(j*7%16-8,j*11%36-18)
		draw_line(p,p+Vector2(0,4+j%5),Color("563b2c") if j%3 else Color("daaa67"),1.5)
	for y in [-14,12]:
		draw_rect(Rect2(-11,y-1,22,6),Color("442f25"))
		for k in [0,3]: draw_rect(Rect2(-11,y+k,22,2),Color("e2be79"))
	draw_rect(Rect2(-10,-25,20,7),Color("cb955a"))
	draw_rect(Rect2(-6,-24,12,4),Color("845135"))
	draw_rect(Rect2(-3,-23,6,2),Color("f1bf75"))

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

func _pit():
	var pulse_radius := sin(clock*4)*2
	draw_circle(Vector2.ZERO,29+pulse_radius,Color("f3254527"))
	draw_circle(Vector2.ZERO,24,Color("180e1a"))
	for j in 12:
		var a := j*PI/6+floorf(clock*8)*0.04
		var dir := Vector2.from_angle(a)
		draw_arc(Vector2.ZERO,21+pulse_radius,a,a+0.41,4,ROSE if j%3 else Color("ad2646"),2)
		var p := dir*(22+pulse_radius)
		draw_colored_polygon([p+dir.orthogonal()*4,p-dir.orthogonal()*4,p+dir*(4+j%4)-dir.orthogonal()*7],Color("a12b44"))
		draw_rect(Rect2(p,Vector2(2,2)),Color("ffb18e"))
	draw_circle(Vector2.ZERO,16,Color("390e22"))
	for j in range(-1,2,2):
		draw_rect(Rect2(j*8-2,0,4,6),Color("ef5364"))
	draw_rect(Rect2(-8,-8,16,14),Color("ffaca0"))
	draw_rect(Rect2(-5,-10,10,20),Color("ffaca0"))
	for x in [-7,2]: draw_rect(Rect2(x,-3,5,5),DARK)
	for x in [-3,1]: draw_rect(Rect2(x,7,2,4),DARK)

func _serpent():
	var scale_body := game.scale_factor
	if game.dash_left > 0:
		# Gold streamers trace the actual curved path rather than cutting corners.
		var tail := PackedVector2Array([game.head])
		var distance := 0.0
		for point in game.trail:
			if point == tail[-1]: continue
			distance += tail[-1].distance_to(point)
			tail.append(point)
			if distance >= 124: break
		if tail.size()>1:
			draw_polyline(tail,Color("ffd78348"),25*scale_body,true)
			draw_polyline(tail,Color("fff4b7c8"),5,true)
		var d := game.direction
		for side in [-1,1]:
			var edge: Vector2 = game.head+d.orthogonal()*side*scale_body*19
			draw_polyline([edge-d*35,edge,game.head+d*23*scale_body],GOLD,3,true)
	if game.perfect_left > 0:
		var fade := game.perfect_left/0.62
		draw_arc(game.head,18*scale_body+(1-fade)*22,0,TAU,32,Color(0.52,1,0.84,fade),2)
	# A short wake makes the lateral dash legible over water and undergrowth.
	if game.cooldown > 0.0:
		var strength := game.cooldown / game.active_cd
		for i in mini(9,game.links.size()):
			draw_circle(game.links[i],(15-i*0.5)*scale_body,Color("69e5ce",strength*0.12))
		for j in 2:
			var a := game.direction.angle()+j*PI
			draw_arc(game.head,18*scale_body,a+0.45,a+2.35,12,Color("b5f2d5",strength*0.78),1.5)
	for layer in [0,1]:
		var shade := Color(0.04,0.08,0.09,0.52) if layer == 0 else Color(1.35,1.3,1.24)
		var shadow := Vector2(0,4) if layer == 0 else Vector2.ZERO
		for i in range(game.links.size()-1,-1,-1):
			var p := game.links[i]
			if p.is_zero_approx(): continue
			var prev := game.head if i==0 else game.links[i-1]
			var next := p if i==game.links.size()-1 else game.links[i+1]
			var tint := shade
			if layer == 1 and pulse>=0:
				tint = tint.lerp(Color(3.2,2.1,0.72),maxf(0,1-absf(i-pulse)/2))
			var tail := i==game.links.size()-1
			var rect := Rect2(33,4,27,15) if tail else Rect2(61,4,23,15)
			draw_set_transform(p+shadow,(prev-next).angle(),Vector2.ONE*scale_body)
			draw_texture_rect_region(LIFE,Rect2(-rect.size/2,rect.size),rect,tint)
		draw_set_transform(game.head+shadow,game.direction.angle(),Vector2.ONE*scale_body)
		if layer and game.dash_left>0: shade = Color(2.4,1.9,0.9)
		if layer and hit_time>0: shade=Color(2.5,0.75,0.7)
		draw_texture_rect_region(LIFE,Rect2(-15,-11,31,23),Rect2(0,0,31,23),shade)
	draw_set_transform(Vector2.ZERO)
