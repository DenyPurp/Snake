extends "res://scripts/rings.gd"
const ARTWOOD=preload("res://sprites/marsh.png")
var event_text=""
var grove=[]
var used=false
var requested=false
var gifts=0
var pilgrim=""
var arrival=5.0
func _ready():
	super._ready()
	gifts=int(build.cfg.get_value("profile","gifts",0))

func _layout():
	grove.clear()
	for i in range(1,32):
		if i in [3,7,12,16,19,23,27]: continue
		var r=rng.randi_range(-1,3)
		var a=i*TAU/SECTORS
		grove.append({"p":_point(a,r),"a":a,"lane":r,"kind":i%5,"gone":false,"locked":false})

func _restock():
	_layout()
	used=false
	requested=false
	for kid in get_children():
		if kid.is_in_group("food"): kid.queue_free()
	chests.clear()
	for j in range(1,34):
		var p=_point((j+0.5)*TAU/SECTORS,rng.randi_range(-1,3))
		if j in [5,14,24,31]: chests.append(p)
		else: _place(preload("res://scenes/food/food.tscn"),p)

func _advance(dt:float):
	super._advance(dt)
	arrival=maxf(0,arrival-dt)
	pilgrim=""
	if lane==1 and absf(section()-7)<0.38: pilgrim="Малфуриёж"
	if lane==0 and absf(section()-16)<0.38 and not requested and gifts<4: pilgrim="Грид"
	if lane==2 and absf(section()-23)<0.38 and not used: pilgrim="Оберег"
	event_text="Темнолесье   ·   Корни Глеймдрасиля" if arrival>0 else ""
	if pilgrim: event_text=OS.get_keycode_string(binding(8))+"   ·   "+pilgrim
	for h in grove:
		var dist=(h.a-progress)*RADIUS
		if h.gone or h.locked or dist>335 or dist<0: continue
		h.locked=true
		if h.kind in [1,2]: h.p=_point(h.a,lane)
		if h.kind==3 and build.count("salt"): h.gone=true

func _body_hit()->String:
	for h in grove:
		if h.gone or not h.locked: continue
		if h.kind==1 and (h.a-progress)*RADIUS>38: continue
		for i in range(-1,player.segments.size()):
			var p=player.position if i<0 else player.segments[i].position
			if p.distance_to(h.p)<22 and (i<0 or (progress-h.a)*RADIUS<17):
				h.gone=true
				hit_index=i
				return ["Живые корни","Железный лист","Мученик","Страж древа","Плод порчи"][h.kind]
	return ""

func _notes():
	return {} if build.seen.has("thunder") else {"thunder":_point(3*TAU/SECTORS,1)}

func _interact():
	if not pilgrim: return
	if pilgrim=="Оберег":
		used=true
		if rng.randf()<0.7:
			charges+=1
			shield=true
		else: turn_lock=1
		return
	var npc=preload("res://scripts/ui/swamp_talk.gd").new()
	npc.who=pilgrim
	_start_encounter(npc)

func farewell(who,go,_small):
	finish_encounter()
	if who!="Грид": return
	requested=true
	if not go: return
	var need=gifts+1
	if gifts>=4 or build.items.values().reduce(func(a,b): return a+b,0)<need: return
	for id in build.items.keys():
		var count=mini(need,build.count(id))
		build.items[id]-=count
		if build.items[id]==0: build.items.erase(id)
		if id=="shield":
			charges=maxi(0,charges-count)
			shield=charges>0
		need-=count
		if not need: break
	gifts+=1
	build.cfg.set_value("profile","gifts",gifts)
	if gifts==4:
		build.seen["stone"]=true
		charges+=5
		shield=true
		read_note("stone")
	build.save()

func _sprite(p,row,size):
	ink.draw_texture_rect_region(ARTWOOD,Rect2(p.round()-Vector2.ONE*size/2,Vector2.ONE*size),Rect2(64*(int(clock*4)%4),64*row,64,64))

func _paint():
	if intro:
		_draw_entrance()
		return
	for h in grove:
		if h.gone or player.position.distance_to(h.p)>600: continue
		var p=h.p
		var dist=(h.a-progress)*RADIUS
		if h.kind in [1,2] and not h.locked: continue
		if h.kind==1:
			ink.draw_circle(p,16,Color("141f25"))
			var drop=maxf(0,dist-38)*0.46
			p=p-Vector2(0,drop)
			for i in 25:
				var w=roundi(sin(i*PI/25)*7)
				ink.draw_rect(Rect2(p+Vector2(-w+i/3-4,i-12),Vector2(w*2+1,1)),Color("798a92"))
			ink.draw_line(p-Vector2(4,12),p+Vector2(4,12),UI.PAPER,2)
		elif h.kind==4:
			ink.draw_texture_rect_region(preload("res://sprites/mire_life.png"),Rect2(p-Vector2(16,16),Vector2(32,32)),Rect2(89,2,23,24))
			for j in 6:
				var d=Vector2.from_angle(j*PI/3+clock)
				ink.draw_line(p+d*12,p+d*20,Color("bb7f57"),2)
		else: _sprite(p,[3,0,8,7][h.kind],55)
	for p in chests: _sprite(p,9,46)
	for p in _notes().values():
		ink.draw_texture_rect_region(UI.ICON_ATLAS,Rect2(p-Vector2(12,12),Vector2(24,24)),UI.region("wisdom"))
	_sprite(_point(7*TAU/SECTORS,1),10,78)
	if not requested and gifts<4: _sprite(_point(16*TAU/SECTORS,0),11,68)
	if not used: _sprite(_point(23*TAU/SECTORS,2),9,42)
	if shield or grace>0: ink.draw_arc(player.position,20,0,TAU,32,UI.JADE,2)
