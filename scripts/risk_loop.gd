extends "res://scripts/cell_loop.gd"

const Risk = preload("res://scripts/risk_run.gd")
var run: Risk
var best := 1
var selected := 0

func _new_game() -> Run:
	run = Risk.new()
	selected = 0
	run.ward_used.connect(func(): _notice("Порча поглощена",MINT))
	run.terrain_changed.connect($Road.queue_redraw)
	run.patch_entered.connect(_patch)
	return run

func _patch(tile: int):
	match tile:
		Run.Terrain.ICE:
			# The live ice indicator is sufficient on the short late stretches.
			if run.lap<3:
				_notice("Лёд   ·   Только прямо" if run.ice_locked else "Клык   ·   Один поворот",Color("94e5ff"))
		Run.Terrain.SPRING: _notice("Родник   ·   Защита от порчи",MINT)
		Run.Terrain.COALS:
			if run.blocked:
				_notice("Угли   ·   Защита",MINT)
			else:
				_notice("Угли   −1",ROSE)
				hit_time = 0.36

func _process(dt):
	if run.growth.choosing and not run.dead: return
	super(dt)
	best = maxi(best,run.growth.level)

func _input(event):
	if not run or not run.growth.choosing or run.dead:
		super(event)
		return
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		for i in 3:
			if not hud.card_rect(i).has_point(event.position): continue
			selected = i
			hud.queue_redraw()
			if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
				_choose(i)
			return
	if not event is InputEventKey or not event.pressed or event.echo: return
	var key = event.physical_keycode if event.physical_keycode else event.keycode
	match key:
		KEY_1,KEY_2,KEY_3: _choose(key-KEY_1)
		KEY_A,KEY_LEFT: selected = posmod(selected-1,3)
		KEY_D,KEY_RIGHT: selected = (selected+1)%3
		KEY_ENTER,KEY_SPACE: _choose(selected)
		KEY_R: reset(false)
	hud.queue_redraw()

func _choose(slot: int):
	var item := run.take_item(slot)
	if item<0: return
	paused = false
	selected = 0
	_notice(Risk.Growth.ITEMS[item][0],MINT)
	hud.queue_redraw()

func _camera(dt: float):
	# Keep the far end of a cluster visible on north/south stretches.
	var vertical := absf(run.course.forward(run.distance+75).y)
	var zoom := 0.90-0.31*vertical-0.065*run.intensity
	var goal := run.at(run.distance+128+run.intensity*28)+(run.head-run.at(run.distance))*0.16
	cam.position = cam.position.lerp(goal,1-exp(-13*dt))
	cam.zoom = cam.zoom.move_toward(Vector2.ONE*zoom,dt*0.65)

func _contact(kind: int):
	if kind==Run.Kind.APPLE:
		_notice("+%d опыта" % run.growth.last_xp,MINT)
	elif kind==Run.Kind.THORN and run.blocked:
		_notice("Тернии   ·   Защита",MINT)
	else:
		super(kind)

func _draw_pickup(kind: int):
	if kind == Run.Kind.APPLE:
		# Separate red fruit from coal flames and other bright tile glyphs.
		draw_circle(Vector2.ZERO,14,DARK)
		draw_arc(Vector2.ZERO,14,0,TAU,32,Color("ffe5a0"),1.4)
		_fruit()
		return
	super(kind)

func _aura():
	if run.growth.shields+run.growth.armor>0:
		draw_circle(run.head,18,Color(MINT,0.16))
		draw_arc(run.head,17,0,TAU,36,MINT,1.5)
	if run.blessing>0:
		draw_arc(run.head,23,-PI/2,-PI/2+TAU*run.blessing/run.spring_time,48,MINT,3)
	if not run.cursed: return
	var t := run.exposure/run.curse_time
	var col := VIOLET if t<0.7 else ROSE
	if run.blessing<=0:
		draw_circle(run.head,23,Color(col,0.16))
		draw_arc(run.head,22,0,TAU,48,DARK,5)
		draw_arc(run.head,22,-PI/2,-PI/2+TAU*t,48,col,3)
