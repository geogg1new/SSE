class_name Brain
## Модель поведения NPC (utility AI). У каждого есть потребности, они со временем падают.
## NPC сравнивает все доступные занятия, выбирает самое полезное для себя и идёт туда.
## События (шум, темнота, удар током) прерывают занятие. То, что случилось, NPC помнит и потом припоминает.

const NEEDS := {"food": .010, "rest": .008, "social": .014, "fun": .012, "duty": .010}      # падение за игровую минуту
## Что даёт занятие, сколько минут длится, поза.
const KINDS := {
	"sit": {"give": {"rest": .5}, "min": 14, "pose": "sit"},
	"eat": {"give": {"food": .8, "rest": .1}, "min": 12, "pose": "sit"},
	"buy": {"give": {"food": .6, "fun": .1}, "min": 5, "pose": "stand"},
	"chat": {"give": {"social": .6, "fun": .15}, "min": 9, "pose": "stand"},
	"phone": {"give": {"fun": .35, "social": .1}, "min": 8, "pose": "phone"},
	"look": {"give": {"fun": .25}, "min": 6, "pose": "arms"},
	"work": {"give": {"duty": .7}, "min": 16, "pose": "work"},
	"cards": {"give": {"fun": .7, "social": .4}, "min": 22, "pose": "sit"},
	"guitar": {"give": {"fun": .8, "social": .2}, "min": 18, "pose": "sit"},
	"sleep": {"give": {"rest": 1.0}, "min": 40, "pose": "sleep"},
	"clean": {"give": {"duty": .7}, "min": 10, "pose": "work"},
}
## Характер: множители потребностей, терпение к шуму, тянется ли к рубильнику, поможет ли.
const TRAIT := {
	"te": {"duty": 1.5, "social": .8, "patience": 9, "fixer": 0, "helper": 1},
	"t2": {"duty": 1.6, "social": .7, "patience": 4, "fixer": 0, "helper": 1},
	"t3": {"duty": 1.2, "fun": .6, "patience": 7, "fixer": 0, "helper": 1, "watch": 1},
	"t4": {"duty": 1.5, "patience": 4, "fixer": 0, "helper": 1},
	"di": {"fun": 1.5, "social": 1.4, "duty": .3, "patience": 12, "fixer": 1, "helper": 0},
	"ai": {"duty": 1.6, "fun": .6, "patience": 5, "fixer": 0, "helper": 1},
	"sa": {"fun": 1.7, "duty": .4, "patience": 8, "fixer": 0, "helper": 0, "watch": 1},
	"gu": {"duty": 1.3, "rest": 1.4, "patience": 3, "fixer": 0, "helper": 1},
	"ro": {"duty": 1.8, "patience": 3, "fixer": 0, "helper": 1},
	"se": {"duty": 1.6, "patience": 5, "fixer": 0, "helper": 1},
	"c3": {"social": 1.8, "patience": 9, "fixer": 1, "helper": 1}, "c4": {"fun": 1.8, "patience": 3, "fixer": 0, "helper": 0, "watch": 1},
	"c5": {"fun": 1.3, "patience": 10, "fixer": 1, "helper": 1}, "c6": {"duty": 1.4, "patience": 8, "fixer": 1, "helper": 1},
	"c7": {"duty": 1.9, "patience": 2, "fixer": 0, "helper": 0}, "c8": {"duty": 1.2, "patience": 3, "fixer": 1, "helper": 0},
	"c9": {"patience": 6, "fixer": 0, "helper": 0, "watch": 1}, "c10": {"fun": 1.5, "patience": 4, "fixer": 1, "helper": 0},
}
const SAY := {
	"noise": {"": ["Громче можно? Я ещё слышу одним ухом.", "О, концерт. А антракт будет?"], "di": ["Мощно! Дай подержать! Ну дай!"], "t2": ["Пожалуйста, предупреждайте перед шумом."],
		"ro": ["Долби, долби. Подметать тоже ты будешь?"], "gu": ["Сорок лет тишины. И вот."], "sa": ["Звук огонь! Не останавливайся, пишу!"], "ai": ["Я считаю сечение! Считала."],
		"te": ["Звук ровный. Диск не ведёт. Продолжай."], "c4": ["У меня эфир! Хотя ладно, это контент."], "c7": ["Шум вне регламента. Записываю."], "c3": ["Сынок, ты стену-то оставь."], "c8": ["Жильцы уже пишут. Капслоком."]},
	"dust": {"": ["Кхе! Пылесос придумали не просто так.", "Я теперь серый. Был голубой."], "ro": ["Пылесос где? ПЫЛЕСОС ГДЕ?"], "di": ["Как в пустыне. Только в колледже."], "c4": ["Мой фон! Он был розовый!"]},
	"dark": {"": ["Э, а свет?", "Кто выключил?"], "di": ["О, темно! Сейчас включу, я умею!"], "te": ["Обесточил? Молодец. Плакат повесил?"], "ai": ["Хорошо, что я выучила конспект на ощупь."], "gu": ["Темно, как в девяносто третьем."],
		"c3": ["Ой, пробки! Сынок, я щёлкну!"], "c5": ["Братан, темно. Я включу, не парься."], "c8": ["Непорядок! Сейчас включим."], "c6": ["Свет ушёл. Включу, овцы боятся."], "c10": ["Ферма стоит! Включаю!"]},
	"sign": {"": ["«Не включать». Понял, не трогаю.", "А, плакат. Работают люди. Ладно, постою."], "di": ["Плакат... Меня таким били. Не трогаю."], "te": ["Плакат на месте. Горжусь, но молча."]},
	"flip": {"": ["Включил! Не благодарите.", "Щёлк! Вот и светло."], "di": ["Я включил, брат! Я всегда включаю!"], "c3": ["Щёлкнула! Светло-то как!"]},
	"shock": {"": ["Ты живой?! Скажи что-нибудь!", "Отойди от щита! Кто-нибудь, выключите!"], "te": ["Сядь. Дыши. Теперь скажи, что ты НЕ проверил."], "di": ["Брат! У тебя волосы как у Амперыча!"], "sa": ["Это войдёт в подборку. Ты как, нормально?"],
		"ai": ["Сядь! Рукой не трогай! Пульс есть?"], "gu": ["Искрит, а не горит. Слабо учат."], "c4": ["Ты светился! Без фильтра!"], "c3": ["Господи! Чаю ему, сладкого!"]},
	"greet": {"": ["Привет.", "О, ты."], "di": ["Брат! Ты вовремя!"], "sa": ["Йо! Помаши в камеру."], "ai": ["Привет. Не отвлекай, я почти досчитала."], "gu": ["Ноги вытер?"], "ro": ["По мокрому не ходи!"], "te": ["Живой. Уже хорошо."], "t2": ["Добрый день. Рюкзак на крючок."], "t3": ["Я тебя видел ещё у входа."], "t4": ["Дверь прикрыли?"], "se": ["Заходи, грейся."]},
	"watch": {"": ["Ничего, что я смотрю? Интересно же."], "t3": ["Я смотрю. Я всегда смотрю."], "sa": ["Снимаю. Работай естественно."], "di": ["А если этот провод сюда? Молчу, молчу."], "te": ["Не спеши. Стена никуда не уйдёт."], "c3": ["Пирожок будешь? Руки не занимай, я в рот положу."],
		"c4": ["Повернись к свету. Нет, стена к свету."], "c5": ["Красиво работаешь. Спину ровно!"], "c7": ["По плану у вас ещё сорок минут."], "c8": ["А подешевле никак?"], "c6": ["Хорошо режешь. Как барана."], "c9": ["А этот кабель за мной не следит?"], "c10": ["Инвестирую взглядом."]},
	"good": {"": ["Ого, работает. Сам сделал?"], "te": ["Чисто. Не перехвалить бы."], "di": ["Горит! И не то, что обычно!"], "sa": ["«Было и стало». Идеальный ролик."]},
	"remember_dark": {"": ["Вчера ты нас без света оставил. Помню."], "di": ["Помнишь, ты свет вырубил? Я в темноте самсу нашёл. Чужую."], "gu": ["Свет вырубал? В журнале записано."]},
	"remember_shock": {"": ["Как рука? После того случая."], "di": ["Тебя вчера дёрнуло. Меня тоже, но я не проверял."], "te": ["Указатель сегодня в кармане? Покажи."], "ai": ["Ты плакат теперь вешаешь? Пообещай."]},
	"remember_noise": {"": ["Сегодня без перфоратора? Счастье."], "ro": ["Пыль твою до сих пор мету."], "sa": ["Твой штроборез набрал две тысячи просмотров."]},
	"remember_good": {"": ["Видел твою работу. Ровно сделал."], "te": ["Твой щиток до сих пор не сгорел. Рекорд группы."], "ai": ["Дашь конспект по щитку? У тебя правда хорошо."]},
}
const CHAT := [
	["Ты на РК готов?", "Морально да. Умственно нет.", "Тогда мы на одном уровне."],
	["Кто опять съел мою самсу?", "Камера в коридоре есть. Спроси Зоркина.", "Он уже знает. Он просто смотрит."],
	["Амперыч сказал, ток не щиплет, а знакомится.", "Со мной он уже на «ты»."],
	["У тебя какой пароль от вай-фая?", "Двенадцать точек.", "Каких точек?", "Ну, там точки были."],
	["Кот светился сегодня?", "Нет. Видимо, экономит."],
	["Я вчера заснул на законе Ома.", "Сопротивление подушки победило."],
	["Дима снова что-то включил.", "Что?", "Мы не знаем. Но оно гудит."],
	["Шаурма сегодня без лука.", "А что там?", "Не спрашивай. Без лука."],
]

var who := ""
var needs := {}
var act := {}                # текущее занятие {kind, spot, left}
var opinion := 0.0           # отношение к игроку, -30..30
var memory := []             # [{what, day}]
var annoyed := 0.0
var greeted := false
var _bored := {}             # что недавно делал: не ходить по кругу
var _said := {}
var _rng := RandomNumberGenerator.new()


func _init(id := "", seed_value := 0) -> void:
	who = id
	_rng.seed = hash(id) + seed_value
	for n in NEEDS:
		needs[n] = _rng.randf_range(.35, .95)


func tr_(k: String, def := 1.0) -> float:
	return TRAIT.get(who, {}).get(k, def)


## Прошло dt игровых минут.
func tick(dt: float) -> void:
	for n in NEEDS:
		needs[n] = clampf(needs[n] - NEEDS[n] * tr_(n) * dt, 0, 1)
	for k in _bored.keys():
		_bored[k] = maxf(_bored[k] - dt * .02, 0)
	annoyed = maxf(annoyed - dt * .25, 0)
	if act:
		act.left -= dt
		var g: Dictionary = KINDS[act.kind].give
		for n in g:
			needs[n] = clampf(needs[n] + g[n] * dt / KINDS[act.kind].min, 0, 1)


## Насколько занятие полезно прямо сейчас. Чем сильнее голод, тем выше цена еды: нужда в квадрате.
func score(kind: String, dist: float) -> float:
	var s := 0.0
	var g: Dictionary = KINDS[kind].give
	for n in g:
		var lack: float = 1 - needs[n]
		s += lack * lack * g[n] * tr_(n)
	return s - dist * .012 - _bored.get(kind, 0.0) * .35 + _rng.randf() * .04


## spots: [{id, kind, dist, free}]. Возвращает выбранное место или {}.
func choose(spots: Array) -> Dictionary:
	var best := {}
	var top := -9.0
	for s in spots:
		if not s.free or (s.has("only") and who not in s.only):
			continue
		var v := score(s.kind, s.dist)
		if v > top:
			top = v
			best = s
	return best


func begin(spot: Dictionary) -> void:
	act = {"kind": spot.kind, "spot": spot.id, "left": KINDS[spot.kind].min * _rng.randf_range(.7, 1.3)}
	_bored[spot.kind] = minf(_bored.get(spot.kind, 0.0) + .5, 1.5)


func busy() -> bool:
	return not act.is_empty() and act.left > 0


## Реакция на событие. Возвращает команду: {do, say} или {}.
## do: ears, panic, help, fix, look, cough, none
func react(ev: String, dist: float, ctx := {}) -> Dictionary:
	match ev:
		"noise":
			if dist > 9:
				return {}
			annoyed += .5 * (1.5 - dist / 9)
			if annoyed > tr_("patience", 6):
				annoyed = 0
				like(-1)
				remember("noise", ctx.get("day", 0))
				return {"do": "ears", "say": line("noise")}
			return {"do": "ears" if dist < 5 and tr_("patience", 6) < 6 else "none", "say": line("noise") if once("noise") else ""}
		"dust":
			if dist > 6 or not once("dust"):
				return {}
			like(-1)
			return {"do": "cough", "say": line("dust")}
		"dark":
			remember("dark", ctx.get("day", 0))
			if tr_("fixer", 0) > 0:
				return {"do": "fix", "say": line("dark")}
			return {"do": "look", "say": line("dark") if dist < 12 else ""}
		"shock":
			remember("shock", ctx.get("day", 0))
			like(1 if tr_("helper", 0) > 0 else 0)
			return {"do": "help" if tr_("helper", 0) > 0 or dist < 3 else "panic", "say": line("shock")}
		"good":
			remember("good", ctx.get("day", 0))
			like(1)
			return {"do": "look", "say": line("good")}
		"near":
			if greeted:
				return {}
			greeted = true
			return {"do": "look", "say": recall(ctx.get("day", 0)) if _rng.randf() < .6 else line("greet")}
	return {}


## У рубильника: с плакатом не включит, без плаката включит. Это и есть смысл плаката.
func at_switch(plaque: bool) -> Dictionary:
	return {"flip": not plaque, "say": line("sign" if plaque else "flip")}


func remember(what: String, day: int) -> void:
	for m in memory:
		if m.what == what and m.day == day:
			return
	memory.append({"what": what, "day": day})
	if memory.size() > 12:
		memory.pop_front()


## Припомнить вчерашнее. Если вспоминать нечего, просто поздороваться.
func recall(day: int) -> String:
	for i in range(memory.size() - 1, -1, -1):
		var m: Dictionary = memory[i]
		if m.day < day and m.day >= day - 2 and not m.get("told", false):
			m.told = true
			return line("remember_" + m.what)
	return line("greet")


func like(v: float) -> void:
	opinion = clampf(opinion + v, -30, 30)


func once(k: String) -> bool:
	if _said.has(k):
		return false
	_said[k] = true
	return true


func line(k: String) -> String:
	var d: Dictionary = SAY.get(k, {})
	var l: Array = d.get(who, d.get("", [""]))
	return l[_rng.randi() % l.size()]


func to_dict() -> Dictionary:
	return {"opinion": opinion, "memory": memory}


func load_dict(d: Dictionary) -> void:
	opinion = d.get("opinion", 0.0)
	memory = d.get("memory", [])


# --- Расписание ---

const TEACHER := {1: "te", 2: "te", 3: "te", 4: "te", 5: "te", 6: "te", 7: "te", 8: "te", 9: "t2", 10: "t2", 11: "t2", 12: "t3", 13: "t4", 14: "t4", 15: "te", 16: "t3"}


## Где человек находится. phase: theory, practice, exam, free (после пар).
static func place(id: String, day: int, phase: String, minute: int) -> String:
	var hour := minute / 60
	if id == TEACHER[day]:
		return {"theory": "class101", "law": "class101", "practice": "lab", "exam": "corridor", "free": "corridor" if hour < 19 else "home"}[phase]
	match id:
		"te", "t2", "t3", "t4":
			return "corridor" if (day + id.hash()) % 3 == 0 and hour < 17 else "home"
		"gu":
			return "corridor"
		"se":
			return "shop"
		"ro":
			return ["corridor", "lab", "corridor", "class101"][hour % 4] if hour < 20 else "home"
		"di", "ai", "sa":
			var k := ["di", "ai", "sa"].find(id)
			match phase:
				"theory", "law": return "class101" if hour >= 9 or id == "ai" else "corridor"
				"practice", "exam": return "lab" if (day + k) % 3 != 0 else "corridor"
			if hour < 17: return ["corridor", "lab", "street"][(day + k + hour) % 3]
			if hour < 20: return ["street", "kitchen", "shop"][(day + k) % 3]
			return "kitchen"
	return "home"
