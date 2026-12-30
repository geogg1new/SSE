extends Level
## Комната 13: кровать, холодильник, Гоша, дверь на улицу и на кухню.

func build(_a: Dictionary) -> void:
	room(Vector2(5.6, 4.4), 2.7, {"up": Color("#4a63a8"), "low": Color("#2f4c96"), "tex": "stripes", "floor": Color("#7a4a30"), "floor_tex": "planks", "low_tex": "panel"})
	Props.rug(self, Vector3(2.9, 0, 2.3), Vector2(2.2, 1.5), Color("#8a2a3a"))
	Props.bed(self, Vector3(1.15, 0, .65))
	block(Vector2(1.15, .65), Vector2(2.05, 1.0))
	Props.window(self, Vector3(3.1, 1.6, .01), 0, 1.5)
	Props.radiator(self, Vector3(3.1, 0, .02))
	Props.table(self, Vector3(4.6, 0, .5), 0, Vector3(1.5, .76, .65))
	block(Vector2(4.6, .5), Vector2(1.5, .7))
	Props.computer(self, Vector3(4.35, .79, .4))
	Kit.poster(self, "mug", Vector3(5.05, .9, .45), .2, 0)
	Props.chair(self, Vector3(4.4, 0, 1.15), PI)
	Props.fridge(self, Vector3(5.22, 0, 2.3), -PI / 2)
	block(Vector2(5.22, 2.3), Vector2(.65, .65))
	Props.plant(self, Vector3(3.75, .82, .3), .3)
	Kit.box(self, Vector3(.3, .05, .3), Vector3(3.75, .8, .3), Props.WOOD, "wood")
	Kit.poster(self, "ohm", Vector3(.02, 1.6, 2.3), .8, PI / 2)
	Kit.poster(self, "order", Vector3(5.58, 1.7, 3.3), .7, -PI / 2)
	Kit.poster(self, "limit", Vector3(2.1, 1.75, .01), .6)
	Props.door(self, Vector3(1.2, 0, 4.38), PI, Color("#7a4a30"), "УЛИЦА")
	Props.door(self, Vector3(3.9, 0, 4.38), PI, Color("#2f6b4a"), "КУХНЯ")
	Props.shelf(self, Vector3(.28, 0, 3.2), PI / 2, 1.0, 1.8, 4)
	block(Vector2(.28, 3.2), Vector2(.5, 1.0))
	for i in 3: Props.crate(self, Vector3(.28, .17 + i * .55, 3.0 + (i % 2) * .35), PI / 2, .28, "СКС" if i == 0 else "")
	# зеркало между дверями
	var g := Props.node(self, Vector3(2.55, 1.35, 4.38), PI)
	for x in [-1, 1]: Kit.box(g, Vector3(.05, 1.5, .05), Vector3(x * .33, 0, .02), Props.WOOD, "wood")
	for y in [-1, 1]: Kit.box(g, Vector3(.71, .05, .05), Vector3(0, y * .75, .02), Props.WOOD, "wood")
	mirror(Vector3(2.55, 1.35, 4.355), Vector3(0, PI, 0), Vector2(.62, 1.46))
	look(Vector3(2.55, 1.5, 4.3), "Зеркало", "mirror")
	lamp(Vector3(2.8, 2.35, 2.2), 0, true, 3.0)
	Kit.lamp_light(self, Vector3(3.1, 1.6, .7), Color("#5a8cff"), 1.6, 3.5)
	entries = {"": [Vector2(2.6, 2.0), PI * .75], "street": [Vector2(1.2, 3.8), 0.0], "kitchen": [Vector2(3.9, 3.8), 0.0]}
	use(Vector3(1.2, .7, .65), func(): return "Лечь спать (день %d закончится)" % Game.day, _sleep)
	use(Vector3(1.2, 1.2, 4.3), "На улицу", func(): get_parent().go("street", "dorm"))
	use(Vector3(3.9, 1.2, 4.3), "На кухню общаги", func(): get_parent().go("kitchen", "dorm"))
	look(Vector3(5.0, 1.2, 2.3), "Холодильник", "fridge")
	look(Vector3(3.75, .95, .35), "Кактус Гоша", "cactus")
	look(Vector3(3.1, 1.6, .1), "Окно", "window")
	look(Vector3(.1, 1.6, 2.3), "Плакат", "poster")


func arrived() -> void:
	var k := "morning%d" % Game.day
	if Game.minute < 530 and not Game.flags.has(k):
		Game.flags[k] = true
		Game.toast.emit(Game.talk.morning[Game.day - 1], "think")


func _sleep() -> void:
	var m: Main = get_parent()
	if Game.phase() != "free":
		var what: String = {"theory": "лекция", "law": "второй урок", "practice": "практика", "exam": "рубежный контроль"}[Game.phase()]
		m.card("Рано спать", "Сегодня ещё %s. Прогуляешь, и за день будет ноль." % what, [["Ладно, иду", null], ["Прогулять", _night]])
		return
	m.card("Спать?", "День %d закроется. Завтра в 8:30 снова в колледж." % Game.day, [["Спать", _night], ["Ещё посижу", null]])


func _night() -> void:
	var m: Main = get_parent()
	if "practice" in Game.today().stages and not DB.get_grades(Game.player_id).any(func(g): return g.day == Game.day and g.kind == "practice"):
		DB.set_grade(Game.player_id, Game.day, "practice", 0)
	var t := Game.sleep()
	if Game.status != "active":
		m.open(FinalUI.new())
		return
	await m.go("dorm")
	if t: m.card("Пока ты спал", t)
