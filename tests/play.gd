extends Node
## Прогон игры роботом: все локации, все экраны, все практики и заказы через настоящую сцену.

var m: Main
var bad := 0
var part := "all"


func ok(c: bool, t: String) -> void:
	if not c:
		bad += 1
		print("ПРОВАЛ: ", t)


func wait(n := 3) -> void:
	for i in n: await get_tree().process_frame


func idle() -> void:
	for i in 400:
		await get_tree().process_frame
		if not m.busy: break
	await wait(3)


func _ready() -> void:
	for a in OS.get_cmdline_user_args(): part = a
	DB.open("user://test_%s.db" % part)
	DB.load_course(Game.days + Game.extra)
	m = load("res://scenes/main.tscn").instantiate()
	get_parent().add_child.call_deferred(m)
	await wait(4)
	Game.new_game("Робот")
	m.play()
	await idle()
	if part in ["all", "world"]: await world()
	if part in ["all", "practice"]: await practice()
	if part in ["all", "orders"]: await orders(func(k): return k.begins_with("o_"))
	if part.begins_with("demo"): await demo(part)
	if part == "lazy": await lazy()
	if part in ["all", "gate"]: await gate()
	if part in ["all", "repairs1"]: await orders(func(k): return k.begins_with("f_") and k < "f_l")
	if part in ["all", "repairs2"]: await orders(func(k): return k >= "f_l" and k < "f_o")
	if part in ["all", "repairs3"]: await orders(func(k): return k >= "f_s")
	if part in ["all", "chat"]: await chat()
	print("Прогон «%s»: провалов %d" % [part, bad])
	get_tree().quit()


func clear() -> void:
	m.close_all()
	await wait(2)


func world() -> void:
	for d in [1, 8, 13, 15]:
		for l in ["dorm", "kitchen", "street", "corridor", "class101", "lab", "shop", "hall"]:
			Game.flags["gate"] = d == 13
			Game.day = d
			Game.stage = 0 if l == "class101" else Game.stage_of("practice")
			Game.minute = 1080 if l in ["kitchen", "street", "shop"] else 600
			if Game.minute > 700: Game.stage = 9
			m.go(l, "", {}, true)
			await idle()
			await wait(40)
			ok(m.level != null and m.level.id == l, "локация " + l)
			for n in m.level.npcs.duplicate():
				if not is_instance_valid(n): continue
				if l != "class101" or n.who != Game.teacher(): People.talk(m, n)
				await wait(2)
				if m.stack and m.stack.back() is TalkUI: ok(m.stack.back().lines.size() > 0, "разговор " + n.who)
				await clear()
			for u in m.level.uses.duplicate():
				if u.text is String and (u.text.begins_with("На ") or u.text.begins_with("В ") or u.text.begins_with("Наверх") or u.text.begins_with("Вниз") or u.text.begins_with("Аудитория")): continue
				if u.text is Callable: u.text.call()
				u.act.call()
				await wait(2)
				await clear()
	for s in [ShopUI, PhoneUI, JournalUI, PauseUI, SettingsUI, CheatUI, ManualUI, AccessUI, CardsUI, TrainUI]:
		m.open(s.new())
		await wait(3)
		await clear()
	var u := ManualUI.new()
	m.open(u)
	for k in Game.manuals:
		u.show_page(k)
		await wait(2)
	for i in 15: u._notes(1)
	await clear()
	# вечер: объявление, переписка, отзывы
	Game.day = 3
	Game.stage = 9
	Game.rep = 60
	Game.minute = 540
	Game.post_ad(1)
	ok(Game._inbox.size() > 0, "заказы запланированы")
	Game.minute = 1300
	await wait(4)
	ok(Game.orders.size() > 0, "заказы пришли")
	var p := PhoneUI.new()
	m.open(p)
	var o: Dictionary = Game.orders[0]
	p.chat(o)
	if o.has("diag"):               # ремонт: диагноз проверяет прогон chat, здесь сразу к вопросам
		o.diag = "done"
		p.chat(o)
	for i in 5:
		if int(o.left) > 0: p._answer(o, "good")
	ok(int(o.left) == 0, "переписка закончилась")
	p._bargain(o)
	o.state = "accepted"
	p.chat(o)
	p.show_tab("rev")
	p.show_tab("ad")
	await clear()
	var sh := ShopUI.new()
	m.open(sh)
	Game.money = 90000
	sh._by_list()
	sh._buy()
	ok(ShopUI.missing().is_empty(), "по списку куплено всё нужное")
	await clear()
	# лекция целиком
	Game.day = 1
	Game.stage = 0
	var le := LessonUI.new()
	m.open(le)
	for i in le.cards.size(): le._next_card()
	for i in le.qs.size():
		le._question()
		le.qi += 1
		le.right += 1
	le._finish()
	ok(Game.phase() == "practice", "после теста практика")
	ok(Game.flags.get("test1", 0) == 100, "тест записан")
	await clear()
	# рубежный контроль
	Game.day = 8
	Game.stage = 2
	le = LessonUI.new()
	le.rk = 1
	m.open(le)
	le._start_test()
	ok(le.qs.size() == 10, "в РК десять вопросов")
	le.right = 10
	le._finish()
	ok(absf(Game.total_score() - 25) < .1, "РК1 даёт 25 баллов")
	await clear()
	# сон и сохранение
	Game.save()
	var id := Game.player_id
	Game.load_player(id)
	ok(Game.day == 8, "сохранение читается")
	Game.sleep()
	ok(Game.day == 9, "новый день")


func practice() -> void:
	for d in range(1, 16):
		Game.day = d
		Game.stage = Game.stage_of("practice")
		Game.sites = {}
		m.go("lab", "", {}, true)
		await idle()
		if d == 13:
			m.level.graded(100, [], [])
			await wait(3)
			await clear()
			await clear()
			continue
		if d == 11:
			m.level.open_work()
			ok(not m.level.work_open and m.level.bench_key == "lab:11", "день 11: работа за столом, а не у стены")
			m.level.open_bench()
			ok(m.stack.back() is BenchUI, "стол сборки открылся")
			m.stack.back().b.solve()
			m.stack.back().power()
			await clear()
			m.level.save_bench()
			m.go("corridor", "", {}, true)
			await idle()
			m.go("lab", "", {}, true)
			await idle()
			ok(m.level.bench.build.done, "сборка пережила выход из подвала")
			m.level.open_bench()
			ok(m.stack.back() is OsUI, "после сборки ставим систему")
			var u: OsUI = m.stack.back()
			for sys in ["win", "nix"]:
				u.os = OsSetup.new()
				u.os.usb = sys
				u.os.sys = sys
				for k in ["post", "bios", "nodisk", "virus", "usb", "lang", "start", "key", "edition", "license", "type", "disks", "reboot", "region", "name", "user", "desktop"]:
					u.os.step = k
					u.show_page()
					await wait(1)
				for w in ["dev", "upd", "disk", "rec"]:
					u.os.win = w
					u.show_page()
					await wait(1)
			await clear()
			m.level.autosolve()
			await wait(3)
			ok(m.stack.size() > 0 and m.stack[0] is ResultUI and m.stack[0].score == 100, "день 11 на сто баллов")
			await clear()
			await clear()
			ok(DB.get_grades(Game.player_id).any(func(g): return g.day == 11), "оценка за день 11")
			Game.stage = 9
			m.go("lab", "bench", {"train": 11}, true)
			await idle()
			m.level.autosolve()
			await wait(2)
			ok(m.stack.size() > 0 and m.stack[0].note.contains("Тренировка"), "тренировка за столом без оценки")
			await clear()
			continue
		ok(not m.level.work_open, "стена закрыта до задания")
		m.level.open_work()
		m.level.autosolve()
		await idle()
		ok(m.level.work_open, "день %d: стена открылась" % d)
		var r := m.level.work.result()
		ok(r.score == 100, "день %d: %d баллов %s" % [d, r.score, r.goals.filter(func(g): return not g.ok)])
		for h in m.level.work.site.devs.keys():
			if m.level.work.site.devs.has(h) and m.level.work.site.devs[h].parent == "":
				m.level.work.focus(h)
				await wait(2)
				ok(m.focus_ui != null, "крупный план")
				m.level.work.unfocus()
				await wait(1)
		m.level.hand_in()
		await wait(3)
		await clear()
		await clear()
		ok(DB.get_grades(Game.player_id).any(func(g): return g.day == d), "оценка за день %d" % d)


func orders(want: Callable) -> void:
	Game.day = 14
	Game.stage = 9
	var list := Jobs.orders()
	var cl: Array = Game.lox.clients
	var i := 0
	for id in list:
		if not want.call(id): continue
		var c: Dictionary = cl[i % cl.size()]
		if list[id].get("brick", 0) and c.bg == "village_bg": c = cl[1]
		i += 1
		var o := Game.make_order(id, c.id)
		o.state = "accepted"
		Game.orders.append(o)
		if list[id].has("diag"):
			var cs := Jobs.build(list[id])
			o.bag = Diag.bag(cs, Diag.broken(cs))
			o.quote = Diag.price(o.bag)
			ok(Game.overquote(o) == 0, "%s: точный диагноз, возвращать нечего" % id)
			var more := o.duplicate(true)
			more.bag["nvr"] = 1
			more.quote = 1
			ok(Game.overquote(more) == int(Parts.item("nvr").p), "%s: лишняя деталь возвращается деньгами" % id)
		var need := Jobs.needs(o)
		for n in need: Game.give(n, need[n])
		m.go("client", "", {"order": o}, true)
		await idle()
		await clear()
		m.level.client_talk()
		await clear()
		if list[id].has("kind"):
			var had := Game.money
			ok(not m.level.work_open, "%s: стена закрыта" % id)
			m.level.open_bench()
			await clear()
			m.level.autosolve()
			await wait(3)
			await clear()
			await idle()
			ok(Game.money > had, "заказ %s оплачен" % id)
			continue
		var before: int = m.level.work.result().score
		m.level.autosolve()
		await idle()
		await clear()
		var r := m.level.work.result()
		ok(r.score == 100, "%s у %s: %d, было %d %s %s" % [id, c.name, r.score, before, r.goals.filter(func(g): return not g.ok), m.level.work.site.log])
		var was := Game.money
		m.level.hand_in()
		await wait(3)
		await clear()
		await idle()
		ok(Game.money > was, "заказ %s оплачен" % id)


## Переписка с диагнозом, смета, предоплата, перенос, мошенник и барахолка.
func chat() -> void:
	Game.day = 14
	Game.stage = 9
	Game.rep = 60
	for id in Jobs.repairs():
		var o := Game.make_order(id, "ermek")
		Game.orders.append(o)
		var p := PhoneUI.new()
		m.open(p)
		p.chat(o)
		await wait(2)
		ok(o.diag == "ask" and not o.sym.is_empty() and not o.sym.contains("{"), id + ": жалоба есть: " + o.sym)
		var ask := int(o.patience)
		for q in Game.lox.clarify.slice(0, ask): p._ask(o, q)
		ok(int(o.patience) == 0, "терпение кончилось")
		o.diag = "bag"
		p.chat(o)
		var s := Jobs.build(Jobs.orders()[id])
		o.picked = Diag.broken(s)
		p.chat(o)
		_press(p, "Назвать цену")
		ok(o.quote == Diag.price(Diag.bag(s, Diag.broken(s))) and o.diag == "done", id + ": смета посчитана")
		for i in 5:
			if int(o.left) > 0 and o.ask: p._answer(o, "good")
		var was := Game.money
		_press(p, "Принять заказ")
		ok(o.state == "accepted" and Game.money == was + o.quote, id + ": деньги на детали пришли вперёд")
		if id == "f_sock1":
			Game.inv = {}
			Game.money += 50000
			var sh := ShopUI.new()
			m.open(sh)
			sh._by_list()
			sh._buy()
			ok(ShopUI.missing().is_empty() and Game.have("sock") == 1, "магазин собрал сумку по диагнозу")
			m.close(sh)
			var n := int(o.nights)
			_press(p, "Перенести на день")
			ok(int(o.nights) == n + 1, "заказ перенесён")
			Game.save()
			Game.load_player(Game.player_id)
			ok(Game.orders.size() == 1 and Game.orders[0].bag.has("sock"), "диагноз пережил сохранение")
			o = Game.orders[0]
		was = Game.money
		Game.drop(o)
		ok(Game.money == was - int(o.quote) and Game.orders.is_empty(), id + ": отказ возвращает предоплату")
		Game.rep = 60
		await clear()
	Game.orders = [{"job": "o_burnt", "client": "nyura", "state": "new", "title": "x", "nights": 2, "chat": []}, {"job": "o_socket", "client": "nyura", "state": "accepted", "title": "y", "nights": 2, "price": 5000, "chat": []}]
	Game.save()
	Game.load_player(Game.player_id)
	ok(Game.orders.size() == 1 and Game.orders[0].sym != "", "сохранение версии 1.0 читается")
	m.open(PhoneUI.new())
	m.stack.back().chat(Game.orders[0])
	await clear()
	Game.orders = []
	Game.day = 2
	Game.flags.erase("scam2")
	Game.minute = 600
	Game.post_ad(0)
	ok(Game._inbox.any(func(o): return o.state == "scam"), "мошенник написал")
	Game.minute = 1300
	await wait(4)
	var ph := PhoneUI.new()
	m.open(ph)
	await wait(2)
	_press(ph, "В бан")
	ok(not Game.orders.any(func(o): return o.state == "scam"), "мошенник в бане")
	Game.money = 90000
	ph.show_tab("bz")
	Game.flags.erase("bag")
	Game.inv = {}
	ok(not Game.has_tool("t_crown"), "инструмента нет")
	for g in Game.GEAR: ok(Game.buy_gear(g), "куплено: " + g)
	ok(Game.has_tool("t_crown") and Game.part_price("sock") < Parts.item("sock").p and not Game.buy_gear("kit"), "свой набор работает и второй раз не продаётся")
	ok(Game.make_order("o_panel", "alla").price > int(Jobs.orders().o_panel.pay * Game.client("alla").pay * 1.1), "за допуск доплачивают")
	Game.food = 80
	Game.add_minutes(100)
	ok(absf(Game.food - (80 - 4.5 * .67)) < .1, "термос бережёт сытость")
	ph.show_tab("bz")
	await clear()


func _press(root: Node, text: String) -> void:
	for b in root.find_children("*", "Button", true, false):
		if b.text.begins_with(text) and not b.is_queued_for_deletion():
			b.pressed.emit()
			return
	ok(false, "нет кнопки «%s»" % text)


## Турникет целиком: просьба Амперыча, работа, сдача, первые студенты, вход по карте, серверная.
func gate() -> void:
	Game.day = 9
	Game.stage = 9
	Game.minute = 960
	Game.flags["awards"] = {}
	m.go("corridor", "street", {}, true)
	await idle()
	ok(m.npc_of("te") != null, "Амперыч ждёт у входа")
	ok(Game.goal_text().contains("турникет"), "цель дня напоминает: " + Game.goal_text())
	People.talk(m, m.npc_of("te"))
	await wait(2)
	ok(m.stack.back().opts[0][0].contains("турникет"), "просьба в разговоре")
	await clear()
	m.go("hall", "", {}, true)
	await idle()
	await clear()
	ok(m.level.work_open and m.level.work.key == "side:gate", "вход: стена открыта")
	People.talk(m, m.npc_of("te"))
	await wait(1)
	await clear()
	m.level.hand_in()
	await wait(2)
	ok(not Game.flags.get("gate", false), "недоделанный не принят")
	await clear()
	m.level.autosolve()
	await idle()
	await clear()
	Game.sleep()
	ok(Game.sites.has("side:gate"), "работа пережила ночь")
	Game.stage = 9
	Game.minute = 960
	m.go("hall", "", {}, true)
	await idle()
	var r := m.level.work.result()
	ok(r.score == 100, "турникет: %d %s" % [r.score, r.goals.filter(func(g): return not g.ok)])
	var cash := Game.money
	m.level.hand_in()
	await wait(2)
	ok(Game.flags.get("gate", false) and Game.money == cash + 7000, "принят и оплачен")
	await clear()
	await idle()
	await clear()
	var l := m.level
	ok(l.id == "corridor" and l.get("_hub") != null, "турникет стоит в коридоре")
	for w in ["di", "ai", "sa"]: ok(m.npc_of(w) != null, "пришёл " + w)
	var inside := 0
	for i in 900:
		await wait(1)
		inside = ["di", "ai", "sa"].filter(func(w): return m.npc_of(w) != null and m.npc_of(w).position.x > 2.4).size()
		if inside == 3: break
	ok(inside == 3, "все трое прошли через турникет: %d %s" % [inside, ["di", "ai", "sa"].map(func(w): return m.npc_of(w).position if m.npc_of(w) else null)])
	# игрок снаружи: без карты планка держит, с картой пускает, наружу свободно
	Game.minute = 600
	var p := l.player
	p.position = Vector3(1.2, 0, .74)
	for i in 400:
		await wait(1)
		if l._pass_t <= 0: break
	ok(l._side == "out" and not l._bar.get_child(0).disabled, "планка держит")
	Game.flags["card"] = "petrov"
	l._swipe_gate()
	ok(l._pass_t <= 0, "карта Петрова не пускает")
	Game.flags["card"] = "stud"
	l._swipe_gate()
	await wait(3)
	ok(l._bar.get_child(0).disabled, "студента пустило")
	p.position.x = 3.0
	await wait(3)
	ok(l._side == "in" and l._bar.get_child(0).disabled, "изнутри свободно")
	p.position = Vector3(1.0, 0, .74)
	Game.minute = 1200
	await wait(60)
	l._pass_t = 0
	l._swipe_gate()
	ok(l._pass_t <= 0, "вечером карта студента не действует")
	await wait(60)
	ok(l._pass_t > 0, "но вахтёр пустил")
	# серверная
	Game.minute = 600
	l._swipe_srv()
	ok(not l._open, "студенту в серверную нельзя")
	Game.day = 14
	ok("intern" in Game.cards(), "карта стажёра выдана")
	Game.flags["card"] = "intern"
	l._swipe_srv()
	ok(l._open and l._leaf_body.get_child(0).disabled, "стажёр открыл")
	l._swipe_srv()
	ok(not l._open, "и закрыл")
	Game.flags["card"] = "guard"
	l._swipe_srv()
	await wait(200)
	ok(l._open, "охрана держит дверь открытой")
	p.position = Vector3(17.7, 0, -1.0)
	await wait(4)
	ok(Game.flags.awards.has("server"), "внутри серверной")
	l._swipe_srv()
	ok(not l._open, "охрана закрыла")
	l._petrov()
	ok("petrov" in Game.cards(), "карта Петрова найдена")
	await clear()


## Показ препода: прилежный студент повторяет каждый шаг, и работа сдаётся на 100.
func demo(which: String) -> void:
	for d in {"demo1": [1, 2, 3, 4], "demo2": [5, 6, 7], "demo3": [8, 9, 10], "demo4": [12, 14, 15], "demo5": [0]}[which]:
		Game.day = d if d else 9
		Game.stage = Game.stage_of("practice")
		Game.sites = {}
		m.go("lab" if d else "hall", "work", {}, true)
		await idle()
		await clear()
		m.level.open_work()
		var w := m.level.work
		w.show_me()
		ok(w.demo != null and w.demo.steps.size() > 4, "день %d: показ идёт, шагов %d" % [d, w.demo.steps.size()])
		var last := -1
		var same := 0
		while w.demo and w.demo.step().get("kind", "end") != "end" and same < 3:
			same = same + 1 if w.demo.i == last else 0
			last = w.demo.i
			_repeat(w, w.demo.step())
			w.after_change()
			w.demo._tick = 0
			await wait(2)
			m.hud._show_steps()
		ok(w.demo.step().kind == "end", "день %d: показ дошёл до конца, застрял на %d %s" % [d, w.demo.i, w.demo.step()])
		var r := w.result(true)
		ok(r.score == 100, "день %d: %d %s %s" % [d, r.score, r.goals.filter(func(g): return not g.ok), w.site.log])
		w.demo.stop()
		await wait(1)
		if w.focus_host: w.unfocus()


func _repeat(w: WorkSite, s: Dictionary) -> void:
	var dm := w.demo
	var st := w.site
	var dev: Dictionary = st.devs.get(dm.map.get(s.get("dev", ""), ""), {})
	match s.kind:
		"gear": w.gear = true
		"vac": w.vac = true
		"det": dm._det = 9
		"off", "on": if dev.on != (s.kind == "on"): w.press(dev.id)
		"sign", "unsign": w.hang_sign()
		"check": st.checked["x"] = true
		"hole": Robot.drill(st, s.pos)
		"niche":
			for c in st.wall.rect_cells(dm.sim.devs[s.id].pos, Parts.size(dm.sim.devs[s.id].t)): st.wall.set_depth(c, WallGrid.NICHE)
		"dev":
			var e := w.place(dm.sim.devs[s.id].item, dm.sim.devs[s.id].pos)
			ok(e == "", "%s: %s" % [s.text, e])
		"groove": Robot.groove(st, st.devs[st.host(dm.map[dm.sim.cabs[s.cab].a])].pos, st.devs[st.host(dm.map[dm.sim.cabs[s.cab].b])].pos)
		"cab":
			var c: Dictionary = dm.sim.cabs[s.cab]
			w.duct = c.mode == "duct"
			var e := w.lay(c.item, dm.map[c.b], dm.map[c.a])       # нарочно в другую сторону
			ok(e == "", "%s: %s" % [s.text, e])
		"wire":
			ok(dm.link.size() == 2 and dm.link[0] != "" and dm.link[1] != "" and w.points().filter(func(p): return p.id in dm.link).size() == 2, "оба конца видно: %s %s" % [dm.link, w.focus_host])
			var e := w.wire(dm.link[0], dm.link[1], true, "puv_l" if s.b.contains("IN") or s.a.contains("L") else "puv_n")
			ok(e == "", "%s %s: %s" % [s.text, dm.link, e])
		"utp":
			ok(w.points().filter(func(p): return p.id in dm.link).size() == 2, "штекер и порт видно")
			st.plug_utp(dm.cabs[s.cab].id, dm.end_of(s.cab, s.end), dm.real(s.b), range(8))
		"tag":
			var c: Dictionary = st.cabs[dm.cabs[s.cab].id]
			w.tag(c.id, "a" if w.focus_host == c.a else "b", st.next_tag())
		"ring":
			var id: String = dm.cabs[s.cab].id
			w.ring(id, "@%s.%s.0" % [id, "a" if w.focus_host == st.cabs[id].a else "b"])
		"card":
			Game.minute = 600
			w.swipe(s.card)
		"cut": w.unwire(dm.real(s.b))
		"rem": w.remove(s.dev)
		"press": w.press(dev.id)
		"ip": dev.st.merge(s.st, true)
		"plaster": Robot.plaster(st)


func _buttons(n: Node) -> Array:
	return n.find_children("*", "Button", true, false).filter(func(b): return not b.disabled and b.is_visible_in_tree())


## Второй урок дня 12: про закон, без практики. Старые сохранения не теряют сделанное.
func law() -> void:
	var e: Dictionary = Game.extra[0]
	ok(Game.film["16"].size() == e.cards.size() and Game.talk.cards["16"].size() == e.cards.size(), "урок 16: сцена и реплика к каждой карточке")
	var f := FilmUI.make(16)
	for n in e.cards.size(): ok(f.has_method("s16_%d" % n), "сцена 16_%d" % n)
	f.free()
	for q in e.questions:
		var l: Array = q.a
		ok(l.size() == 4 and int(q.card) < e.cards.size() and l.all(func(x): return l.count(x) == 1), "вопрос: " + q.q)
	Game.day = 12
	Game.stage = 0
	Game.minute = 540
	m.go("class101", "", {}, true)
	await idle()
	await clear()
	for step in [["theory", 12, 5], ["law", 16, 0]]:
		ok(Game.phase() == step[0] and Game.lesson_id() == step[1], "идёт урок %d" % step[1])
		ok(Brain.place("t3", 12, Game.phase(), 600) == "class101", "Зоркин в аудитории")
		var u := LessonUI.new()
		m.open(u)
		await wait(2)
		u._start_test()
		ok(u.qs.size() == 5 and u.qs.all(func(q): return int(q.day) == step[1]), "вопросы своего урока")
		for i in u.qs.size(): u._question()
		u.right = step[2]
		u._finish()
		await clear()
	ok(Game.phase() == "practice" and absf(Game.test_score() - 50) < .1, "потом практика, за тесты среднее: %s" % Game.test_score())
	var seen := {}
	for i in 40:
		for q in DB.get_questions(Game.player_id, 8, 14, 10, 16): seen[int(q.day)] = 1
	ok(seen.has(16) and not seen.has(7) and not seen.has(15), "РК2 спрашивает и про закон")
	for x in [[1, "law"], [2, "free"]]:                 # сохранение 1.5: тест сдан; всё сдано
		Game.stage = x[0]
		Game.save()
		DB.run("UPDATE players SET state=json_remove(state,'$.v') WHERE id=?", [Game.player_id])
		Game.load_player(Game.player_id)
		ok(Game.phase() == x[1], "старое сохранение, часть %d: %s" % [x[0], Game.phase()])
		Game.save()
		Game.load_player(Game.player_id)
		ok(Game.phase() == x[1], "повторная загрузка ничего не сдвигает")
	var b := ManualUI.new()
	m.open(b)
	b._notes(16)
	await wait(2)
	await clear()


## Видеоуроки, штраф за помощь, сборка и права за преподом, методичка.
func lazy() -> void:
	for d in 15:
		ok(Game.film[str(d + 1)].size() == Game.days[d].cards.size(), "видеоурок %d: сцена к каждой карточке" % (d + 1))
		var f := FilmUI.make(d + 1)
		for n in Game.film[str(d + 1)].size(): ok(f.has_method("s%d_%d" % [d + 1, n]), "сцена %d_%d" % [d + 1, n])
		f.free()
	await law()
	Game.day = 4
	Game.stage = 0
	m.go("class101", "", {}, true)
	await idle()
	await clear()
	var u := LessonUI.new()
	m.open(u)
	await wait(2)
	ok(not _buttons(u).any(func(b): return b.text.contains("показыва") or b.text.contains("Лень")), "на лекции помощи нет")
	var v := FilmUI.new()
	v.day = 4
	m.open(v)
	v.seek(v.total() - .3)
	await wait(40)
	ok(v.ended() and Game.flags.get("film4", false), "видеоурок досмотрен")
	v.toggle()
	ok(v.i == 0 and v.playing, "видеоурок начинается сначала")
	await clear()
	Game.stage = Game.stage_of("practice")
	Game.flags["test4"] = 100
	m.go("lab", "", {}, true)
	await idle()
	await clear()
	m.level.open_work()
	m.level.work.show_me()
	ok(Game.helped(), "показ сразу отмечен как помощь")
	m.level.work.demo.stop()
	ok(Game.helped(), "остановка показа штраф не снимает")
	m.level.restart_work()
	await idle()
	ok(not Game.helped() and m.level.work.demo == null, "начал заново, штрафа нет")
	m.level.work.show_me()
	m.level.graded(100, [], [])
	await clear()
	ok(absf(Game.flags.get("test4", 0) - 100) < .1 and not Game.helped(), "после сдачи пометка снята")
	Game.day = 4
	Game.stage = Game.stage_of("practice")
	Game.help("lab:4")
	m.level.graded(100, [], [])
	ok(m.stack.any(func(x): return x is ResultUI and absf(x.score - 50) < .1), "с помощью 100 превращается в 50")
	await clear()
	var b := PcBuild.new()
	for n in 40:
		var x := b.next()
		if x[0] == "" and x[1] == "":
			b.power_on()
			break
		if x[2].contains("поверни"): b.turn()
		else: b.act(x[0], x[1])
	ok(b.done and b.log.is_empty(), "сборка за преподом без замечаний: %s" % [b.log])
	Game.day = 13
	Game.stage = Game.stage_of("practice")
	m.go("lab", "", {}, true)
	await idle()
	await clear()
	Game.help("lab:13")
	var a := AccessUI.new()
	m.open(a)
	for n in 99:
		var c := a._next()
		if c.x < 0: break
		a.m[c.x][c.y] = (a.m[c.x][c.y] + 1) % 3
		a._fill()
	ok(a.m == AccessUI.OK, "права розданы за преподом")
	await clear()
	for k in Game.handbook:
		var h := ManualUI.new()
		h.start = k
		m.open(h)
		await wait(2)
		ok(h.page.get_child_count() > 10, "методичка: " + k)
		if k == "control":
			for d in 15: h._notes(d + 1)
		await clear()
	ok(Game.handbook.keys()[0] == "control", "управление идёт первым")
