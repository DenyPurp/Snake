extends CanvasLayer
const UI=preload("res://scripts/ui/temple.gd")
const ART=preload("res://sprites/mire_life.png")
const SPAN=380.0
const LEAVES=["coin","ford","ice","coin","salt","ice","wall","shield","ice","coin","coin","wall","ice","shield","salt","ford"]
var wet=false
var path=0
var depth=0
var x=0.0
var side=-1
var shift=-1.0
var lock=0.0
var left=20.0
var canvas=Node2D.new()
const WATER=preload("res://sprites/vault_water.png")
const ARCH=preload("res://sprites/vault_arch.png")
const FLOOR_ART=preload("res://sprites/vault_floor.png")
var elapsed=0.0
var speed=82.0
var ended=false
var run
var start_y=0.0
var prev_side=0
var prev_height=0.0
var previous_depth=0
var history=[]

func _ready():
	run=get_parent()
	layer=8
	process_mode=Node.PROCESS_MODE_ALWAYS
	add_child(canvas)
	canvas.draw.connect(paint)
	canvas.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	for i in range(0,320,2): history.append(Vector2(-i,0))
	if wet: side=1; shift=1

func _input(e):
	if ended or not e is InputEventKey or not e.pressed or e.echo: return
	var k=e.physical_keycode if e.physical_keycode else e.keycode
	if lock>0 or x>=180: return
	var dir=-1 if k==run.binding(0) or k==KEY_LEFT else (1 if k==run.binding(1) or k==KEY_RIGHT else 0)
	if dir and side!=dir:
		side=dir
		lock=1.3

func _process(dt):
	if ended: return
	lock=maxf(0,lock-dt)
	elapsed+=dt
	shift=move_toward(shift,side,dt/0.17)
	if wet:
		left-=dt
		if left<=0:
			finish(true)
			return
	var before=x
	x+=dt*speed
	if before<325 and x>=325 and depth<4: run._gain(1)
	if before<215 and x>=215:
		path=path*2+int(side>0)
		depth+=1
		speed=70.0 if wet and side<0 else 89.0
	if x>=SPAN:
		if depth==4:
			finish(false)
			return
		previous_depth=depth
		prev_side=side
		prev_height=offset(SPAN,side)
		x-=SPAN
		start_y+=prev_height
		shift=-side
		side=-side
	var pos=Vector2(x+(depth-int(x>=215))*SPAN,start_y+shift*absf(offset(x,side)))
	if not history.size() or pos.distance_to(history.front())>=1:
		history.push_front(pos)
		if history.size()>300: history.pop_back()

	canvas.queue_redraw()

func finish(timeout):
	ended=true
	run.finish_encounter()
	run.grace=2
	if timeout:
		if run.player.segments.size()>2: run._shed()
		run.hint_time=3
	else:
		var id=LEAVES[15-path if wet else path]
		if run.build.NOTES.has(id) and not run.build.seen.has(id): run.read_note(id)
		elif run.build.ITEMS.has(id) and run.build.count(id)<run.build.CAP: run._award(id)
		else: run._gain(10)
	queue_free()

# Up is forward. Each chamber has one shared floor and two blind thresholds.
func offset(u,s,tier=depth):
	var bend=smoothstep(220,380,u)
	return s*(64*smoothstep(62,213,u)+bend*(63 if wet and s<0 else 41)+sin(bend*TAU)*([0,12,-9,16,-14][tier]))

func label_at(p,txt,size,col):
	var w=UI.BOLD.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var start=(p-Vector2(w/2,0)).round()
	canvas.draw_string_outline(UI.BOLD,start,txt,HORIZONTAL_ALIGNMENT_LEFT,-1,size,4,Color("0b1016"))
	canvas.draw_string(UI.BOLD,start,txt,HORIZONTAL_ALIGNMENT_LEFT,-1,size,col)

func light(p,r,tint):
	for i in 5:
		canvas.draw_circle(p.round(),roundf(r*(1-i*0.17)),Color(tint,0.055))

func corridor(center,dir,stop,tail=false):
	# A band of light travels outwards only after the threshold is crossed.
	for i in range(300 if tail else 215,stop,2):
		var p=(center+Vector2(offset(i,dir,previous_depth if tail else depth),-i)).round()
		var shade=clampf((stop-i)/30.0,0.05,1)
		var tile=int((i-215)/14)
		var seam=(i-215)%14
		var col=Color("4f493b") if tile%3 else Color("595c55")
		if seam==0: col=Color("141f25")
		elif seam==2: col=Color("78735d")
		canvas.draw_rect(Rect2(p-Vector2(27,0),Vector2(55,2)),Color("0b1016"))
		canvas.draw_rect(Rect2(p-Vector2(23,0),Vector2(47,2)),Color(col,shade))
		for s in [-1,1]:
			var u=p+Vector2(s*20,0)
			canvas.draw_rect(Rect2(u,Vector2(2,2)),Color("a6884a",shade))
			if seam==6: canvas.draw_rect(Rect2(u-Vector2(3*s,0),Vector2(2,2)),Color("141f25"))
		if wet and dir<0 and i%6==1:
			canvas.draw_rect(Rect2(p+Vector2(roundf(sin(i+elapsed)*10)-9,0),Vector2(18,2)),Color("5e7e8b",shade))
	if not tail and stop>=335 and x<325:
		var prize=(center+Vector2(offset(325,dir),-325)).round()
		light(prize,29,UI.GOLD)
		if depth==4:
			var id=LEAVES[15-path if wet else path]
			if run.build.NOTES.has(id): id="wisdom"
			canvas.draw_texture_rect_region(UI.ICON_ATLAS,Rect2(prize-Vector2(12,12),Vector2(24,24)),UI.region(id))
		else:
			canvas.draw_texture_rect_region(ART,Rect2(prize-Vector2(12,12),Vector2(24,24)),Rect2(89,2,23,24))

func chamber(center,selected,open,reveal=260):
	var origin=(center-Vector2(120,215)).round()
	if reveal<260:
		for j in range(0,reveal,4):
			var row=260-j-4
			var rect=Rect2(0,row,240,4)
			var alpha=clampf((reveal-j)/24.0,0,1)
			canvas.draw_texture_rect_region(FLOOR_ART,Rect2(origin+rect.position,rect.size),rect,Color(1,1,1,alpha))
		return
	canvas.draw_texture(FLOOR_ART,origin)
	# Memory of the previous gates is set into the floor of each new hall.
	var level=depth-int(open)
	var prefix=path>>int(open)
	for i in level:
		var sign=1 if (prefix>>(level-i-1))&1 else -1
		var seal=origin+Vector2(120+sign*86,149-i*16)
		canvas.draw_circle(seal,6,Color("141f25"))
		for k in [-1,1]:
			canvas.draw_line(seal+Vector2(-sign*2,4*k),seal+Vector2(sign*2,0),UI.GOLD,1)
	for s in [-1,1]:
		var base=(center+Vector2(s*64,-215)).round()
		var lit=selected==s
		var tint=Color("879ea3") if wet and s<0 else Color("e3ddd1")
		if not open or not lit:
			canvas.draw_rect(Rect2(base-Vector2(27,58),Vector2(55,59)),Color("0b1016"))
			canvas.draw_circle(base-Vector2(0,58),27,Color("0b1016"))
			for j in 9:
				canvas.draw_rect(Rect2(base+Vector2(-26,j*2),Vector2(53,2)),Color("0b1016",1-j/9.0))
		canvas.draw_texture(ARCH,base-Vector2(56,105),Color.WHITE if lit or not open else Color("879ea3"))
		if not lit and open:
			continue
		if wet and s<0:
			for j in 12:
				var p=base+Vector2(roundf(sin(j*2.7+elapsed)*17)-8,5+j*2)
				canvas.draw_rect(Rect2(p,Vector2(16,2)),Color("5e7e8b" if j%3 else "879ea3"))
		if lit:
			light(base-Vector2(0,90),28,tint)
			canvas.draw_circle(base-Vector2(0,90),3,tint)
			for k in [-1,1]:
				var flame=base+Vector2(k*35,-30)
				canvas.draw_rect(Rect2(flame-Vector2(4,3),Vector2(9,12)),Color("0b1016"))
				canvas.draw_rect(Rect2(flame-Vector2(3,3),Vector2(7,8)),Color("a6884a"))
				canvas.draw_rect(Rect2(flame-Vector2(1,3),Vector2(3,6)),tint)
				light(flame,26+sin(elapsed*3)*3,UI.GOLD)
		if not open and selected!=0 and x<180:
			var key=OS.get_keycode_string(run.binding(0 if s<0 else 1))
			var p=base+Vector2(0,-24)
			if lit:
				light(p,32,UI.JADE)
				for k in [-1,1]:
					canvas.draw_line(p+Vector2(k*7,16),p+Vector2(0,12),UI.GOLD,2)
			label_at(p+Vector2(0,5),key,16,UI.GOLD if lit else UI.MUTED)

func paint():
	var head=Vector2(320,218)
	var cam=side*absf(offset(x,side))*smoothstep(180,351,x)
	var center=head+Vector2(-cam,x)
	var distance=(depth-int(x>=215))*SPAN+x
	var drift=roundf(fposmod(distance*0.44,640))
	for y in [drift-640,drift]:
		canvas.draw_texture(WATER,Vector2(-80-roundf((start_y+cam)*0.12),y))
	canvas.draw_rect(Rect2(0,0,640,320),Color("0b101655"))
	for i in 68:
		var p=Vector2(fposmod(i*113+sin(elapsed+i)*8-start_y*0.12-cam*0.12,640),fposmod(i*79+distance*0.44+elapsed*3,320)).round()
		if sin(i+elapsed)>0:
			canvas.draw_rect(Rect2(p,Vector2(2,2)),Color("798a92" if wet else "a6884a"))
	if prev_side and x<64:
		corridor(center+Vector2(-prev_height,SPAN),prev_side,380,true)
	elif x<66:
		canvas.draw_rect(Rect2(center+Vector2(-24,43),Vector2(48,120)),Color("323b42"))
	if x>=215:
		var stop=mini(380,215+int((x-215)*2.65))
		corridor(center,side,stop)
		if depth<4 and x>260:
			var origin=center+Vector2(offset(SPAN,side),-SPAN)
			chamber(origin,0,false,mini(260,int((x-260)*3.25)))
		elif depth==4 and stop>335:
			var exit=center+Vector2(offset(SPAN,side),-SPAN)
			light(exit,52,UI.JADE)
			for i in 4: canvas.draw_arc(exit,12+i*4,elapsed+i,elapsed+i+4,32,UI.JADE,2)
	chamber(center,side,x>=215)
	var parts=[head+Vector2(shift*absf(offset(x,side))-cam,0)]
	for p in history:
		var d=p-history.front()
		var spot=parts[0]+Vector2(d.y,-d.x)
		if spot.distance_to(parts.back())>=11: parts.append(spot)
		if parts.size()>run.player.segments.size(): break
	light(parts[0],42,UI.JADE)
	for i in range(parts.size()-1,-1,-1):
		var vec=parts[maxi(i-1,0)]-parts[mini(i+1,parts.size()-1)]
		canvas.draw_set_transform(parts[i].round(),vec.angle())
		var rect=Rect2(0,0,31,23) if i==0 else Rect2(61,4,23,15)
		if i==parts.size()-1: rect=Rect2(33,4,27,15)
		canvas.draw_texture_rect_region(ART,Rect2(-rect.size/2,rect.size),rect)
	canvas.draw_set_transform(Vector2.ZERO)
	label_at(Vector2(320,22),"Подтронье",16,UI.PAPER)
	for i in 4:
		var p=Vector2(299+i*14,34)
		for y in range(-4,5):
			var w=4-abs(y)
			canvas.draw_rect(Rect2(p+Vector2(-w,y),Vector2(w*2+1,1)),UI.GOLD if i<depth else Color("595c55"))
	if wet:
		label_at(Vector2(552,287),"Паводок   %d с"%ceili(left),13,UI.PAPER)
		canvas.draw_rect(Rect2(496,296,112,3),Color("141f25"))
		canvas.draw_rect(Rect2(496,296,roundf(112*left/20),3),Color("879ea3"))
	if distance<175:
		label_at(Vector2(320,301),"Вода замедляет ход" if wet else "Выбери арку",13,UI.PAPER)
	if lock>0:
		canvas.draw_rect(Rect2(280,311,roundf(80*(1-lock/1.3)),2),UI.JADE)
