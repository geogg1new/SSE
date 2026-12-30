class_name PhoneUI
extends Screen
## Телефон: LOX с объявлениями, перепиской и отзывами. Открывается и закрывается на L.

var tab := "in"
var body: VBoxContainer
var tabs: HBoxContainer
var cur := {}                # открытая переписка


func build() -> void:
	key = KEY_L
	var bg := ColorRect.new()
	bg.color = Color(UI.INK, .6)
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(bg)
	var p := UI.panel(Color("#1a1030"), Color("#0a0616"), 16)
	p.set_anchors_and_offsets_preset(PRESET_CENTER)
	p.offset_left = -290
	p.offset_right = 290
	p.offset_top = -345
	p.offset_bottom = 345
	add_child(p)
	var v := VBoxContainer.new()
	p.add_child(v)
	var h := row(v)
	txt(h, "LOX", 34, Color("#c8f03a"), true)
	txt(h, "%s, репутация %d" % [Game.rank(), Game.rep], 16, UI.MUTED).size_flags_vertical = SIZE_SHRINK_CENTER
	btn(h, "L", close, false, 16, false).custom_minimum_size.x = 46
	tabs = row(v, 6)
	body = scroll(v, 8)
	show_tab("in")


func show_tab(t: String) -> void:
	tab = t
	cur = {}
	wipe(tabs)
	for x in [["in", "Сообщения"], ["ad", "Объявление"], ["bz", "Барахолка"], ["rev", "Отзывы"]]:
		btn(tabs, x[1], func(): show_tab(x[0]), x[0] == t, 15)
	wipe(body)
	match t:
		"in": _inbox()
		"ad": _ads()
		"bz": _bazaar()
		"rev": _reviews()


func _inbox() -> void:
	if Game.orders.is_empty():
		txt(body, "Пусто. " + ("Сначала выложи объявление." if Game.ad < 0 else "Клиенты думают. Обычно вечером, обычно капслоком."), 19, UI.MUTED)
		if Game.ad < 0: btn(body, "Выложить объявление", func(): show_tab("ad"), true)
	for o in Game.orders:
		if o.state == "scam":
			_scam(o)
			continue
		var c := Game.client(o.client)
		var b := btn(body, "%s\n%s\n%s" % [c.name, o.title, {"new": "Новое сообщение", "talk": "Вы переписываетесь", "accepted": "ПРИНЯТ. Маршрутка на улице"}[o.state]], func(): chat(o), o.state == "new", 17)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT


func _scam(o: Dictionary) -> void:
	var p := UI.panel(Color("#4a2430"), Color("#8a3a4a"), 10)
	body.add_child(p)
	var v := VBoxContainer.new()
	p.add_child(v)
	txt(v, "Отдел кадров", 18, UI.WHITE, true)
	txt(v, o.title + " Нужна предоплата за «форму», 1500 тг.", 17)
	var h := row(v, 6)
	btn(h, "Оплатить 1500", func(): _pay_scam(o), false, 15)
	btn(h, "В бан", func():
		Game.orders.erase(o)
		Game.save()
		Sfx.play("pop")
		show_tab("in"), true, 15)


func _pay_scam(o: Dictionary) -> void:
	var paid := Game.money >= 1500
	if paid: Game.money -= 1500
	Game.orders.erase(o)
	Game.save()
	show_tab("in")
	main.card("Вас добавили в чёрный список" if paid else "Не вышло: нет денег", "Отправитель удалил аккаунт, чат и, кажется, совесть. Никогда не плати за работу вперёд." if paid else "Бедность спасла тебя от мошенника. Цени.")


func _bazaar() -> void:
	txt(body, "Почти новое. Почти не краденое. У тебя %d тг." % Game.money, 16, UI.MUTED)
	for id in Game.GEAR:
		var g: Dictionary = Game.GEAR[id]
		var p := UI.panel(Color("#2a1650"), Color("#4a2a80"), 10)
		body.add_child(p)
		var v := VBoxContainer.new()
		p.add_child(v)
		txt(v, g.n, 19, UI.WHITE, true)
		txt(v, g.d, 16, UI.MUTED)
		if Game.own(id): txt(v, "Куплено", 17, UI.GOOD)
		else: btn(v, "Купить за %d тг" % g.p, func():
			if not Game.buy_gear(id):
				Game.toast.emit("Не хватает %d тг" % (g.p - Game.money), "bad")
				return
			Sfx.play("cash")
			show_tab("bz"), false, 16)


func _ads() -> void:
	txt(body, "Одно объявление висит, пока не сменишь.", 16, UI.MUTED)
	for i in Game.lox.ads.size():
		var a: Dictionary = Game.lox.ads[i]
		var b := btn(body, "%s%s\n%s" % ["✓ " if i == Game.ad else "", a.title, a.text], func():
			if Game.rep < a.rep:
				Game.toast.emit("Нужна репутация %d" % a.rep, "bad")
				return
			Game.post_ad(i)
			Sfx.play("pop")
			Game.toast.emit("Объявление висит. Жди сообщений", "good")
			show_tab("in"), i == Game.ad, 17)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT


func _reviews() -> void:
	var l := DB.get_orders(Game.player_id)
	if l.is_empty(): txt(body, "Отзывов нет. Есть надежда.", 19, UI.MUTED)
	for r in l:
		var p := UI.panel(Color("#2a1650"), Color("#4a2a80"), 10)
		body.add_child(p)
		var v := VBoxContainer.new()
		p.add_child(v)
		txt(v, "★".repeat(r.stars) + "☆".repeat(5 - r.stars) + "   %d тг" % r.pay, 20, Color("#ffd23a"))
		txt(v, r.client + ". " + r.job, 16, UI.MUTED)
		txt(v, "«%s»" % r.review, 18)


# --- Переписка ---

func _bubble(t: String, me := false) -> void:
	var h := row(body, 0)
	var gap := Control.new()
	gap.custom_minimum_size.x = 70
	var p := UI.panel(Color("#2f5bd8") if me else Color("#2a1650"), Color.TRANSPARENT, 10)
	p.size_flags_horizontal = SIZE_EXPAND_FILL
	if me: h.add_child(gap)
	h.add_child(p)
	if not me: h.add_child(gap)
	p.add_child(UI.label(t, 17))


func chat(o: Dictionary) -> void:
	cur = o
	var c := Game.client(o.client)
	if o.state == "new":
		o.state = "talk"
		o.chat = [[0, c.say.hi], [0, o.sym]]
		o.left = clampi(1 + int(c.silly) + int(Game.lox.ads[maxi(Game.ad, 0)].silly) - int(Game.own("glasses")), 0, 3)
		if Jobs.orders()[o.job].has("diag"):
			o.diag = "ask"
			o.patience = int(c.ask)
			o.asked_q = []
			o.bag = {}
		o.ask = {}
	wipe(tabs)
	btn(tabs, "Назад", func(): show_tab("in"), false, 15)
	txt(tabs, c.name, 18, UI.WHITE, true)
	wipe(body)
	var h := row(body)
	var pt := Portrait.new()
	h.add_child(pt)
	pt.show_who(c.face, 110)
	txt(h, "%s\n%s" % [c.type, c.about], 15, UI.MUTED)
	for m in o.chat: _bubble(m[1], m[0] == 1)
	if o.state == "accepted":
		_need(o)
		if not o.get("moved", false): btn(body, "Перенести на день (плата -5%)", func():
			Game.move_order(o)
			o.chat += [[1, "Не успеваю сделать хорошо. Перенесём на день? Скину пять процентов."], [0, c.moved]]
			Game.save()
			chat(o), false, 15)
		btn(body, "Отказаться от заказа (репутация -4%s)" % (", вернуть %d тг за детали" % int(o.quote) if o.get("quote", 0) else ""), func():
			Game.drop(o)
			show_tab("in"), false, 15)
	elif o.get("diag", "") == "ask": _clarify(o)
	elif o.get("diag", "") == "bag": _estimate(o)
	elif int(o.left) > 0:
		if not o.ask:
			var pool: Array = c.qs + Game.lox.general
			var used: Array = o.get("used", [])
			pool = pool.filter(func(q): return not q.q in used)
			o.ask = pool.pick_random()
			o.used = used + [o.ask.q]
			o.chat.append([0, o.ask.q])
			_bubble(o.ask.q)
		var a := [["good", o.ask.good], ["rude", o.ask.rude], ["bad", o.ask.bad]]
		a.shuffle()
		for x in a: btn(body, x[1], func(): _answer(o, x[0]), false, 16).alignment = HORIZONTAL_ALIGNMENT_LEFT
	else:
		txt(body, "Клиент даёт %d тг" % o.price + (" и %d тг на детали вперёд" % int(o.quote) if o.get("quote", 0) else ""), 22, UI.GOOD, true)
		btn(body, "Принять заказ", func():
			o.state = "accepted"
			Game.money += int(o.get("quote", 0))
			o.chat.append([1, "Договорились, приеду."])
			Sfx.play("good")
			Game.save()
			chat(o), true, 18)
		if not o.get("bargain", false):
			btn(body, "Попросить на 15% больше", func(): _bargain(o), false, 16)
		btn(body, "Не моё, спасибо", func():
			Game.orders.erase(o)
			Game.save()
			show_tab("in"), false, 16)
	await get_tree().process_frame
	await get_tree().process_frame
	if is_inside_tree():
		var s: ScrollContainer = body.get_parent()
		s.scroll_vertical = int(s.get_v_scroll_bar().max_value)


# --- Диагноз по переписке ---

## Вопросов много, терпения мало. Ответы идут от настоящей поломки.
func _clarify(o: Dictionary) -> void:
	if int(o.patience) > 0:
		for q in Game.lox.clarify:
			if not q.id in o.asked_q: btn(body, q.q, func(): _ask(o, q), false, 15).alignment = HORIZONTAL_ALIGNMENT_LEFT
	elif not o.get("tired", false):
		o.tired = true
		o.chat.append([0, Game.client(o.client).say.tired])
		_bubble(o.chat.back()[1])
	btn(body, "Понял. Считаю смету (вопросов ещё вытерпит: %d)" % int(o.patience), func():
		o.diag = "bag"
		chat(o), true, 16)


func _ask(o: Dictionary, q: Dictionary) -> void:
	var c := Game.client(o.client)
	o.asked_q.append(q.id)
	o.patience = int(o.patience) - 1
	o.chat.append([1, q.q])
	var yes := Diag.truth(Jobs.build(Jobs.orders()[o.job]), q.id)
	o.chat.append([0, Game.lox.liar + " Ну, может, чуть-чуть сверлили." if q.id == "cable" and yes and c.lie else (q.yes if yes else q.no)])
	Sfx.play("blip")
	Game.save()
	chat(o)


## Студент сам решает, что сгорело: за это клиент заплатит вперёд, ровно столько и привезёшь.
func _estimate(o: Dictionary) -> void:
	var s := Jobs.build(Jobs.orders()[o.job])
	var picked: Array = o.get("picked", [])
	txt(body, "Диагноз ставишь ты. Отметь то, что вышло из строя:", 17, UI.WHITE, true)
	for i in Diag.parts(s):
		var on: bool = i in picked
		btn(body, "%s%s: %d тг" % ["✓ " if on else "", Parts.item(i).n, Diag.price(Diag.pack(s, i))], func():
			if on: picked.erase(i)
			else: picked.append(i)
			o.picked = picked
			Sfx.play("click")
			chat(o), on, 15).alignment = HORIZONTAL_ALIGNMENT_LEFT
	var bag := Diag.bag(s, picked)
	btn(body, "Назвать цену: детали %d, работа %d" % [Diag.price(bag), o.price], func():
		o.bag = bag
		o.quote = Diag.price(bag)
		o.diag = "done"
		var names := picked.map(func(i): return Parts.item(i).n)
		o.chat.append([1, "Мой диагноз: %s. Детали %d, работа %d, итого %d тг." % [", ".join(names) if names else "деталей не нужно, хватит настройки", o.quote, o.price, o.quote + int(o.price)]])
		Game.save()
		chat(o), true, 16)


static func key_of(o: Dictionary) -> String:
	return "order:%s:%s" % [o.job, o.client]


func _answer(o: Dictionary, kind: String) -> void:
	var c := Game.client(o.client)
	o.chat.append([1, o.ask[kind]])
	match kind:
		"good": o.chat.append([0, Game.lox.nod.pick_random()])
		"rude":
			o.chat.append([0, Game.lox.hurt.pick_random()])
			o.temper = int(o.temper) + 1
			o.price = int(o.price * .93 / 100) * 100
		"bad":
			o.chat.append([0, "Попробовал. " + o.ask.res])
			o.price = int(o.price * .85 / 100) * 100
			Game.rep = maxf(Game.rep - 2, 0)
	o.ask = {}
	o.left = int(o.left) - 1
	Sfx.play("blip")
	if int(o.temper) >= 2:
		Game.orders.erase(o)
		Game.toast.emit("%s: «%s»" % [c.name, c.say.kick], "bad")
		show_tab("in")
		return
	Game.save()
	chat(o)


func _bargain(o: Dictionary) -> void:
	var c := Game.client(o.client)
	o.bargain = true
	o.chat.append([1, "Материал подорожал. Давайте на 15% больше."])
	if randf() < .25 + Game.rep / 130.0 - (float(c.picky) - 1) * .3:
		o.price = int(o.price * 1.15 / 100) * 100
		o.chat.append([0, c.say.ok])
	else:
		o.chat.append([0, c.say.no])
	Game.save()
	chat(o)


func _need(o: Dictionary) -> void:
	var p := UI.panel(Color("#0f2a22"), UI.GOOD, 12)
	body.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	p.add_child(v)
	txt(v, "Что взять с собой", 20, UI.WHITE, true)
	var n: Dictionary = Jobs.needs(o)
	if n.is_empty(): txt(v, "По диагнозу деталей не нужно.", 16)
	if o.has("diag"): txt(v, "Это твой собственный диагноз. На месте всё вдвое дороже.", 15, UI.MUTED)
	for id in n:
		var it := Parts.item(id)
		var ok: bool = Game.have(id) >= n[id]
		txt(v, "%s %s: %s %s%s" % ["●" if ok else "○", it.n, ShopUI.num(n[id]), it.u, "" if ok else "  (есть %s)" % ShopUI.num(Game.have(id))], 16, UI.GOOD if ok else UI.WHITE)
	txt(v, "Инструмент: " + ("сумка Амперыча с собой." if Game.flags.get("bag", false) else "купи свой или попроси сумку у Амперыча в колледже."), 15, UI.MUTED)
	txt(v, "Плата %d тг. Терпения у клиента на %d ноч." % [o.price, int(o.nights) + 1], 15, UI.MUTED)
	btn(body, "Методичка по работе", func():
		var m := ManualUI.new()
		m.start = Jobs.orders()[o.job].manual
		main.open(m), false, 16)
