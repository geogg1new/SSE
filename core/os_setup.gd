class_name OsSetup
## Установка операционной системы как в жизни: включил, зашёл в настройки платы, загрузился с флешки,
## разметил диск, вытащил флешку, поставил драйвер и обновления. Вопросов нет, есть экраны и последствия.
## Здесь только правила, без картинки: act() делает шаг, next() знает верный (для показа и автотеста).
## Обе системы вымышленные, порядок действий настоящий.

const FLASH := "USB: флешка"
const STICKS := {"win": "Форточки", "nix": "Пингвиникс", "drv": "Драйверы платы", "serik": "Серик. Не открывать"}
const BOOTS := ["win", "nix"]
const KEY := "SSE26-KABEL-UMEET-GOVOR"
const WEAK := ["password", "qwerty", "qwerty123", "admin", "admin123", "parol", "parol123", "пароль", "пароль123", "йцукен"]

var home := false            # домашний компьютер клиента, а не видеосервер
var virus := false           # на SSD старая система с вирусом
var sys := ""                # win или nix: что загрузили с флешки
var step := "post"
var usb := ""                # какая флешка сейчас в компьютере
var order := ["SSD, 500 ГБ", "Диск 1, 8 ТБ", FLASH]
var disks := []              # [{n, parts: [{t, gb, kind}]}], kind: free, data, old, fat, part
var sel := [-1, -1]
var ask := ""                # какой вопрос висит поверх окна: del, fmt, wipe
var agreed := false
var installed := false
var ready := false           # имя и пароль заданы, рабочий стол открывается сразу
var user := "student"
var pc := ""
var driver := false
var upd := 0                 # 0 не искали, 1 найдены, 2 ждут перезагрузки, 3 стоят
var gpt := false
var vol := false             # диск под записи готов
var rec := ""                # куда пишет видеосервер
var win := ""                # открытое окно на рабочем столе
var log := []
var done := false


func _init(at_home := false, with_virus := false) -> void:
	home = at_home
	virus = with_virus
	disks = [{"n": "Диск 0", "parts": [{"t": "Старая система", "gb": 477, "kind": "old"}] if virus else [{"t": "Незанятое место", "gb": 477, "kind": "free"}]}]
	if home: disks.append({"n": "Диск 1", "parts": [{"t": "ФОТО, НЕ ТРОГАТЬ", "gb": 7452, "kind": "data"}]})
	else:
		disks.append({"n": "Диск 1", "parts": [{"t": "Незанятое место", "gb": 7452, "kind": "free"}]})
		disks.append({"n": "Диск 2", "parts": [{"t": "АРХИВ ДЕКАНАТА", "gb": 7452, "kind": "data"}]})
	disks.append({"n": "Диск %d" % disks.size(), "parts": [{"t": "Флешка установщика", "gb": 15, "kind": "fat"}]})


func score() -> int:
	var s := 100
	for l in log: s -= int(l.p)
	return maxi(s, 0)


func _fault(p: int, text: String) -> void:
	log.append({"code": "pc", "text": text, "crit": p >= 25, "p": p})


## Выбранный раздел или пустой словарь.
func part() -> Dictionary:
	return disks[sel[0]].parts[sel[1]] if sel[0] >= 0 and sel[1] < disks[sel[0]].parts.size() else {}


## Что ещё не доделано на рабочем столе: [текст, готово].
func todo() -> Array:
	var l := [["Сеть работает", driver], ["Обновления стоят", upd == 3]]
	if not home: l += [["Диск под записи готов", vol], ["Видеосервер знает, куда писать", rec != ""]]
	return l


## Компьютер ищет, с чего загрузиться: сверху вниз по списку из настроек платы.
func _boot(skip_usb := false) -> void:
	win = ""
	ask = ""
	for o in order:
		if o == FLASH and usb in BOOTS and not skip_usb:
			step = "usb"
			return
		if o.begins_with("SSD"):
			if installed:
				step = "desktop" if ready else "region"
				return
			if disks[0].parts[0].kind == "old":
				step = "virus"
				return
	step = "nodisk"


## Один поступок. Возвращает, что скажет препод. Штрафы ложатся в log.
func act(cmd: String, a = null) -> String:
	match cmd:
		"plug": return _plug(a)
		"reset":
			var hurt := step == "copy"
			if hurt: _fault(10, "Выключил питание во время копирования")
			step = "post"
			win = ""
			ask = ""
			return "Копирование оборвано на полуслове. Начинай сначала." if hurt else "Выключил, включил. Метод древний, рабочий."
	if ask: return _answer(cmd)
	match step:
		"post":
			if cmd == "bios": step = "bios"
			elif cmd == "go":
				_boot()
				if step == "nodisk": return "Компьютер честно всё обошёл. Загружаться не с чего."
		"bios":
			if cmd == "lift" and a > 0: order.insert(a - 1, order.pop_at(a))
			elif cmd == "down" and a < order.size() - 1: order.insert(a + 1, order.pop_at(a))
			elif cmd == "save":
				_boot()
				return "Сохранено. Перезагрузка." if step != "nodisk" else "Флешки нет или она не первая. Плата не умеет читать мысли."
		"usb":
			if cmd == "skip":
				_boot(true)
				return "Не нажал, и компьютер пошёл дальше по списку."
			if cmd == "try": return "Система поработала прямо с флешки. Красиво, но после выключения всё забудет."
			if cmd == "key":
				sys = usb
				sel = [-1, -1]
				step = "lang"
				if installed:
					_fault(5, "Запустил установку второй раз: флешка осталась в компьютере")
					return "Классика. Система уже стоит, а ты начал заново, потому что флешка всё ещё торчит. Вытащи её и перезагрузись."
		"lang":
			if cmd == "next": step = "start" if sys == "win" else "license"
		"start":
			if cmd == "repair": return "Восстанавливать нечего: системы ещё нет."
			if cmd == "next": step = "key"
		"key":
			if cmd == "key":
				if str(a).strip_edges().to_upper() != KEY: return "Ключ не подошёл. Он на наклейке. Буквы читают слева направо."
				step = "edition"
				return "Ключ подошёл."
			if cmd == "nokey":
				step = "edition"
				return "Так можно: ключ вводят и потом, уже в системе."
		"edition":
			if cmd == "next":
				step = "license"
				return "Домашняя без удалённого доступа. Зато без лишнего." if a == "home" else "Профессиональная: к ней можно подключиться издалека."
		"license":
			if cmd == "agree": agreed = not agreed
			elif cmd == "next":
				if not agreed: return "Без галочки кнопка не работает. Никто не читал, но все согласны."
				step = "type" if sys == "win" else "disks"
		"type":
			if cmd == "upgrade": return "Обновлять нечего: установщик не нашёл прошлую систему и вернул тебя назад." if not virus else "Обновишь систему вместе с вирусом. Он скажет спасибо. Ставь начисто."
			if cmd == "custom": step = "disks"
		"disks": return _disk(cmd, a)
		"copy":
			if cmd == "copied":
				installed = true
				ready = false
				driver = false
				upd = 0
				step = "reboot"
				return "Файлы на диске. Сейчас перезагрузится. Подумай, что останется торчать в компьютере."
		"reboot":
			if cmd == "go":
				_boot()
				return "Флешка ещё в компьютере, и она первая в списке. Смотри, что пишет экран." if step == "usb" else ""
		"region":
			if cmd == "next": step = "name"
		"name":
			var n := str(a).strip_edges()
			if n == "" or n.length() > 15 or RegEx.create_from_string("^[A-Za-z0-9-]+$").search(n) == null: return "Имя компьютера: до 15 латинских букв, цифр или дефис. Остальное сеть не поймёт."
			pc = n
			step = "user"
		"user": return _account(a)
		"desktop": return _desk(cmd, a)
		"nodisk", "virus": pass
	return ""


func _plug(id: String) -> String:
	var was := usb
	usb = "" if usb == id else id
	if step == "copy" and was in BOOTS:
		_fault(10, "Выдернул флешку во время копирования")
		step = "post"
		return "Установщик читал с этой флешки. Читал."
	if step in ["lang", "start", "key", "edition", "license", "type", "disks"] and was in BOOTS:
		step = "post"
		return "Установщик жил на флешке. Флешки нет, установщика тоже."
	if step == "usb" and was in BOOTS: _boot()
	if usb == "": return "Флешка в кармане."
	if usb == "serik": return "На ней написано «не открывать». Ты, конечно, вставил."
	return "Флешка «%s» в компьютере." % STICKS[usb]


func _disk(cmd: String, a) -> String:
	var p := part()
	match cmd:
		"sel": sel = a
		"del", "fmt":
			if p.is_empty() or p.kind == "free": return "Сначала выбери раздел."
			if p.kind == "fat": return "Это флешка, с которой идёт установка. Установщик себя удалять отказался."
			ask = cmd
		"new":
			if p.is_empty() or p.kind != "free": return "Новый раздел создают на незанятом месте."
			var gb := int(a)
			if gb < 1 or gb > p.gb: return "Размер от 1 до %d ГБ." % p.gb
			var l: Array = disks[sel[0]].parts
			l.insert(sel[1], {"t": "Раздел %d" % (sel[1] + 1), "gb": gb, "kind": "part"})
			p.gb -= gb
			if p.gb <= 0: l.erase(p)
			return "Раздел на %d ГБ создан." % gb
		"next":
			if p.is_empty(): return "Выбери, куда ставить."
			if p.kind == "fat": return "Установщик отказался: на USB систему не ставят."
			if p.kind == "data":
				_fault(10, "Пытался поставить систему на диск с чужими данными")
				return "Там чужие данные. Система ляжет рядом, и первый же сбой заберёт всё вместе."
			if p.kind == "old":
				_fault(10, "Ставил систему поверх заражённой")
				return "Поверх старой? Вирус переедет вместе с мебелью. Сначала удали раздел."
			if sel[0] != 0:
				_fault(10, "Пытался поставить систему на медленный диск для записей")
				return "Это большой медленный диск под записи. Система живёт на SSD, иначе будешь стареть у экрана загрузки."
			if p.gb < 64: return "Установщик: нужно не меньше 64 ГБ. Удали раздел и сделай больше."
			for q in disks[0].parts: if q == p: q.t = "Система"
			p.kind = "part"
			step = "copy"
			return "SSD под систему. Поехали."
	return ""


## Окно «Вы уверены?». Настоящий компьютер спрашивает один раз.
func _answer(cmd: String) -> String:
	var q := ask
	if cmd != "yes" and cmd != "no": return "Сначала ответь на вопрос на экране."
	ask = ""
	if cmd == "no": return "Передумал. Самая полезная кнопка в этом окне."
	var p := part() if step == "disks" else {"kind": "data"}
	if p.kind == "data":
		_fault(25, "Стёр диск с фотографиями клиента" if home else "Стёр диск с архивом")
		return ("Десять лет, две свадьбы и кот. Компьютер спросил, ты ответил «Да». Хорошо, что я заставил сделать копию, сейчас верну."
			if home else "Архив деканата стёрт. Компьютер спросил, ты ответил «Да». Хорошо, что я снял копию, сейчас верну.")
	if step == "disks" and sel[0] == 0 and installed:
		installed = false                             # снёс то, что сам поставил
		p.t = "Раздел 1"
	if q == "fmt" and p.kind == "old":
		p.kind = "part"
		p.t = "Раздел 1"
		return "Отформатирован. Вирус остался без квартиры."
	if q == "del":
		p.kind = "free"
		p.t = "Незанятое место"
		var l: Array = disks[sel[0]].parts             # соседние пустоты сливаются
		for i in range(l.size() - 1, 0, -1):
			if l[i].kind == "free" and l[i - 1].kind == "free":
				l[i - 1].gb += l[i].gb
				l.remove_at(i)
		sel = [-1, -1]
		return "Раздел удалён. Место свободно."
	return "Отформатирован."


static func weak(p: String, login := "") -> bool:
	if p.length() < 8 or p.to_lower() in WEAK or p.to_lower() == login.to_lower(): return true
	return p.is_valid_int() or RegEx.create_from_string("[0-9]").search(p) == null


func _account(a: Dictionary) -> String:
	if str(a.login).strip_edges() == "": return "Имя пользователя пустое."
	if a.p1 != a.p2: return "Пароли не совпали. Второе поле придумали ровно для этого."
	if a.p1 == "":
		_fault(15, "Пароль пустой")
		return "Система пустой пароль приняла. Любой прохожий тоже. Задай нормальный."
	if weak(a.p1, a.login):
		_fault(15, "Пароль слабый")
		return "Система промолчала, она вежливая. А взломают такой пароль, пока ты несёшь чай. От восьми знаков, буквы и цифры вместе."
	user = a.login
	ready = true
	step = "desktop"
	return "Пароль крепкий. На монитор его не клей."


func _desk(cmd: String, a) -> String:
	match cmd:
		"open": win = a
		"close": win = ""
		"auto": return "" if driver else "«Не удалось найти драйвер. Проверьте подключение к интернету». А интернета нет, потому что нет драйвера. Змея ест хвост."
		"folder":
			if driver: return ""
			if usb != a: return "Этой флешки в компьютере нет."
			if a == "serik":
				_fault(20, "Скачал вирус вместо драйвера")
				return "besplatno-drayver-bez-sms.exe. Компьютер теперь майнит для Серика. Я вычистил. Драйвер берут у того, кто сделал плату."
			if a in BOOTS: return "На флешке установщика драйвера для этой платы нет."
			driver = true
			return "Драйвер с сайта производителя встал. Сеть поднялась."
		"check":
			if not driver: return "«Нет подключения к интернету». Сначала сеть."
			if upd == 0: upd = 1
		"install":
			if upd == 1:
				upd = 2
				return "Поставлены. Просит перезагрузку, это нормально."
		"never":
			_fault(10, "Отключил обновления")
			return "Через неделю тебе напомнят. Хакеры."
		"restart":
			if upd == 2: upd = 3
			step = "post"
			win = ""
		"init":
			if vol: return ""
			if a == "mbr":
				_fault(5, "Разметил диск 8 ТБ как MBR")
				return "Старая таблица MBR видит только 2 ТБ. Остальные шесть просто исчезли. Большим дискам нужна GPT."
			gpt = true
		"vol":
			if not gpt: return "Диск не инициализирован: системе не на чем создавать том."
			vol = true
			return "Том готов. Почти восемь терабайт тишины."
		"wipe": ask = "wipe"
		"rec":
			if a == "sys":
				_fault(15, "Видео пишется на системный диск")
				return "Камеры забьют SSD за сутки, и система ляжет рядом с видео. Записям нужен свой диск."
			if a == "data":
				_fault(10, "Видео пишется в чужой архив")
				return "Видео поверх архива деканата? Там чужое. Рука должна была дрогнуть."
			if not vol: return "Этого диска система ещё не видит. Сначала «Диски»."
			rec = a
			return "Записи пойдут на свой диск. Камеры могут снимать."
		"off":
			var left := todo().filter(func(t): return not t[1])
			if left: return "Рано. Не сделано: %s." % ", ".join(left.map(func(t): return t[0].to_lower()))
			step = "done"
			done = true
			return "Работает, обновлён, под паролем. Забирайте."
	return ""


## Верный следующий поступок: [команда, значение].
func next() -> Array:
	if ask: return ["no" if part().get("kind", "data") == "data" or step == "desktop" else "yes", null]
	match step:
		"post":
			if installed: return ["plug", usb] if usb in BOOTS else ["go", null]
			if not usb in BOOTS: return ["plug", "win"]
			return ["go", null] if order[0] == FLASH else ["bios", null]
		"bios": return ["save", null] if order[0] == FLASH or installed else ["lift", order.find(FLASH)]
		"nodisk", "virus": return ["reset", null]
		"usb": return ["plug", usb] if installed else ["key", null]
		"lang", "start", "region": return ["next", null] if not installed or step == "region" else ["reset", null]
		"key": return ["nokey", null]
		"edition": return ["next", "pro"]
		"license": return ["next", null] if agreed else ["agree", null]
		"type": return ["custom", null]
		"disks":
			for i in disks[0].parts.size():
				var p: Dictionary = disks[0].parts[i]
				if p.kind == "old" or p.gb >= 64: return (["del", null] if p.kind == "old" else ["next", null]) if sel == [0, i] else ["sel", [0, i]]
			return ["del", null] if sel == [0, 0] else ["sel", [0, 0]]
		"copy": return ["copied", null]
		"reboot": return ["plug", usb] if usb in BOOTS else ["go", null]
		"name": return ["name", "HOME-PC" if home else "VIDEO-SERVER"]
		"user": return ["user", {"login": "student", "p1": "7Kabeley_v_Potolke!", "p2": "7Kabeley_v_Potolke!"}]
		"desktop":
			if not driver: return ["plug", "drv"] if usb != "drv" else (["open", "dev"] if win != "dev" else ["folder", "drv"])
			if upd < 3: return ["open", "upd"] if win != "upd" else [["check", "install", "restart"][upd], null]
			if not home and not vol: return ["open", "disk"] if win != "disk" else (["vol", null] if gpt else ["init", "gpt"])
			if not home and rec == "": return ["open", "rec"] if win != "rec" else ["rec", "video"]
			return ["off", null]
	return ["", null]


func solve() -> void:
	for i in 200:
		if done: return
		var n := next()
		act(n[0], n[1])


func to_dict() -> Dictionary:
	return {"v": 2, "home": home, "virus": virus, "sys": sys, "step": step, "usb": usb, "order": order, "disks": disks, "sel": sel, "ask": ask, "agreed": agreed, "installed": installed,
		"ready": ready, "user": user, "pc": pc, "driver": driver, "upd": upd, "gpt": gpt, "vol": vol, "rec": rec, "win": win, "log": log, "done": done}


## Сохранение до версии 1.8 хранило шаги старой викторины: такую установку начинаем заново.
func from_dict(d: Dictionary) -> OsSetup:
	if int(d.get("v", 1)) < 2: return self
	for k in d:
		if k != "v": set(k, d[k])
	upd = int(upd)
	sel = sel.map(func(x): return int(x))
	return self
