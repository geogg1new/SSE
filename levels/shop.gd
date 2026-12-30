extends Level
## Магазин Бахыт-апы: на полках то, что есть в каталоге.

func build(_a: Dictionary) -> void:
	room(Vector2(9, 6.6), 2.9, {"up": Color("#4a8a6a"), "low": Color("#24584a"), "floor": Color("#6a6474"), "low_tex": "planks"})
	Props.table(self, Vector3(6.8, 0, 1.7), 0, Vector3(3.2, .95, .7))
	block(Vector2(6.8, 1.7), Vector2(3.2, .75))
	Kit.box(self, Vector3(3.1, .85, .04), Vector3(6.8, .5, 2.05), Color("#1f6a48"), "wood", .01)
	Kit.text(self, "В ДОЛГ НЕ ДАЁМ. ДИМЕ ОСОБЕННО", Vector3(6.8, .55, 2.08), .14, Color("#ffd28a"))
	Props.computer(self, Vector3(7.9, .98, 1.7), .3, Color("#2fae66"))
	spot("work", Vector2(6.6, .9), 0.0, Vector2.INF, ["se"])
	use(Vector3(6.6, 1.1, 2.0), "Прилавок: каталог, 147 товаров", func(): get_parent().open(ShopUI.new()), 2.4)
	_goods(Vector3(6.6, 0, .28), 0, 3.6, ["Автоматика", "Защита"])
	_goods(Vector3(2.4, 0, .28), 0, 3.6, ["Розетки и свет", "Щиты и корпуса"])
	_goods(Vector3(.28, 0, 3.0), PI / 2, 3.2, ["Инструмент"])
	_goods(Vector3(3.6, 0, 3.6), 0, 2.8, ["СКУД", "Видеонаблюдение", "СКС и сеть"])
	var cb := Parts.order.filter(func(i): return Parts.item(i).has("cores"))
	for i in mini(cb.size(), 12):
		var it := Parts.item(cb[i])
		Props.reel(self, Vector3(8.65, (i / 6) * .62, 3.0 + (i % 6) * .55), PI / 2, Color("#2f7bff") if it.get("utp", 0) else (Color("#dfe4ee") if i % 3 else Color("#2a2f40")), .26)
		Kit.text(self, it.n, Vector3(8.45, .06 + (i / 6) * .62, 3.0 + (i % 6) * .55), .04, UI.WHITE, -PI / 2, true, .5)
	block(Vector2(8.7, 4.4), Vector2(.5, 3.4))
	Props.door(self, Vector3(1.6, 0, 6.57), PI, Color("#1f6a48"), "УЛИЦА")
	use(Vector3(1.6, 1.2, 6.5), "На улицу", func(): get_parent().go("street", "shop"))
	for q in [[2.4, 2.2], [6.6, 2.4], [3.6, 5.0], [7.0, 5.0]]: lamp(Vector3(q[0], 2.55, q[1]), 0, true, 2.7, q[0] > 6)
	for q in [["buy", Vector2(6.4, 2.75), PI], ["look", Vector2(2.4, 1.3), PI], ["look", Vector2(1.2, 3.0), -PI / 2], ["chat", Vector2(5.8, 4.8), PI / 2], ["chat", Vector2(6.9, 4.8), -PI / 2]]: spot(q[0], q[1], q[2])
	entries = {"": [Vector2(1.6, 5.8), -.5]}
	exit_point = Vector2(1.6, 6.1)


## Полка с товарами: картинка, коробка и ценник на каждую позицию.
func _goods(p: Vector3, rot: float, w: float, cats: Array) -> void:
	var n := Props.shelf(self, p, rot, w, 2.2, 5)
	block(Vector2(p.x, p.z), Vector2(w, .5) if absf(rot) < .1 else Vector2(.5, w))
	var ids := Parts.order.filter(func(i): return Parts.item(i).c in cats)
	var per := int(w / .42)
	for i in mini(ids.size(), per * 5):
		var it := Parts.item(ids[i])
		var q := Vector3(-w / 2 + .25 + (i % per) * (w - .5) / (per - 1), .17 + (i / per) * 1.95 / 4, 0)
		Kit.box(n, Vector3(.28, .24, .26), q + Vector3(0, .13, -.04), [Color("#dfe6f2"), Color("#c9a56a"), Color("#4a6ab0"), Color("#b0463a")][absi(ids[i].hash()) % 4], "grain", .005)
		Kit.poster(n, it.pic, q + Vector3(0, .14, .1), .2)
		Kit.box(n, Vector3(.2, .055, .01), q + Vector3(0, -.02, .235), Color("#ffe27a"), "", .002)
		Kit.text(n, "%d тг" % it.p, q + Vector3(0, -.02, .243), .04, UI.INK)
