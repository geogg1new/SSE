class_name PcBuild
## Сборка компьютера руками. Правила без графики: что куда встаёт, что при этом случится и сколько это стоит.
## act(деталь, место) отвечает {say, bad, placed, shock}.

const TOOLS := {"strap": "Антистатический браслет", "driver": "Отвёртка", "cpu": "Процессор", "paste": "Термопаста", "cooler": "Кулер", "ssd": "Накопитель SSD, 500 ГБ",
	"ram1": "Память, планка 1", "ram2": "Память, планка 2", "hdd1": "Жёсткий диск 8 ТБ", "hdd2": "Второй диск 8 ТБ", "power": "Кабель питания платы", "sata": "Кабель дисков"}
const ZONES := {"plug": "Кабель питания", "cpu": "Сокет процессора", "ram0": "Слот памяти 1", "ram1": "Слот памяти 2", "ram2": "Слот памяти 3", "ram3": "Слот памяти 4",
	"ssd": "Слот накопителя", "bpower": "Питание платы", "hdd0": "Отсек диска 1", "hdd1": "Отсек диска 2", "hdd2": "Отсек диска 3", "psu": "Блок питания. На нём наклейка"}

var plugged := true
var strap := false
var paste := false
var cpu_rot := 1             # четвертей оборота от верного положения
var on := {}                 # место -> деталь
var log := []                # [{code, text, p}]
var done := false
var shocks := 0


func _init() -> void:
	cpu_rot = randi_range(1, 3)


func score() -> int:
	var s := 100
	for l in log: s -= int(l.p)
	return maxi(s, 0)


func _fault(p: int, text: String, say: String) -> Dictionary:
	log.append({"code": "pc", "text": text, "crit": p >= 30, "p": p})
	return {"say": say, "bad": true}


func _had(text: String) -> bool:
	return log.any(func(l): return l.text == text)


func turn() -> void:
	cpu_rot = (cpu_rot + 1) % 4


func used(tool: String) -> bool:
	return tool in on.values()


func disks() -> int:
	return ["hdd0", "hdd1", "hdd2"].filter(func(k): return on.has(k)).size()


## ТБ проверяется действием, а не вопросом.
func _hands() -> Dictionary:
	if plugged:
		if not _had("Собирал при вставленном кабеле питания"):
			return _fault(30, "Собирал при вставленном кабеле питания", "Искры видел? Дежурное напряжение. Плата простила, я нет.")
		return _fault(10, "Снова полез в корпус под напряжением", "Кабель. Из. Розетки.")
	if not strap and not _had("Работал без антистатического браслета"):
		return _fault(15, "Работал без антистатического браслета", "Щёлк. Слышал? Это статика. И это была гарантия.")
	return {}


func _put(tool: String, zone: String, say := "") -> Dictionary:
	var r := _hands()
	if plugged: return r
	on[zone] = tool
	r.placed = true
	if not r.has("say"): r.say = say
	return r


func act(tool: String, zone: String) -> Dictionary:
	if tool == "strap":
		strap = not strap
		return {"say": "Браслет на руке. Единственное украшение, которое тебе идёт." if strap else "Снял браслет. Статика рада."}
	if zone == "plug":
		plugged = not plugged
		return {"say": "Воткнул. Если собрал, жми «Включить»." if plugged else "Выдернул. Первая здравая мысль за день."}
	if zone == "psu":
		if tool == "driver":
			shocks += 1
			var r := _fault(30, "Вскрыл блок питания: конденсаторы держат заряд и без розетки", "На наклейке было написано. Конденсаторы внутри держат заряд и без розетки.")
			r.shock = true
			return r
		return {"say": "Блок питания уже стоит. Не корми его деталями." if tool else "Блок питания. Внутрь не лезь, наклейка не шутит."}
	if tool == "driver":
		return {"say": "Отвёрткой в процессор. Я такого даже на пересдаче не видел." if zone == "cpu" else "Откручивать нечего. Кроме твоей головы."}
	if tool == "": return {"say": "Сокет. Уголок с треугольником видишь? На процессоре такой же." if zone == "cpu" else ""}
	if zone == "cpu":
		match tool:
			"cpu":
				if on.has("cpu"): return {"say": "Процессор уже на месте."}
				if plugged: return _hands()
				if cpu_rot != 0: return _fault(10, "Вставлял процессор не той стороной", "Треугольник к треугольнику! Ножки гнуть будешь на гимнастике.")
				return _put(tool, zone, "Встал. Без хруста. Непривычно.")
			"paste":
				if not on.has("cpu"): return {"say": "Пасту на пустой сокет? Это не бутерброд."}
				if on.has("cooler"): return {"say": "Кулер уже стоит. Поздно мазать."}
				paste = true
				return {"say": "Горошина, а не торт. Молодец."}
			"cooler":
				if not on.has("cpu"): return {"say": "Что охлаждать собрался? Воздух? Сначала процессор."}
				var r := _put(tool, "cooler", "Прижал крест-накрест. Ровно, без перекоса.")
				if r.get("placed", false) and not paste:
					r.merge(_fault(15, "Кулер без термопасты", "Без пасты. Процессор будет жить быстро и умрёт молодым."), true)
				return r
	elif zone.begins_with("ram"):
		if not tool.begins_with("ram"): return {"say": "Это слот памяти. Память длинная и зелёная, как твоя тоска."}
		if on.has(zone): return {"say": "Занято. Как туалет после обеда."}
		return _put(tool, zone, "Щёлк с двух сторон. Планка держится.")
	elif zone.begins_with("hdd"):
		if tool == "sata":
			return _put(tool, "sata", "Диски подключены.") if disks() >= 2 else {"say": "Сначала поставь оба диска, потом кабель."}
		if not tool.begins_with("hdd"): return {"say": "Отсек для дисков. Дисков, а не всего подряд."}
		if on.has(zone): return {"say": "Отсек занят."}
		return _put(tool, zone, "Диск в отсеке.")
	elif zone == "ssd" and tool == "ssd": return _put(tool, zone, "SSD на месте. Система скажет спасибо.")
	elif zone == "bpower" and tool == "power": return _put(tool, zone, "Плата подключена к блоку питания.")
	return {"say": "Не сюда. Детали не пазл, силой не решается."}


func power_on() -> Dictionary:
	if not plugged: return {"say": "Тишина. В розетку воткни, волшебник."}
	var ram := ["ram0", "ram1", "ram2", "ram3"].filter(func(k): return on.has(k))
	var miss := ""
	if not on.has("cpu"): miss = "Процессора нет. Включил пустую коробку, коробка довольна."
	elif not on.has("bpower"): miss = "Плата без питания. Кабель толстый такой, рядом лежит."
	elif not on.has("cooler"): miss = "Кулера нет! Процессор дошёл до девяноста градусов и вырубился. Как ты в июле."
	elif ram.is_empty(): miss = "Пи-пи-пи. Три писка: памяти нет. У меня по утрам так же."
	elif not on.has("ssd"): miss = "Системе жить негде. Поставь SSD."
	elif disks() < 2 or not on.has("sata"): miss = "Диски не видны. Поставь оба и подключи кабель."
	if miss: return _fault(5, "Включил несобранный компьютер", miss)
	if ram != ["ram0", "ram2"] and ram != ["ram1", "ram3"]: _fault(5, "Память стоит не парой: слоты одного цвета", "")
	done = true
	return {"say": "Один короткий писк. Значит, жив. Поздравляю, ты отец.", "good": true}


## Следующее правильное действие: [деталь, место, что сказать]. Так препод ведёт за руку.
func next() -> Array:
	var steps := [["cpu", "cpu", "Процессор в сокет, треугольник к треугольнику"], ["paste", "cpu", "Капля термопасты на процессор"], ["cooler", "cpu", "Кулер сверху на процессор"],
		["ram1", "ram0", "Первая планка памяти сюда"], ["ram2", "ram2", "Вторая планка через слот, в слот того же цвета"], ["ssd", "ssd", "SSD под систему"], ["power", "bpower", "Толстый кабель питания в плату"],
		["hdd1", "hdd0", "Первый диск в отсек"], ["hdd2", "hdd1", "Второй диск в отсек ниже"], ["sata", "hdd0", "Кабель SATA к дискам"]]
	var left := steps.filter(func(x): return not used(x[0]) and not (x[0] == "paste" and (paste or used("cooler"))))
	if left and plugged: return ["", "plug", "Сначала выдерни кабель питания из розетки"]
	if left and not strap: return ["strap", "", "Надень антистатический браслет"]
	if left:
		if left[0][0] == "cpu" and cpu_rot != 0: return ["cpu", "cpu", "Возьми процессор и поверни правой кнопкой: треугольник к треугольнику"]
		if left[0][1].begins_with("ram"):
			for z in 4:
				if on.has("ram%d" % z): left[0][1] = "ram%d" % ((z + 2) % 4)
		return left[0]
	if not plugged: return ["", "plug", "Всё на месте. Воткни кабель питания в розетку"]
	return ["", "", "Жми кнопку «Включить»"]


## Показать правильный порядок (чит-панель и автотест).
func solve() -> void:
	if plugged: act("", "plug")
	if not strap: act("strap", "")
	cpu_rot = 0
	for x in [["cpu", "cpu"], ["paste", "cpu"], ["cooler", "cpu"], ["ram1", "ram0"], ["ram2", "ram2"], ["ssd", "ssd"], ["power", "bpower"], ["hdd1", "hdd0"], ["hdd2", "hdd1"], ["sata", "hdd0"]]:
		if not used(x[0]): act(x[0], x[1])
	act("", "plug")
	power_on()


func to_dict() -> Dictionary:
	return {"plugged": plugged, "strap": strap, "paste": paste, "rot": cpu_rot, "on": on, "log": log, "done": done, "shocks": shocks}


func from_dict(d: Dictionary) -> PcBuild:
	plugged = d.plugged
	strap = d.strap
	paste = d.paste
	cpu_rot = int(d.rot)
	on = d.on
	log = d.log
	done = d.done
	shocks = int(d.shocks)
	return self
