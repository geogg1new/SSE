extends "res://tests/play.gd"
## Проверка руками: настоящие клавиши, мышь и прицел, без внутренних команд.
## start: день 3 целиком инструментом. Число: подключить все жилы этого дня кликами мыши.

var mouse := Vector2.ZERO


func key(k: int) -> void:
	for p in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.keycode = k
		e.pressed = p
		Input.parse_input_event(e)
		await wait(2)


func lmb(p: bool, b := MOUSE_BUTTON_LEFT) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = b
	e.pressed = p
	e.position = mouse
	e.global_position = mouse
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if p and b == MOUSE_BUTTON_LEFT else 0
	Input.parse_input_event(e)
	await wait(2)


func move(p: Vector2) -> void:
	mouse = p
	var e := InputEventMouseMotion.new()
	e.position = p
	e.global_position = p
	Input.parse_input_event(e)
	await wait(2)


func aim(p: Vector2) -> void:
	var pl := m.level.player
	var w := m.level.work
	pl.position = Vector3(clampf(w.position.x + p.x, .4, m.level.size.x - .4), 0, 1.0)
	pl.yaw = atan2(pl.position.x - w.position.x - p.x, 1.0)
	pl.pitch = atan2(p.y - 1.6, 1.0)


func drag(pts: Array, speed := .45) -> void:
	aim(pts[0])
	await wait(5)
	await lmb(true)
	for i in range(1, pts.size()):
		var q: Vector2 = pts[i - 1]
		while q.distance_to(pts[i]) > .002:
			q = q.move_toward(pts[i], speed / 60)
			aim(q)
			await get_tree().process_frame
		await wait(20)
	await lmb(false)


func _ready() -> void:
	for a in OS.get_cmdline_user_args(): part = a
	RenderingServer.render_loop_enabled = false      # нужен --fixed-fps 60; снять, если появятся частицы на GPU
	DB.open("user://hands_%s.db" % part)
	DB.load_course(Game.days + Game.extra)
	m = load("res://scenes/main.tscn").instantiate()
	get_parent().add_child.call_deferred(m)
	await wait(4)
	Game.new_game("Руки")
	m.play()
	await idle()
	if part == "start": await day3()
	elif part == "order": await order()
	elif part == "npc": await npc()
	elif part == "perf": await perf()
	elif part == "bench": await bench()
	elif part == "net": await net()
	elif part == "day1": await day1()
	elif part == "wreck": await wreck()
	elif part == "run": await run()
	elif part == "bat": await bat()
	elif part == "pull": await pull()
	elif part == "swap": await swap()
	elif part == "tools": await tools()
	elif part == "help": await help()
	else:
		for d in part.split(","): await wires(int(d))
	print("Руки «%s»: провалов %d" % [part, bad])
	get_tree().quit()


func lab(d: int) -> void:
	Game.day = d
	Game.stage = Game.stage_of("practice")
	Game.sites = {}
	m.go("lab", "work", {}, true)
	await idle()
	await clear()
	m.level.open_work()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	await wait(3)


func day3() -> void:
	await lab(3)
	var w := m.level.work
	await key(KEY_G)
	await key(KEY_V)
	ok(w.gear and w.vac, "очки и пылесос по клавишам")
	await key(KEY_2)
	aim(Vector2(2.1, 1.5))
	await wait(8)
	ok(w.tip.contains("ПРОВОД"), "детектор нашёл чужой кабель: " + w.tip)
	for x in [.9, 2.6]:
		await key(KEY_5)
		aim(Vector2(x, .3))
		await wait(5)
		await lmb(true)
		await wait(100)
		await lmb(false)
		await key(KEY_9)
		for i in 9:
			if w.chosen("mount") == "box68": break
			w.scroll(1)
		aim(Vector2(x, .3))
		await wait(6)
		await lmb(true)
		await lmb(false)
	ok(w.site.devs.size() == 3, "два подрозетника стоят: %d" % w.site.devs.size())
	await key(KEY_4)
	await drag([Vector2(.9, .3), Vector2(.9, 1.5)])
	await drag([Vector2(.95, 1.5), Vector2(.36, 1.5)])
	await drag([Vector2(.9, .3), Vector2(2.6, .3)])
	await key(KEY_8)
	for i in 9:
		if w.chosen("cable") == "vvg25": break
		w.scroll(1)
	for p in [[Vector2(.3, 1.5), Vector2(.9, .3)], [Vector2(.9, .3), Vector2(2.6, .3)]]:
		for q in p:
			aim(q)
			await wait(6)
			await lmb(true)
			await lmb(false)
	ok(w.site.cabs.size() == 2, "два кабеля лежат: %d" % w.site.cabs.size())
	await key(KEY_0)
	await drag([Vector2(.3, 1.5), Vector2(.9, 1.5), Vector2(.9, .3), Vector2(2.6, .3)], .8)
	await wait(5)
	var r := w.result()
	ok(r.score == 100, "день 3 руками: %d %s %s" % [r.score, r.goals.filter(func(g): return not g.ok), w.site.log])
	await key(KEY_TAB)
	ok(m.stack.size() == 1 and m.stack[0] is TaskUI, "Tab открывает задание")
	await key(KEY_TAB)
	ok(m.stack.is_empty(), "Tab закрывает задание")
	await key(KEY_L)
	ok(m.stack.size() == 1, "L открывает телефон")
	await key(KEY_L)
	ok(m.stack.is_empty(), "L закрывает телефон")


func tap(id: String, hold := false) -> void:
	var p := m.level.work.points().filter(func(x): return x.id == id or (x.kind == "plug" and x.id.begins_with(id)))
	if p.is_empty():
		ok(false, "нет точки " + id)
		return
	await move(m.focus_ui.scr(p[0].pos))
	if not m.focus_ui.hov: print("мышь ", mouse, " видит ", m.focus_ui.get_local_mouse_position(), " точка ", m.focus_ui.scr(p[0].pos), " размер ", m.focus_ui.size, " хост ", m.level.work.focus_host, " cam ", m.level.player.cam.global_position)
	ok(m.focus_ui.hov and m.focus_ui.hov.id == p[0].id, "клик по %s попал в %s" % [id, m.focus_ui.hov.get("id", "пустоту")])
	await lmb(true)
	if hold: await wait(40)
	await lmb(false)


func open_host(id: String) -> void:
	var w := m.level.work
	var h: String = w.site.host(id)
	if w.focus_host != h:
		if w.focus_host: w.unfocus()
		w.focus(h)
		await wait(30)


func wires(d: int) -> void:
	await lab(d)
	var w := m.level.work
	var s := w.site
	var f := w.feed()
	if f.t == "feed" and f.on:
		await open_host(f.id)
		w.press(f.id)
		await wait(2)
	if f.t == "feed":
		await open_host(f.id)
		w.hang_sign()
	s.checked["x"] = true
	var ops: Array = Jobs.practice(d).sol
	var late := []
	for op in ops:
		var a: PackedStringArray = op.split(" ", false)
		if a[0] in ["end", "con", "utp"]: late.append(a)
		elif a[0] == "card": continue                      # карты прикладывают к готовому, ниже
		elif a[0] == "cut" or a[0] == "unplug" or a[0] == "rem":
			var e := Robot.step(s, op)
			ok(e == "", op + " " + e)
		elif not (a[0] == "set" and a[1] == "f"):
			var e := Robot.step(s, op)
			ok(e == "", op + " " + e)
	w.after_change()
	await wait(3)
	for a in late:
		if a[0] == "end":
			for i in a.size() - 3:
				if a[i + 3] == "-": continue
				await open_host(a[i + 3].get_slice(".", 0))
				await tap("@%s.%s.%d" % [a[1], a[2], i])
				await tap(a[i + 3], true)
				ok(not s.conn_of("@%s.%s.%d" % [a[1], a[2], i]).is_empty(), "день %d: жила %s.%s.%d на %s" % [d, a[1], a[2], i, a[i + 3]])
		elif a[0] == "con":
			var h: String = a[1].get_slice(".", 0)
			if a[1].begins_with("@"):
				var q: PackedStringArray = a[1].substr(1).split(".")
				h = s.cabs[q[0]][q[1]]
			await open_host(h)
			await key({"puv_n": KEY_2, "puv_pe": KEY_3}.get(a[3] if a.size() > 3 else "", KEY_1))
			await tap(a[1])
			await tap(a[2], true)
			ok(not s.conn_of(a[1]).is_empty(), "день %d: перемычка %s %s" % [d, a[1], a[2]])
		else:
			await open_host(a[3].get_slice(".", 0))
			await tap("@%s.%s" % [a[1], a[2]])
			await tap(a[3])
			ok(m.focus_ui.crimp != null, "день %d: открылся обжим" % d)
			if m.focus_ui.crimp:
				var c: CrimpUI = m.focus_ui.crimp
				for i in 8:
					await move(c._core(c.pool.find(i)).get_center())
					await lmb(true)
					await lmb(false)
					await move(c._slot(i).get_center())
					await lmb(true)
					await lmb(false)
				ok(c.slots == [0, 1, 2, 3, 4, 5, 6, 7], "жилы разложены мышью %s" % [c.slots])
				c._go()
				await wait(3)
	if f.t == "feed":
		await open_host(f.id)
		w.hang_sign()
		w.press(f.id)
	if w.focus_host: w.unfocus()
	await wait(3)
	if d in [9, 15]:
		for c in s.cabs.values():
			if c.ends.a and c.ends.b: s.lan(c.id)
	for op in ops:
		if op.begins_with("card "): Robot.step(s, op)
	var r := w.result()
	ok(r.score == 100, "день %d подключён мышью: %d %s %s" % [d, r.score, r.goals.filter(func(g): return not g.ok), s.log])


## Заказ на своих материалах: купить по списку, поставить розетку, подключить, сдать.
func order() -> void:
	Game.day = 4
	Game.stage = 9
	Game.money = 60000
	Game.rep = 30
	Game.flags["bag"] = true
	var o := Game.make_order("o_socket", "alla")
	o.state = "accepted"
	Game.orders.append(o)
	var sh := ShopUI.new()
	m.open(sh)
	sh._by_list()
	sh._buy()
	Game.give("plaster", 6)
	await clear()
	ok(ShopUI.missing().is_empty(), "материалы куплены")
	m.go("client", "", {"order": o}, true)
	await idle()
	await clear()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var w := m.level.work
	await open_host("f")
	w.press("f")
	w.hang_sign()
	await key(KEY_ESCAPE)
	ok(w.focus_host == "", "Esc отходит от стены")
	await key(KEY_G)
	w.vac = true
	await key(KEY_5)
	aim(Vector2(2.4, .3))
	await wait(5)
	await lmb(true)
	await wait(100)
	await lmb(false)
	await key(KEY_9)
	for it in ["box68", "sock"]:
		for i in 30:
			if w.chosen("mount") == it: break
			w.scroll(1)
		aim(Vector2(2.4, .3))
		await wait(6)
		await lmb(true)
		await lmb(false)
	await key(KEY_4)
	await drag([Vector2(2.4, .35), Vector2(2.4, 1.6)])
	await drag([Vector2(2.4, 1.6), Vector2(1.0, 1.6)])
	await key(KEY_8)
	for i in 30:
		if w.chosen("cable") == "vvg25": break
		w.scroll(1)
	for q in [Vector2(.85, 1.6), Vector2(2.4, .3)]:
		aim(q)
		await wait(6)
		await lmb(true)
		await lmb(false)
	var cab := ""
	for c in w.site.cabs.values():
		if c.item == "vvg25": cab = c.id
	ok(cab != "", "кабель лёг")
	await key(KEY_0)
	await drag([Vector2(1.0, 1.6), Vector2(2.4, 1.6), Vector2(2.4, .3)], .8)
	var s: String = w.site.devs.values().filter(func(d): return d.item == "sock")[0].id
	if cab:
		await open_host("p")
		await move(m.focus_ui.scr(w.points().filter(func(x): return x.id == "a1.OUT")[0].pos))
		await key(KEY_1)
		m.focus_ui.set_mode("probe")
		await wait(2)
		await lmb(true)
		await lmb(false)
		m.focus_ui.set_mode("wire")
		ok(not w.site.checked.is_empty(), "указатель коснулся клеммы")
		var ends := ["a1.OUT", "p.N2", "p.PE2"]
		for i in 3:
			await tap("@%s.a.%d" % [cab, i])
			await tap(ends[i], true)
		await open_host(s)
		for i in 3:
			await tap("@%s.b.%d" % [cab, i])
			await tap("%s.%s" % [s, ["L", "N", "PE"][i]], true)
		await open_host("f")
		w.hang_sign()
		w.press("f")
		w.unfocus()
	var r := w.result()
	ok(r.score == 100, "заказ руками: %d %s %s" % [r.score, r.goals.filter(func(g): return not g.ok), w.site.log])
	var was := Game.money
	m.level.hand_in()
	await wait(3)
	ok(Game.money > was, "деньги пришли: %d" % (Game.money - was))


## Сколько работы достаётся видеокарте.
func perf() -> void:
	RenderingServer.render_loop_enabled = true
	Game.minute = 1080
	for l in ["dorm", "kitchen", "street", "corridor", "class101", "lab", "shop"]:
		Game.stage = 9 if l in ["kitchen", "street", "shop"] else Game.stage_of("practice")
		m.go(l, "", {}, true)
		await idle()
		await wait(6)
		var t := Time.get_ticks_msec()
		load("res://levels/%s.gd" % l).new().create(l, {})
		print("  сборка %d мс" % (Time.get_ticks_msec() - t))
		print("НАГРУЗКА %s: вызовов %d, треугольников %d" % [l, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])


## Люди в мире: без плаката Дима включает рубильник, с плакатом нет. За час игры никто не застрял.
func npc() -> void:
	for plaque in [false, true]:
		await lab(5)
		for n in m.level.npcs.duplicate(): m.level.gone(n)
		var d := m.level.spawn("di", Vector2(5, 5))
		var w := m.level.work
		await wait(10)
		await open_host("f")
		w.press("f")
		if plaque: w.hang_sign()
		w.unfocus()
		ok(m.level.dark, "свет погас")
		await wait(700)
		ok(w.feed().on == (not plaque), "плакат %s: рубильник %s" % [plaque, w.feed().on])
		ok(d.brain.memory.any(func(x): return x.what == "dark"), "Дима запомнил темноту")
	for l in ["corridor", "kitchen", "street", "class101", "lab", "shop"]:
		Game.stage = {"class101": 0, "corridor": Game.stage_of("practice"), "lab": Game.stage_of("practice")}.get(l, 9)
		Game.minute = 1250 if l == "kitchen" else (1060 if l in ["street", "shop"] else 620)
		m.go(l, "", {}, true)
		await idle()
		m.level.player.position = Vector3(.5, 0, .5)
		var kinds := {}
		var still := {}
		var last := {}
		for i in 60:
			await wait(30)
			for n in m.level.npcs:
				if n.brain.act: kinds[n.brain.act.kind] = true
				if n.path.size() > 0 and last.get(n.who, Vector3.INF).distance_to(n.position) < .01: still[n.who] = still.get(n.who, 0) + 1
				last[n.who] = n.position
		print("ЛЮДИ %s: %s, занятия %s, застряли %s" % [l, m.level.npcs.map(func(n): return n.who), kinds.keys(), still])
		ok(m.level.npcs.size() > 0, "в «%s» кто-то есть" % l)
		ok(still.values().all(func(x): return x < 8), "никто не застрял в " + l)


func click(p: Vector2, b := MOUSE_BUTTON_LEFT) -> void:
	await move(p)
	await lmb(true, b)
	await lmb(false, b)


func _button(root: Node, text: String) -> void:
	for x in root.find_children("*", "Button", true, false):
		if x.text.begins_with(text) and x.is_visible_in_tree():
			await click(x.get_global_rect().get_center())
			return
	ok(false, "нет кнопки «%s»" % text)


## Сервер мышью: подойти, E, собрать, включить, поставить систему.
func bench() -> void:
	Game.day = 11
	Game.stage = Game.stage_of("practice")
	m.go("lab", "bench", {}, true)
	await idle()
	await clear()
	m.level.player.pitch = -.5
	await wait(5)
	await key(KEY_E)
	ok(m.stack.size() == 1 and m.stack[0] is BenchUI, "E у стола открывает сборку")
	if m.stack.is_empty(): return
	var u: BenchUI = m.stack[0]
	var v := u.view
	await wait(40)
	var at := func(p: Vector2) -> Vector2: return m.level.player.cam.unproject_position(v.to_global(Vector3(p.x, .05, p.y)))
	await click(at.call(PcView.ZONE.plug.get_center()))
	ok(not u.b.plugged, "вилку вынули мышью")
	await click(at.call(PcView.HOME.strap))
	ok(u.b.strap, "браслет надет мышью")
	for x in [["cpu", "cpu"], ["paste", "cpu"], ["cooler", "cpu"], ["ram1", "ram1"], ["ram2", "ram3"], ["ssd", "ssd"], ["power", "bpower"], ["hdd1", "hdd1"], ["hdd2", "hdd2"], ["sata", "hdd1"]]:
		await click(at.call(PcView.HOME[x[0]]))
		ok(v.hand == x[0], "взял %s, в руке «%s»" % [x[0], v.hand])
		if x[0] == "cpu":
			for i in 3:
				if u.b.cpu_rot: await click(mouse, MOUSE_BUTTON_RIGHT)
		await click(at.call(PcView.ZONE[x[1]].get_center()))
		ok(v.hand == "" or x[0] == "paste", "поставил %s: %s" % [x[0], u.say_l.text])
		if v.hand: await click(mouse, MOUSE_BUTTON_RIGHT)
	await click(at.call(PcView.ZONE.plug.get_center()))
	await _button(u, "Включить")
	ok(u.b.done and u.b.score() == 100, "собрано мышью: %d %s" % [u.b.score(), u.b.log])
	await wait(120)
	ok(m.stack.size() == 1 and m.stack[0] is OsUI, "дальше установка системы")
	if m.stack.is_empty(): return
	var o: OsUI = m.stack[0]
	var typ := func(t: String) -> void:
		var f := m.get_viewport().gui_get_focus_owner() as LineEdit
		ok(f != null, "курсор стоит в поле")
		if f:
			f.insert_text_at_caret(t)
			f.text_changed.emit(f.text)
	await _button(o, "Форточки")
	await key(KEY_DELETE)
	ok(o.os.step == "bios", "DEL открывает настройки платы")
	await key(KEY_DOWN)
	await key(KEY_DOWN)
	await key(KEY_EQUAL)
	await key(KEY_EQUAL)
	ok(o.os.order[0] == OsSetup.FLASH, "флешка поднята клавишами")
	await key(KEY_F10)
	await key(KEY_SPACE)
	for t in ["Далее", "Установить", "У меня нет ключа", "Форточки Проф", "[    ]", "Далее", "Выборочная", "Диск 0"]:
		if t == "Диск 0": await click(o.box.find_children("*", "Button", true, false)[0].get_global_rect().get_center())
		else: await _button(o.box, t)
		await wait(3)
	await _button(o.box, "Далее")
	await wait(290)
	ok(o.os.step == "reboot", "система скопирована: " + o.os.step)
	await _button(o, "В компьютере")
	await _button(o.box, "Перезагрузить")
	await _button(o.box, "У меня нет интернета")
	await wait(3)
	await typ.call("VIDEO-1")
	await _button(o.box, "Далее")
	await wait(3)
	await typ.call("Kabel2026")
	await key(KEY_TAB)
	await typ.call("Kabel2026")
	await _button(o.box, "Далее")
	ok(o.os.step == "desktop", "имя и пароль набраны: " + o.say_l.text)
	await _button(o, "Драйверы")
	for t in ["Устройства", "Указать папку", "Обновления", "Проверить", "Установить", "Перезагрузить", "Ничего не нажимать", "Диски", "Инициализировать: GPT", "Создать том", "Видеосервер", "V:", "Закрыть", "Работа закончена", "Готово"]:
		await _button(o.box, t)
		await wait(3)
	ok(m.stack.size() > 0 and m.stack[0] is ResultUI and m.stack[0].score == 100, "итог за сервер: сто")


## Адрес руками: клавиатура, поля, ping.
func net() -> void:
	Game.day = 14
	Game.stage = 9
	var o := Game.make_order("f_net1", "stas")
	o.state = "accepted"
	o.met = true
	Game.orders.append(o)
	m.go("client", "work", {"order": o}, true)
	await idle()
	await clear()
	var w := m.level.work
	w.focus("ro")
	await wait(30)
	ok(m.focus_ui.readout.text.contains("не мигают"), "по лампочкам видно, что роутер завис: " + m.focus_ui.readout.text)
	await _button(m.focus_ui, "Выключить")
	ok(not w.site.devs.ro.st.hung, "роутер перезагружен мышью")
	await key(KEY_ESCAPE)
	ok(w.focus_host == "", "Esc отводит от прибора")
	w.focus("c")
	await wait(30)
	await _button(m.focus_ui, "Адрес")
	ok(m.stack.size() == 1 and m.stack[0] is NetUI, "настройки сети открылись")
	var u: NetUI = m.stack[0]
	await _button(u, "Ping интернет")
	await wait(120)
	ok(u.say_l.text.contains("племянник"), "конфликт адресов найден: " + u.say_l.text)
	await click(u.fields.ip.get_global_rect().get_center())
	u.fields.ip.select_all()
	for ch in "192.168.1.25":
		var e := InputEventKey.new()
		e.unicode = ch.unicode_at(0)
		e.keycode = ch.unicode_at(0)
		e.pressed = true
		Input.parse_input_event(e)
		await wait(1)
	ok(w.site.devs.c.st.ip == "192.168.1.25", "адрес набран: " + w.site.devs.c.st.ip)
	await _button(u, "Ping интернет")
	await wait(160)
	ok(u.say_l.text.begins_with("Ответ из интернета"), "ping прошёл: " + u.say_l.text)
	await key(KEY_ESCAPE)
	ok(m.stack.is_empty() and w.focus_host == "c", "Esc закрывает окно, но не крупный план")
	await key(KEY_ESCAPE)
	ok(w.result().score == 100, "заказ сделан: %s" % [w.result().goals.filter(func(g): return not g.ok)])


## День 1 так, как его играют: сначала из любопытства заглянуть в подвал, потом лекция, потом практика. Всё клавишами и мышью.
func day1() -> void:
	m.go("lab", "", {}, true)
	await idle()
	ok(not m.level.work_open, "до лекции стена закрыта")
	m.go("class101", "", {}, true)
	await idle()
	await clear()
	Game.finish_stage()
	Game.save()
	Game.load_player(Game.player_id)
	m.go("lab", "", {}, true)
	await idle()
	await clear()
	ok(not m.level.work_open, "задание сам себе не выдаёшь: стену открывает Амперыч")
	People._brief(m)
	await clear()
	m.level.open_work()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	await wait(3)
	var w := m.level.work
	var s := w.site
	ok(s.devs.has("a1") and s.devs.a1.burnt and s.devs.has("s0"), "поломка на месте: сгоревший автомат и розетка")
	ok(not w.result().goals[0].ok, "цель «сгоревшего нет» ещё не выполнена")
	for k in [[KEY_2, "t_det"], [KEY_4, "t_chaser"], [KEY_6, "t_grind"], [KEY_8, "cable"]]:
		await key(k[0])
		ok(w.tool == "hand", "в первый день закрыто: " + k[1])
	ok(w.views.a1.smoke.emitting, "под напряжением сгоревший дымит")
	await open_host("f")
	await _dev("f")
	ok(not w.feed().on, "рубильник выключен мышью")
	await _button(m.focus_ui, "Плакат")
	await key(KEY_ESCAPE)
	ok(not w.views.a1.smoke.emitting, "без напряжения больше не дымит")
	s.checked["x"] = true
	await key(KEY_1)
	aim(Vector2(.85, 1.6))
	await wait(8)
	ok(w.hover == "p", "прицел на щитке: " + w.hover)
	await key(KEY_X)
	ok(s.devs.has("p"), "щиток с модулями целиком не снимается")
	await key(KEY_E)
	await wait(30)
	ok(w.focus_host == "p", "E открывает щиток")
	await _over("a1")
	await key(KEY_X)
	ok(s.devs.has("a1"), "с проводами автомат не снять")
	for t in ["a1.OUT", "a1.IN", "a1.IN"]:
		await _point(t)
		await lmb(true, MOUSE_BUTTON_RIGHT)
		await lmb(false, MOUSE_BUTTON_RIGHT)
	var at: Vector2 = m.focus_ui.scr(w.views.a1.position + Vector3(0, .012, .05))
	await _over("a1")
	await key(KEY_X)
	ok(not s.devs.has("a1"), "сгоревший автомат снят клавишей X")
	await _button(m.focus_ui, "Поставить")
	for i in 5:
		if Parts.item(m.focus_ui._rail()[posmod(m.focus_ui.put_i, m.focus_ui._rail().size())]).a.In == 16: break
		await lmb(true, MOUSE_BUTTON_WHEEL_DOWN)
		await lmb(false, MOUSE_BUTTON_WHEEL_DOWN)
	await click(at)
	var n: Array = s.devs.values().filter(func(d): return d.item == "c16")
	ok(n.size() == 1 and n[0].slot == 5, "новый автомат на рейке")
	if n.is_empty(): return
	var a: String = n[0].id
	await key(KEY_1)
	for q in [["u1.OL", a + ".IN"], [a + ".IN", "a2.IN"]]:
		await tap(q[0])
		await tap(q[1], true)
	await tap("@c0.a.0")
	await tap(a + ".OUT", true)
	await _dev(a)
	ok(s.devs[a].on, "рычаг включён мышью")
	await key(KEY_ESCAPE)
	await open_host("f")
	await _button(m.focus_ui, "Плакат")
	await _dev("f")
	await key(KEY_ESCAPE)
	await wait(5)
	var r := w.result()
	ok(r.score == 100, "день 1 руками: %d %s %s" % [r.score, r.goals.filter(func(g): return not g.ok), s.log])
	# выйти и вернуться: стена ждёт, а чужая стена под тем же ключом не подсовывается
	m.go("corridor", "", {}, true)
	await idle()
	ok(Game.sites.has("lab:1"), "начатая стена сохранилась")
	Game.sites = {"key": "lab:1", "data": Jobs.build({"title": "", "pre": Jobs.panel()}).to_dict()}      # так хранила 1.1
	Game.save()
	Game.load_player(Game.player_id)
	ok(not Game.sites.has("lab:1"), "сохранение из 1.1 с чужой стеной вычищено")


func _point(id: String) -> void:
	for p in m.level.work.points():
		if p.id == id: await move(m.focus_ui.scr(p.pos))


## Навести мышь на корпус прибора, мимо клемм.
func _over(id: String) -> void:
	var v: DeviceView = m.level.work.views[id]
	await move(m.focus_ui.scr(v.position + Vector3(0, .0 if v.d.t != "feed" else .05, .04)))
	ok(m.focus_ui._dev_under() == id, "под мышью %s, а не %s" % [id, m.focus_ui._dev_under()])


func _dev(id: String) -> void:
	await _over(id)
	await lmb(true)
	await lmb(false)


## Разнести полстены: замечание сразу, на сдаче минус, у клиента вычет.
func wreck() -> void:
	await lab(4)
	var w := m.level.work
	w.gear = true
	w.vac = true
	await key(KEY_4)
	for i in 7: await drag([Vector2(1.4 + i * .3, 2.4), Vector2(1.4 + i * .3, .5)], 1.6)
	ok(w.site.log.any(func(l): return l.code == "waste"), "лишние штробы замечены сразу: %d, запас %d, %s" % [w.site.waste(w._before), w._spare, w.site.log])
	for i in 9: await drag([Vector2(1.2, 2.3 - i * .2), Vector2(3.8, 2.3 - i * .2)], 1.6)
	ok(w.site.log.any(func(l): return l.code == "wreck"), "и скандал: %d %s" % [w.site.waste(w._before), w.site.log])
	ok(w.result(true).score < 20, "за разгром балл низкий: %d" % w.result(true).score)
	await lab(3)
	await day3_quiet()


## Обычная работа третьего дня замечаний не собирает.
func day3_quiet() -> void:
	var w := m.level.work
	Robot.run(w.site, Jobs.practice(3).sol)
	w._judge()
	ok(w.result(true).score == 100, "честная работа без замечаний: %s" % [w.site.log])


## Бег: быстрее шага, тратит силы, смазывает кадр. Вахтёр ворчит, на льду падают, зеркало показывает игрока.
func run() -> void:
	var hold := func(k: int, on: bool):
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.pressed = on
		Input.parse_input_event(e)
	Game.food = 80
	m.go("corridor", "", {}, true)
	await idle()
	var pl: Player = m.level.player
	for n in m.level.npcs.duplicate(): m.level.gone(n)
	var g := m.level.spawn("gu", Vector2(5, 2.8))
	g.set_physics_process(false)
	g.set_process(false)
	pl.position = Vector3(1.5, 0, 2.2)
	pl.face(-PI / 2)
	hold.call(KEY_W, true)
	await wait(40)
	var walk := pl.velocity.length()
	ok(not pl.running and m.post.get_shader_parameter("rush") == 0.0, "шагом кадр не мажется")
	hold.call(KEY_SHIFT, true)
	await wait(60)
	var fast := pl.velocity.length()
	ok(fast > walk * 1.7, "бег быстрее шага: %.1f и %.1f" % [walk, fast])
	ok(m.post.get_shader_parameter("rush") > .02 and pl.stamina < 1, "при беге смаз и трата сил %.2f" % pl.stamina)
	ok(m.level._told > 0, "вахтёр сделал замечание")
	Settings.blur = false
	await wait(90)
	ok(m.post.get_shader_parameter("rush") == 0.0 and pl.running, "смаз выключается в настройках")
	Settings.blur = true
	pl.position.x = 1.5
	for i in 500:
		await wait(1)
		if pl.position.x > 17: pl.position.x = 1.5
		if pl.tired: break
	ok(pl.tired and not pl.running, "силы кончаются")
	hold.call(KEY_SHIFT, false)
	hold.call(KEY_W, false)
	await wait(200)
	ok(not pl.tired, "отдышался")
	m.go("street", "", {}, true)
	await idle()
	pl = m.level.player
	pl.position = Vector3(4.8, 0, 6.5)
	pl.face(0)
	hold.call(KEY_W, true)
	hold.call(KEY_SHIFT, true)
	await wait(50)
	ok(m.level._slip > 0 and pl.tired, "на льду поскользнулся")
	hold.call(KEY_SHIFT, false)
	hold.call(KEY_W, false)
	m.go("dorm", "", {}, true)
	await idle()
	pl = m.level.player
	pl.position = Vector3(2.6, 0, 2.6)
	pl.face(PI)
	await wait(5)
	var mi: Mirror = m.level.find_children("*", "Mirror", true, false)[0]
	ok(mi.on and pl.twin != null, "зеркало работает рядом")
	pl.face(0)
	await wait(3)
	ok(not mi.on, "спиной к зеркалу вторая камера выключена")


## Батарея второго дня: снять нельзя, из старого сохранения возвращается. Выключатель щёлкает со стены и кнопкой.
func bat() -> void:
	await lab(2)
	var w := m.level.work
	aim(Vector2(.5, 1.3))
	await wait(8)
	ok(w.hover == "f", "прицел на батарее")
	await key(KEY_X)
	ok(w.site.devs.has("f"), "батарею задания снять нельзя")
	w.pick("cable")
	await key(KEY_M)
	ok(w.duct, "кабель второго дня идёт поверх стены")
	w.site.devs.erase("f")
	Robot.step(w.site, "dev s sw1 1.4 1.1")
	for x in range(60, 90): w.site.wall.set_depth(Vector2i(x, 60), .05)
	w.site.note("waste", "старое")
	Game.flags.erase("mended")
	m.go("corridor", "", {}, true)
	await idle()
	Game.save()
	Game.load_player(Game.player_id)
	ok(not Game.sites.get("lab:2", {"devs": {"f": 0}}).devs.has("f"), "сохранение без батареи, как у игрока")
	m.go("lab", "work", {}, true)
	await idle()
	await clear()
	m.level.open_work()
	await wait(3)
	w = m.level.work
	ok(w.site.devs.has("f"), "батарея вернулась")
	ok(w.site.log.is_empty() and w.site.wall.depth[60 * w.site.wall.nx + 70] == 0.0 and w.site.devs.has("s"), "лишние дыры заделаны, выключатель на месте")
	ok(w.site.wall.at(w.site.wall.cell(w.site.devs.s.pos)) > 0, "отверстие под выключателем цело")
	Robot.step(w.site, "dev l lamp12 2.4 1.7")
	for q in [["f", "s"], ["s", "l"]]: ok(w.lay("shvvp", q[0], q[1]) == "", "кабель лёг без штробы: " + q[1])
	w.site.devs.f.burnt = true
	w.remove("f")
	ok(not w.site.devs.f.burnt, "сгоревшую батарею меняют на новую")
	m.level.autosolve()
	await idle()
	w = m.level.work
	ok(w.result().score > 90, "задание проходится: %d" % w.result().score)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var s: Dictionary = w.site.devs.s
	var was: bool = s.on
	w.pick("hand")
	aim(s.pos)
	await wait(8)
	await lmb(true)
	await lmb(false)
	ok(s.on != was, "клик руками щёлкает выключателем со стены")
	await open_host(w.site.host("s"))
	await wait(3)
	var b: Button = m.focus_ui.buttons.lever1
	ok(("Выключить" in b.text) == bool(s.on), "кнопка показывает состояние: " + b.text)
	await click(b.get_global_rect().get_center())
	ok(s.on == was, "кнопка в крупном плане переключает")


## Каждый заказ с перебитым кабелем: кабель вынимает игрок клавишей X, а не команда робота.
func pull() -> void:
	Game.day = 14
	Game.stage = 9
	Game.rep = 60
	var list := Jobs.orders()
	var n := 0
	for id in list:
		var sol: Array = list[id].get("sol", [])
		if not sol.any(func(x): return x.begins_with("off ")): continue
		n += 1
		var o := Game.make_order(id, "ermek")
		o.state = "accepted"
		Game.sites = {}
		m.go("client", "", {"order": o}, true)
		await idle()
		await clear()
		m.level.open_work()
		await wait(3)
		var w := m.level.work
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		w.pick("hand")
		var keep := w.feed().on as bool
		for op in sol:
			if not op.begins_with("off "):
				ok(Robot.step(w.site, op) == "", id + ": " + op)
				continue
			var cid: String = op.get_slice(" ", 1)
			var c: Dictionary = w.site.cabs[cid]
			w.feed().on = false
			w.site.solve()
			w.refresh()
			w.site.checked["x"] = true
			if n % 2:
				aim(w.site.wall.center(c.path[c.path.size() / 2]))
				await wait(8)
				ok(w.hover_cab == cid, "%s: обрыв виден со стены, %s %s" % [id, w.hover, w.tip])
				await key(KEY_X)
			else:
				await open_host(c.b)
				await wait(3)
				await _point("@%s.b.0" % cid)
				await key(KEY_X)
				await key(KEY_ESCAPE)
				await wait(3)
			ok(not w.site.cabs.has(cid), id + ": перебитый кабель вынут")
			w.feed().on = keep
		w.after_change()
		var r := w.result(true)
		ok(r.score == 100, "%s сдаётся: %d %s %s" % [id, r.score, r.goals.filter(func(g): return not g.ok), w.site.log])
	ok(n >= 6, "заказов с обрывом: %d" % n)
	# целый кабель: подключённый не вынуть, отключённый возвращается в сумку вместе с каналом
	var w := m.level.work
	var s := w.site
	var cid := ""
	for c in s.cabs.values():
		if c.mode == "duct" and not Parts.item(c.item).get("utp", 0): cid = c.id
	var c: Dictionary = s.cabs[cid]
	w.pull(cid)
	ok(s.cabs.has(cid), "целый подключённый кабель остаётся")
	for k in s.wired(cid): s.disconnect_wire(k)
	var had := Game.have(c.item)
	var had2 := Game.have("duct")
	w.pull(cid)
	ok(not s.cabs.has(cid) and is_equal_approx(Game.have(c.item), had + c.len) and Game.have("duct") > had2, "целый кабель вернулся в сумку")
	# под напряжением бьёт и кабель остаётся
	var live := ""
	w.feed().on = true
	s.solve()
	for q in s.cabs.values():
		if s.wired(q.id).any(func(k): return absf(s.volt(k)) > 50): live = q.id
	s.cabs[live].broken = true
	var sh := w.shocks
	w.pull(live)
	ok(s.cabs.has(live) and w.shocks > sh, "под напряжением кабель бьёт, а не вынимается")
	# первый день: перебитый казённый кабель меняют, а не теряют
	await lab(1)
	w = m.level.work
	w.feed().on = false
	w.site.solve()
	w.site.cabs.c0.broken = true
	w.pull("c0")
	ok(w.site.cabs.has("c0") and not w.site.cabs.c0.broken, "казённый кабель заменён")
	# сгоревший прибор на стене: новый на том же месте получает старый кабель, старый кабель покупать не надо
	for q in [["f_lamp2", "l", "lampw"], ["f_cam2", "k", "camout"], ["f_door1", "ps", "ppsu"], ["f_door2", "z", "lockm"], ["f_shop2", "l", "lampw"]]:
		var o := Game.make_order(q[0], "ermek")
		o.state = "accepted"
		Game.sites = {}
		m.go("client", "", {"order": o}, true)
		await idle()
		await clear()
		m.level.open_work()
		await wait(3)
		w = m.level.work
		s = w.site
		w.feed().on = false
		s.solve()
		s.checked["x"] = true
		var ends := s.ends_at(q[1]).size() if s.devs[q[1]].parent == "" else 0      # у камеры на коробке кабель остаётся в коробке
		var pos: Vector2 = s.devs[q[1]].pos
		for k in s.conns.duplicate():
			for t in [k.a, k.b]:
				if t.begins_with(q[1] + "."): s.disconnect_wire(t)
		for e in s.ends_at(q[1]): s.cabs[e.cab].ends[e.end] = {}
		w.remove(q[1])
		ok(not s.devs.has(q[1]) and s.loose_ends().size() == ends, "%s: сгоревшее снято, концы торчат: %d" % [q[0], ends])
		aim(pos)
		await wait(4)
		Game.give(q[2], 1)
		if q[2] == "lampw":
			ok(w.place(q[2], Vector2(pos.x, pos.y - .5)) == "" and s.loose_ends().size() == ends, "далеко от кабеля не дотянулся")
			w.remove(s.devs.keys()[-1])
		ok(w.place(q[2], pos + Vector2(.04, 0)) == "", q[0] + ": новый стоит")
		ok(s.ends_at(s.devs.keys()[-1]).size() == maxi(ends, 1) and s.loose_ends().is_empty(), "%s: старый кабель у нового прибора" % q[0])
		await open_host(s.devs.keys()[-1])
		await wait(3)
		ok(w.points().any(func(p): return p.has("cab")), q[0] + ": жилы видно вблизи")
		await key(KEY_ESCAPE)


## Замена провода так, как её делает игрок: R по обрыву, потом жилы на прежние места по памяти.
func swap() -> void:
	Game.day = 14
	Game.stage = 9
	Game.rep = 60
	var list := Jobs.orders()
	for id in list:
		var sol: Array = list[id].get("sol", [])
		if not sol.any(func(x): return x.begins_with("off ")): continue
		var o := Game.make_order(id, "ermek")
		o.state = "accepted"
		Game.sites = {}
		Game.inv = {}
		var need := Jobs.needs(o)
		if need.is_empty(): need = Diag.bag(Jobs.build(list[id]), Diag.broken(Jobs.build(list[id])))
		for q in need: Game.give(q, need[q])
		m.go("client", "", {"order": o}, true)
		await idle()
		await clear()
		m.level.open_work()
		await wait(3)
		var w := m.level.work
		var s := w.site
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		w.pick("hand")
		for q in s.cabs.values().filter(func(c): return c.broken):
			if w.feed().on: w.press(w.feed().id)
			s.checked["x"] = true
			aim(s.wall.center(q.path[q.path.size() / 2]))
			await wait(8)
			ok(w.tip.contains("R  заменить") and w.guide().size() >= 3, id + ": подсказка и шаги: " + w.tip)
			var said := []
			var hear := func(t, _k): said.append(t)
			Game.toast.connect(hear)
			await key(KEY_R)
			Game.toast.disconnect(hear)
			ok(w.fix != "" and not s.cabs[w.fix].broken, id + ": старый вынут, новый лежит: %s" % [said])
			var c: Dictionary = s.cabs[w.fix]
			for k in c.was.keys():
				var to := s.was_at(c.id, k)
				ok(to != "", "%s: место жилы %s помнится" % [id, k])
				if k.length() == 1:
					ok(s.plug_utp(c.id, k, to, range(8)) == "", "штекер")
				else:
					var e := w.wire("@%s.%s" % [c.id, k], to, true, "puv_l")
					ok(e == "", "%s: %s %s" % [id, k, e])
			w.after_change()
			ok(not s.cabs.values().any(func(x): return x.id == c.id and x.broken) and w._left(c.id).is_empty(), id + ": все жилы на местах")
		for op in sol:                                   # остальной ремонт: сгоревшие приборы
			if op.get_slice(" ", 0) in ["set", "ip"] and s.devs.has(op.get_slice(" ", 1)): Robot.step(s, op)
		w.feed().on = true
		w.after_change()
		w.guide()
		ok(w.fix == "", id + ": карточка замены закрылась")
		if not s.devs.values().any(func(d): return d.burnt):
			var r := w.result(true)
			ok(r.score == 100 or r.goals.all(func(g): return g.ok or g.t.contains("ping")), "%s: %d %s %s" % [id, r.score, r.goals.filter(func(g): return not g.ok), s.log])
	# маска и пылесос на экране сразу
	var w := m.level.work
	for t in [["gear", 0], ["vac", 1]]:
		for v in [true, false]:
			w.set(t[0], v)
			await wait(2)
			var l: Label = m.hud.worn.get_child(t[1]).find_children("*", "Label", true, false)[0]
			ok(l.text.contains("НАДЕТЫ" if t[1] == 0 else "ВКЛЮЧЁН") == v, "табличка меняется сразу: " + l.text)
	# вилка: далеко от розетки прибор не работает и говорит почему
	var s := Jobs.build({"title": "", "pre": Jobs.panel() + Jobs.live(1.6, 1.8) + ["dev sw swpoe 1.6 2.2", "dev k swpoe 3.7 0.5"]})
	ok(s.powered(s.devs.sw) and s.plug_of(s.devs.sw) == "s0", "коммутатор воткнут в розетку")
	ok(not s.powered(s.devs.k) and s.power_text(s.devs.k).contains("болтается"), "далеко: вилка болтается")
	s.devs.f.on = false
	s.solve()
	ok(not s.powered(s.devs.sw) and s.power_text(s.devs.sw).contains("без тока"), "ввод выключен: PoE не живёт от воздуха")


## Снимок для глаз: только если рядом лежит папка /tmp/shot17.
func snap(n: String) -> void:
	if not DirAccess.dir_exists_absolute("/tmp/shot17"): return
	RenderingServer.render_loop_enabled = true
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/shot17/%s.png" % n)
	RenderingServer.render_loop_enabled = false


## Мел, уровень и щиток в нишу: всё мышью.
func tools() -> void:
	await lab(7)
	var w := m.level.work
	await key(KEY_G)
	await key(KEY_V)
	await key(KEY_3)
	aim(Vector2(1.12, 1.48))
	await wait(6)
	await lmb(true)
	await lmb(false)
	ok(w.site.level.distance_to(Vector2(1.1, 1.5)) < .01, "уровень встал по метке: %s" % w.site.level)
	await key(KEY_MINUS)
	ok(w.tool == "chalk", "мел в руке")
	aim(Vector2(1.7, 1.52))
	await wait(5)
	await lmb(true)
	aim(Vector2(2.2, 1.53))
	await wait(5)
	await lmb(false)
	ok(w.site.chalk.size() == 1 and w.site.chalk[0].k == "line" and absf(w.site.chalk[0].a.y - 1.5) < .01, "линия мелом по уровню: %s" % [w.site.chalk])
	aim(Vector2(2.6, 1.0))
	await wait(5)
	await lmb(true)
	await lmb(false)
	ok(w.site.chalk.size() == 2 and w.site.chalk[1].k == "x", "крестик мелом")
	await lmb(true, MOUSE_BUTTON_RIGHT)
	await lmb(false, MOUSE_BUTTON_RIGHT)
	ok(w.site.chalk.size() == 1, "крестик стёрт")
	await key(KEY_9)
	for i in 9:
		if w.chosen("mount") == "box12in": break
		w.scroll(1)
	aim(Vector2(1.13, 1.47))
	await wait(6)
	await lmb(true)
	await lmb(false)
	ok(w.site.chalk.size() == 2 and w.site.chalk[1].get("niche", false), "ниша обведена мелом")
	await snap("niche")
	await key(KEY_6)
	var b: Dictionary = w.site.chalk[1]
	var s: Vector2 = b.s / 2
	await drag([b.p + Vector2(-s.x - .02, 0), b.p + Vector2(-s.x - .02, s.y + .03), b.p + Vector2(s.x + .03, s.y + .02), b.p + Vector2(s.x + .02, -s.y - .03), b.p + Vector2(-s.x - .03, -s.y - .02), b.p + Vector2(-s.x - .02, .03)], .45)
	await snap("rail")
	ok(w.site.wall.flag.count(2) == 48 or w.site.wall.flag.count(2) == 46, "контур по мелу замкнут, лишнего нет: %d" % w.site.wall.flag.count(2))
	await key(KEY_7)
	var pts := []
	for y in 5:
		for x in ([-1, 1] if y % 2 == 0 else [1, -1]): pts.append(b.p + Vector2(x * .1, -.1 + y * .05))
	await drag(pts, .14)
	await key(KEY_9)
	aim(b.p + Vector2(.08, -.06))
	await wait(6)
	await snap("fit")
	await lmb(true)
	await lmb(false)
	var pan := w.site.devs.values().filter(func(d): return d.t == "panel12")
	ok(pan.size() == 1 and w.site.wall.ragged == 0, "щиток сел в нишу: %s %s" % [w.tip, w.site.wall.ragged])
	ok(Jobs.marks_left(w.site, w.job).is_empty() and Game.flags.get("awards", {}).has("ruler"), "по метке и по уровню")
	ok(w.site.log.is_empty(), "замечаний нет: %s" % [w.site.log])
	var d := Site.from_dict(bytes_to_var(var_to_bytes(w.site.to_dict())))
	ok(d.chalk.size() == 2 and d.level == w.site.level, "мел и уровень сохраняются")
	# день 10: адрес, ping, и цель закрывается сразу
	await lab(10)
	w = m.level.work
	Robot.run(w.site, w.job.sol.filter(func(o): return not o.begins_with("ip ")))
	w.after_change()
	await wait(40)
	ok(_goal("Ping").begins_with("○"), "до адреса ping не засчитан")
	w.site.devs.c.st.merge({"ip": "192.168.1.77", "mask": "255.255.255.0", "gw": "192.168.1.1"}, true)
	w.after_change()
	await wait(40)
	ok(_goal("Ping").begins_with("●"), "адрес верный, ping засчитан сразу: " + _goal("Ping"))
	# прозвонка и метки
	await lab(6)
	w = m.level.work
	w.after_change()
	Robot.run(w.site, w.job.sol.filter(func(o): return not o.begins_with("ring") and not o.begins_with("end c3") and not o.begins_with("con @")))
	w.after_change()
	for e in ["a", "b"]:
		w.focus(w.site.cabs.c3[e])
		await wait(40)
		m.focus_ui.set_mode("ring")
		await _point("@c3.%s.4" % e)
		await lmb(true)
		await lmb(false)
		await snap("ring_" + e)
		if e == "b": ok(m.focus_ui.said.begins_with("ПИЩИТ"), "прозвонка пищит: " + m.focus_ui.said)
		m.focus_ui.set_mode("tag")
		await _point("@c3.%s.1" % e)
		await lmb(true)
		await lmb(false)
		await snap("tag_" + e)
		w.unfocus()
		await wait(5)
	ok(w.site.cabs.c3.get("tested", false) and w.site.tagged("c3"), "кабель прозвонен и подписан")
	w.site.cabs.c3.broken = true
	w.site.solve()
	w.site.ring("@c3.a.2")
	ok(w.site.ring("@c3.b.2").get("cut", false), "обрыв слышно: тишина")
	await lab(9)
	w = m.level.work
	Robot.run(w.site, w.job.sol.filter(func(o): return not o.begins_with("ring") and not o.begins_with("tag")))
	w.site.cabs.u1.ends.b.order = [0, 1, 3, 2, 4, 5, 6, 7]
	w.after_change()
	w.focus(w.site.cabs.u1.b)
	await wait(40)
	m.focus_ui.set_mode("ring")
	await _point("@u1.b.0")
	await lmb(true)
	await lmb(false)
	ok(m.focus_ui.lamps == [0, 1, 3, 2, 4, 5, 6, 7] and not w.site.cabs.u1.tested, "LAN-тестер видит перепутанные жилы: %s" % [m.focus_ui.lamps])
	await snap("lan")
	w.unfocus()


func _goal(t: String) -> String:
	for l in m.hud.goals_box.get_children():
		if l is Label and l.text.contains(t): return l.text
	return ""


## Помощь видит то, что студент уже повесил, даже если не там и не в тот порт.
func help() -> void:
	await lab(4)
	var w := m.level.work
	Robot.run(w.site, ["dev x1 jbox 2.0 2.2", "dev x2 lampw 3.3 1.7", "cab y1 vvg15 p x1", "end y1 b x1.B1 x1.A1 x1.D1"])
	w.after_change()
	w.show_me()
	var dm := w.demo
	await wait(30)
	ok(dm.map.get("j", "") == "x1" and dm.map.get("l", "") == "x2" and dm.cabs.has("c1"), "висящее узнано: %s %s" % [dm.map, dm.cabs])
	ok(dm.letters.j.A == "B" and dm.letters.j.B == "A", "группы клемм подстроились: %s" % [dm.letters])
	await snap("help")
	var kinds := []
	var last := -1
	var same := 0
	while dm.step().get("kind", "end") != "end" and same < 3:
		same = same + 1 if dm.i == last else 0
		last = dm.i
		var s := dm.step()
		kinds.append(s.kind + ":" + str(s.get("id", s.get("cab", ""))))
		ok(dm.reason() != "", "есть объяснение: " + s.text)
		if s.kind == "hole": await snap("hole")
		if s.kind == "cab": await snap("cab")
		if s.kind == "wire" and dm.i % 4 == 0: await snap("wire")
		if s.kind == "marks":
			w.site.devs.x2.pos = Vector2(3.0, 2.1)
			w.refresh()
		else: _repeat(w, s)
		w.after_change()
		dm._tick = 0
		await wait(2)
	ok(not kinds.has("dev:j") and not kinds.has("dev:l") and not kinds.has("cab:c1"), "второй раз ставить не просят: %s" % [kinds])
	ok(kinds.any(func(k): return k.begins_with("marks")), "про лампу мимо метки сказано")
	ok(w.result().done, "за показом работа сделана: %s" % [w.result().goals.filter(func(g): return not g.ok)])
	await clear()
	w.unfocus() if w.focus_host else null
	# сумка
	Game.flags["bag"] = true
	Game.flags["gear"] = ["kit"]
	People._give_back(m)
	await wait(3)
	ok(not Game.flags.bag and Game.has_tool("t_crown") and Game.flags.awards.has("bag"), "сумка вернулась Амперычу, свой набор работает")
	await clear()
	m.open(AwardsUI.new())
	await wait(3)
	await snap("awards")
	await clear()
	m.open(TaskUI.new())
	await wait(3)
	await snap("task")
	await clear()
	# двор
	Game.day = 12
	for k in ["o_yard", "f_cam2"]:
		var o := Game.make_order(k, "alla")
		o.state = "accepted"
		Game.orders.append(o)
		m.go("client", "", {"order": o}, true)
		await idle()
		await clear()
		w = m.level.work
		Robot.run(w.site, w.job.sol)
		w.after_change()
		w.site.level = Vector2(3.0, 1.5)
		aim(Vector2(2.6, 1.6))
		m.level.player.position.z = 3.2
		m.level.player.frozen = false
		await wait(30)
		ok(w.result().done, k + ": принимается")
		await snap(k)
	await lab(12)
	aim(Vector2(3.0, 1.9))
	m.level.player.position.z = 2.0
	await wait(20)
	await snap("day12")
