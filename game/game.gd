extends Node
## Состояние игры: кто играет, день, деньги, склад, заказы. Экраны и 3D-мир читают его отсюда.

signal changed
signal toast(text: String, kind: String)
signal message_came(o: Dictionary)

const PASS_SCORE := 50.0
const LAST_DAY := 15
const START_MONEY := 3000
const GEAR := {"lunch": {"n": "Термос от бабушки", "p": 3500, "d": "Сытость тратится на треть медленнее."},
	"kit": {"n": "Свой набор электрика", "p": 21000, "d": "Всё, что лежит в сумке Амперыча, но твоё. Детали в магазине дешевле на 20%."},
	"permit": {"n": "Курсы: допуск до 1000 В", "p": 5000, "d": "С экзаменом. За щитки и вводы клиенты платят на 20% больше."},
	"glasses": {"n": "Умные очки", "p": 4500, "d": "Клиенты робеют: на один глупый вопрос меньше."}}
const PANELS := ["o_panel", "f_main1", "f_main2", "f_break", "f_sock1"]      # работа в щитке: за допуск доплачивают
## С какого дня дают инструмент: сначала тема, потом железо. Чего тут нет, то доступно сразу.
const UNLOCK := {"cable": 2, "t_crown": 2, "t_det": 3, "t_laser": 3, "t_chaser": 3, "t_putty": 3, "t_dmm": 4, "t_grind": 7, "t_hammer": 7}
const BAG := ["t_det", "t_chaser", "t_crown", "t_grind", "t_hammer", "t_putty", "t_driver", "t_strip", "t_dmm", "t_lan", "t_crimp", "t_knife", "p_gog", "p_sign"]

var days: Array = []
var extra: Array = []                # лекции сверх календаря: второй урок внутри дня, без своей практики
var people: Dictionary = {}
var advice: Dictionary = {}
var loan: Dictionary = {}
var talk: Dictionary = {}
var lox: Dictionary = {}
var manuals: Dictionary = {}
var film: Dictionary = {}       # текст видеоуроков: день -> реплика к каждой сцене
var why: Dictionary = {}        # зачем: кабели, приборы, клеммы, шаги
var awards: Array = []
var handbook: Dictionary = {}   # общие страницы методички: управление, основы, провода

var player_id := 0
var player_name := ""
var day := 1
var stage := 0
var status := "active"
var money := START_MONEY
var food := 80.0
var rep := 15.0
var minute := 510.0          # 8:30
var inv := {}                # id -> сколько
var orders := []             # входящие и принятые заказы
var ad := -1
var flags := {}              # bag, told, seen_*
var hint_opened := []        # прочитанные методички
var fail_reason := ""
var last_level := "dorm"
var sites := {}              # незаконченные стены: ключ работы -> данные Site
var cheat := false
var sens := .0022
var _inbox := []             # заказы, которые придут позже сегодня


func _ready() -> void:
	var course := _json("course")
	days = course.days
	extra = course.extra
	for e in extra: days[e.after - 1].stages.insert(1, "law")
	var p := _json("people")
	people = p.people
	advice = p.advice
	loan = p.loan
	talk = _json("talk")
	lox = _json("jobs")
	manuals = _json("manuals")
	handbook = _json("handbook")
	film = _json("film")
	why = _json("why")
	awards = JSON.parse_string(FileAccess.get_file_as_string("res://data/awards.json"))
	DB.load_course(days + extra)
	Parts.items()


func _json(n: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % n))


# --- Прогресс ---

func new_game(new_name: String) -> void:
	player_id = DB.create_player(new_name)
	player_name = new_name
	day = 1
	stage = 0
	status = "active"
	money = START_MONEY
	food = 80
	rep = 15
	minute = 510
	inv = {"f_noodle": 1}
	orders = []
	_inbox = []
	ad = -1
	flags = {}
	hint_opened = []
	last_level = "dorm"
	sites = {}
	save()


func load_player(id: int) -> void:
	var p := DB.get_player(id)
	player_id = id
	player_name = p.name
	day = p.day
	stage = p.stage
	status = p.status
	var s: Dictionary = JSON.parse_string(p.state)
	money = int(s.get("money", START_MONEY))
	food = s.get("food", 80.0)
	rep = s.get("rep", 15.0)
	minute = s.get("minute", 510.0)
	inv = s.get("inv", {})
	orders = s.get("orders", [])
	_inbox = s.get("inbox", [])
	ad = int(s.get("ad", -1))
	flags = s.get("flags", {})
	hint_opened = s.get("hints", [])
	var known := Jobs.orders()               # сохранение из старой версии: заказы, которых больше нет, убираем
	for l in [orders, _inbox]:
		for o in l.duplicate():
			if o.state != "scam" and not known.has(o.job): l.erase(o)
			elif not o.has("sym") and o.state != "scam": o.sym = known[o.job].get("sym", "")
	if int(s.get("v", 0)) < 16 and day == 12 and stage > 1: stage += 1        # до 1.6 урока про закон не было, готовую практику не повторяем
	last_level = s.get("level", "dorm")
	sites = {}
	if s.get("site", ""):
		var b: Dictionary = bytes_to_var(Marshalls.base64_to_raw(s.site))
		sites = {b.key: b.data} if b.has("key") else b          # до версии 1.2 хранилась одна стена
		var lab := "lab:%d" % day
		if b.has("key") and sites.has(lab) and not Jobs.fits(sites[lab], Jobs.practice(day)): sites.erase(lab)


func save() -> void:
	if player_id == 0:
		return
	DB.save_progress(player_id, day, stage, status, {"v": 18, "money": money, "food": food, "rep": rep, "minute": minute, "inv": inv, "orders": orders,
		"inbox": _inbox, "ad": ad, "flags": flags, "hints": hint_opened, "level": last_level,
		"site": Marshalls.raw_to_base64(var_to_bytes(sites)) if sites else ""})


func today() -> Dictionary:
	return days[day - 1]


## Лекция по номеру: 1..15 это дни, 16 и дальше уроки сверх календаря.
func lesson(n: int) -> Dictionary:
	return days[n - 1] if n <= days.size() else extra[n - days.size() - 1]


## Лекция, которая идёт сейчас.
func lesson_id() -> int:
	if phase() == "law":
		for e in extra: if int(e.after) == day: return int(e.day)
	return day


## Балл за тест дня. Два урока в один день: среднее.
func test_score() -> float:
	var l := [day]
	for e in extra: if int(e.after) == day and flags.has("test%d" % int(e.day)): l.append(int(e.day))
	return l.reduce(func(s, n): return s + float(flags.get("test%d" % n, 0)), 0.0) / l.size()


## Номер части дня: чтобы перейти к практике, не считая уроки.
func stage_of(ph: String) -> int:
	return maxi(today().stages.find(ph), 0)


func phase() -> String:
	var l: Array = today().stages
	return l[stage] if stage < l.size() else "free"


func teacher() -> String:
	return Brain.TEACHER[day]


func goal_text() -> String:
	match phase():
		"theory": return "Аудитория 101: лекция и тест"
		"law": return "Аудитория 101: второй урок, «%s»" % lesson(lesson_id()).title
		"practice": return "Подвал: практика, задание даст " + people[teacher()].name
		"exam": return "Кабинет РК в коридоре"
	for o in orders:
		if o.state == "accepted": return "Заказ: %s. Маршрутка на улице" % o.title
	if gate_open(): return "Амперыч ждёт у входа: турникет. Или LOX (L), или спать"
	return "Учёба на сегодня всё. LOX (L), кухня общаги или спать"


func finish_stage() -> void:
	stage += 1
	save()
	changed.emit()


func add_minutes(m: float) -> void:
	minute += m
	food = maxf(food - m * .045 * (.67 if own("lunch") else 1.0), 0)


## Игровое время: полторы секунды это минута.
func _process(dt: float) -> void:
	if player_id == 0 or get_tree().paused:
		return
	add_minutes(dt / 1.5)
	if minute > 1439: minute = 1439
	while _inbox and _inbox[0].at <= minute:
		var o: Dictionary = _inbox.pop_front()
		if o.state != "scam": o.state = "new"
		orders.append(o)
		message_came.emit(o)
		changed.emit()


func clock() -> String:
	return "%02d:%02d" % [int(minute) / 60, int(minute) % 60]


## Ложимся спать: новый день, клиенты теряют терпение.
func sleep() -> String:
	var lines := []
	for o in orders.duplicate():
		if o.state == "accepted":
			o.nights = int(o.nights) - 1
			var c := client(o.client)
			if o.nights < 0:
				orders.erase(o)
				money -= int(o.get("quote", 0))        # деньги на детали надо вернуть
				rep = maxf(rep - 6, 0)
				lines.append("%s: «%s»" % [c.name, c.gone])
			else:
				lines.append("%s: «%s»" % [c.name, c.late])
		elif o.state in ["new", "talk", "scam"]:
			orders.erase(o)
	_inbox.clear()
	if food < 15:
		money -= 500
		food = 40
		lines.append("Обморок от голода. Скорая, капельница, минус 500 тг. Ешь, студент.")
	food = maxf(food - 20, 5)
	minute = 510
	var keep := orders.map(func(o): return "order:%s:%s" % [o.job, o.client]) + ["side:gate"]
	for k in sites.keys():
		if not k in keep: sites.erase(k)
	if day < LAST_DAY:
		day += 1
		stage = 0
	else:
		if DB.count_violations(player_id) == 0: award("calm")
		status = "passed" if total_score() >= PASS_SCORE else "failed_score"
	if ad >= 0: _schedule_inbox()
	last_level = "dorm"
	save()
	changed.emit()
	return "\n\n".join(lines)


# --- Склад ---

func have(id: String) -> float:
	return inv.get(id, 0)


func give(id: String, n: float) -> void:
	inv[id] = have(id) + n
	if inv[id] <= .001: inv.erase(id)
	changed.emit()


## Проходили ли уже этот инструмент. Принятый раньше времени заказ (старое сохранение) открывает его досрочно.
func unlocked(id: String) -> bool:
	var need: int = UNLOCK.get(id, 1)
	if day >= need or have(id) > 0: return true
	var pool := Jobs.orders()
	return orders.any(func(o): return o.state == "accepted" and pool.has(o.job) and pool[o.job].get("day", 0) >= need)


## Инструмент свой или в одолженной сумке.
func has_tool(id: String) -> bool:
	return have(id) > 0 or ((flags.get("bag", false) or own("kit")) and id in BAG and unlocked(id))


## Что открылось сегодня.
func new_tools() -> Array:
	return UNLOCK.keys().filter(func(t): return UNLOCK[t] == day)


## Куплено ли на барахолке.
func own(g: String) -> bool:
	return g in flags.get("gear", [])


func buy_gear(g: String) -> bool:
	if own(g) or money < GEAR[g].p: return false
	money -= GEAR[g].p
	flags["gear"] = flags.get("gear", []) + [g]
	if g == "kit": award("kit")
	save()
	changed.emit()
	return true


## Скидка в магазине: своему электрику продавец верит.
func part_price(id: String) -> float:
	return Parts.item(id).p * (.8 if own("kit") and not Parts.item(id).get("tool", 0) and Parts.item(id).c != "Еда" else 1.0)


func eat(id: String) -> void:
	if have(id) < 1: return
	give(id, -1)
	food = minf(food + Parts.item(id).food, 100)
	Sfx.play("pop")
	toast.emit("Съел: %s. Сытость %d" % [Parts.item(id).n, int(food)], "good")


# --- Карты доступа ---

## Какие карты есть у студента. Карту стажёра дают после дня 13.
func cards() -> Array:
	var l: Array = ["stud"] + flags.get("cards", [])
	if day > 13 or day == 13 and stage > stage_of("practice"): l.append("intern")
	return l


func give_card(id: String) -> void:
	if id in cards(): return
	flags["cards"] = flags.get("cards", []) + [id]
	save()


## Ждёт ли Амперыч помощи с турникетом: со второй половины семестра, пока турникет не стоит.
func gate_open() -> bool:
	return day >= 9 and not flags.get("gate", false)


# --- Ачивки ---

## Выдаётся один раз. За косяки тоже: их помнят дольше.
func award(id: String) -> void:
	var got: Dictionary = flags.get("awards", {})
	if got.has(id) or player_id == 0: return
	got[id] = day
	flags["awards"] = got
	for a in awards:
		if a.id == id: toast.emit("%s: «%s»\n%s" % ["Ачивка" if a.good else "Ачивка за косяк", a.n, a.d], "award" if a.good else "oops")


## Работа сдана: есть ли за что похвалить. mine: кабели, которые проложил сам студент.
func praise(score: float, log: Array, s: Site, pre: Dictionary) -> void:
	var mine := s.cabs.keys().filter(func(k): return not pre.has(k))
	if mine.size() >= 2 and mine.all(func(k): return s.tagged(k)): award("tags")
	flags["row"] = int(flags.get("row", 0)) + 1 if score >= 100 and log.is_empty() else 0
	if flags["row"] >= 1: award("clean")
	if flags["row"] >= 5: award("clean5")


## Перенос строк для подсказки у прицела: там текст не переносится сам.
static func wrap(t: String, n: int) -> String:
	var out := ""
	var line := ""
	for x in t.split(" "):
		if line.length() + x.length() > n:
			out += line.strip_edges() + "\n"
			line = ""
		line += x + " "
	return out + line.strip_edges()


# --- Оценки ---

static func calc_total(practice: Array, rk1: float, rk2: float) -> float:
	var sum := 0.0
	for s in practice: sum += s
	return (sum / practice.size() if practice else 0.0) * .5 + rk1 + rk2


func total_score() -> float:
	var practice := []
	var rk := {"rk1": 0.0, "rk2": 0.0}
	for g in DB.get_grades(player_id):
		if g.kind == "practice": practice.append(g.score)
		else: rk[g.kind] = g.score
	return calc_total(practice, rk.rk1, rk.rk2)


## Оценка за день: практика 70%, тест 30%.
## Помощь препода стоит половину балла за практику. Пометка живёт, пока работу не начнут заново.
func help(k: String) -> void:
	flags["show"] = k
	if helped(k) or k != "lab:%d" % day or phase() != "practice": return        # тренировка в журнал не идёт, штрафовать нечего
	flags["helped"] = k
	award("help")
	Sfx.play("bad", -8)
	toast.emit("Помощь взята: за практику сразу минус 50%. Начнёшь заново, и штраф снимется", "bad")


func helped(k := "lab:%d" % day) -> bool:
	return flags.get("helped", "") == k


func forget_help() -> void:
	flags.erase("show")
	flags.erase("helped")


func grade_practice(score: float) -> float:
	var g: float = score * .7 + test_score() * .3
	DB.set_grade(player_id, day, "practice", g)
	if score < 30: award("poor")
	return g


func who_name(id: String) -> String:
	if people.has(id): return people[id].name
	for c in lox.clients:
		if c.face == id: return c.name
	return ""


# --- LOX ---

func client(id: String) -> Dictionary:
	for c in lox.clients:
		if c.id == id: return c
	return {}


func post_ad(i: int) -> void:
	ad = i
	_schedule_inbox()
	save()
	changed.emit()


func _schedule_inbox() -> void:
	_inbox.clear()
	var a: Dictionary = lox.ads[ad]
	var pool := Jobs.orders()
	var all := pool.keys().filter(func(k): return pool[k].level <= rep and pool[k].get("day", 0) <= day)
	all.shuffle()
	var ids := []
	var seen := {}
	for k in all:                    # одну и ту же беду дважды в день не присылают
		var t: String = pool[k].get("tpl", k)
		if not seen.has(t): ids.append(k)
		seen[t] = true
	var cl: Array = lox.clients.duplicate()
	cl.shuffle()
	var t := maxf(minute, 510) + 4
	for i in mini(int(a.replies), ids.size()):
		var j: Dictionary = pool[ids[i]]
		var c: Dictionary = cl[i % cl.size()]
		if j.get("brick", 0) and c.bg == "village_bg":
			c = cl.filter(func(x): return x.bg != "village_bg")[0]
		t += randf_range(10, 60)
		_inbox.append(make_order(ids[i], c.id, a.pay, t))
	if day in [2, 5] and not flags.has("scam%d" % day):
		flags["scam%d" % day] = true
		_inbox.append({"job": "", "client": "", "title": "Работа! 500 000 тг в день! Без опыта!", "at": minute + 25, "state": "scam", "chat": []})
		_inbox.sort_custom(func(x, y): return x.at < y.at)


func make_order(job: String, client_id: String, k := 1.0, at := 0.0) -> Dictionary:
	var j: Dictionary = Jobs.orders()[job]
	var c := client(client_id)
	var sym: String = j.get("sym", "")
	if sym == "": sym = str(lox.symptoms[j.tpl][j.set].pick_random()).replace(" {dev}", " " + c.dev[1].left(1).to_lower() + c.dev[1].substr(1)).replace("{dev}", c.dev[1])
	if own("permit") and job in PANELS: k *= 1.2
	return {"job": job, "sym": sym, "client": client_id, "title": "Поломка. Причину ищешь ты" if j.has("diag") else j.title, "price": int(round(j.pay * c.pay * k / 100) * 100), "at": at, "state": "new", "nights": 2, "asked": 0, "temper": 0, "chat": []}


## Отказ после «договорились»: деньги на детали возвращаются клиенту.
func drop(o: Dictionary) -> void:
	orders.erase(o)
	if o.state == "accepted":
		money -= int(o.get("quote", 0))
		rep = maxf(rep - 4, 0)
	sites.erase("order:%s:%s" % [o.job, o.client])
	save()
	changed.emit()


## Попросить ещё день. Один раз и за пять процентов.
func move_order(o: Dictionary) -> bool:
	if o.get("moved", false): return false
	o.moved = true
	o.nights = int(o.nights) + 1
	o.price = int(o.price * .95 / 100) * 100
	save()
	return true


## Лишние детали из сметы: взял с собой, а сломано было другое. Клиент заплатил вперёд, деньги надо вернуть.
func overquote(o: Dictionary) -> int:
	if not o.get("quote", 0): return 0
	var s := Jobs.build(Jobs.orders()[o.job])
	var need := Diag.bag(s, Diag.broken(s))
	var n := 0.0
	for i in o.bag: n += maxf(o.bag[i] - need.get(i, 0), 0) * Parts.item(i).p
	return int(n)


## Расчёт с клиентом. Возвращает {pay, stars, review, rep, back}.
func settle(o: Dictionary, score: float, done: bool) -> Dictionary:
	var c := client(o.client)
	var stars := clampi(int(round(score / 20.0 - (.6 if c.picky > 1.2 else 0.0))), 1, 5)
	if not done: stars = mini(stars, 2)
	var pay := int(o.price * ([0, 0, .4, .8, 1.0, 1.1][stars]))
	var r: Array = lox.review[str(stars)]
	var txt: String = c.say.done if stars >= 4 else (c.say.kick if stars == 1 else r[randi() % r.size()])
	var back := overquote(o) if stars > 1 else int(o.get("quote", 0))     # выгнали: вернуть всё
	money += pay - back
	var dr: float = [0, -12, -5, 1, 5, 8][stars]
	rep = clampf(rep + dr, 0, 100)
	DB.add_order(player_id, {"day": day, "client": c.name, "job": o.title, "score": score, "stars": stars, "pay": pay, "review": txt})
	if stars == 5: award("star5")
	if stars == 1: award("star1")
	if stars >= 4 and Jobs.orders()[o.job].get("yard", false): award("street")
	orders.erase(o)
	sites.erase("order:%s:%s" % [o.job, o.client])
	save()
	changed.emit()
	return {"pay": pay, "stars": stars, "review": txt, "rep": dr, "back": back}


func rank() -> String:
	return "Новичок" if rep < 20 else ("Мастер на районе" if rep < 45 else ("Проверенный" if rep < 75 else "Легенда LOX"))
