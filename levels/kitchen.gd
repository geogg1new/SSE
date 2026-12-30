extends Level
## Кухня общаги: вечерний досуг. Карты, гитара, чайник, диван.

func build(_a: Dictionary) -> void:
	room(Vector2(8, 6), 2.8, {"up": Color("#3f7a68"), "low": Color("#2a5a50"), "tex": "grain", "low_tex": "tiles", "floor": Color("#4a5470")})
	Props.table(self, Vector3(4, 0, 3.1), 0, Vector3(1.7, .76, 1.0))
	block(Vector2(4, 3.1), Vector2(1.7, 1.0))
	for q in [[3.4, 2.25, 0.0], [4.6, 2.25, 0.0], [3.4, 3.95, PI], [4.6, 3.95, PI]]:
		Props.chair(self, Vector3(q[0], 0, q[1]), q[2])
		spot("cards" if q[1] < 3 else "eat", Vector2(q[0], q[1]), q[2], Vector2(q[0], q[1] - .55 if q[1] < 3 else q[1] + .55))
	for i in 7:
		var c := Kit.box(self, Vector3(.06, .004, .09), Vector3(3.6 + i * .13, .795 + i * .001, 3.05 + sin(i * 2.0) * .15), Color.WHITE if i % 2 else UI.BAD, "", .002)
		c.rotation.y = i * .7
	Props.fridge(self, Vector3(.4, 0, .5))
	Props.table(self, Vector3(1.8, 0, .4), 0, Vector3(2.0, .86, .65), Color("#c9d3e6"))
	block(Vector2(1.4, .4), Vector2(2.8, .75))
	Kit.poster(self, "f_kettle", Vector3(1.5, 1.05, .42), .3)
	Kit.cyl(self, .15, .16, Vector3(2.4, .97, .4), Color("#d6362f"), "metal", .008)
	Kit.box(self, Vector3(2.0, .7, .3), Vector3(1.8, 1.9, .16), Color("#c9d3e6"), "wood", .01)
	Props.window(self, Vector3(5.2, 1.65, .01), 0, 1.8)
	Props.radiator(self, Vector3(5.2, 0, .02))
	Props.sofa(self, Vector3(7.4, 0, 3), -PI / 2, Color("#7a4aa8"))
	block(Vector2(7.45, 3), Vector2(.85, 1.9))
	spot("guitar", Vector2(7.25, 2.5), -PI / 2, Vector2(6.6, 2.5), ["di", "sa"])
	spot("sit", Vector2(7.25, 3.5), -PI / 2, Vector2(6.6, 3.5))
	_guitar(Vector3(7.6, .0, 1.5))
	Kit.poster(self, "honor", Vector3(.02, 1.7, 3.2), 1.1, PI / 2)
	Kit.poster(self, "stop", Vector3(7.98, 1.9, 1.5), .6, -PI / 2)
	spot("chat", Vector2(5.4, 4.7), -PI / 2)
	spot("chat", Vector2(4.4, 4.9), PI / 2)
	spot("phone", Vector2(6.2, 1.0), 0.0)
	Props.door(self, Vector3(1.3, 0, 5.98), PI, Color("#7a4a30"), "КОМНАТА 13")
	lamp(Vector3(4, 2.45, 3), 0, true, 3.4)
	lamp(Vector3(1.6, 2.45, 1.4), 0, false, 1.8, false)
	entries = {"": [Vector2(1.3, 5.3), 0.0]}
	exit_point = Vector2(1.3, 5.5)
	use(Vector3(1.3, 1.2, 5.9), "В комнату", func(): get_parent().go("dorm", "kitchen"))
	use(Vector3(1.5, 1.05, .4), "Чай (общий, бесплатный)", _tea)
	use(Vector3(4, .8, 3.1), "Сыграть в «двадцать одно»", func(): get_parent().open(CardsUI.new()))
	use(Vector3(7.6, .8, 1.5), "Гитара: сыграть", _play)
	look(Vector3(.5, 1.2, .8), "Холодильник", "fridge")


func _guitar(p: Vector3) -> void:
	var n := Props.node(self, p, -PI / 2)
	n.rotation.x = -.15
	Kit.ball(n, .2, Vector3(0, .25, 0), Color("#c87a34"), "wood", .008, Vector3(1, 1, .35))
	Kit.ball(n, .15, Vector3(0, .5, 0), Color("#c87a34"), "wood", .008, Vector3(1, 1, .4))
	Kit.cyl(n, .05, .02, Vector3(0, .42, .065), UI.INK, "", 0).rotation.x = PI / 2
	Kit.box(n, Vector3(.05, .6, .03), Vector3(0, .9, .02), Color("#5b3a26"), "wood", .005)
	Kit.box(n, Vector3(.08, .15, .03), Vector3(0, 1.25, .02), Color("#5b3a26"), "wood", .005)


func _tea() -> void:
	var k := "tea%d" % Game.day
	if Game.flags.get(k, 0) >= 2:
		Game.toast.emit("Чайник остывает и смотрит с укором", "think")
		return
	Game.flags[k] = Game.flags.get(k, 0) + 1
	Game.food = minf(Game.food + 8, 100)
	Game.add_minutes(8)
	Sfx.play("pop")
	Game.toast.emit("Чай есть. Сахар кончился в прошлом семестре. Сытость +8", "good")


var _tune := -1
func _play() -> void:
	if _tune >= 0: return
	Game.add_minutes(15)
	for i in 14:
		_tune = i
		Sfx.play("blip2", -5, [1.0, 1.25, 1.5, 1.25, 1.12, 1.33, 1.68][i % 7])
		await get_tree().create_timer(.22, false).timeout
	_tune = -1
	for n in npcs:
		n.brain.needs.fun = minf(n.brain.needs.fun + .4, 1)
		if n.brain.once("guitar"):
			n.brain.like(1)
			n.say(["Ещё давай!", "Это была песня или настройка?", "Душевно. Соседи тоже слышали."].pick_random())
