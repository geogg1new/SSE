class_name JournalUI
extends Screen
## Журнал студента: оценки, сумка с едой, что запомнили люди.

var body: HBoxContainer


func build() -> void:
	key = KEY_J
	var v := frame("%s. День %d" % [Game.player_name, Game.day], Vector2(1100, 640))
	body = row(v, 22)
	body.size_flags_vertical = SIZE_EXPAND_FILL
	_fill()


func _fill() -> void:
	wipe(body)
	var a := scroll(body, 5)
	txt(a, "Оценки", 22, UI.WHITE, true)
	var gr := DB.get_grades(Game.player_id)
	if gr.is_empty(): txt(a, "Пока чисто. Это временно.", 16, UI.MUTED)
	for g in gr:
		txt(a, ("День %d, практика: %d из 100" % [g.day, g.score]) if g.kind == "practice" else "%s: %.1f из 25" % [g.kind.to_upper(), g.score], 17, UI.GOOD if g.score >= (70 if g.kind == "practice" else 17) else UI.WHITE)
	txt(a, "Итог сейчас: %.1f. Зачёт от %d" % [Game.total_score(), Game.PASS_SCORE], 18, UI.WHITE, true)
	txt(a, "Среднее за практику даёт до 50, каждый РК до 25.", 14, UI.MUTED)
	txt(a, "Нарушений ТБ: %d" % DB.count_violations(Game.player_id), 16, UI.MUTED)
	btn(a, "Ачивки: %d из %d" % [Game.flags.get("awards", {}).size(), Game.awards.size()], func(): main.open(AwardsUI.new()), true, 17)
	var b := scroll(body, 5)
	txt(b, "Сумка", 22, UI.WHITE, true)
	if Game.flags.get("bag", false): txt(b, "Сумка Амперыча с инструментом. Вернуть целой.", 16, Color("#ffd23a"))
	var any := false
	for id in Parts.order:
		if Game.have(id) <= 0: continue
		any = true
		var it := Parts.item(id)
		var h := row(b, 10)
		image(h, it.pic, 34)
		txt(h, "%s, %s %s" % [it.n, ShopUI.num(Game.have(id)), it.u], 16).size_flags_vertical = SIZE_SHRINK_CENTER
		if it.has("food"):
			btn(h, "Съесть", func():
				Game.eat(id)
				_fill(), true, 14, false)
	if not any: txt(b, "Пусто. Даже крошек нет.", 16, UI.MUTED)
	var c := scroll(body, 5)
	txt(c, "Люди", 22, UI.WHITE, true)
	for id in Game.people:
		var m := DB.load_npc(Game.player_id, id)
		var n := main.npc_of(id)
		var op: float = n.brain.opinion if n else m.get("opinion", 0.0)
		var mem: Array = n.brain.memory if n else m.get("memory", [])
		var what := mem.map(func(x): return "день %d: %s" % [x.day, {"noise": "ты шумел", "dark": "ты вырубил свет", "shock": "тебя ударило", "good": "ты хорошо сделал"}.get(x.what, x.what)])
		txt(c, "%s: %s" % [Game.people[id].name, "терпеть не может" if op < -8 else ("не в восторге" if op < -2 else ("нейтрально" if op < 3 else ("хорошо относится" if op < 10 else "за тебя горой")))], 17)
		if what: txt(c, "   помнит: " + "; ".join(what.slice(-3)), 14, UI.MUTED)
