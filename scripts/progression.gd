extends RefCounted

const SKILLS = {
	"step":["Поворот","A / D   ·   переход на одну полосу",0.5],
	"ward":["Венец","Защита головы от одного удара",27],
	"magnet":["Зов корней","Притяни плоды на 6 с",14],
	"faith":["Покров","Неуязвимость на 2 с",20],
	"speed":["Бросок","Ускорение на 3 с",9],
	"blood":["Плата тени","Обменяй сегмент на заряд щита",22],
	"bounty":["Дар Умбры","Удача для следующего узла",35]
}
const ITEMS = {
	"shield":["Щит храма","+1 заряд, восстановление за 60 с","Редкий","Соль продлевает защиту щита."],
	"ice":["Ледяное сердце","Замедляет ход, кроме броска","Обычный","Не влияет на скорость Броска."],
	"salt":["Святая соль","Исчезает при ударе, защита 3 с","Эпический","Щит бережёт соль."],
	"coin":["Грош переправы","+1 к удаче","Редкий","Повышает шанс редких и эпических предметов."]
}
const NOTES = {
	"stone":["Каменная кожа","Грид оставил у твоих ног пять осколков панциря. Пять ударов они примут на себя."],
	"hut":["Журнал лодочника","Их имена выбивали на меди. Бирки пережили лодки, людей и даже дорогу к пристани. За последней прислали паучиху."],
	"ford":["След воды","Старики называют эти топи слезами Глеймдрасиля. На каждом столбе — зарубка. Вода уже выше последней."],
	"candle":["Реестр имён","В списке Собирательницы одни и те же имена. В первый раз они написаны чернилами. Во второй — тиной."],
	"wall":["Подтронье","Под корнями виднеются зарубки. Когда вода уходит, они складываются в карту затонувших жилищ."],
	"thunder":["За завесой","Узлы Умбры удерживают вещи, давно утраченные в иных мирах. Иногда из них доносится голос хозяина."]
}
const CAP = 3
const slots = 6
var level := 1
var xp := 0
var fruits := 0
var items := {}
var skills := {}
var seen := {}
var cooldown := {}
var active := {}
var base := "step"
var dash=false
var cfg := ConfigFile.new()
var story:bool=ProjectSettings.get_setting("game/story_enabled",false)

func _path():
	return "res://.godot/chronicle.cfg" if "--ui-test" in OS.get_cmdline_user_args() else "user://chronicle.cfg"

func _init():
	cfg.load(_path())
	fruits = cfg.get_value("profile","fruits",0)
	seen = cfg.get_value("profile","seen",{})
	seen["step"]=true
	skills[base]=1
	dash=(not story or seen.has("hut")) and cfg.get_value("profile","dash",false)

func save():
	cfg.set_value("profile","seen",seen)
	cfg.set_value("profile","fruits",fruits)
	cfg.set_value("profile","base",base)
	cfg.set_value("profile","dash",dash)
	if cfg.save(_path())!=OK: push_warning("Не удалось сохранить кодекс")

func available(id):
	if not SKILLS.has(id) and not ITEMS.has(id): return false
	match id:
		"blood": return not story or seen.has("candle")
		"bounty": return not story or seen.has("wall")
		"salt": return fruits>=5
		_: return true

func needed() -> int:
	return 40+10*mini(6,int((level-1)/2))

func rank(id: String) -> int:
	return skills.get(id,0)

func count(id: String) -> int:
	return items.get(id,0)

func luck():
	return count("coin")+int(active.get("bounty",0))*5

func offers() -> Array:
	var pool = SKILLS.keys().filter(func(id): return available(id) and id!=base)
	pool.shuffle()
	var result = pool.slice(0,3)
	return result

func equip(id: String, replace := "") -> bool:
	if not SKILLS.has(id) or not available(id): return false
	if not skills.has(id) and skills.size()>=slots:
		if not skills.has(replace) or replace==base: return false
		skills.erase(replace)
		active.erase(replace)
	skills[id]=rank(id)+1
	seen[id]=true
	save()
	return true

func reward():
	var pool = []
	for id in ITEMS:
		if not available(id) or count(id)>=CAP: continue
		var weight = 10
		if ITEMS[id][2]=="Редкий": weight=4+luck()
		if ITEMS[id][2]=="Эпический": weight=2+luck()
		for i in weight: pool.append(id)
	active.erase("bounty")
	return "" if pool.is_empty() else pool.pick_random()
