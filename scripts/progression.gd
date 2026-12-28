extends RefCounted

const SKILLS = {
	"step":["Перо ворона","Быстрые повороты на 4 с",9],
	"ember":["Раскол","На метке × открой тайный путь",6],
	"ward":["Венец","Защита головы от одного удара",27],
	"clock":["Зимняя стужа","Замедли ловушки на 5 с",15],
	"magnet":["Зов корней","Притяни гранаты на 6 с",14],
	"faith":["Покров","Неуязвимость на 2 с",20],
	"speed":["Бросок","Ускорение на 3 с",9],
	"blood":["Кровь Локи","Обменяй сегмент на заряд щита",22],
	"wisdom":["Руны","Двойной опыт на 10 с",26],
	"bounty":["Дар норн","Удача для следующего сундука",35]
}
const ITEMS = {
	"shield":["Щит храма","+1 заряд сейчас и на новом круге","Редкий","Соль продлевает защиту щита."],
	"ice":["Ледяное сердце","Замедляет ход, кроме броска","Обычный","Воск дольше хранит холод."],
	"wax":["Чёрный воск","+2 с к серии гранатов","Обычный","Со льдом усиливает поворот."],
	"key":["Костяной ключ","+5 к радиусу открытия сундуков","Обычный","С монетой приносит удачу."],
	"salt":["Святая соль","Исчезает при ударе, защита 3 с","Эпический","Щит бережёт соль."],
	"coin":["Грош переправы","+1 к удаче и +5 очков за плод","Редкий","Ключ удваивает удачу монеты."]
}
const NOTES = {
	"ford":["У переправы","Под крестом вырезаны три имени. Фенрир. Хель. Последнее смыла вода. На обороте — след чешуи."],
	"candle":["Воск на полях","Смотритель зажёг три свечи. Первую задул волк, вторую унесла мёртвая дева. Последняя горит под водой."],
	"wall":["Надпись в стене","Девять ночей висел он на ветвях. Девять раз ударил колокол. На десятый раз за стеной открылся путь."],
	"thunder":["Молитва о громе","Отведи молот от наших лодок. Когда Мировой Змей отпустит хвост, и сам громовержец пройдёт лишь девять шагов."]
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
var cfg := ConfigFile.new()

func _path():
	return "res://.godot/chronicle.cfg" if "--ui-test" in OS.get_cmdline_user_args() else "user://chronicle.cfg"

func _init():
	cfg.load(_path())
	fruits = cfg.get_value("profile","fruits",0)
	base = cfg.get_value("profile","base","step")
	seen = cfg.get_value("profile","seen",{})
	seen["step"]=true
	skills[base]=1

func save():
	cfg.set_value("profile","seen",seen)
	cfg.set_value("profile","fruits",fruits)
	cfg.set_value("profile","base",base)
	if cfg.save(_path())!=OK: push_warning("Не удалось сохранить кодекс")

func available(id):
	match id:
		"blood": return seen.has("candle")
		"bounty": return seen.has("wall")
		"salt": return fruits>=5
		_: return true

func needed() -> int:
	return 120+40*(level-1)

func rank(id: String) -> int:
	return skills.get(id,0)

func count(id: String) -> int:
	return items.get(id,0)

func luck():
	return count("coin")*(2 if count("key") else 1)+int(active.get("bounty",0))*5

func offers() -> Array:
	var pool = SKILLS.keys().filter(func(id): return available(id) and id!=base)
	pool.shuffle()
	var result = pool.slice(0,3)
	if not rank("ember") and not result.has("ember"): result[0]="ember"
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
