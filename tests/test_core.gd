extends SceneTree
## Автотест логики: все задания проходимы, расчёт цепи верен, защита срабатывает там, где должна.
## godot --headless -s tests/test_core.gd
var bad := 0
var n := 0


func ok(c: bool, t: String) -> void:
	n += 1
	if not c:
		bad += 1
		print("ПРОВАЛ: ", t)


func _init() -> void:
	circuits()
	walls()
	for d in range(1, 16):
		job("день %d" % d, Jobs.practice(d))
	job("турникет", Jobs.side("gate"))
	cards()
	var o := Jobs.orders()
	for k in o:
		job(k, o[k])
	faults()
	repairs()
	network()
	computer()
	print("Проверок: %d, провалов: %d" % [n, bad])
	quit(1 if bad else 0)


func circuits() -> void:
	var c := Circuit.new()
	c.source("+", 12)
	c.source("-", 0)
	c.branch("+", "m", 6, "a")
	c.branch("m", "-", 6, "b")
	c.solve()
	ok(absf(c.volt("m") - 6) < .01 and absf(c.amps.a - 1) < .01, "делитель 12 В пополам, 1 А")


func walls() -> void:
	var w := WallGrid.new()
	for x in range(10, 40):
		w.set_depth(Vector2i(x, 10), .03)
	ok(w.route([Vector2i(10, 10)], [Vector2i(39, 10)]).size() == 30, "кабель идёт по штробе")
	w.set_depth(Vector2i(20, 10), 0)
	ok(w.route([Vector2i(10, 10)], [Vector2i(39, 10)]).is_empty(), "разрыв штробы не пускает кабель")
	for c in w.line_cells(Vector2i(50, 50), Vector2i(60, 50)) + w.line_cells(Vector2i(50, 60), Vector2i(60, 60)) + w.line_cells(Vector2i(50, 50), Vector2i(50, 60)) + w.line_cells(Vector2i(60, 50), Vector2i(60, 60)):
		w.flag[w.idx(c)] = 2
	ok(w.chisel_cells(w.center(Vector2i(55, 55)), .5).size() == 81, "лопатка не выходит за прорез болгарки")


func job(name: String, j: Dictionary) -> void:
	if j.has("kind"):
		return
	var s := Jobs.build(j)
	var before := Jobs.check(s, j)
	ok(not before.done, name + ": задание не выполнено до начала")
	s = Site.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
	var err := Robot.run(s, j.sol)
	ok(err == "", name + ": решение собирается: " + err)
	var r := Jobs.check(s, j)
	ok(r.done, name + ": решение принимается: " + str(r.goals.filter(func(g): return not g.ok)))
	ok(r.score == 100, "%s: 100 баллов, а не %d %s" % [name, r.score, s.log])
	for c in s.cabs.values():
		if not j.has("need"): continue
	if j.has("need") or j.has("give"):
		var have: Dictionary = j.get("need", j.get("give", {}))
		var used := {}
		for op in j.sol:
			var a: PackedStringArray = op.split(" ", false)
			if a[0] in ["dev", "mod"]: used[a[2]] = used.get(a[2], 0) + 1
			if a[0] == "cab" and s.cabs.has(a[1]):
				used[a[2]] = used.get(a[2], 0) + s.cabs[a[1]].len
				if a.size() > 5: used["duct"] = used.get("duct", 0) + s.cabs[a[1]].len - .3
		for k in used:
			ok(have.get(k, 0) >= used[k], "%s: материала %s нужно %.1f, есть %s" % [name, k, used[k], have.get(k, 0)])


## Ремонт: собственный диагноз хватает по деталям, ответы клиента совпадают с поломкой.
func repairs() -> void:
	var r := Jobs.repairs()
	for k in r:
		var s := Jobs.build(r[k])
		var bag := Diag.bag(s, Diag.broken(s))
		var list := Diag.parts(s)
		ok(Diag.broken(s).all(func(i): return i in list), k + ": сломанное есть в смете")
		ok(Diag.broken(s).size() > 0 or Diag.truth(s, "led"), k + ": поломка есть")
		ok(["others", "breaker", "socket", "cable", "device", "led", "short"].any(func(q): return Diag.truth(s, q) != (q == "others")), k + ": вопросы выводят на поломку")
		var used := {}
		for op in r[k].sol:
			var a: PackedStringArray = op.split(" ", false)
			if a[0] in ["dev", "mod"]: used[a[2]] = used.get(a[2], 0) + 1
			if a[0] == "utp": used.plug45 = 1
		Robot.run(s, r[k].sol)
		for c in s.cabs.values():
			if c.id in ["c9", "u9"]:
				used[c.item] = used.get(c.item, 0) + c.len
				used.duct = used.get("duct", 0) + c.len - .3
		if bag.has("cam28"): used.erase("plug45")
		for i in used: ok(bag.get(i, 0) >= used[i], "%s: по диагнозу %s взято %s, нужно %.1f" % [k, i, bag.get(i, 0), used[i]])


func network() -> void:
	var good := {"ip": "192.168.1.25", "mask": "255.255.255.0", "gw": "192.168.1.1"}
	var h := {"192.168.1.10": "директор"}
	ok(Net.wrong(good, h, true) == "", "правильный адрес принимается")
	for x in [["ip", ""], ["ip", "192.168.1.10"], ["ip", "192.168.1.255"], ["ip", "192.168.1.0"], ["ip", "192.168.1.1"], ["ip", "10.0.0.5"], ["ip", "192.168.1.300"], ["ip", "192.168.1"], ["mask", "255.0.255.0"], ["mask", "255.255.255.252"], ["gw", "192.168.1.25"], ["gw", ""]]:
		var st := good.duplicate()
		st[x[0]] = x[1]
		ok(Net.wrong(st, h, true) != "", "неверное поле %s = «%s» не проходит" % x)
	ok(Net.wrong({"ip": "192.168.7.7", "mask": "255.255.0.0", "gw": "192.168.1.1"}, h, true) == "", "маска /16: 192.168.7.7 и роутер в одной сети")
	var s := Jobs.build(Jobs.practice(10))
	Robot.run(s, Jobs.practice(10).sol)
	ok(Net.ping(s, "c", "net").ok, "ping проходит")
	s.devs.ro.st.hung = true
	s.solve()
	ok(not Net.ping(s, "c", "router").ok and s.leds(s.devs.ro).contains("не мигают"), "зависший роутер молчит, лампочки застыли")
	s.devs.a1.on = false
	s.solve()
	ok(not s.devs.ro.st.hung and not Net.ping(s, "c", "router").ok, "без питания роутер перезагружается")
	s.devs.a1.on = true
	s.solve()
	ok(Net.ping(s, "c", "net").ok, "питание вернулось, ping идёт")


func computer() -> void:
	var p := PcBuild.new()
	ok(p.act("cpu", "cpu").get("bad", false) and p.score() == 70, "сборка под напряжением: минус 30")
	p = PcBuild.new()
	ok(p.power_on().bad, "пустой корпус не включается")
	p = PcBuild.new()
	p.solve()
	ok(p.done and p.score() == 100, "сборка по порядку: %d %s" % [p.score(), p.log])
	p = PcBuild.new()
	p.plugged = false
	ok(p.act("driver", "psu").get("shock", false), "вскрыл блок питания: удар")
	p = PcBuild.new()
	p.act("", "plug")
	p.act("strap", "")
	p.act("cpu", "cpu")
	ok(p.score() == 90 and not p.on.has("cpu"), "процессор не той стороной не встаёт")
	p.turn()
	for i in 3:
		if p.cpu_rot != 0: p.turn()
	p.act("cpu", "cpu")
	p.act("cooler", "cpu")
	ok(p.score() == 75, "кулер без пасты: ещё минус 15, вышло %d" % p.score())
	os_setup()


## Карты: права по приказу и по часам, повторная карта закрывает, охрана держит открытой, турникет падает без тока.
func cards() -> void:
	for x in [["stud", 0, 600, true], ["stud", 0, 1200, false], ["stud", 2, 600, false], ["intern", 2, 600, true], ["intern", 2, 420, false], ["guard", 2, 1300, true], ["petrov", 0, 600, false], ["alien", 0, 600, false], ["teach", 0, 1300, true]]:
		ok(Cards.check(x[0], x[1], x[2]).ok == x[3], "карта %s" % str(x))
	var j := Jobs.practice(14)
	var s := Jobs.build(j)
	ok(s.swipe("guard", 600).dead, "считывателя нет")
	Robot.run(s, j.sol)
	s = Site.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
	s.solve()
	ok(s.swiped.size() == 2 and s.zone == 2, "проверка картами сохранилась")
	ok(s.swipe("intern", 600).open and s.devs.k.st.open, "стажёр открыл")
	ok(not s.swipe("petrov", 600).ok and s.devs.k.st.open, "чужая карта открытую дверь не трогает")
	ok(not s.swipe("intern", 600).open and not s.devs.k.st.open, "та же карта закрыла")
	s.swipe("guard", 600)
	ok(s.devs.k.st.hold and s.swipe("intern", 600).open, "охрана держит, стажёр не закроет")
	ok(not s.swipe("guard", 600).open and not s.devs.k.st.hold, "охрана закрыла")
	s.devs.k.st.hung = true
	ok(s.swipe("guard", 600).dead, "зависший контроллер молчит")
	j = Jobs.side("gate")
	s = Jobs.build(j)
	Robot.run(s, j.sol)
	ok(Checker._locked(s), "планка держит")
	s.devs.fr.st.trip = true
	s.solve()
	ok(not Checker._locked(s), "пожар: планка упала")
	s.devs.fr.st.trip = false
	Robot.step(s, "cut z.12V")
	s.solve()
	ok(not Checker._locked(s) and not Checker.run(s, ["gate"])[0].ok, "без питания тумбы планка не держит")
	s = Jobs.build(j)
	Robot.run(s, Array(j.sol).filter(func(o): return not o.begins_with("card")))
	ok(not Checker.run(s, ["cards"])[0].ok, "без проверки картами не сдаётся")


## Установка системы: верный путь на сто, а каждая ошибка стоит ровно своих денег и не ломает дорогу дальше.
func os_setup() -> void:
	for v in [[false, false], [true, false], [true, true]]:
		var o := OsSetup.new(v[0], v[1])
		o.solve()
		ok(o.done and o.score() == 100, "установка системы без ошибок %s: %d %s" % [v, o.score(), o.step])
		ok(o.todo().all(func(t): return t[1]), "всё из листка сделано")
	var to := func(o: OsSetup, step: String, w := "") -> void:
		for i in 90:
			if o.step == step and (w == "" or o.win == w): return
			var n := o.next()
			o.act(n[0], n[1])
	var o := OsSetup.new()
	o.act("go")
	ok(o.step == "nodisk" and o.score() == 100, "без флешки: нет загрузочного устройства, но это не штраф")
	o.act("reset")
	o.act("plug", "win")
	o.act("go")
	ok(o.step == "usb", "диски пусты, очередь дошла до флешки")
	o = OsSetup.new(true, true)
	o.act("plug", "win")
	o.act("go")
	ok(o.step == "virus", "старая система грузится раньше флешки")
	to.call(o, "disks")
	o.act("sel", [0, 0])
	o.act("next")
	ok(o.score() == 90 and o.step == "disks", "поверх вируса не ставим")
	o.act("sel", [1, 0])
	o.act("del")
	ok(o.ask == "del" and o.score() == 90, "сначала вопрос")
	o.act("no")
	ok(o.score() == 90, "передумал бесплатно")
	o.act("del")
	o.act("yes")
	ok(o.score() == 65 and o.log.back().text.begins_with("Стёр"), "стёр фото: минус 25")
	o.solve()
	ok(o.done and o.score() == 65, "после ошибки можно доделать: %d" % o.score())
	o = OsSetup.new()
	to.call(o, "disks")
	o.act("sel", [0, 0])
	o.act("new", "20")
	o.act("sel", [0, 0])
	ok(o.act("next").contains("64") and o.step == "disks", "маленький раздел установщик не берёт")
	o.act("del")
	o.act("yes")
	ok(o.disks[0].parts.size() == 1 and o.disks[0].parts[0].gb == 477, "место слилось обратно: %s" % str(o.disks[0]))
	to.call(o, "reboot")
	o.act("go")
	ok(o.step == "usb", "флешку забыли: снова просит клавишу")
	o.act("key")
	ok(o.step == "lang" and o.score() == 95, "второй раз в установщик: минус 5")
	to.call(o, "user")
	for x in [["", "", 80], ["12345678", "12345678", 65], ["kabel", "kabel", 50]]:
		o.act("user", {"login": "student", "p1": x[0], "p2": x[1]})
		ok(o.score() == x[2] and o.step == "user", "пароль «%s» не принят: %d" % [x[0], o.score()])
	o.act("user", {"login": "student", "p1": "Kabel2026", "p2": "Kabel2027"})
	ok(o.score() == 50 and o.step == "user", "пароли не совпали: без штрафа")
	to.call(o, "desktop")
	o.act("open", "upd")
	ok(o.act("check").contains("сеть") and o.upd == 0, "без сети обновлений нет")
	ok(o.act("off").contains("Рано") and not o.done, "недоделанное не сдаётся")
	o = OsSetup.new()
	to.call(o, "desktop", "disk")
	o.act("init", "mbr")
	ok(o.score() == 95 and not o.gpt, "MBR на 8 ТБ")
	o.act("rec", "sys")
	ok(o.score() == 80 and o.rec == "", "видео на системный диск")
	var c := OsSetup.new().from_dict(JSON.parse_string(JSON.stringify(o.to_dict())))
	c.solve()
	ok(c.done and c.score() == 80, "установка пережила сохранение: %d" % c.score())
	ok(OsSetup.new().from_dict({"home": false, "step": "driver", "system": "win", "log": []}).step == "post", "старое сохранение начинает установку заново")
	o = OsSetup.new()
	to.call(o, "copy")
	o.act("reset")
	ok(o.score() == 90 and o.step == "post" and not o.installed, "питание во время копирования")
	o.solve()
	ok(o.done, "и всё равно можно закончить")


func faults() -> void:
	var o := Jobs.orders()
	var s := Jobs.build(o.o_socket)
	Robot.run(s, o.o_socket.sol)
	var hit := s.solve([["s.L", "s.N", .02]], true)
	ok(hit.size() == 1 and hit[0].id == "a1" and hit[0].why == "short", "короткое рвёт свой автомат C16: " + str(hit))
	hit = s.solve([["s.L", "s.N", 230.0 / 22]], true)
	ok(hit.size() == 1 and hit[0].id in ["a1"] and hit[0].why == "over", "22 А на C16 это перегрузка: " + str(hit))
	hit = s.solve([["s.L", "#G", 2300.0]], true)
	ok(hit.size() == 1 and hit[0].id == "u1" and hit[0].why == "leak", "утечка 100 мА: УЗО, автомат молчит: " + str(hit))
	hit = s.solve([["s.L", "s.N", 230.0 / 10]], true)
	ok(hit.is_empty(), "10 А это нормальная нагрузка")
	# лента в 230 В сгорает
	s = Jobs.build(o.o_strip)
	Robot.run(s, ["dev t strip12 3.0 2.2", "cab c1 vvg15 p t", "end c1 a a2.OUT p.N2", "end c1 b t.+ t.-"])
	ok(s.devs.t.burnt, "лента 12 В в розетке 230 В сгорает")
	# две лампы последовательно горят вполнакала
	s = Jobs.build(o.o_light)
	Robot.run(s, ["dev l lampw 2.4 2.0", "dev l2 lampw 3.2 2.0", "cab c1 vvg15 p l", "cab c2 vvg15 l l2", "end c1 a a2.OUT p.N2", "end c1 b l.L", "end c2 a l.N", "con @c1.b.1 @c2.a.1", "end c2 b l2.L l2.N"])
	ok(absf(s.lit(s.devs.l) - .5) < .02, "последовательно: по 115 В на лампу, вышло %.2f" % s.lit(s.devs.l))
	# слабый кабель за большим автоматом
	s = Jobs.build(o.o_socket)
	Robot.run(s, ["dev s sock 2.4 0.3", "cab c1 vvg15 p s", "end c1 a a1.OUT p.N2 p.PE2", "end c1 b s.L s.N s.PE"])
	ok(not Checker.run(s, ["prot"])[0].ok, "1.5 мм2 за C16 не принимают")
	# фаза на земле
	Robot.run(s, ["cut s.L", "cut s.PE", "con @c1.b.0 s.PE", "con @c1.b.2 s.L"])
	ok(not Checker.run(s, ["sock 1"])[0].ok, "фаза на заземляющем контакте не проходит")
	ok(not s.fit("c16", Vector2(3, 1)).ok and not s.fit("sock", Vector2(3, 1)).ok and not s.fit("box12in", Vector2(3, 1.5)).ok, "автомат, розетка и щиток не вешаются на голую стену")
	# роутер, включённый не тем портом
	var j := Jobs.practice(10)
	s = Jobs.build(j)
	Robot.run(s, Array(j.sol).map(func(x): return x.replace("ro.WAN", "ro.L2")))
	ok(not Checker.run(s, ["online 1"])[0].ok, "провайдер в LAN: интернета нет")
	ok(Site.split_ok([0, 1, 2, 3, 4, 5, 6, 7]) and not Site.split_ok([0, 1, 3, 2, 4, 5, 6, 7]), "разорванная пара видна")
