extends RefCounted

const Tile = preload("res://scripts/cell_run.gd").Terrain
const COSTS := [21,23,25,27,29,30]
enum Item { SCALE, TENDON, FANG, ASH, ROOT, RESIN, BARK, DEW }
const ITEMS := [
	["Лунная чешуя","До урона от порчи","на 0,18 с дольше",3],
	["Жила ветра","Поворот доступен","на 0,05 с раньше",3],
	["Ледяной клык","Один поворот","на каждом поле льда",1],
	["Плащ из пепла","Первые угли на круге","не наносят урон",1],
	["Живой корень","Защита родника","длится на 2 с дольше",2],
	["Янтарная смола","Защита от любых","двух ударов",0],
	["Кора дуба","Защита от 3 ударов","терний или углей",0],
	["Чистая роса","Поглотить 3 удара","порчи",0]
]

var level := 1
var xp := 0
var required: int:
	get: return COSTS[mini(level-1,COSTS.size()-1)]
var picked := 0
var last_xp := 0
var ranks := [0,0,0,0,0,0,0,0]
var offers := []
var choosing: bool:
	get: return not offers.is_empty()
var shields := 0
var wards := 0
var armor := 0
var ash_ready := false

func value(tile: int) -> int:
	return 4 if tile in [Tile.CURSE,Tile.ICE,Tile.COALS] else 3

func collect(tile: int) -> bool:
	picked += 1
	last_xp = value(tile)
	xp += last_xp
	if xp>=required:
		xp -= required
		level += 1
		var pool := []
		for id in ITEMS.size():
			var limit: int = ITEMS[id][3]
			if limit==0 or ranks[id]<limit: pool.append(id)
		pool.shuffle()
		offers = pool.slice(0,3)
		# Teach lasting perks and consumable protection in the first draft.
		if level==2:
			offers = [[Item.FANG,Item.TENDON].pick_random(),
				[Item.SCALE,Item.ASH,Item.ROOT].pick_random(),
				[Item.RESIN,Item.BARK,Item.DEW].pick_random()]
			offers.shuffle()
		return true
	return false

func take(slot: int) -> int:
	if slot<0 or slot>=offers.size(): return -1
	var id: int = offers[slot]
	offers.clear()
	ranks[id] += 1
	match id:
		Item.RESIN: armor += 2
		Item.BARK: shields += 3
		Item.DEW: wards += 3
		Item.ASH: ash_ready = true
	return id
