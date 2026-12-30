class_name TaskUI
extends Screen
## Задание: цели вживую, материалы, методичка и сдача работы.

func build() -> void:
	key = KEY_TAB
	var w := main.level.work
	var v := frame(w.job.title, Vector2(980, 640))
	txt(v, w.job.get("brief", w.job.get("sym", "")), 19, UI.MUTED)
	var h := row(v, 20)
	h.size_flags_vertical = SIZE_EXPAND_FILL
	var l := scroll(h, 6)
	var r := w.result()
	txt(l, "Цели", 21, UI.WHITE, true)
	for g in r.goals:
		txt(l, ("●  " if g.ok else "○  ") + g.t, 18, UI.GOOD if g.ok else UI.WHITE)
		if not g.ok and g.why: txt(l, "      " + g.why, 15, UI.MUTED)
	if w.site.log:
		txt(l, "Замечания", 21, UI.BAD, true)
		for n in w.site.log: txt(l, "%s  (-%d)" % [n.text, Site.PENALTY.get(n.code, 5)], 16, UI.MUTED)
	var m := scroll(h, 6)
	m.get_parent().size_flags_stretch_ratio = .75
	txt(m, "Материалы и зачем они", 21, UI.WHITE, true)
	var need: Dictionary = w.job.get("give", {}) if w.free else w.job.get("need", {})
	for id in need:
		var it := Parts.item(id)
		if w.free:
			txt(m, it.n, 16)
			var y: String = Game.why.cable.get(id, Game.why.dev.get(it.get("t", ""), it.d))
			txt(m, y, 14, UI.MUTED)
		else:
			var ok: bool = Game.have(id) > 0
			txt(m, "%s: есть %s %s" % [it.n, ShopUI.num(Game.have(id)), it.u], 16, UI.GOOD if ok else UI.MUTED)
	if not w.free: btn(m, "Докупить с доставкой (цена x2)", func():
		var s := ShopUI.new()
		s.k = 2.0
		main.open(s), false, 16)
	var b := row(v)
	btn(b, "Методичка (H)", func():
		var mm := ManualUI.new()
		mm.start = w.job.get("manual", "")
		main.open(mm), false, 18)
	if w.free and w.job.get("sol", []):
		btn(b, "Остановить показ" if w.demo else ("Покажи, я повторю" if Game.helped(w.key) or not w.key.begins_with("lab:") else "Покажи, я повторю (сразу -50%)"), func():
			close()
			if w.demo: w.demo.stop()
			else: w.show_me(), false, 18)
	btn(b, "Начать стену заново", func():
		w.job = w.job
		close()
		main.level.restart_work(), false, 18)
	btn(b, "Сдать работу: %d из 100%s" % [r.score * (.5 if Game.helped(w.key) else 1.0), " (помощь: -50%)" if Game.helped(w.key) else ""], func(): _hand(r), true, 20)


func _hand(r: Dictionary) -> void:
	if not r.done:
		close()
		main.card("Сдать как есть?", "Не готово: %d из %d целей. Работу примут, но оценят то, что видят." % [r.goals.filter(func(g): return not g.ok).size(), r.goals.size()],
			[["Доделаю", null], ["Сдать как есть", main.level.hand_in]])
		return
	close()
	main.level.hand_in()
