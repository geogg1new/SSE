class_name People
## Разговоры с людьми: кто, что и когда говорит. Слова лежат в data/*.json.

const TOOL_NAME := {"cable": "кабель", "t_crown": "коронка 68", "t_det": "детектор", "t_laser": "лазер", "t_chaser": "штроборез", "t_putty": "шпатель", "t_dmm": "мультиметр", "t_grind": "болгарка", "t_hammer": "перфоратор с лопаткой"}


static func talk(m: Main, n: Npc) -> void:
	var who := n.who
	if m.level.id == "client": return m.level.client_talk()
	if m.level.id == "hall": return m.level.client_talk()
	var t := Game.teacher()
	var ph := Game.phase()
	if who == t and ph == "practice" and m.level.id == "lab": return _brief(m)
	if who == t and ph in ["theory", "law"] and m.level.id == "class101": return m.level.start_lesson()
	if who == "se":
		m.talk("se", [_hi(who, n)], [["Покажите товар", func(): m.open(ShopUI.new())]] + _topics(m, n) + [["Я просто греюсь", null]])
		return
	var opts := _topics(m, n)
	if who == "te":
		opts.push_front(["Одолжите сумку с инструментом", func(): _loan(m)] if not Game.flags.get("bag", false) else ["Вернуть сумку с инструментом", func(): _give_back(m)])
	if who == "te" and Game.gate_open() and ph == "free" and m.level.id == "corridor":
		opts.push_front(["Помочь с турникетом" if not Game.flags.has("gate_seen") else "Вернуться к турникету", func(): _gate(m)])
	if who == "gu" and not "guard" in Game.cards(): opts.append(["Одолжите карту охраны", func(): _guard(m, n)])
	if who == "di" and ph != "free": opts.append(["Что нового?", func(): m.talk("di", [Game.talk.dima.get(str(Game.day), ["Гудит. Не спрашивай что."]).pick_random()])])
	opts.append(["Пойду", null])
	m.talk(who, [_hi(who, n)], opts)


static func _hi(who: String, n: Npc) -> String:
	var p: Dictionary = Game.people[who]
	var old := n.brain.recall(Game.day)
	if n.brain.memory.any(func(x): return x.get("told", false)) and n.brain.once("recall"): return old
	return p.warm if n.brain.opinion >= 6 else p.hi.pick_random()


## Темы открываются с отношением и не повторяются в один день.
static func _topics(m: Main, n: Npc) -> Array:
	var out := []
	var p: Dictionary = Game.people[n.who]
	for i in p.topics.size():
		var tp: Dictionary = p.topics[i]
		var k := "tp_%s_%d" % [n.who, i]
		if Game.flags.has(k) or n.brain.opinion < tp.get("need", -99) or out.size() >= 3: continue
		out.append([tp.q, func():
			Game.flags[k] = Game.day
			n.brain.like(tp.get("rel", 0))
			n.brain.needs.social = 1.0
			m.talk(n.who, tp.a, tp.get("opt", []).map(func(o): return [o[0], func():
				n.brain.like(o[2])
				m.talk(n.who, [o[1]])]))])
	return out


## Просьба Амперыча: турникет на вход. Не оценка, а помощь.
static func _gate(m: Main) -> void:
	if Game.flags.has("gate_seen"):
		m.go("hall", "")
		return
	m.talk("te", ["Турникет привезли. Третий год обещали. Одному мне его не поставить: спина помнит девяносто восьмой.",
		"Тумба, считыватель, контроллер, кнопка на вахту, пожарное реле. Потом через него весь колледж пойдёт. Поможешь? Не бесплатно."],
		[["Помогу", func(): m.go("hall", "")], ["Не сегодня", func(): m.talk("te", ["Не горит. Я тут каждый вечер, с коробкой разговариваю."])]])


static func _guard(m: Main, n: Npc) -> void:
	if n.brain.opinion < 1 and not Game.flags.get("gate", false):
		m.talk("gu", ["Карту охраны? Первому встречному? Поговори со мной сначала по-человечески."])
		return
	Game.give_card("guard")
	m.talk("gu", ["Держи. Открывает всё и держит дверь открытой, пока снова не приложишь. Забудешь закрыть, будем закрывать вместе. С объяснительной.", "Клавиша K, чтобы достать нужную карту."])


## Вернуть сумку. Если своего ещё нет, Амперыч скажет, чего не хватит, но решает студент.
static func _give_back(m: Main) -> void:
	var gone := Game.BAG.filter(func(t): return Game.unlocked(t) and Game.have(t) <= 0) if not Game.own("kit") else []
	var give := func():
		Game.flags["bag"] = false
		var n := m.npc_of("te")
		if n: n.brain.like(3)
		Game.award("bag")
		Game.save()
		Sfx.play("paper")
		m.talk("te", Game.loan.back if gone.is_empty() else [Game.loan.back[1]])
	if Game.flags.has("broke_dmm"):                    # сжёг его мультиметр прозвонкой под напряжением
		m.talk("te", [Game.loan.broke], Game.loan.broke_opt.map(func(o): return [o[0], func():
			var n := m.npc_of("te")
			if n: n.brain.like(o[2])
			if o[2] > 0: Game.flags.erase("broke_dmm")
			m.talk("te", [o[1]])]))
		return
	if gone.is_empty():
		give.call()
		return
	var names := ", ".join(gone.slice(0, 4).map(func(t): return Parts.item(t).n.to_lower())) + (" и ещё %d" % (gone.size() - 4) if gone.size() > 4 else "")
	m.talk("te", ["Вернёшь, и чем работать будешь? Своего у тебя ещё нет: %s." % names], [["Пусть пока у меня побудет", func(): m.talk("te", [Game.loan.have])], ["Всё равно возвращаю", give]])


static func _loan(m: Main) -> void:
	var l: Dictionary = Game.loan
	if Game.ad < 0 and not Game.orders.any(func(o): return o.state == "accepted"):
		m.talk("te", ["Сумку даю под дело. Выложи объявление на LOX (клавиша L) и приходи."])
		return
	m.talk("te", [l.hi], l.opt.map(func(o): return [o[0], func():
		var n := m.npc_of("te")
		if n: n.brain.like(o[2])
		if o[3]:
			Game.flags["bag"] = true
			Game.save()
			Game.toast.emit("Получена сумка. Внутри то, что уже проходили. Остальное Амперыч доложит по темам", "good")
		m.talk("te", [o[1]])]))


## Преподаватель в подвале даёт задание и открывает стену.
static func _brief(m: Main) -> void:
	var job := Jobs.practice(Game.day)
	var t := Game.teacher()
	var again: bool = m.level.work_open
	var say := [job.title + ". " + job.brief]
	if not again:
		say.append(Game.advice.get(str(Game.day), "Сначала выключи, потом проверь."))
		var fresh: Array = Game.new_tools().map(func(x): return TOOL_NAME[x])
		if fresh: say.append(Game.talk.new_tools % ", ".join(fresh))
	m.talk(t, say, [["Понял, работаю", func(): m.level.open_work()], ["Дайте методичку", func():
		m.level.open_work()
		var u := ManualUI.new()
		u.start = job.manual
		m.open(u)], ["Мне лень. Покажи, а я повторю (сразу -50%)", func():
		Game.help("lab:%d" % Game.day)
		m.level.open_work()
		if m.level.work_open and m.level.work.job.get("sol", []): m.level.work.show_me()]])


static func after_practice(score: float) -> String:
	var k: String = "high" if score >= 85 else ("mid" if score >= 55 else "low")
	return Game.talk.after_practice_by.get(Game.teacher(), Game.talk.after_practice)[k]
