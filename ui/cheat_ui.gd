class_name CheatUI
extends Screen
## Чит-панель F1: прыгнуть в день, получить деньги, посмотреть готовое решение.

func build() -> void:
	key = KEY_F1
	Game.cheat = true
	var v := frame("Чит-панель (для проверки)", Vector2(900, 560))
	var h := row(v)
	for d in 15:
		btn(h, str(d + 1), func(): _day(d + 1, 0), d + 1 == Game.day, 16)
	h = row(v)
	btn(h, "К лекции", func(): _day(Game.day, 0), false, 16)
	if "law" in Game.today().stages: btn(h, "Урок про закон", func(): _day(Game.day, Game.stage_of("law")), false, 16)
	btn(h, "Сразу к практике", func(): _day(Game.day, Game.stage_of("practice")), false, 16)
	btn(h, "Пары окончены", func(): _day(Game.day, 9), false, 16)
	h = row(v)
	btn(h, "+20 000 тг", func():
		Game.money += 20000
		Sfx.play("cash"), false, 16)
	btn(h, "+20 репутации", func(): Game.rep = minf(Game.rep + 20, 100), false, 16)
	btn(h, "Весь инструмент", func():
		for id in Parts.order:
			if Parts.item(id).get("tool", 0) and Game.have(id) < 1: Game.give(id, 1), false, 16)
	btn(h, "Наесться", func(): Game.food = 100, false, 16)
	var w := main.level.work if main.level else null
	if w and (main.level.work_open or main.level.bench_key != ""):
		h = row(v)
		btn(h, "Собрать эту работу за меня", func():
			close()
			main.level.autosolve(), true, 18)
	txt(v, "Заказ сразу на стену:", 18)
	var g := GridContainer.new()
	g.columns = 3
	g.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll(v).add_child(g)
	var o := Jobs.orders()
	for id in o:
		btn(g, o[id].title, func():
			for x in Game.orders.duplicate():
				if x.job == id: Game.orders.erase(x)
			var cl: String = "nyura" if not o[id].get("brick", 0) and id == "o_socket" else ["alla", "milana", "arnold", "stas", "valery", "timur"][o.keys().find(id) % 6]
			var q := Game.make_order(id, cl)
			q.state = "accepted"
			Game.orders.append(q)
			var clean := Jobs.build(o[id])
			q.bag = Diag.bag(clean, Diag.broken(clean))
			var n: Dictionary = Jobs.needs(q)
			for i in n: Game.give(i, n[i])
			close()
			main.go("client", "", {"order": q}), false, 15)


func _day(d: int, st: int) -> void:
	Game.day = d
	Game.status = "active"
	Game.stage = mini(st, Game.today().stages.size())
	Game.sites = {}
	Game.minute = 540 if st < 9 else 1020
	Game.save()
	close()
	main.go({"theory": "class101", "law": "class101", "practice": "lab"}.get(Game.phase(), "corridor"))
