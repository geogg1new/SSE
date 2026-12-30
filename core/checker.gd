class_name Checker
## Приёмка работы. Каждая цель задания проверяется расчётом, а не сравнением с "правильным ответом":
## игрок может собрать схему по-своему, лишь бы она работала и была безопасной.

const SAFE := {1.5: 10, 2.5: 16, 4.0: 25, 6.0: 32}


## goals: строки вида "sock 2 0.2 0.5". Возвращает [{t, ok, why}].
static func run(s: Site, goals: Array) -> Array:
	var keep := {}
	for d in s.devs.values():
		keep[d.id] = [d.on, d.burnt, d.st.duplicate()]
	var out := []
	for g in goals:
		out.append(_one(s, g.split(" ")))
		for id in keep:
			s.devs[id].on = keep[id][0]
			s.devs[id].burnt = keep[id][1]
			s.devs[id].st = keep[id][2].duplicate()
	s.solve([], true)
	return out


static func _of(s: Site, types: Array) -> Array:
	return s.devs.values().filter(func(d): return d.t in types)


static func _res(t: String, why: String) -> Dictionary:
	return {"t": t, "ok": why == "", "why": why}


static func _power(s: Site) -> void:
	for d in s.devs.values():
		if d.t in ["feed", "breaker1", "breaker2", "rcd", "dif", "vrel", "bat12", "meter"]:
			d.on = true
	s.solve([], true)


static func _switches(s: Site, on: bool) -> void:
	for d in s.devs.values():
		if d.t in ["sw1", "sw2"]:
			d.on = on
			d.st.k1 = on
			d.st.k2 = on


static func _height(d: Dictionary, a: PackedStringArray, i: int) -> bool:
	return a.size() <= i + 1 or (d.pos.y >= float(a[i]) and d.pos.y <= float(a[i + 1]))


static func _cm(a: PackedStringArray, i: int) -> String:
	return "" if a.size() <= i + 1 else ", высота %d-%d см" % [int(float(a[i]) * 100), int(float(a[i + 1]) * 100)]


static func _one(s: Site, a: PackedStringArray) -> Dictionary:
	var n := int(a[1]) if a.size() > 1 else 1
	match a[0]:
		"sock":
			var t := "Розетка работает: фаза, ноль и земля" + _cm(a, 2) + (" (%d шт)" % n if n > 1 else "")
			var all := _of(s, ["socket", "dinsock"])
			_power(s)
			var good := 0
			var why := "Поставлено %d из %d" % [all.size(), n]
			for d in all:
				var p: String = d.id + "."
				if d.burnt: why = "Розетка сгорела"
				elif not _height(d, a, 2): why = "Высота %d см не подходит" % int(d.pos.y * 100)
				elif not s.socket_live(d): why = "В розетке нет 230 В"
				elif absf(s.volt(p + "PE")) > 50: why = "ФАЗА НА КОНТАКТЕ ЗЕМЛИ"
				elif not _grounded(s, p + "PE"): why = "Земля не подключена"
				else: good += 1
			return _res(t, "" if good >= n else why)
		"lamp":
			var all := _of(s, ["lampw", "lampc", "chand", "lamp12"])
			_switches(s, true)
			_power(s)
			var good := all.filter(func(d): return s.lit(d) > .93).size()
			var dim := all.filter(func(d): return s.lit(d) > .1 and s.lit(d) <= .93).size()
			return _res("Свет горит в полную силу" + (" (%d шт)" % n if n > 1 else ""), "" if good >= n else ("Лампа горит вполнакала: напряжение поделилось" if dim else "Горит %d из %d" % [good, n]))
		"switch":
			var all := _of(s, ["lampw", "lampc", "chand", "lamp12"])
			_switches(s, false)
			_power(s)
			var why := "" if all and _of(s, ["sw1", "sw2"]) else "Нет светильника или выключателя"
			for d in all:
				var p: String = d.id + "."
				if s.lit(d) > .05:
					why = "Выключатель ничего не выключает"
				elif d.t != "lamp12" and (absf(s.volt(p + "N")) > 50 or absf(s.volt(p + ("L" if d.t != "chand" else "L1"))) > 50):
					why = "Свет погас, а фаза на лампе осталась: рвётся ноль"
			return _res("Выключатель рвёт фазу, а не ноль", why)
		"groups":
			var why := "Нет люстры и двухклавишного"
			var sw := _of(s, ["sw2"])
			for d in _of(s, ["chand"]):
				if sw:
					var lv := []
					for m in [[true, false], [false, true]]:
						sw[0].st.k1 = m[0]
						sw[0].st.k2 = m[1]
						_power(s)
						lv.append(s.lit(d))
					why = "" if lv[0] > .4 and lv[0] < .6 and lv[1] > .4 and lv[1] < .6 else "Клавиши не делят люстру на две группы"
			return _res("Каждая клавиша включает свою группу", why)
		"box":
			var all := _of(s, ["box68"]).filter(func(d): return _height(d, a, 2))
			var wired := all.filter(func(d): return s.ends_at(d.id).size() > 0)
			return _res("Подрозетник стоит и в него заведён кабель" + _cm(a, 2) + (" (%d шт)" % n if n > 1 else ""), "" if wired.size() >= n else "Готово %d из %d" % [wired.size(), n])
		"panel":
			var all := _of(s, ["panel12", "panel24"])
			var why := "" if all else "Щитка нет"
			for d in all:
				if d.pos.y < 1.2 or d.pos.y > 2.0: why = "Середина щитка на %d см, а нужно 120-200" % int(d.pos.y * 100)
				elif a.size() > 1 and a[1] == "in" and Parts.item(d.item).a.embed == 0: why = "Нужен встроенный, в нишу"
			return _res("Щиток установлен" + (" в нишу" if a.size() > 1 and a[1] == "in" else "") + ", высота 120-200 см", why)
		"rcd":
			var why := "Нет розеток"
			for d in _of(s, ["socket"]):
				_power(s)
				var hit := s.solve([[d.id + ".L", "#G", 2300.0]], true)
				why = "" if hit.any(func(h): return h.why == "leak") else "Утечка 100 мА, а УЗО молчит"
				if why: break
			return _res("УЗО отключает розетки при утечке", why)
		"prot":
			return _res("Автомат слабее кабеля: 1.5 мм2 до 10 А, 2.5 мм2 до 16 А, 4 мм2 до 25 А", _protection(s))
		"short":
			var why := "Нет розеток"
			for d in _of(s, ["socket"]):
				_power(s)
				var hit := s.solve([[d.id + ".L", d.id + ".N", .02]], true)
				why = "" if hit.any(func(h): return h.why == "short") else "Короткое в розетке, а автомат не отключил"
				if why: break
			return _res("Автомат отключает короткое замыкание", why)
		"on":
			var feed := _of(s, ["feed", "bat12"])
			var hit := s.solve()
			var off := feed.filter(func(d): return not d.on)
			var idle := _of(s, ["breaker1", "breaker2", "rcd", "dif"]).filter(func(d): return not d.on and not d.burnt)
			return _res("Питание подано, ничего не выбивает", "Защита сработала" if hit else ("Ввод выключен" if off else ("В щитке не всё включено" if idle else "")))
		"closed":
			var open := 0
			var allow := {}
			for d in s.devs.values():
				if d.parent == "":
					for c in s.footprint(d):
						allow[c] = true
			for i in s.wall.depth.size():
				if s.wall.depth[i] > .004 and not allow.has(Vector2i(i % s.wall.nx, i / s.wall.nx)):
					open += 1
			return _res("Стена заделана", "" if open < 6 else "Открыто ещё %d см штробы" % int(open * 2.5))
		"whole":
			var bad := s.devs.values().filter(func(d): return d.burnt)
			var br := s.cabs.values().filter(func(c): return c.broken)
			return _res("Сгоревшего и перебитого не осталось", "" if not bad and not br else "Где-то ещё сидит поломка (%d). Копоть видно глазом, обрыв слышит прозвонка" % (bad.size() + br.size()))
		"strip":
			_switches(s, true)
			_power(s)
			var all := _of(s, ["strip12"])
			var good := all.filter(func(d): return s.lit(d) > .9 and dc_ok(s, d))
			return _res("Лента горит от блока питания 12 В", "" if good.size() >= n else ("Лента сгорела" if all.any(func(d): return d.burnt) else "Лента не горит"))
		"outlet":
			_power(s)
			var all := _of(s, ["rj"])
			var good := 0
			var why := "Поставлено %d из %d" % [all.size(), n]
			for d in all:
				var l := s.link(d.id + ".P")
				if not _height(d, a, 2): why = "Высота %d см не подходит" % int(d.pos.y * 100)
				elif l == "": why = "Линк не поднялся: проверь порядок жил с двух сторон"
				elif not s.powered(s.devs[l.get_slice(".", 0)]): why = "Коммутатор без питания: нужна живая розетка рядом"
				else: good += 1
			return _res("Розетка RJ-45 на связи с коммутатором" + _cm(a, 2) + (" (%d шт)" % n if n > 1 else ""), "" if good >= n else why)
		"online":
			_power(s)
			var all := _of(s, ["pc"])
			var good := all.filter(func(d): return s.powered(d) and s.reaches(d.id, "ont"))
			var why := "Линия обрывается: ищи по пути ПК - роутер - терминал"
			if not all: why = "Компьютера нет"
			elif not s.powered(all[0]): why = "Компьютер без питания: рядом нет живой розетки"
			return _res("Линия от компьютера до провайдера собрана", "" if good.size() >= n else why)
		"ping":
			_power(s)
			var why := "Компьютера нет"
			for d in _of(s, ["pc"]): why = Net.ping(s, d.id, "net").why
			return _res("Ping: компьютер выходит в интернет", why)
		"cam":
			_power(s)
			var all := _of(s, ["cam"])
			var good := 0
			var why := "Поставлено %d из %d" % [all.size(), n]
			for d in all:
				if not _height(d, a, 2): why = "Камера на %d см: дотянутся и закроют рукой" % int(d.pos.y * 100)
				elif not s.powered(d): why = "Камера без питания: проверь PoE и порядок жил"
				elif s.devs[s.link(d.id + ".P").get_slice(".", 0)].st.get("hung", false): why = "Питание есть, картинки нет: присмотрись к лампочкам на коммутаторе"
				else: good += 1
			return _res("Камера в сети и питается по PoE" + _cm(a, 2) + (" (%d шт)" % n if n > 1 else ""), "" if good >= n else why)
		"cambox":
			var all := _of(s, ["cam"])
			var good := all.filter(func(d): return d.parent != "")
			var why := "" if good.size() >= n and good.size() == all.size() else "Камера висит прямо на стене, разъём торчит наружу" if all.size() > good.size() else "Поставлено %d из %d" % [good.size(), n]
			return _res("Камера сидит на монтажной коробке, разъём внутри" + (" (%d шт)" % n if n > 1 else ""), why)
		"street":
			var why := "На улице камеры нет"
			var good := 0
			for d in _of(s, ["cam"]):
				if d.pos.x < s.out: continue
				var cab := {}
				for e in s.ends_at(d.id): cab = Parts.item(s.cabs[e.cab].item)
				if not Parts.item(d.item).a.get("out", 0): why = "Комнатная камера на улице доживёт до первого дождя"
				elif d.parent == "": why = "На улице разъём обязан сидеть в коробке IP66"
				elif cab and cab.id != "utpout": why = "Обычную витую пару солнце и мороз съедят за сезон: нужна уличная"
				else: good += 1
			return _res("Уличная камера, коробка IP66 и уличный кабель" + (" (%d шт)" % n if n > 1 else ""), "" if good >= n else why)
		"tags":
			var good := s.cabs.keys().filter(func(id): return s.tagged(id)).size()
			var half := s.cabs.values().any(func(c): return c.get("tag", {}).size() == 1)
			var bad := s.cabs.values().any(func(c): return c.get("tag", {}).size() == 2 and not s.tagged(c.id))
			return _res("Кабели подписаны: одна метка на двух концах (%d шт)" % n, "" if good >= n else ("На концах кабеля разные метки или одна метка на двух кабелях" if bad else ("Второй конец не подписан" if half else "Подписано %d из %d" % [good, n])))
		"tested":
			var good := s.cabs.values().filter(func(c): return c.get("tested", false) and not c.broken).size()
			return _res("Кабель проверен: прозвонка или LAN-тестер" + (" (%d шт)" % n if n > 1 else ""), "" if good >= n else "Проверено %d из %d" % [good, n])
		"rec":
			_power(s)
			var why := "Нет регистратора"
			for d in _of(s, ["nvr"]):
				if not d.st.get("hdd", false): why = "В регистраторе нет диска"
				elif not s.powered(d): why = "Регистратор без питания"
				elif s.link(d.id + ".P") == "": why = "Регистратор не в сети"
				elif s.devs[s.link(d.id + ".P").get_slice(".", 0)].st.get("hung", false): why = "Коммутатор не передаёт: присмотрись к лампочкам"
				else: why = ""
			return _res("Регистратор пишет на диск", why)
		"sign":
			return _res("Табличка о видеонаблюдении висит", "" if _of(s, ["signcam"]) else "Людей надо предупредить")
		"door":
			return _res("Карта открывает дверь, без карты заперто", _door(s))
		"gate":
			return _res("Планка держит без карты и пускает по карте", _door(s))
		"cards":
			var why := "Приложи карту, у которой есть права" if not true in s.swiped.values() else ("Теперь проверь чужую карту: ей должны отказать" if not false in s.swiped.values() else "")
			return _res("Проверено картами: своих пускает, чужих нет", why)
		"exit":
			_power(s)
			var why := "Нет кнопки выхода"
			for c in _of(s, ["ctrl"]):
				for b in _of(s, ["exitb"]):
					var x: String = c.id + ".EXIT"
					var g: String = c.id + ".EG"
					var one: bool = s.circ.same(x, b.id + ".1") and s.circ.same(g, b.id + ".2")
					var two: bool = s.circ.same(x, b.id + ".2") and s.circ.same(g, b.id + ".1")
					why = "" if one or two else "Кнопка не соединена с EXIT и EG"
			return _res("Кнопка вахтёра открывает проход" if a.size() > 1 else "Кнопка «Выход» выпускает изнутри", why)
		"inside":
			var why := "Нет контроллера"
			for c in _of(s, ["ctrl"]):
				why = "" if c.pos.x > s.door.x else "Контроллер снаружи: взломают отвёрткой"
			for r in _of(s, ["reader"]):
				if r.pos.x > s.door.x: why = "Считыватель должен быть снаружи"
			return _res("Контроллер внутри, снаружи только считыватель", why)
		"fire":
			_power(s)
			var why := "Нет реле пожарной тревоги"
			for c in _of(s, ["ctrl"]): c.st.open = false          # дверь могли только что открыть картой
			s.solve([], true)
			for f in _of(s, ["firem"]):
				var was := _locked(s)
				f.st.trip = true
				s.solve([], true)
				why = "" if was and not _locked(s) else "Пожар, а проход заперт"
			return _res("При пожаре планка падает сама, в обход программы" if a.size() > 1 else "При пожаре дверь открывается в обход программы", why)
		"akb":
			_power(s)
			for d in _of(s, ["feed"]): d.on = false
			for d in _of(s, ["ppsu"]): d.st.run = false
			s.solve([], true)
			return _res("Свет погас, а СКУД работает от аккумулятора", "" if _of(s, ["ctrl"]).any(func(d): return s.dc(d) > 10) else "Без сети контроллер умер")
		"hidden":
			return _res("Чужой кабель в стене цел", "" if s.wall.hidden.all(func(x): return not x.cut) else "Перерезан старый кабель")
	return _res("? " + a[0], "неизвестная цель")


static func dc_ok(s: Site, d: Dictionary) -> bool:
	return s.dc(d) > 10 and s.dc(d) < 14


## Земля проверяется пробным током: 1 А в контакт PE должен уйти, а не поднять напряжение.
static func _grounded(s: Site, term: String) -> bool:
	s.solve([[term, "#L", 230.0]], true)
	var ok := absf(s.volt(term)) < 20
	s.solve([], true)
	return ok


static func _protection(s: Site) -> String:
	_power(s)
	if not _of(s, ["breaker1", "breaker2", "dif"]):
		return "Нет ни одного автомата"
	for c in s.cabs.values():
		var it := Parts.item(c.item)
		if it.get("lv", 0) or it.get("utp", 0):
			continue
		for end in ["a", "b"]:
			var live := false
			for i in it.cores.size():
				live = live or absf(s.volt("@%s.%s.%d" % [c.id, end, i])) > 50
			if live and not s.devs.has(c[end]):
				return "Из стены торчит живой конец кабеля"
			if not live or s.devs[c[end]].t == "feed":
				continue
			if s.devs[c[end]].t.begins_with("panel"):
				var from: String = c["b" if end == "a" else "a"]
				if s.devs.has(from) and s.devs[from].t == "feed":
					continue             # вводной кабель защищён раньше щитка
				var best := 0.0
				for cn in s.conns:
					for q in [[cn.a, cn.b], [cn.b, cn.a]]:
						if q[0].begins_with("@%s.%s." % [c.id, end]) and not q[1].begins_with("@"):
							var d: Dictionary = s.devs[q[1].get_slice(".", 0)]
							if d.t in ["breaker1", "breaker2", "dif"] and q[1].get_slice(".", 1) in ["OUT", "OL"]:
								best = Parts.item(d.item).a.In
							elif d.t in ["rcd", "vrel"] and q[1].ends_with(".OL"):
								best = _upstream(s, d)
				if best == 0:
					return "Линия %s идёт мимо автомата" % it.n
				if best > SAFE.get(float(it.sec), 10):
					return "%s за автоматом %d А: кабель сгорит раньше" % [it.n, int(best)]
	return ""


static func _upstream(s: Site, rcd: Dictionary) -> float:
	for d in _of(s, ["breaker1", "breaker2", "dif"]):
		for t in ["OUT", "OL"]:
			if Parts.terms(d.t).has(t) and s.circ.same(d.id + "." + t, rcd.id + ".L"):
				return Parts.item(d.item).a.In
	return 0.0


static func _locked(s: Site) -> bool:
	for d in s.devs.values():
		if d.t == "lockm": return absf(s.dc(d)) > 9
		if d.t == "locke": return absf(s.dc(d)) < 5
		if d.t == "turn": return s.dc(d) > 9 and absf(s.volt(d.id + ".+") - s.volt(d.id + ".-")) > 9
	return false


static func _door(s: Site) -> String:
	_power(s)
	var c := _of(s, ["ctrl"])
	var r := _of(s, ["reader"])
	var l := _of(s, ["lockm", "locke", "turn"])
	if not c or not r or not l:
		if s.zone == 0: return "Нужны турникет, контроллер и считыватель"
		return "Нужны контроллер, считыватель и замок"
	if s.dc(c[0]) < 10: return "Контроллер без 12 В (или полярность наоборот)"
	if s.dc(r[0]) < 10: return "Считыватель без 12 В (или полярность наоборот)"
	if l[0].t == "turn" and s.dc(l[0]) < 10: return "Турникет без своих 12 В: планка болтается"
	if not s.circ.same(c[0].id + ".D0", r[0].id + ".D0") or not s.circ.same(c[0].id + ".D1", r[0].id + ".D1"):
		return "Линии D0 и D1 не доходят или перепутаны"
	if c[0].st.get("hung", false): return "Контроллер под питанием, но на карту не отвечает"
	c[0].st.open = false
	s.solve([], true)
	if not _locked(s): return "Дверь не запирается: проверь LOCK и COM"
	c[0].st.open = true
	s.solve([], true)
	if _locked(s): return "По карте замок не отпускает: он запитан мимо контроллера"
	return ""


## Замечания, которые видны при осмотре соединений.
static func inspect(s: Site) -> void:
	for c in s.conns:
		if not c.tight:
			s.note("loose", "Слабая затяжка: контакт греется и темнеет")
	for c in s.cabs.values():
		var it := Parts.item(c.item)
		if it.get("lv", 0) or it.get("utp", 0):
			continue
		for i in it.cores.size():
			for end in ["a", "b"]:
				if it.cores[i] == "ж/з" and absf(s.volt("@%s.%s.%d" % [c.id, end, i])) > 50:
					s.note("pe_color", "Жёлто-зелёная жила под фазой. Следующий мастер решит, что это земля")
		if it.get("flex", 0) and c.mode == "groove":
			s.note("pe_color", "ПВС замурован в стену: он для удлинителей")
	for c in s.conns:
		if c.wire == "puv_pe" and absf(s.volt(c.a)) > 50:
			s.note("pe_color", "Жёлто-зелёная перемычка под фазой")
	if s.wall.ragged > 30:
		s.note("ragged", "Выбито лишнее вокруг ниши: сначала режут контур, потом долбят")


static func score(s: Site, goals: Array) -> Dictionary:
	var res := run(s, goals)
	inspect(s)
	var ok := res.filter(func(r): return r.ok).size()
	var base := 100.0 * ok / maxi(res.size(), 1)
	return {"goals": res, "score": clampi(int(base) - s.penalty(), 0, 100), "done": ok == res.size()}
