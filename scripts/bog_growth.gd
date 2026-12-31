extends RefCounted

const EXIT_LEVEL := 5
const COSTS := [3,3,4,4,5,5,6]
const EXIT_APPLES := 3 + 3 + 4 + 4
const TECHNIQUES := ["step", "shell", "ghost", "frost"]
const PASSIVES := ["scales", "bite", "feather", "heart", "moss"]
const INSTANT := ["dew", "husk", "ward"]
const GUIDE := {
	"step": ["Шаг тени", "Меняй дорожку каждые\n0,65 с вместо 1 с."],
	"shell": ["Каменный панцирь", "Щит от завала или терний.\nВосстанавливается\nв начале каждого круга."],
	"ghost": ["Призрачное тело", "Нажми E для 2 с\nнеуязвимости. Заряд\nвернётся через 10 с."],
	"frost": ["Зимняя стужа", "Змей движется на 12%\nмедленнее. Больше\nвремени на поворот."],
	"scales": ["Медная чешуя", "Ещё один щит от завала\nили терний. Заряжается\nв начале каждого круга."],
	"bite": ["Железная пасть", "Для пролома завала\nнужно на два сегмента\nменьше."],
	"feather": ["Перо ворона", "Перезарядка поворота\nсократится на 0,12 с."],
	"heart": ["Сердце плода", "Каждое следующее яблоко\nдаёт ещё один сегмент.\nОпыт не меняется."],
	"moss": ["Золотой мох", "Скорость движения\nснизится на 8%. Разгон\nот терний сохранится."],
	"dew": ["Капля озера", "Змей сразу вырастет\nна два сегмента."],
	"husk": ["Старая кожа", "Один раз спасёт от\nбездны или потери\nпоследнего сегмента."],
	"ward": ["Запас чешуи", "Два дополнительных щита\nот завалов и терний\nдо конца этого круга."]
}

var apples := 0
var level := 1
var progress := 0
var cost: int:
	get: return COSTS[mini(level-1,COSTS.size()-1)]
var unlocked: bool:
	get: return level >= EXIT_LEVEL
var choices: Array = []
var technique := ""
var ranks := {}
var shields := 0
var saves := 0
var ghost_left := 0.0
var ghost_cd := 0.0

func rank(id: String) -> int:
	return ranks.get(id, 0)

func collect(rng: RandomNumberGenerator):
	apples += 1
	progress += 1
	if progress < cost: return
	progress = 0
	level += 1
	var pool := TECHNIQUES.duplicate()
	if not technique.is_empty():
		pool = []
		for key in PASSIVES:
			if rank(key) < 2: pool.append(key)
		# Keep three distinct rewards available even on endless runs.
		pool.append_array(INSTANT if pool.is_empty() else ["dew", "husk"])
	for i in 3:
		choices.append(pool.pop_at(rng.randi_range(0, pool.size()-1)))

func take(index: int) -> String:
	if index < 0 or index >= choices.size(): return ""
	var id: String = choices[index]
	choices.clear()
	if id in TECHNIQUES: technique = id
	if id not in INSTANT: ranks[id] = rank(id)+1
	if id == "ward": shields += 2
	if id in ["shell","scales"]: shields += 1
	if id == "husk": saves += 1
	return id

func recharge():
	shields = rank("shell") + rank("scales")

func tick(dt: float):
	ghost_left = maxf(0,ghost_left-dt)
	ghost_cd = maxf(0,ghost_cd-dt)

func cast() -> bool:
	if technique != "ghost" or ghost_cd > 0: return false
	ghost_left = 2.0
	ghost_cd = 10.0
	return true
